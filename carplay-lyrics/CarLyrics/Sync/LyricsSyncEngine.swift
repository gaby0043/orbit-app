import ActivityKit
import Foundation

@MainActor
final class LyricsSyncEngine: ObservableObject {
    @Published private(set) var track: TrackInfo?
    @Published private(set) var lines: [LyricLine] = []
    @Published private(set) var currentLineIndex: Int?
    @Published private(set) var lastError: String?

    private let auth: SpotifyAuth
    private let api: SpotifyAPI
    private var lyricsService = LyricsService()
    private let keepAlive = BackgroundKeepAlive()

    private var pollTask: Task<Void, Never>?
    private var activity: Activity<LyricsActivityAttributes>?

    init(auth: SpotifyAuth) {
        self.auth = auth
        self.api = SpotifyAPI(auth: auth)
    }

    func start() {
        guard pollTask == nil else { return }
        keepAlive.start()
        pollTask = Task { [weak self] in
            while let self, !Task.isCancelled {
                await self.tick()
                try? await Task.sleep(nanoseconds: UInt64(AppConfig.pollInterval * 1_000_000_000))
            }
        }
    }

    func stop() {
        pollTask?.cancel()
        pollTask = nil
        keepAlive.stop()
        Task { await endActivity() }
    }

    private func tick() async {
        do {
            guard let latest = try await api.fetchCurrentlyPlaying() else {
                if track != nil { await clearTrack() }
                return
            }
            lastError = nil

            if latest.id != track?.id {
                track = latest
                lines = try await lyricsService.lyrics(for: latest)
                currentLineIndex = nil
                await startOrReplaceActivity(for: latest)
            } else {
                track = latest
            }

            updateCurrentLine(progressMs: latest.estimatedProgressMs())
            await pushActivityUpdate(progressMs: latest.estimatedProgressMs(), isPlaying: latest.isPlaying)
        } catch {
            lastError = String(describing: error)
        }
    }

    private func updateCurrentLine(progressMs: Int) {
        currentLineIndex = LRCParser.currentIndex(in: lines, atMs: progressMs)
    }

    private func clearTrack() async {
        track = nil
        lines = []
        currentLineIndex = nil
        await endActivity()
    }

    // MARK: Live Activity / CarPlay surface

    private func startOrReplaceActivity(for track: TrackInfo) async {
        await endActivity()

        guard ActivityAuthorizationInfo().areActivitiesEnabled, !lines.isEmpty else { return }

        let attributes = LyricsActivityAttributes(
            trackId: track.id,
            trackTitle: track.title,
            artistName: track.artist
        )
        let index = LRCParser.currentIndex(in: lines, atMs: track.estimatedProgressMs())
        let state = contentState(trackDuration: track.durationMs, progressMs: track.estimatedProgressMs(),
                                  isPlaying: track.isPlaying, currentIndex: index)

        activity = try? Activity.request(
            attributes: attributes,
            content: .init(state: state, staleDate: nil)
        )
    }

    private func pushActivityUpdate(progressMs: Int, isPlaying: Bool) async {
        guard let activity else { return }
        let index = LRCParser.currentIndex(in: lines, atMs: progressMs)
        let state = contentState(trackDuration: track?.durationMs ?? 0, progressMs: progressMs,
                                  isPlaying: isPlaying, currentIndex: index)
        await activity.update(.init(state: state, staleDate: nil))
    }

    private func endActivity() async {
        guard let activity else { return }
        await activity.end(nil, dismissalPolicy: .immediate)
        self.activity = nil
    }

    private func contentState(
        trackDuration: Int, progressMs: Int, isPlaying: Bool, currentIndex: Int?
    ) -> LyricsActivityAttributes.ContentState {
        let current = currentIndex.flatMap { lines.indices.contains($0) ? lines[$0].text : nil } ?? ""
        let next = currentIndex.map { $0 + 1 }.flatMap { lines.indices.contains($0) ? lines[$0].text : nil } ?? ""
        return .init(
            currentLine: current,
            nextLine: next,
            progressMs: progressMs,
            durationMs: trackDuration,
            isPlaying: isPlaying
        )
    }
}
