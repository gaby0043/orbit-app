import AuthenticationServices
import CryptoKit
import Foundation
import UIKit

/// Handles Spotify's Authorization Code with PKCE flow (the flow Spotify
/// requires for mobile/native apps — no client secret embedded on-device).
@MainActor
final class SpotifyAuth: NSObject, ObservableObject {
    @Published private(set) var isAuthorized = false

    private var accessToken: String? {
        didSet { isAuthorized = accessToken != nil }
    }
    private var refreshToken: String?
    private var expiresAt: Date?
    private var webAuthSession: ASWebAuthenticationSession?

    private let accessTokenKey = "spotify_access_token"
    private let refreshTokenKey = "spotify_refresh_token"
    private let expiresAtKey = "spotify_expires_at"

    override init() {
        super.init()
        restoreFromKeychain()
    }

    private func restoreFromKeychain() {
        accessToken = KeychainStore.get(accessTokenKey)
        refreshToken = KeychainStore.get(refreshTokenKey)
        if let raw = KeychainStore.get(expiresAtKey), let interval = TimeInterval(raw) {
            expiresAt = Date(timeIntervalSince1970: interval)
        }
    }

    func signOut() {
        accessToken = nil
        refreshToken = nil
        expiresAt = nil
        KeychainStore.remove(accessTokenKey)
        KeychainStore.remove(refreshTokenKey)
        KeychainStore.remove(expiresAtKey)
    }

    /// Presents the Spotify login/consent screen and completes the token
    /// exchange. Call from a button tap.
    func signIn() async throws {
        let verifier = Self.randomCodeVerifier()
        let challenge = Self.codeChallenge(for: verifier)

        var components = URLComponents(string: "https://accounts.spotify.com/authorize")!
        components.queryItems = [
            URLQueryItem(name: "client_id", value: AppConfig.spotifyClientID),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "redirect_uri", value: AppConfig.spotifyRedirectURI),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
            URLQueryItem(name: "code_challenge", value: challenge),
            URLQueryItem(name: "scope", value: AppConfig.spotifyScopes)
        ]

        guard let redirectScheme = URL(string: AppConfig.spotifyRedirectURI)?.scheme else {
            throw AuthError.badRedirectURI
        }

        let callbackURL: URL = try await withCheckedThrowingContinuation { continuation in
            let session = ASWebAuthenticationSession(
                url: components.url!,
                callbackURLScheme: redirectScheme
            ) { url, error in
                if let url {
                    continuation.resume(returning: url)
                } else {
                    continuation.resume(throwing: error ?? AuthError.cancelled)
                }
            }
            session.presentationContextProvider = self
            session.prefersEphemeralWebBrowserSession = false
            self.webAuthSession = session
            session.start()
        }

        guard
            let code = URLComponents(url: callbackURL, resolvingAgainstBaseURL: false)?
                .queryItems?.first(where: { $0.name == "code" })?.value
        else {
            throw AuthError.missingCode
        }

        try await exchangeCodeForToken(code: code, verifier: verifier)
    }

    /// Returns a valid access token, refreshing first if it's expired or
    /// about to expire.
    func validAccessToken() async throws -> String {
        if let token = accessToken, let expiresAt, expiresAt.timeIntervalSinceNow > 30 {
            return token
        }
        try await refreshAccessToken()
        guard let token = accessToken else { throw AuthError.notAuthorized }
        return token
    }

    private func refreshAccessToken() async throws {
        guard let refreshToken else { throw AuthError.notAuthorized }

        var request = URLRequest(url: URL(string: "https://accounts.spotify.com/api/token")!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        var body = URLComponents()
        body.queryItems = [
            URLQueryItem(name: "grant_type", value: "refresh_token"),
            URLQueryItem(name: "refresh_token", value: refreshToken),
            URLQueryItem(name: "client_id", value: AppConfig.spotifyClientID)
        ]
        request.httpBody = body.query?.data(using: .utf8)

        let (data, response) = try await URLSession.shared.data(for: request)
        try Self.validate(response, data: data)

        let token = try JSONDecoder().decode(TokenResponse.self, from: data)
        store(token, keepExistingRefreshToken: true)
    }

    private func exchangeCodeForToken(code: String, verifier: String) async throws {
        var request = URLRequest(url: URL(string: "https://accounts.spotify.com/api/token")!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        var body = URLComponents()
        body.queryItems = [
            URLQueryItem(name: "grant_type", value: "authorization_code"),
            URLQueryItem(name: "code", value: code),
            URLQueryItem(name: "redirect_uri", value: AppConfig.spotifyRedirectURI),
            URLQueryItem(name: "client_id", value: AppConfig.spotifyClientID),
            URLQueryItem(name: "code_verifier", value: verifier)
        ]
        request.httpBody = body.query?.data(using: .utf8)

        let (data, response) = try await URLSession.shared.data(for: request)
        try Self.validate(response, data: data)

        let token = try JSONDecoder().decode(TokenResponse.self, from: data)
        store(token, keepExistingRefreshToken: false)
    }

    private func store(_ token: TokenResponse, keepExistingRefreshToken: Bool) {
        accessToken = token.access_token
        KeychainStore.set(token.access_token, forKey: accessTokenKey)

        if let newRefresh = token.refresh_token {
            refreshToken = newRefresh
            KeychainStore.set(newRefresh, forKey: refreshTokenKey)
        } else if !keepExistingRefreshToken {
            refreshToken = nil
        }

        let expiry = Date().addingTimeInterval(TimeInterval(token.expires_in))
        expiresAt = expiry
        KeychainStore.set(String(expiry.timeIntervalSince1970), forKey: expiresAtKey)
    }

    private static func validate(_ response: URLResponse, data: Data) throws {
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw AuthError.tokenExchangeFailed
        }
    }

    // MARK: PKCE

    private static func randomCodeVerifier() -> String {
        var bytes = [UInt8](repeating: 0, count: 64)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        return Data(bytes).base64URLEncodedString()
    }

    private static func codeChallenge(for verifier: String) -> String {
        let hashed = SHA256.hash(data: Data(verifier.utf8))
        return Data(hashed).base64URLEncodedString()
    }

    private struct TokenResponse: Decodable {
        let access_token: String
        let token_type: String
        let expires_in: Int
        let refresh_token: String?
        let scope: String?
    }

    enum AuthError: Error {
        case badRedirectURI
        case cancelled
        case missingCode
        case tokenExchangeFailed
        case notAuthorized
    }
}

extension SpotifyAuth: ASWebAuthenticationPresentationContextProviding {
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
        return scene?.windows.first(where: \.isKeyWindow) ?? ASPresentationAnchor()
    }
}

private extension Data {
    func base64URLEncodedString() -> String {
        base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}
