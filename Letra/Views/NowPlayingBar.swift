import MediaPlayer
import SwiftUI

/// Compact bar showing album artwork, track title, artist, and playback indicator.
struct NowPlayingBar: View {
    let track: NowPlayingTrack
    let artwork: MPMediaItemArtwork?
    let isPlaying: Bool

    var body: some View {
        HStack(spacing: 14) {
            artworkView
                .frame(width: 56, height: 56)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .shadow(color: .black.opacity(0.15), radius: 4, y: 2)

            VStack(alignment: .leading, spacing: 3) {
                Text(track.title)
                    .font(.headline)
                    .lineLimit(1)

                Text(track.artist)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            // Playback indicator
            Image(systemName: isPlaying ? "waveform" : "pause.fill")
                .font(.title3)
                .foregroundStyle(.secondary)
                .symbolEffect(.variableColor.iterative, isActive: isPlaying)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
    }

    @ViewBuilder
    private var artworkView: some View {
        if let artwork = artwork,
           let image = artwork.image(at: CGSize(width: 112, height: 112)) {
            Image(uiImage: image)
                .resizable()
                .aspectRatio(contentMode: .fill)
        } else {
            ZStack {
                Color(.tertiarySystemFill)
                Image(systemName: "music.note")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
