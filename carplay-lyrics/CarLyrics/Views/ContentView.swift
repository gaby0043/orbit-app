import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var auth: SpotifyAuth
    @EnvironmentObject private var sync: LyricsSyncEngine

    var body: some View {
        Group {
            if auth.isAuthorized {
                NowPlayingView()
            } else {
                LoginView()
            }
        }
        .onChange(of: auth.isAuthorized, initial: true) { _, authorized in
            if authorized {
                sync.start()
            } else {
                sync.stop()
            }
        }
    }
}
