import Foundation

/// Thin client around the two Spotify Web API calls this app needs.
/// Docs: https://developer.spotify.com/documentation/web-api/reference/get-the-users-currently-playing-track
struct SpotifyAPI {
    let auth: SpotifyAuth

    /// Returns nil when nothing is playing (Spotify returns 204 in that case).
    func fetchCurrentlyPlaying() async throws -> TrackInfo? {
        let token = try await auth.validAccessToken()
        var request = URLRequest(url: URL(string: "https://api.spotify.com/v1/me/player/currently-playing")!)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw SpotifyAPIError.badResponse }

        switch http.statusCode {
        case 204:
            return nil
        case 200:
            break
        default:
            throw SpotifyAPIError.httpError(http.statusCode)
        }

        let payload = try JSONDecoder().decode(CurrentlyPlayingResponse.self, from: data)
        guard let item = payload.item, payload.progress_ms != nil else { return nil }

        return TrackInfo(
            id: item.id,
            title: item.name,
            artist: item.artists.map(\.name).joined(separator: ", "),
            durationMs: item.duration_ms,
            progressMs: payload.progress_ms ?? 0,
            isPlaying: payload.is_playing,
            fetchedAt: Date()
        )
    }

    private struct CurrentlyPlayingResponse: Decodable {
        let is_playing: Bool
        let progress_ms: Int?
        let item: Item?

        struct Item: Decodable {
            let id: String
            let name: String
            let duration_ms: Int
            let artists: [Artist]
        }
        struct Artist: Decodable {
            let name: String
        }
    }

    enum SpotifyAPIError: Error {
        case badResponse
        case httpError(Int)
    }
}
