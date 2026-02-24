import Combine
import Foundation
import MediaPlayer
import MusicKit
import UIKit

/// Observes the system music player for now-playing changes and playback position.
@MainActor
final class MusicPlayerService: ObservableObject {

    // MARK: - Published State

    @Published var currentTrack: NowPlayingTrack = .empty
    @Published var playbackTime: TimeInterval = 0
    @Published var isPlaying: Bool = false
    @Published var isAuthorized: Bool = false

    // MARK: - Private

    private let player = MPMusicPlayerController.systemMusicPlayer
    private var timer: Timer?
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Init

    init() {
        setupNotifications()
    }

    deinit {
        timer?.invalidate()
        player.endGeneratingPlaybackNotifications()
    }

    // MARK: - Authorization

    func requestAuthorization() async {
        let status = await MusicAuthorization.request()
        isAuthorized = status == .authorized
        if isAuthorized {
            startObserving()
        }
    }

    func checkAuthorization() {
        isAuthorized = MusicAuthorization.currentStatus == .authorized
        if isAuthorized {
            startObserving()
        }
    }

    // MARK: - Observation

    func startObserving() {
        player.beginGeneratingPlaybackNotifications()
        updateNowPlaying()
        updatePlaybackState()
        startTimer()
    }

    // MARK: - Private Helpers

    private func setupNotifications() {
        NotificationCenter.default.publisher(for: .MPMusicPlayerControllerNowPlayingItemDidChange)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.updateNowPlaying() }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: .MPMusicPlayerControllerPlaybackStateDidChange)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.updatePlaybackState() }
            .store(in: &cancellables)
    }

    private func updateNowPlaying() {
        guard let item = player.nowPlayingItem else {
            currentTrack = .empty
            return
        }

        let artworkURL: URL? = nil // Artwork handled via MPMediaItem directly

        currentTrack = NowPlayingTrack(
            title: item.title ?? "Unknown Title",
            artist: item.artist ?? "Unknown Artist",
            album: item.albumTitle ?? "",
            duration: item.playbackDuration,
            artworkURL: artworkURL
        )
    }

    private func updatePlaybackState() {
        isPlaying = player.playbackState == .playing
        if isPlaying {
            startTimer()
        } else {
            timer?.invalidate()
            timer = nil
        }
    }

    private func startTimer() {
        timer?.invalidate()
        // Update playback time at ~30fps for smooth lyric transitions
        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.playbackTime = self?.player.currentPlaybackTime ?? 0
            }
        }
    }

    func togglePlayPause() {
        if player.playbackState == .playing {
            player.pause()
        } else {
            player.play()
        }
    }

    func skipToNextItem() {
        player.skipToNextItem()
    }

    func skipToPreviousItem() {
        player.skipToPreviousItem()
    }

    func seek(to time: TimeInterval) {
        player.currentPlaybackTime = time
        playbackTime = time
    }

    func openNowPlaying() {
        if let url = URL(string: "music://") {
            UIApplication.shared.open(url)
        }
    }

    func openArtist() async {
        let artistName = currentTrack.artist
        guard !artistName.isEmpty else { return }
        var request = MusicCatalogSearchRequest(term: artistName, types: [Artist.self])
        request.limit = 1
        if let response = try? await request.response(),
           let artist = response.artists.first,
           let url = artist.url {
            await UIApplication.shared.open(url)
        }
    }

    /// Returns the `MPMediaItemArtwork` for the current item, if available.
    var currentArtwork: MPMediaItemArtwork? {
        player.nowPlayingItem?.artwork
    }
}
