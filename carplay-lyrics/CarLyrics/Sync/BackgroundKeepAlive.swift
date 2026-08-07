import AVFoundation

/// Keeps the app process alive in the background by holding an active
/// `.playback` audio session with a silent looping buffer. This is what
/// lets the sync timer keep polling Spotify and pushing Live Activity
/// updates while the phone is mounted and CarPlay is showing the widget,
/// without needing a push-notification relay server.
///
/// This requires "Audio, AirPlay, and Picture in Picture" under Background
/// Modes in the app target's Signing & Capabilities. It's the same
/// technique several shipping "now playing" / lyrics utilities use. If you
/// plan to distribute on the App Store, be prepared to explain this usage
/// during review — for personal sideloaded use it's not a concern.
///
/// Upgrade path for a more "by the book" architecture: replace this with a
/// small server that polls Spotify on the user's behalf and sends
/// `Activity` push-to-update requests via APNs, so the app doesn't need to
/// stay alive at all. See README "Going further".
final class BackgroundKeepAlive {
    private var player: AVAudioPlayer?

    func start() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default, options: [])
        try? session.setActive(true)

        guard let url = Bundle.main.url(forResource: "silence", withExtension: "wav") else {
            assertionFailure("Add a ~1s silent WAV named 'silence.wav' to the app target's resources.")
            return
        }
        player = try? AVAudioPlayer(contentsOf: url)
        player?.numberOfLoops = -1
        player?.volume = 0.0
        player?.play()
    }

    func stop() {
        player?.stop()
        player = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
