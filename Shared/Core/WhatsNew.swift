//
//  WhatsNew.swift
//  Shared by the app, the widget, the login helper and abt; tested with `swift test`.
//
//  When to show the "What's New" window: once, after an update to (or past) a big version.
//

import Foundation

enum WhatsNew {
    /// Version of the highlights to show, or nil.
    /// - highlights: versions that have highlights ("2.0"); small versions have none.
    /// - previous: last version launched, nil if the app didn't record it yet (1.15 and earlier).
    /// - newInstall: a new user sees the welcome window instead.
    static func versionToShow(highlights: [String], previous: String?, current: String, newInstall: Bool) -> String? {
        guard !newInstall else { return nil }
        return highlights
            .filter { compare($0, current) != .orderedDescending && compare($0, previous ?? "0") == .orderedDescending }
            .max { compare($0, $1) == .orderedAscending }
    }

    /// "2.0" and "2.0.0" are the same version; "1.10" comes after "1.9".
    static func compare(_ a: String, _ b: String) -> ComparisonResult {
        let (x, y) = (numbers(a), numbers(b))
        for index in 0..<max(x.count, y.count) {
            let (m, n) = (index < x.count ? x[index] : 0, index < y.count ? y[index] : 0)
            if m != n { return m < n ? .orderedAscending : .orderedDescending }
        }
        return .orderedSame
    }

    /// The numbers before any suffix: "2.0.0-beta1" is 2.0.0.
    private static func numbers(_ version: String) -> [Int] {
        return version.prefix { $0.isNumber || $0 == "." }.split(separator: ".").map { Int($0) ?? 0 }
    }
}
