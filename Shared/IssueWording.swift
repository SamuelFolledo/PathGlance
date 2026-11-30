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
        return text.range(of: "\\b\(word)\(tail)\\b", options: [.regularExpression, .caseInsensitive]) != nil
    }

    static func saysSuspended(_ text: String) -> Bool { hasWord("suspend", endings: ["s", "ed", "ing"], in: text) || hasWord("suspension", endings: ["s"], in: text) }
    static func saysDelayed(_ text: String) -> Bool { hasWord("delay", endings: ["s", "ed", "ing"], in: text) }
    static func saysPlanned(_ text: String) -> Bool { hasWord("planned", in: text) }
    static func saysElevator(_ text: String) -> Bool { hasWord("elevator", endings: ["s"], in: text) || hasWord("escalator", endings: ["s"], in: text) }
}
