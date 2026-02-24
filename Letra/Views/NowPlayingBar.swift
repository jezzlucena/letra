import MediaPlayer
import SwiftUI

/// Compact bar showing album artwork, track title, artist, and playback controls.
struct NowPlayingBar: View {
    let track: NowPlayingTrack
    let artwork: MPMediaItemArtwork?
    let isPlaying: Bool
    var onTitleTapped: (() -> Void)?
    var onArtistTapped: (() -> Void)?
    var onPrevious: (() -> Void)?
    var onPlayPause: (() -> Void)?
    var onNext: (() -> Void)?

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
                    .onTapGesture { onTitleTapped?() }

                Text(track.artist)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .onTapGesture { onArtistTapped?() }
            }

            Spacer()

            HStack(spacing: 20) {
                Button { onPrevious?() } label: {
                    Image(systemName: "backward.fill")
                        .font(.title3)
                }

                Button { onPlayPause?() } label: {
                    Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                        .font(.title3)
                }

                Button { onNext?() } label: {
                    Image(systemName: "forward.fill")
                        .font(.title3)
                }
            }
            .foregroundStyle(.primary)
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
