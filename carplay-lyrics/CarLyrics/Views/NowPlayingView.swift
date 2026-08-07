import SwiftUI

struct NowPlayingView: View {
    @EnvironmentObject private var sync: LyricsSyncEngine
    @State private var showSettings = false

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    if let track = sync.track {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(track.title).font(.headline)
                            Text(track.artist).font(.subheadline).foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()

                        if sync.lines.isEmpty {
                            Text("No synced lyrics found for this track on LRCLIB.")
                                .foregroundStyle(.secondary)
                                .padding()
                        } else {
                            LazyVStack(alignment: .leading, spacing: 14) {
                                ForEach(Array(sync.lines.enumerated()), id: \.offset) { index, line in
                                    Text(line.text.isEmpty ? "♪" : line.text)
                                        .font(index == sync.currentLineIndex ? .title2.bold() : .title3)
                                        .foregroundStyle(index == sync.currentLineIndex ? .primary : .secondary)
                                        .id(index)
                                }
                            }
                            .padding(.horizontal)
                        }
                    } else {
                        ContentUnavailableView(
                            "Nothing playing",
                            systemImage: "pause.circle",
                            description: Text("Start playing something on Spotify.")
                        )
                        .padding(.top, 80)
                    }
                }
                .onChange(of: sync.currentLineIndex) { _, newIndex in
                    guard let newIndex else { return }
                    withAnimation { proxy.scrollTo(newIndex, anchor: .center) }
                }
            }
            .navigationTitle("Now Playing")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
        }
    }
}
