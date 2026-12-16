import Foundation

/// How PATH words its alerts, read the same way by the app and the widgets.
enum IssueWording {
    /// Wording PATH uses to say an incident is finished.
    static let endings = [
        "final update", "resolved", "has resumed", "have resumed", "service resumed", "resumed normal", "resuming normal",
        "normal service", "operating normally", "on or close to schedule", "back in service", "has been cleared",
        "have been cleared", "have cleared", "has cleared", "all clear", "has ended", "is over",
    ]
    /// Wording that means trains are still affected, whatever else the update says.
    static let stillAffected = ["residual", "expect delays", "still delayed", "remains suspended", "remain suspended"]

    /// Whether a piece of text only tells the reader the issue is over.
    static func saysOver(_ text: String) -> Bool {
        let lowered = text.lowercased()
        guard !stillAffected.contains(where: lowered.contains) else { return false }
        return endings.contains(where: lowered.contains)
    }

    /// Whether `text` has `word` as a word of its own, with any of `endings` on it:
    /// "planned" is in "planned work" and not in "unplanned".
    static func hasWord(_ word: String, endings: [String] = [], in text: String) -> Bool {
        let tail = endings.isEmpty ? "" : "(" + endings.joined(separator: "|") + ")?"
        return text.range(
            of: "\\b\(word)\(tail)\\b",
            options: [.regularExpression, .caseInsensitive]
        ) != nil
    }

    /// The wording that makes an issue a BIG one: trains are not running, or not running
    /// as the schedule says. The one list, for the filled warning sign on the widgets.
    /// Each entry is a word and the endings it may carry, matched as whole words, or a
    /// phrase. Everything else PATH posts about a line or a station is a small issue.
    ///
    /// To teach it new wording, add an entry here and a case to `SeverityTests`.
    static let bigWords: [(word: String, endings: [String])] = [
        ("suspend", ["s", "ed", "ing"]),
        ("suspension", ["s"]),
        ("no service", []),
        ("not running", []),
        ("bypass", ["es", "ed", "ing"]),
        ("single[- ]track", ["s", "ed", "ing"]),
        // A station said to be closed: no train stops there (the owner, 2026-12-03: the
        // filled sign at From). Only with the word "station" before it, so a closed
        // elevator or entrance stays a small issue.
        ("station (is |are |remains |remain |has been |will be )?closed", []),
    ]

    /// Whether `text` says something big is wrong. A sentence that only says it is over
    /// ("service has resumed after an earlier suspension") does not count.
    /// A station is closed or trains pass it without stopping: "bypass…", or "station
    /// (is, remains…) closed". Not single-tracking and not a suspension, which stop no
    /// train at one station only.
    static func saysClosed(_ text: String) -> Bool {
        hasWord("bypass", endings: ["es", "ed", "ing"], in: text)
            || hasWord("station (is |are |remains |remain |has been |will be )?closed", in: text)
    }

    /// Whether `text` names a calendar day ("Dec 6", "November 30", "11/26"): a closure
    /// with a date is one PATH has planned, told days ahead; `ClosureDates` says when
    /// it holds.
    static func namesDate(_ text: String) -> Bool {
        !ClosureDates.days(in: text).isEmpty
    }

    static func saysBig(_ text: String) -> Bool {
        text.components(separatedBy: ". ").contains { sentence in
            !saysOver(sentence) && bigWords.contains { hasWord(
                $0.word,
                endings: $0.endings,
                in: sentence
            ) }
        }
    }

    static func saysSuspended(_ text: String) -> Bool { hasWord("suspend", endings: ["s", "ed", "ing"], in: text) || hasWord("suspension", endings: ["s"], in: text) }
    static func saysDelayed(_ text: String) -> Bool { hasWord(
        "delay",
        endings: ["s", "ed", "ing"],
        in: text
    ) }
    static func saysPlanned(_ text: String) -> Bool { hasWord("planned", in: text) }
    static func saysElevator(_ text: String) -> Bool { hasWord("elevator", endings: ["s"], in: text) || hasWord("escalator", endings: ["s"], in: text) }
}
