import Foundation

/// Parses LRC (Lyric) format strings into an array of `LyricLine`.
///
/// LRC format example:
/// ```
/// [00:12.34] First line of lyrics
/// [00:15.67] Second line of lyrics
/// ```
enum LRCParser {

    private static let pattern = #"\[(\d{2}):(\d{2})\.(\d{2,3})\]\s*(.*)"#

    /// Parse an LRC-formatted string into sorted `LyricLine` values.
    static func parse(_ lrc: String) -> [LyricLine] {
        guard let regex = try? NSRegularExpression(pattern: pattern) else {
            return []
        }

        var lines: [LyricLine] = []

        for rawLine in lrc.components(separatedBy: .newlines) {
            let trimmed = rawLine.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty else { continue }

            let range = NSRange(trimmed.startIndex..., in: trimmed)
            guard let match = regex.firstMatch(in: trimmed, range: range) else {
                continue
            }

            guard
                let minutesRange = Range(match.range(at: 1), in: trimmed),
                let secondsRange = Range(match.range(at: 2), in: trimmed),
                let millisRange = Range(match.range(at: 3), in: trimmed),
                let textRange = Range(match.range(at: 4), in: trimmed)
            else { continue }

            let minutes = Double(trimmed[minutesRange]) ?? 0
            let seconds = Double(trimmed[secondsRange]) ?? 0
            let millisString = String(trimmed[millisRange])
            // Handle both 2-digit (centiseconds) and 3-digit (milliseconds) formats
            let millis: Double
            if millisString.count == 2 {
                millis = (Double(millisString) ?? 0) / 100.0
            } else {
                millis = (Double(millisString) ?? 0) / 1000.0
            }

            let text = String(trimmed[textRange]).trimmingCharacters(in: .whitespaces)
            guard !text.isEmpty else { continue }

            let time = minutes * 60 + seconds + millis
            lines.append(LyricLine(time: time, text: text))
        }

        return lines.sorted { $0.time < $1.time }
    }
}
