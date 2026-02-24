import MediaPlayer
import SwiftUI
import WidgetKit

// MARK: - Timeline Entry

struct LyricsEntry: TimelineEntry {
    let date: Date
    let displayLines: [DisplayLine]
    let currentLineProgress: CGFloat
    let isEmpty: Bool

    struct DisplayLine: Identifiable {
        let id: Int
        let text: String
        let role: LineRole
    }

    enum LineRole {
        case past, current, future
    }

    static let placeholder = LyricsEntry(
        date: .now,
        displayLines: [
            .init(id: 0, text: "Yesterday, all my troubles", role: .past),
            .init(id: 1, text: "seemed so far away", role: .past),
            .init(id: 2, text: "Now it looks as though", role: .current),
            .init(id: 3, text: "they're here to stay", role: .future),
            .init(id: 4, text: "Oh, I believe in yesterday", role: .future),
        ],
        currentLineProgress: 1,
        isEmpty: false
    )

    static let empty = LyricsEntry(
        date: .now,
        displayLines: [],
        currentLineProgress: 0,
        isEmpty: true
    )
}

// MARK: - Timeline Provider

struct LyricsTimelineProvider: TimelineProvider {
    private let lyricsService = LyricsService()

    func placeholder(in context: Context) -> LyricsEntry {
        .placeholder
    }

    func getSnapshot(in context: Context, completion: @escaping (LyricsEntry) -> Void) {
        if context.isPreview {
            completion(.placeholder)
        } else {
            completion(makeEntry(at: .now))
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<LyricsEntry>) -> Void) {
        Task {
            let data = await resolveData()

            guard let data, !data.lines.isEmpty else {
                completion(Timeline(entries: [.empty], policy: .after(.now.addingTimeInterval(30))))
                return
            }

            guard data.isPlaying else {
                completion(Timeline(entries: [makeEntry(at: .now)], policy: .after(.now.addingTimeInterval(30))))
                return
            }

            let now = Date.now
            var entries: [LyricsEntry] = []
            let steps: [CGFloat] = [0, 0.25, 0.5, 0.75, 1.0]

            // Compensate for WidgetKit's rendering latency by scheduling
            // entries earlier than the actual playback time.
            let leadTime: TimeInterval = 0.6

            // Immediate entry — anticipate where playback will be when the widget renders
            entries.append(makeEntry(from: data, at: now.addingTimeInterval(leadTime)))

            for (index, line) in data.lines.enumerated() {
                let lineDate = data.referenceDate.addingTimeInterval(line.time - data.referencePosition)

                // Skip lines already in the past (accounting for lead time)
                guard lineDate > now.addingTimeInterval(leadTime) else { continue }

                // Schedule entry earlier so it renders on time
                let entryDate = lineDate.addingTimeInterval(-leadTime)

                let nextLineDate: Date
                if index + 1 < data.lines.count {
                    nextLineDate = data.referenceDate.addingTimeInterval(data.lines[index + 1].time - data.referencePosition)
                } else {
                    nextLineDate = lineDate.addingTimeInterval(5)
                }
                let nextEntryDate = nextLineDate.addingTimeInterval(-leadTime)

                let animDuration = min(1.0, nextEntryDate.timeIntervalSince(entryDate) - 0.05)
                guard animDuration > 0 else {
                    entries.append(buildEntry(data: data, lineIndex: index, progress: 1, date: entryDate))
                    continue
                }

                for step in steps {
                    let stepDate = entryDate.addingTimeInterval(animDuration * Double(step))
                    if stepDate < nextEntryDate {
                        entries.append(buildEntry(data: data, lineIndex: index, progress: step, date: stepDate))
                    }
                }
            }

            if entries.isEmpty {
                entries.append(makeEntry(at: now))
            }

            completion(Timeline(entries: entries, policy: .atEnd))
        }
    }

    // MARK: - Data Resolution

