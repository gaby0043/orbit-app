# CarLyrics

Synced Spotify lyrics on your CarPlay screen, driven by iOS 26's CarPlay
Widgets / Live Activities support.

## How this actually works (read this first)

A few honest facts that shaped this design:

- **Apple doesn't let third-party apps draw arbitrary custom UI on CarPlay.**
  What changed in iOS 26 is that Apple extended **WidgetKit / Live
  Activities** to CarPlay — your phone's Dynamic Island / Lock Screen Live
  Activity content can now also be surfaced on the car's dashboard as a
  widget. That's the sanctioned mechanism apps like *Dynamic Lyrics* and
  *Lyrical* use, and it's what this project builds on. It is **not** a
  general-purpose custom CarPlay screen — you get the widget/Live Activity
  surface, styled with large glanceable text, nothing more.
- **Spotify has no public synced-lyrics API.** This app reads what's
  currently playing from Spotify's official Web API
  (`/me/player/currently-playing`), then fetches synced lyrics separately
  from [LRCLIB](https://lrclib.net), a free, open, community-sourced
  lyrics database. Coverage isn't 100% — obscure or very new tracks may
  have no match.
- **Keeping lyrics in sync while backgrounded** needs the app process to
  stay alive so it can keep polling Spotify and pushing Live Activity
  updates. This project uses the common "silent background audio session"
  technique (`BackgroundKeepAlive.swift`) rather than standing up a server.
  That's the simplest path for personal/sideloaded use. See "Going
  further" below for the more App-Store-friendly alternative.
- This is a **personal-use project**, not a Spotify- or Apple-endorsed
  product. No official partnership is implied.

## What's in this folder

This is Swift source only — there's no `.xcodeproj` here, because a
hand-written project file is fragile and Xcode's own project wizard does
this correctly in about a minute. Create the project on your Mac and drop
these files in (steps below).

```
carplay-lyrics/
  CarLyrics/                 → main app target
    App/CarLyricsApp.swift
    Config/AppConfig.swift   → put your Spotify Client ID here
    Models/                  → TrackInfo, LyricLine + LRC parser
    Auth/                    → Spotify OAuth (PKCE) + Keychain storage
    Networking/               → Spotify API client, LRCLIB client
    Sync/                    → polling engine, background keep-alive
    Views/                   → SwiftUI screens
    Resources/silence.wav    → 1s silent track for background keep-alive
  CarLyricsWidgets/          → widget/Live Activity extension target
    LyricsLiveActivityWidget.swift
    LyricsLiveActivityViews.swift
  Shared/
    LyricsActivityAttributes.swift  → add to BOTH targets
```

## Requirements

- A Mac with **Xcode 17+** (needed for the iOS 26 SDK / CarPlay widgets APIs)
- An iPhone running **iOS 26**, or Xcode's CarPlay Simulator for testing
  without a car (Xcode → Settings → Platforms, or the separate
  "Additional Tools for Xcode" download, includes a CarPlay Simulator app)
- A free [Apple ID](https://appleid.apple.com) is enough to build and run
  on your own iPhone for 7 days at a time; a paid Apple Developer
  membership ($99/yr) gets you 1-year installs and isn't otherwise required
  for personal use
- A Spotify account (Free or Premium both expose `currently-playing`)

## Setup

### 1. Register a Spotify app

1. Go to the [Spotify Developer Dashboard](https://developer.spotify.com/dashboard),
   create an app.
2. Add Redirect URI: `carlyrics://callback`
3. Copy the **Client ID** into `CarLyrics/Config/AppConfig.swift`
   (`spotifyClientID`). You do not need the client secret — this app uses
   PKCE, which is the flow Spotify requires for native/mobile apps.

### 2. Create the Xcode project

1. File → New → Project → iOS → **App**. Name it `CarLyrics`, interface
   **SwiftUI**, uncheck Core Data/Tests.
2. File → New → Target → **Widget Extension**. Name it `CarLyricsWidgets`,
   and check **"Include Live Activity"**.
3. Delete the placeholder files Xcode generated in both targets (keep the
   `Assets.xcassets` and `Info.plist` files) and copy in the files from
   this folder, matching the target column above. `Shared/LyricsActivityAttributes.swift`
   goes in the File Inspector with **both** target checkboxes ticked.

### 3. Configure capabilities (Signing & Capabilities tab)

On the **CarLyrics** app target:
- **Background Modes** → check "Audio, AirPlay, and Picture in Picture"
- **App Groups** → add a group, e.g. `group.com.yourname.carlyrics`
- Info tab → add URL Type with scheme `carlyrics` (for the OAuth redirect)
- Info tab → add key `NSSupportsLiveActivities` = `YES`

On the **CarLyricsWidgets** extension target:
- **App Groups** → add the *same* group ID as above

Update `AppConfig.appGroupID` to match.

### 4. Build and run

Live Activities and CarPlay widgets don't render in the plain iOS
Simulator — use a real iPhone, or pair the CarPlay Simulator with a
Simulator/device per Apple's CarPlay development docs.

1. Run `CarLyrics` on your iPhone.
2. Tap **Connect Spotify**, log in, approve.
3. Start playing a song in the Spotify app.
4. On the iPhone: **Settings → General → CarPlay → [Your Car] → Customize**,
   enable the CarLyrics widget.
5. Connect to CarPlay (wired or wireless) and open the Widgets screen —
   the current lyric line should appear and advance in time with playback.

## Limitations

- LRCLIB doesn't have lyrics for every track — instrumental sections,
  unreleased mixes, or very obscure tracks may show nothing.
- Sync accuracy depends on how good the LRC timestamps are for a given
  track and how frequently the app can poll (`AppConfig.pollInterval`,
  default 2s) — expect it to be close, not frame-perfect.
- The background-audio keep-alive trick costs a little battery and, if you
  ever submit this to the App Store, Apple review may ask you to justify
  the background audio background mode.

## Going further

For something closer to what a "real" shipped product would do, replace
`BackgroundKeepAlive` with a small backend: it holds the user's Spotify
refresh token, polls `currently-playing` server-side, computes the current
lyric line, and sends [ActivityKit push-to-update](https://developer.apple.com/documentation/activitykit/updating-and-ending-your-live-activity-with-activitykit-push-notifications)
requests over APNs. That removes the need for the app to stay alive at all
and is the architecture used by more polished apps in this space — but it's
a genuinely separate project (server + push certificates) so it's left as
a follow-up rather than bundled here.
