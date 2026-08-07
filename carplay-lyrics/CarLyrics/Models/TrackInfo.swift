import Foundation

/// A snapshot of what Spotify reported as "currently playing" at `fetchedAt`.
/// `progressMs` is only accurate as of `fetchedAt` — callers extrapolate
/// forward using the local clock between polls to get smooth sync.
struct TrackInfo: Equatable {
    let id: String
    let title: String
    let artist: String
    let durationMs: Int
    let progressMs: Int
    let isPlaying: Bool
    let fetchedAt: Date

    /// Estimated playback position right now, extrapolated from the last
    /// known progress using the local clock. Spotify's API only tells us
    /// where playback was as of the last poll, not a live clock.
    func estimatedProgressMs(at now: Date = Date()) -> Int {
        guard isPlaying else { return progressMs }
        let elapsed = now.timeIntervalSince(fetchedAt) * 1000
        return min(durationMs, progressMs + Int(elapsed))
    }
}
