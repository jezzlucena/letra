import Foundation

/// A single line of time-synced lyrics.
struct LyricLine: Identifiable, Equatable {
    let id = UUID()
    /// Timestamp in seconds from the start of the track.
    let time: TimeInterval
    /// The lyric text for this line.
    let text: String

    var formattedTime: String {
        let minutes = Int(time) / 60
        let seconds = Int(time) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}

/// Metadata about the currently playing track.
struct NowPlayingTrack: Equatable {
    let title: String
    let artist: String
    let album: String
    let duration: TimeInterval
    let artworkURL: URL?

    static let empty = NowPlayingTrack(
        title: "",
        artist: "",
        album: "",
        duration: 0,
        artworkURL: nil
    )

    var isEmpty: Bool {
        title.isEmpty && artist.isEmpty
    }
}
