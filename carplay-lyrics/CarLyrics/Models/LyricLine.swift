import Foundation

struct LyricLine: Equatable {
    let timeMs: Int
    let text: String
}

enum LRCParser {
    /// Parses standard LRC synced-lyrics text ("[mm:ss.xx]line") into
    /// sorted, timestamped lines. Lines without a leading timestamp tag
    /// (metadata like [ar:], [ti:]) are skipped.
    static func parse(_ raw: String) -> [LyricLine] {
        let tagPattern = #"\[(\d{1,2}):(\d{2})(?:\.(\d{1,3}))?\]"#
        guard let regex = try? NSRegularExpression(pattern: tagPattern) else { return [] }

        var lines: [LyricLine] = []
        for rawLine in raw.split(separator: "\n", omittingEmptySubsequences: true) {
            let line = String(rawLine)
            let nsrange = NSRange(line.startIndex..<line.endIndex, in: line)
            let matches = regex.matches(in: line, range: nsrange)
            guard !matches.isEmpty else { continue }

            let text = regex.stringByReplacingMatches(
                in: line, range: nsrange, withTemplate: ""
            ).trimmingCharacters(in: .whitespaces)

            for match in matches {
                guard
                    let minutesRange = Range(match.range(at: 1), in: line),
                    let secondsRange = Range(match.range(at: 2), in: line),
                    let minutes = Int(line[minutesRange]),
                    let seconds = Int(line[secondsRange])
                else { continue }

                var centis = 0
                if match.range(at: 3).location != NSNotFound,
                   let centisRange = Range(match.range(at: 3), in: line) {
                    let raw = String(line[centisRange])
                    let padded = raw.count == 1 ? raw + "00" : (raw.count == 2 ? raw + "0" : raw)
                    centis = Int(padded) ?? 0
                }

                let ms = (minutes * 60 + seconds) * 1000 + centis
                lines.append(LyricLine(timeMs: ms, text: text))
            }
        }
        return lines.sorted { $0.timeMs < $1.timeMs }
    }

    /// Index of the line that should be showing at `progressMs`, or nil if
    /// playback hasn't reached the first line yet.
    static func currentIndex(in lines: [LyricLine], atMs progressMs: Int) -> Int? {
        var result: Int? = nil
        for (i, line) in lines.enumerated() {
            if line.timeMs <= progressMs {
                result = i
            } else {
                break
            }
        }
        return result
    }
}
