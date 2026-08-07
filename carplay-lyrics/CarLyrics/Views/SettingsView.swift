import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var auth: SpotifyAuth
    @EnvironmentObject private var sync: LyricsSyncEngine
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Spotify") {
                    Button("Disconnect", role: .destructive) {
                        sync.stop()
                        auth.signOut()
                        dismiss()
                    }
                }

                Section("CarPlay") {
                    Text("On your iPhone: Settings → General → CarPlay → [Your Car] → Customize, then enable the CarLyrics widget.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Lyrics") {
                    Text("Synced lyrics are provided by LRCLIB, a free community lyrics database. Not every track will have a match.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                if let error = sync.lastError {
                    Section("Last error") {
                        Text(error).font(.footnote).foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
