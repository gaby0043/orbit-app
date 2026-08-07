import ActivityKit
import SwiftUI
import WidgetKit

struct LyricsLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: LyricsActivityAttributes.self) { context in
            // Lock Screen / banner presentation. iOS 26 also reuses this
            // (and the Dynamic Island regions below) for the CarPlay
            // dashboard widgets/Live Activities surface.
            LyricsLiveActivityBanner(attributes: context.attributes, state: context.state)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Text(context.attributes.artistName)
                        .font(.caption2)
                        .lineLimit(1)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Image(systemName: context.state.isPlaying ? "waveform" : "pause.fill")
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(context.state.currentLine.isEmpty ? "♪" : context.state.currentLine)
                        .font(.headline)
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    if !context.state.nextLine.isEmpty {
                        Text(context.state.nextLine)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
            } compactLeading: {
                Image(systemName: "music.note")
            } compactTrailing: {
                LyricsLiveActivityCompact(state: context.state)
                    .frame(maxWidth: 80)
            } minimal: {
                Image(systemName: "music.note")
            }
        }
    }
}

@main
struct LyricsWidgetsBundle: WidgetBundle {
    var body: some Widget {
        LyricsLiveActivityWidget()
    }
}
