import ActivityKit
import Foundation

/// Add this file to BOTH the main app target and the widget/Live Activity
/// extension target (select both checkboxes in Xcode's File Inspector) —
/// ActivityKit requires the exact same type available on both sides.
struct LyricsActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var currentLine: String
        var nextLine: String
        var progressMs: Int
        var durationMs: Int
        var isPlaying: Bool
    }

    var trackId: String
    var trackTitle: String
    var artistName: String
}
