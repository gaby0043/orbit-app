import Foundation

/// Fetches synced (LRC) lyrics from LRCLIB — a free, no-auth-required,
/// community-sourced lyrics API. https://lrclib.net/docs
///
/// There's no public, ToS-compliant way to pull synced lyrics from Spotify
/// itself, so this is what every third-party "lyrics on CarPlay" app
/// actually uses under the hood.
struct LyricsService {
    private var cache: [String: [LyricLine]] = [:]

    mutating func lyrics(for track: TrackInfo) async throws -> [LyricLine] {
        if let cached = cache[track.id] {
            return cached
        }

        var components = URLComponents(string: "https://lrclib.net/api/get")!
        components.queryItems = [
            URLQueryItem(name: "track_name", value: track.title),
            URLQueryItem(name: "artist_name", value: track.artist),
            URLQueryItem(name: "duration", value: String(track.durationMs / 1000))
        ]

        var request = URLRequest(url: components.url!)
        request.setValue("CarLyrics/1.0 (personal iOS app)", forHTTPHeaderField: "User-Agent")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw LyricsError.badResponse }

        // 404 just means LRCLIB doesn't have this track — not a hard error.
        guard http.statusCode == 200 else {
            cache[track.id] = []
            return []
        }

        let result = try JSONDecoder().decode(LRCLIBTrack.self, from: data)
        let lines = result.syncedLyrics.map(LRCParser.parse) ?? []
        cache[track.id] = lines
        return lines
    }

    private struct LRCLIBTrack: Decodable {
        let syncedLyrics: String?
        let plainLyrics: String?
    }

    enum LyricsError: Error {
        case badResponse
    }
}
