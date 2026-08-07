import Foundation

/// Fill these in before building. See the top-level README for where each
/// value comes from (Spotify Developer Dashboard, Xcode capabilities, etc).
enum AppConfig {
    /// Client ID from https://developer.spotify.com/dashboard — create an app,
    /// add `spotifyRedirectURI` below as a Redirect URI, copy the Client ID here.
    static let spotifyClientID = "YOUR_SPOTIFY_CLIENT_ID"

    /// Must exactly match a Redirect URI registered on the Spotify app, and
    /// must match the URL scheme registered in the app's Info settings.
    static let spotifyRedirectURI = "carlyrics://callback"

    static let spotifyScopes = "user-read-currently-playing user-read-playback-state"

    /// App Group shared by the main app target and the widget/Live Activity
    /// extension target. Must be created once in each target's Signing &
    /// Capabilities tab and match exactly.
    static let appGroupID = "group.com.yourname.carlyrics"

    /// How often the app polls Spotify for playback state while it's alive
    /// in the foreground or via the background-audio keep-alive session.
    static let pollInterval: TimeInterval = 2.0
}
