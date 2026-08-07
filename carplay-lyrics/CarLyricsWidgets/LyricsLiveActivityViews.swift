import SwiftUI
import WidgetKit

/// The actual on-screen content for the Live Activity. This same view
/// hierarchy is what iOS 26 surfaces on the CarPlay dashboard, so keep it
/// legible at a glance: short lines, large type, high contrast, nothing
/// that requires more than ~2 seconds of reading.
struct LyricsLiveActivityBanner: View {
    let attributes: LyricsActivityAttributes
    let state: LyricsActivityAttributes.ContentState

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(attributes.trackTitle)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)

            Text(state.currentLine.isEmpty ? "♪" : state.currentLine)
                .font(.title2.weight(.bold))
                .lineLimit(2)
                .minimumScaleFactor(0.7)

            if !state.nextLine.isEmpty {
                Text(state.nextLine)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .activityBackgroundTint(Color.black.opacity(0.6))
        .activitySystemActionForegroundColor(Color.white)
    }
}

struct LyricsLiveActivityCompact: View {
    let state: LyricsActivityAttributes.ContentState

    var body: some View {
        Text(state.currentLine.isEmpty ? "♪" : state.currentLine)
            .font(.footnote.weight(.semibold))
            .lineLimit(1)
    }
}