    /// Returns up-to-date widget data, fetching lyrics if the track has changed.
    private func resolveData() async -> LyricsWidgetData? {
        let player = MPMusicPlayerController.systemMusicPlayer
        let item = player.nowPlayingItem
        let title = item?.title ?? ""
        let artist = item?.artist ?? ""

        guard !title.isEmpty, !artist.isEmpty else { return nil }

        let stored = LyricsWidgetStore.load()

        // If stored data matches the current track, reuse it with a fresh reference point
        if let stored, stored.trackTitle == title, stored.trackArtist == artist {
            return LyricsWidgetData(
                lines: stored.lines,
                trackTitle: title,
                trackArtist: artist,
                referenceDate: Date(),
                referencePosition: player.currentPlaybackTime,
                isPlaying: player.playbackState == .playing
            )
        }

        // Track changed — fetch new lyrics
        let lines = await lyricsService.fetchLyrics(
            title: title,
            artist: artist,
            duration: item?.playbackDuration ?? 0
        )

        let data = LyricsWidgetData(
            lines: lines.map { WidgetLyricLine(time: $0.time, text: $0.text) },
            trackTitle: title,
            trackArtist: artist,
            referenceDate: Date(),
            referencePosition: player.currentPlaybackTime,
            isPlaying: player.playbackState == .playing
        )
        LyricsWidgetStore.save(data)
        return data
    }

    // MARK: - Entry Builders

    private func makeEntry(at date: Date) -> LyricsEntry {
        guard let data = LyricsWidgetStore.load(), !data.lines.isEmpty else {
            return .empty
        }
        return makeEntry(from: data, at: date)
    }

    private func makeEntry(from data: LyricsWidgetData, at date: Date) -> LyricsEntry {
        guard let index = data.currentLineIndex(at: date) else {
            return buildEntry(data: data, lineIndex: 0, progress: 0, date: date)
        }
        let elapsed = data.playbackPosition(at: date) - data.lines[index].time
        return buildEntry(data: data, lineIndex: index, progress: CGFloat(min(max(elapsed, 0), 1)), date: date)
    }

    private func buildEntry(data: LyricsWidgetData, lineIndex: Int, progress: CGFloat, date: Date) -> LyricsEntry {
        var displayLines: [LyricsEntry.DisplayLine] = []
        for position in 0..<5 {
            let dataIndex = lineIndex + (position - 2)
            let role: LyricsEntry.LineRole = position < 2 ? .past : (position == 2 ? .current : .future)
            let text = (dataIndex >= 0 && dataIndex < data.lines.count) ? data.lines[dataIndex].text : ""
            displayLines.append(.init(id: dataIndex, text: text, role: role))
        }
        return LyricsEntry(date: date, displayLines: displayLines, currentLineProgress: progress, isEmpty: false)
    }
}

// MARK: - Widget View

struct LyricsWidgetView: View {
    @Environment(\.widgetFamily) var family
    let entry: LyricsEntry

    private var fontSize: CGFloat {
        family == .systemMedium ? 16 : 13
    }

    var body: some View {
        Group {
            if entry.isEmpty {
                emptyView
            } else {
                lyricsView
            }
        }
        .containerBackground(.fill.tertiary, for: .widget)
    }

    private var emptyView: some View {
        VStack(spacing: 8) {
            Image(systemName: "music.note")
                .font(.title2)
                .foregroundStyle(.tertiary)
            Text("No Lyrics")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var lyricsView: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(entry.displayLines) { line in
                if line.text.isEmpty {
                    Text(" ")
                        .font(.system(size: fontSize, weight: .medium))
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    HStack {
                        Text(line.text)
                            .font(.system(size: fontSize, weight: .bold))
                            .foregroundStyle(.primary.opacity(opacity(for: line.role)))
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .scaleEffect(
                        line.role == .current ? 0.9 + 0.1 * entry.currentLineProgress : 0.9,
                        anchor: .leading
                    )
                }
            }
        }
        .transition(.push(from: .bottom))
        .animation(.easeInOut(duration: 0.25), value: entry.displayLines.map(\.id))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .mask(
            LinearGradient(
                stops: [
                    .init(color: .clear, location: 0),
                    .init(color: .white, location: 0.15),
                    .init(color: .white, location: 0.85),
                    .init(color: .clear, location: 1.0),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }

    private func opacity(for role: LyricsEntry.LineRole) -> Double {
        switch role {
        case .current: return 0.45 + 0.55 * entry.currentLineProgress
        case .past: return 0.25
        case .future: return 0.55
        }
    }
}

// MARK: - Widget

@main
struct LetraWidget: Widget {
    let kind = "LyricsWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: LyricsTimelineProvider()) { entry in
            LyricsWidgetView(entry: entry)
        }
        .configurationDisplayName("Lyrics")
        .description("See synced lyrics for the currently playing song.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
