import SwiftUI

enum ChatLayout {
    static let headerHeight: CGFloat = KelinSize.pageHeaderHeight
    static let headerSideButton: CGFloat = 40
    static let headerTTSMutedSize: CGFloat = 36
    static let composerControl: CGFloat = 44
    static let composerInnerHeight: CGFloat = 44
    static let composerChromePadding: CGFloat = 6
    static let voiceModeButtonWidth: CGFloat = 48
    static let voiceHoldHeight: CGFloat = 52
    static let voiceHoldCornerRadius: CGFloat = 14
    static let voiceModeButtonCornerRadius: CGFloat = 16
    static let voiceHoldMaxWidth: CGFloat = 289
    static let waveformHUDMaxWidth: CGFloat = 270
    static let waveformHUDHeight: CGFloat = 48
    static let waveformBarCount = 9
    static let waveformBarWidth: CGFloat = 3
    static let waveformBarSpacing: CGFloat = 6
    static let bubbleVerticalPadding: CGFloat = 14
    static let spiritMaxWidthRatio: CGFloat = 0.78
    static let userMaxWidthRatio: CGFloat = 0.72
    static let sourceRefIconSize: CGFloat = 14
    static let speechBarHeight: CGFloat = 40
    static let speechBarMinWidth: CGFloat = 136
    static let speechBarWaveCount = 5
    static let speechBarWaveWidth: CGFloat = 3
}

enum ChatMessageText {
    static func displaySource(from raw: String) -> String {
        autolinkBareWebURLs(separateNumberedItems(unescape(raw)))
    }

    static func attributed(from raw: String) -> AttributedString {
        let source = displaySource(from: raw)
        let options = AttributedString.MarkdownParsingOptions(
            interpretedSyntax: .inlineOnlyPreservingWhitespace,
            failurePolicy: .returnPartiallyParsedIfPossible
        )
        guard var parsed = try? AttributedString(markdown: source, options: options) else {
            return AttributedString(source)
        }
        for run in parsed.runs where run.link != nil {
            parsed[run.range].underlineStyle = .single
        }
        return parsed
    }

    private static func unescape(_ raw: String) -> String {
        var text = raw
        if text.range(of: "<br", options: .caseInsensitive) != nil {
            text = text.replacingOccurrences(
                of: #"<br\s*/?>"#,
                with: "\n",
                options: .regularExpression
            )
        }
        guard text.contains("\\n") || text.contains("\\r") || text.contains("\\t") else {
            return text
        }
        return text
            .replacingOccurrences(of: "\\r\\n", with: "\n")
            .replacingOccurrences(of: "\\n", with: "\n")
            .replacingOccurrences(of: "\\r", with: "\n")
            .replacingOccurrences(of: "\\t", with: "\t")
    }

    /// 连续编号（1. 2. 3.）各占一行。已在行首的条目保持原有换行。
    private static func separateNumberedItems(_ text: String) -> String {
        let pattern = #"(?<![0-9])([1-9]\d?)[.．、]\s*(?=\*\*|\[|[\p{Han}A-Za-z「《])"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return text }
        let ns = text as NSString
        let full = NSRange(location: 0, length: ns.length)
        let matches = regex.matches(in: text, range: full)
        let numbers = matches.compactMap { Int(ns.substring(with: $0.range(at: 1))) }
        guard numbers.count >= 2, numbers == Array(1...numbers.count) else { return text }

        let mutable = NSMutableString(string: text)
        for match in matches.reversed() {
            let start = match.range.location
            guard start > 0 else { continue }
            var begin = start
            while begin > 0 {
                let previous = mutable.substring(with: NSRange(location: begin - 1, length: 1))
                if previous == " " || previous == "\t" {
                    begin -= 1
                } else {
                    break
                }
            }
            if begin > 0, mutable.substring(with: NSRange(location: begin - 1, length: 1)) == "\n" {
                if begin < start {
                    mutable.replaceCharacters(in: NSRange(location: begin, length: start - begin), with: "")
                }
                continue
            }
            mutable.replaceCharacters(
                in: NSRange(location: begin, length: start - begin),
                with: "\n\n"
            )
        }
        return mutable as String
    }

    /// 把正文里裸露的 http(s) 地址包成 Markdown 链接。已经写在 `[详情](url)` 里的地址不动。
    private static func autolinkBareWebURLs(_ text: String) -> String {
        let pattern = #"(?<!\]\()(?<!<)https?://[^\s<>\[\]()`]+"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return text }
        let ns = text as NSString
        let matches = regex.matches(in: text, range: NSRange(location: 0, length: ns.length))
        guard !matches.isEmpty else { return text }

        let trailing = CharacterSet(charactersIn: ".,;:!?。，、；：！？")
        let mutable = NSMutableString(string: text)
        for match in matches.reversed() {
            var length = match.range.length
            while length > 0 {
                let character = mutable.substring(
                    with: NSRange(location: match.range.location + length - 1, length: 1)
                )
                guard character.unicodeScalars.allSatisfy(trailing.contains) else { break }
                length -= 1
            }
            guard length > 0 else { continue }
            let urlText = mutable.substring(with: NSRange(location: match.range.location, length: length))
            guard let url = URL(string: urlText), ChatLinkPage(validating: url) != nil else { continue }
            mutable.replaceCharacters(
                in: NSRange(location: match.range.location, length: length),
                with: "[\(urlText)](\(urlText))"
            )
        }
        return mutable as String
    }
}

struct ChatLinkPage: Identifiable, Equatable {
    let url: URL

    var id: String { url.absoluteString }

    init?(validating url: URL) {
        guard let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" else {
            return nil
        }
        guard url.host?.isEmpty == false else { return nil }
        self.url = url
    }
}
