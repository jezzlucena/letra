import Foundation

struct WidgetLyricLine: Codable {
    let time: TimeInterval
    let text: String
}

struct LyricsWidgetData: Codable {
    let lines: [WidgetLyricLine]
    let trackTitle: String
    let trackArtist: String
    let referenceDate: Date
    let referencePosition: TimeInterval
    let isPlaying: Bool

    func playbackPosition(at date: Date) -> TimeInterval {
        guard isPlaying else { return referencePosition }
        return referencePosition + date.timeIntervalSince(referenceDate)
    }

    func currentLineIndex(at date: Date) -> Int? {
        let position = playbackPosition(at: date)
        var result: Int? = nil
        for (index, line) in lines.enumerated() {
            if line.time <= position {
                result = index
            } else {
                break
            }
        }
        return result
    }
}

enum LyricsWidgetStore {
    private static let suiteName = "group.com.jezzlucena.letra"
    private static let key = "widgetLyricsData"

    static func save(_ data: LyricsWidgetData) {
        guard let encoded = try? JSONEncoder().encode(data) else { return }
        UserDefaults(suiteName: suiteName)?.set(encoded, forKey: key)
    }

    static func load() -> LyricsWidgetData? {
        guard let defaults = UserDefaults(suiteName: suiteName),
              let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(LyricsWidgetData.self, from: data)
    }
}
