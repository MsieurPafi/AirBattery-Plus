//
//  LinkText.swift
//  Shared by the app, the widget, the login helper and abt; tested with `swift test`.
//
//  Keeps a link on one line in languages written without spaces.
//

import Foundation

enum LinkText {
    /// Chinese can break between any two characters: word joiners (U+2060) prevent it.
    /// A text with any kind of space, no-break ones included, is returned as it is.
    static func unbroken(_ text: String) -> String {
        guard !text.contains(where: \.isWhitespace) else { return text }
        return text.map(String.init).joined(separator: "\u{2060}")
    }
}
