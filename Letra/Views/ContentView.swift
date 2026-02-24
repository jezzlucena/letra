import SwiftUI

/// Root view that shows onboarding or the lyrics experience.
struct ContentView: View {
    @StateObject private var viewModel = LyricsViewModel()

    var body: some View {
        Group {
            if !viewModel.musicPlayer.isAuthorized {
                OnboardingView(musicPlayer: viewModel.musicPlayer)
            } else {
                mainContent
            }
        }
        .task {
            viewModel.musicPlayer.checkAuthorization()
        }
    }

    private var mainContent: some View {
        ZStack {
            // Background gradient based on playback state
            LinearGradient(
                colors: [Color(.systemBackground), Color(.secondarySystemBackground)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                if viewModel.musicPlayer.currentTrack.isEmpty {
                    emptyState
                } else {
                    NowPlayingBar(
                        track: viewModel.musicPlayer.currentTrack,
                        artwork: viewModel.musicPlayer.currentArtwork,
                        isPlaying: viewModel.musicPlayer.isPlaying,
                        onTitleTapped: { viewModel.musicPlayer.openNowPlaying() },
                        onArtistTapped: { Task { await viewModel.musicPlayer.openArtist() } },
                        onPrevious: { viewModel.musicPlayer.skipToPreviousItem() },
                        onPlayPause: { viewModel.musicPlayer.togglePlayPause() },
                        onNext: { viewModel.musicPlayer.skipToNextItem() }
                    )

                    Divider()

                    if viewModel.isLoadingLyrics {
                        loadingState
                    } else if viewModel.lyricsUnavailable {
                        unavailableState
                    } else {
                        LyricsView(
                            lines: viewModel.lines,
                            currentLineIndex: viewModel.currentLineIndex,
                            currentLineProgress: viewModel.currentLineProgress,
                            onLineTapped: { line in
                                viewModel.seekToLine(line)
                            }
                        )
                    }
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "music.note")
                .font(.system(size: 64))
                .foregroundStyle(.tertiary)
            Text("No Music Playing")
                .font(.title2)
                .foregroundStyle(.secondary)
            Text("Play a song on Apple Music to see synced lyrics.")
                .font(.subheadline)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            Spacer()
        }
    }

    private var loadingState: some View {
        VStack(spacing: 16) {
            Spacer()
            ProgressView()
                .scaleEffect(1.2)
            Text("Fetching lyrics...")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
        }
    }

    private var unavailableState: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "text.badge.xmark")
                .font(.system(size: 48))
                .foregroundStyle(.tertiary)
            Text("Lyrics Not Available")
                .font(.title3)
                .foregroundStyle(.secondary)
            Text("Synced lyrics could not be found for this track.")
                .font(.subheadline)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            Spacer()
        }
    }
}
