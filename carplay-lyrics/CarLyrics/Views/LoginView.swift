import SwiftUI

struct LoginView: View {
    @EnvironmentObject private var auth: SpotifyAuth
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "music.note.list")
                .font(.system(size: 56))
                .foregroundStyle(.green)

            Text("CarLyrics")
                .font(.largeTitle.bold())

            Text("Connect Spotify to show synced lyrics on your CarPlay screen while you drive.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 32)

            Button {
                Task {
                    do {
                        try await auth.signIn()
                    } catch {
                        errorMessage = "Couldn't connect to Spotify: \(error)"
                    }
                }
            } label: {
                Label("Connect Spotify", systemImage: "arrow.right.circle.fill")
                    .font(.headline)
                    .padding()
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.green)
            .padding(.horizontal, 32)

            if let errorMessage {
                Text(errorMessage)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .padding(.horizontal, 32)
            }
        }
    }
}
