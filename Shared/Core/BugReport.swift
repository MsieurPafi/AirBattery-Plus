//
//  BugReport.swift
//  Shared by the app, the widget, the login helper and abt; tested with `swift test`.
//
//  Text of a bug report, and the masking of anything personal in it. The report is in English,
//  like the project's issues. Nothing here sends it anywhere.
//

import Foundation

/// Masks names, addresses and identifiers. Known names are replaced by a stable label, so two
/// lines about the same device can still be matched.
struct Redactor {
    /// Names that identify nobody: masking them would make the report unreadable.
    static let genericNames: Set<String> = ["iphone", "ipad", "ipod touch", "apple watch", "mac", "macbook",
        "macbook air", "macbook pro", "macbook neo", "imac", "mac mini", "mac studio", "mac pro", "airpods",
        "airpods pro", "airpods max", "apple pencil", "pencil", "magic keyboard", "magic mouse", "magic trackpad",
        "apple vision pro", "bluetooth", "airbattery", "airbattery plus"]

    private let replacements: [(name: String, label: String)]

    /// `names` maps each name to its label. Longer names go first: "Anna's iPhone" before "Anna".
    init(names: [(name: String, label: String)]) {
        var seen = Set<String>()
        replacements = names
            .map { (name: $0.name.trimmingCharacters(in: .whitespacesAndNewlines), label: $0.label) }
            .filter { $0.name.count >= 2 && !Redactor.genericNames.contains($0.name.lowercased()) && seen.insert($0.name.lowercased()).inserted }
            .sorted { $0.name.count > $1.name.count }
    }

    private static let patterns: [(pattern: String, label: String)] = [
        (#"nc2-[A-Za-z0-9-]+"#, "<group code>"),
        (#"[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}"#, "<email>"),
        (#"/Users/[^/\s"']+"#, "/Users/<user>"),
        // UUID, then UDID (new and old forms)
        (#"(?<![0-9A-Fa-f])[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}(?![0-9A-Fa-f])"#, "<id>"),
        (#"(?<![0-9A-Fa-f])[0-9A-Fa-f]{8}-[0-9A-Fa-f]{16}(?![0-9A-Fa-f])"#, "<id>"),
        (#"(?<![0-9A-Fa-f])[0-9A-Fa-f]{32,64}(?![0-9A-Fa-f])"#, "<id>"),
        // Bluetooth and network (MAC) addresses
        (#"(?<![0-9A-Fa-f:])[0-9A-Fa-f]{2}([:-])(?:[0-9A-Fa-f]{2}\1){4}[0-9A-Fa-f]{2}(?![0-9A-Fa-f:])"#, "<address>"),
        // IPv6 (at least four groups, or a "::"), then IPv4
        (#"(?<![0-9A-Za-z:])(?:[0-9A-Fa-f]{1,4}:){3,7}[0-9A-Fa-f]{1,4}(?![0-9A-Za-z:])"#, "<ip>"),
        (#"(?<![0-9A-Za-z:])[0-9A-Fa-f]{1,4}(?::[0-9A-Fa-f]{1,4})*::(?:[0-9A-Fa-f]{1,4}(?::[0-9A-Fa-f]{1,4})*)?(?:%[a-z0-9]+)?(?![0-9A-Za-z:])"#, "<ip>"),
        (#"(?<![0-9.])(?:[0-9]{1,3}\.){3}[0-9]{1,3}(?![0-9.])"#, "<ip>"),
        // Bonjour host names
        (#"[\p{L}\p{N}-]+\.local\b"#, "<host>"),
    ]

    func redact(_ text: String) -> String {
        var result = text
        for (name, label) in replacements {
            // Whole words only: a device called "Max" must not change "Maximum"
            let pattern = #"(?<![\p{L}\p{N}])"# + NSRegularExpression.escapedPattern(for: name) + #"(?![\p{L}\p{N}])"#
            result = Redactor.replace(pattern, in: result, with: label)
        }
        for (pattern, label) in Redactor.patterns { result = Redactor.replace(pattern, in: result, with: label) }
        return result
    }

    private static func replace(_ pattern: String, in text: String, with label: String) -> String {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else { return text }
        return regex.stringByReplacingMatches(in: text, range: NSRange(text.startIndex..., in: text),
                                              withTemplate: NSRegularExpression.escapedTemplate(for: label))
    }
}

struct BugReport {
    struct Section { var title: String; var lines: [String] }

    var sections: [Section]
    var logs: String?

    /// Markdown for a GitHub issue. Everything goes through the redactor, including what is
    /// not expected to hold a name.
    func markdown(_ redactor: Redactor) -> String {
        var parts = sections.filter { !$0.lines.isEmpty }.map { section in
            "### \(section.title)\n" + section.lines.map { "- \($0)" }.joined(separator: "\n")
        }
        if let logs = logs, !logs.isEmpty {
            // A line of backquotes in the logs would close the block
            parts.append("### Logs\n```text\n" + logs.replacingOccurrences(of: "```", with: "'''") + "\n```")
        }
        return redactor.redact(parts.joined(separator: "\n\n")) + "\n"
    }
}
