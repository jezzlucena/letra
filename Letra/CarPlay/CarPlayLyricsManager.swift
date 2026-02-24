import CarPlay
import Combine
import MediaPlayer
import Foundation

/// Manages the CarPlay interface, showing time-synced lyrics on the car display.
///
/// Uses a `CPListTemplate` to display lyrics lines. The current and surrounding
/// lines are shown, updating as the song progresses.
final class CarPlayLyricsManager {

    // MARK: - Properties

    private let interfaceController: CPInterfaceController
    private let player = MPMusicPlayerController.systemMusicPlayer
    private let lyricsService = LyricsService()

    private var listTemplate: CPListTemplate?
    private var timer: Timer?
    private var cancellables = Set<AnyCancellable>()

    private var currentLines: [LyricLine] = []
    private var currentLineIndex: Int?
    private var lastTrackTitle: String?

    /// Number of context lines to show before and after the current line.
    private let contextLineCount = 4

    // MARK: - Init

    init(interfaceController: CPInterfaceController) {
        self.interfaceController = interfaceController
    }

    // MARK: - Lifecycle

    func start() {
        let template = CPListTemplate(
            title: "Lyrics",
            sections: [buildWaitingSection()]
        )
        template.emptyViewTitleVariants = ["No Lyrics"]
        template.emptyViewSubtitleVariants = ["Play a song on Apple Music"]
        listTemplate = template

        interfaceController.setRootTemplate(template, animated: false, completion: nil)

        player.beginGeneratingPlaybackNotifications()

        NotificationCenter.default.publisher(for: .MPMusicPlayerControllerNowPlayingItemDidChange)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.handleTrackChange() }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: .MPMusicPlayerControllerPlaybackStateDidChange)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.handlePlaybackStateChange() }
            .store(in: &cancellables)

        handleTrackChange()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        cancellables.removeAll()
        player.endGeneratingPlaybackNotifications()
    }

    // MARK: - Track Changes

    private func handleTrackChange() {
        guard let item = player.nowPlayingItem else {
            currentLines = []
            currentLineIndex = nil
            lastTrackTitle = nil
            updateTemplate(with: buildWaitingSection())
            return
        }

        let title = item.title ?? ""
        let artist = item.artist ?? ""
        let album = item.albumTitle ?? ""
        let duration = item.playbackDuration

        // Avoid re-fetching for the same track
        let trackKey = "\(artist) - \(title)"
        guard trackKey != lastTrackTitle else { return }
        lastTrackTitle = trackKey

        updateTemplate(with: buildLoadingSection(title: title, artist: artist))

        Task {
            let lines = await lyricsService.fetchLyrics(
                title: title,
                artist: artist,
                album: album,
                duration: duration
            )

            await MainActor.run {
                self.currentLines = lines
                self.currentLineIndex = nil

                if lines.isEmpty {
                    self.updateTemplate(with: self.buildUnavailableSection(title: title, artist: artist))
                } else {
                    self.updateLyricsDisplay()
                    self.startTimer()
                }
            }
        }
    }

    private func handlePlaybackStateChange() {
        if player.playbackState == .playing {
            startTimer()
        } else {
            timer?.invalidate()
            timer = nil
        }
    }

    // MARK: - Timer & Sync

    private func startTimer() {
        timer?.invalidate()
        // Update every 200ms for smooth-enough CarPlay updates
        timer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in
            self?.tick()
        }
    }

    private func tick() {
        guard !currentLines.isEmpty else { return }

        let time = player.currentPlaybackTime
        var newIndex: Int? = nil

        for (index, line) in currentLines.enumerated() {
            if line.time <= time {
                newIndex = index
            } else {
                break
            }
        }

        if newIndex != currentLineIndex {
            currentLineIndex = newIndex
            updateLyricsDisplay()
        }
    }

    // MARK: - Template Updates

    private func updateLyricsDisplay() {
        guard !currentLines.isEmpty else { return }

        let activeIndex = currentLineIndex ?? 0

        // Show a window of lines around the current line
        let start = max(0, activeIndex - contextLineCount)
        let end = min(currentLines.count - 1, activeIndex + contextLineCount)

        var items: [CPListItem] = []

        for i in start...end {
            let line = currentLines[i]
            let isCurrent = i == currentLineIndex

            let item = CPListItem(
                text: isCurrent ? line.text : line.text,
                detailText: isCurrent ? "Now" : line.formattedTime
            )

            // Use accessory to indicate the current line
            if isCurrent {
                item.setImage(UIImage(systemName: "music.note"))
            }

            item.isEnabled = false
            items.append(item)
        }

        let section = CPListSection(items: items)
        updateTemplate(with: section)
    }

    private func updateTemplate(with section: CPListSection) {
        listTemplate?.updateSections([section])
    }

    // MARK: - Section Builders

    private func buildWaitingSection() -> CPListSection {
        let item = CPListItem(
            text: "Waiting for Music",
            detailText: "Play a song on Apple Music"
        )
        item.setImage(UIImage(systemName: "music.note"))
        item.isEnabled = false
        return CPListSection(items: [item])
    }

    private func buildLoadingSection(title: String, artist: String) -> CPListSection {
        let item = CPListItem(
            text: "Loading Lyrics...",
            detailText: "\(artist) — \(title)"
        )
        item.setImage(UIImage(systemName: "arrow.down.circle"))
        item.isEnabled = false
        return CPListSection(items: [item])
    }

    private func buildUnavailableSection(title: String, artist: String) -> CPListSection {
        let item = CPListItem(
            text: "Lyrics Not Available",
            detailText: "\(artist) — \(title)"
        )
        item.setImage(UIImage(systemName: "text.badge.xmark"))
        item.isEnabled = false
        return CPListSection(items: [item])
    }
}
