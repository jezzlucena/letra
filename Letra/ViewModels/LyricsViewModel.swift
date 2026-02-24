import Combine
import Foundation
import SwiftUI
import WidgetKit

/// Coordinates the music player service and lyrics service to provide
/// the current lyric line synced with playback.
@MainActor
final class LyricsViewModel: ObservableObject {

    // MARK: - Published State

    @Published var lines: [LyricLine] = []
    @Published var currentLineIndex: Int? = nil
    @Published var currentLineProgress: CGFloat = 0
    @Published var isLoadingLyrics: Bool = false
    @Published var lyricsUnavailable: Bool = false

    // MARK: - Dependencies

    let musicPlayer: MusicPlayerService
    private let lyricsService = LyricsService()
    private var cancellables = Set<AnyCancellable>()
    private var lastFetchedTrack: NowPlayingTrack?

    // MARK: - Callbacks for CarPlay

    /// Called whenever the current line index changes, for CarPlay updates.
    var onLineChanged: ((Int?, [LyricLine]) -> Void)?

    // MARK: - Init

    init(musicPlayer: MusicPlayerService? = nil) {
        self.musicPlayer = musicPlayer ?? MusicPlayerService()
        observeTrackChanges()
        observePlaybackTime()
        observePlaybackState()
    }

    // MARK: - Private

    private func observeTrackChanges() {
        musicPlayer.$currentTrack
            .removeDuplicates()
            .debounce(for: .milliseconds(300), scheduler: DispatchQueue.main)
            .sink { [weak self] track in
                Task { [weak self] in
                    await self?.fetchLyrics(for: track)
                }
            }
            .store(in: &cancellables)
    }

    private func observePlaybackState() {
        musicPlayer.$isPlaying
            .removeDuplicates()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.syncWidgetData()
            }
            .store(in: &cancellables)
    }

    private func observePlaybackTime() {
        musicPlayer.$playbackTime
            .receive(on: DispatchQueue.main)
            .sink { [weak self] time in
                self?.updateCurrentLine(for: time)
            }
            .store(in: &cancellables)
    }

    private func fetchLyrics(for track: NowPlayingTrack) async {
        guard !track.isEmpty, track != lastFetchedTrack else { return }
        lastFetchedTrack = track

        lines = []
        currentLineIndex = nil
        lyricsUnavailable = false
        isLoadingLyrics = true

        let fetchedLines = await lyricsService.fetchLyrics(
            title: track.title,
            artist: track.artist,
            album: track.album,
            duration: track.duration
        )

        isLoadingLyrics = false

        if fetchedLines.isEmpty {
            lyricsUnavailable = true
        } else {
            lines = fetchedLines
            updateCurrentLine(for: musicPlayer.playbackTime)
            syncWidgetData()
        }
    }

    func seekToLine(_ line: LyricLine) {
        musicPlayer.seek(to: line.time)
        syncWidgetData()
    }

    private func syncWidgetData() {
        guard !lines.isEmpty else { return }
        let data = LyricsWidgetData(
            lines: lines.map { WidgetLyricLine(time: $0.time, text: $0.text) },
            trackTitle: musicPlayer.currentTrack.title,
            trackArtist: musicPlayer.currentTrack.artist,
            referenceDate: Date(),
            referencePosition: musicPlayer.playbackTime,
            isPlaying: musicPlayer.isPlaying
        )
        LyricsWidgetStore.save(data)
        WidgetCenter.shared.reloadTimelines(ofKind: "LyricsWidget")
    }

    private func updateCurrentLine(for time: TimeInterval) {
        guard !lines.isEmpty else { return }

        // Find the last line whose timestamp is <= current playback time
        var newIndex: Int? = nil
        for (index, line) in lines.enumerated() {
            if line.time <= time {
                newIndex = index
            } else {
                break
            }
        }

        if newIndex != currentLineIndex {
            currentLineIndex = newIndex
            onLineChanged?(newIndex, lines)
        }

        // Calculate progress within the current line (0 → 1) over a fixed 1-second duration
        if let idx = newIndex {
            let elapsed = time - lines[idx].time
            currentLineProgress = CGFloat(min(max(elapsed, 0), 1))
        } else {
            currentLineProgress = 0
        }
    }
}
