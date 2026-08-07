import SwiftUI

@main
struct CarLyricsApp: App {
    @StateObject private var auth = SpotifyAuth()
    @StateObject private var sync: LyricsSyncEngine

    init() {
        let auth = SpotifyAuth()
        _auth = StateObject(wrappedValue: auth)
        _sync = StateObject(wrappedValue: LyricsSyncEngine(auth: auth))
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(auth)
                .environmentObject(sync)
        }
    }
}
