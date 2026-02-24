# Letra

Time-synced lyrics for Apple Music, displayed on your iPhone and CarPlay.

## Features

- **Real-time synced lyrics** — lyrics scroll automatically in time with your music
- **CarPlay support** — see lyrics right on your car's display while driving
- **Apple Music integration** — automatically detects the currently playing track
- **Beautiful UI** — current line highlighted with smooth animations, past lines fade out

## Architecture

```
Letra/
├── App/                  # App entry point
├── Models/               # LyricLine, NowPlayingTrack
├── Services/
│   ├── MusicPlayerService  # Observes Apple Music via MediaPlayer/MusicKit
│   └── LyricsService       # Fetches synced lyrics from LRCLIB API
├── ViewModels/
│   └── LyricsViewModel     # Coordinates services, drives the UI
├── Views/
│   ├── ContentView          # Root view (onboarding or lyrics)
│   ├── LyricsView           # Scrollable time-synced lyrics
│   ├── NowPlayingBar        # Compact track info bar
│   └── OnboardingView       # Music permission request
├── CarPlay/
│   ├── CarPlaySceneDelegate    # CarPlay scene lifecycle
│   └── CarPlayLyricsManager   # Manages CarPlay list template
└── Utilities/
    └── LRCParser            # Parses LRC format lyrics
```

## Requirements

- iOS 16.0+
- Xcode 15.0+
- Swift 5.9+
- Apple Music subscription (for playback)
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) (to generate the Xcode project)

## Setup

1. **Install XcodeGen** (if not already installed):
   ```bash
   brew install xcodegen
   ```

2. **Generate the Xcode project**:
   ```bash
   make project
   ```
   Or manually:
   ```bash
   xcodegen generate
   ```

3. **Open in Xcode**:
   ```bash
   open Letra.xcodeproj
   ```

4. **Configure signing**: Select your development team in the project's Signing & Capabilities tab.

5. **Run on a real device**: CarPlay and Apple Music require a physical device — the Simulator can't play Apple Music tracks.

## CarPlay Entitlement

This app uses the `com.apple.developer.carplay-audio` entitlement. To use CarPlay during development:

- You can test with the **CarPlay Simulator** (Xcode → Developer Tools → Additional Tools)
- For App Store distribution, you must [request the CarPlay entitlement](https://developer.apple.com/contact/carplay/) from Apple

## Lyrics Source

Synced lyrics are fetched from [LRCLIB](https://lrclib.net), a free community-driven lyrics database. No API key is required. The service provides lyrics in LRC format with millisecond-level timestamps.

## How It Works

1. **MusicPlayerService** listens to `MPMusicPlayerController.systemMusicPlayer` for now-playing changes and tracks playback position at 30 fps
2. When a new track is detected, **LyricsService** queries the LRCLIB API with the track's title, artist, album, and duration
3. The LRC response is parsed by **LRCParser** into timestamped `LyricLine` values
4. **LyricsViewModel** matches the current playback time to the correct lyric line
5. On the phone, **LyricsView** auto-scrolls to highlight the current line
6. On CarPlay, **CarPlayLyricsManager** updates a `CPListTemplate` showing a window of lines around the current position

## License

MIT — see [LICENSE](LICENSE) for details.
