import SwiftUI

/// What the Widget tab says, away from its view: the legend and what holding an entry
/// explains, the names of its rows, the notes that depend on what the preview can fit,
/// and the guide it asks before hiding the station row.
enum WidgetWords {
    /// The marks each widget can show, most often seen first. The warning sign has two
    /// entries, one for each weight; with no sign, all is well.
    static func legend(_ shape: WidgetShape) -> [IssueBannerItem] {
        func item(_ id: String, _ symbol: String, _ title: String, _ subtitle: String) -> IssueBannerItem {
            IssueBannerItem(id: "legend-\(id)", symbol: symbol, color: .gray, title: title, subtitle: subtitle, time: "")
        }
        // Until 2026-12-02 these were "33rd?" and "33rd!", and a third entry for the
        // triangle in the top row. One sign in two weights says all three now.
        let small = item("small", WarningSign.small, "Outline warning sign", "Small issue or short delay")
        let big = item("big", WarningSign.big, "Filled warning sign", "Big issue or long delay")
        switch shape {
        case .rectangle:
            return [
                item("refresh", "arrow.clockwise", "Refresh button", "Refreshes the times shown."),
                small,
                big,
                item("arrival", "arrow.right", "7:16→7:35", "Arrival time at that line's last stop."),
            ]
        case .round:
            return [
                item("now", "clock", "Now", "Under a minute away."),
                small,
                big,
                item("from", "arrow.up", "JSQ above the number", "The station you leave from."),
            ]
        case .inline:
            return [
                item("from", "arrow.right", "JSQ → 33rd", "Your station, then the line's last stop."),
                item("arrival", "arrow.right", "9:20 → 9:42", "Arrival time at that line's last stop."),
                small,
                big,
                item("fit", "scissors", "Fewer trains than you set", "The line ran out of room."),
            ]
        }
    }

    /// The longer explanation of one legend entry, shown when the entry is pressed and
    /// held: a sentence or two that says plainly what the mark means on this widget.
    static func legendTips(_ id: String, shape: WidgetShape) -> [String] {
        let place: String
        switch shape {
        case .rectangle: place = "It stands left of the line's name, or left of From when it is about the station you leave from."
        case .round: place = "It sits at the top of the circle."
        case .inline: place = "It leads the line, after the date. Show a warning sign, under Layout, turns it off."
        }
        switch id {
        case "legend-refresh":
            return ["Tap the top row of the widget to read PATH's live times again. The time beside the symbol is when they were last read.",
                    "It reads Schedule when only the schedule is shown. iOS ignores the tap while the phone is locked."]
        case "legend-small":
            return ["Something small: the line is 10 to 29 minutes late, PATH's live feed shows none of its trains, or PATH has posted an issue that does not stop trains.",
                    place]
        case "legend-big":
            return ["Something big: a delay of 30 minutes or more, or a PATH issue that says trains are suspended, not running, skipping a station or sharing one track.",
                    place + " A suspended line reads Suspended in place of its times."]
        case "legend-arrival":
            return ["The time after the arrow is when that train reaches the last stop of its line.", "Only the first train on a line has it."]
        case "legend-now":
            return ["The next train leaves in under a minute.", "It is written as a word because 0 min would read as a mistake."]
        case "legend-from":
            return shape == .round
                ? ["The small code on top is the station the trains leave from.", "The line they run on moves under the number."]
                : ["The line starts with your station's code, then an arrow, then the last stop of the line the trains run on."]
        case "legend-fit":
            return ["The line above the clock is short. When the trains you asked for do not fit, one is dropped at a time until the text fits.",
                    "No text is ever cut off part way."]
        default:
            return []
        }
    }

    /// Asked before the top row is hidden, since more than the station's name goes with it.
    static func hideHeaderGuide(_ hide: @escaping () -> Void) -> Guide {
        Guide(
            id: "hide-widget-header",
            title: "Hide the station row?",
            points: [
                "The widget will show only its train lines, with nothing above them.",
                "This suits you if you always ride from the same station, or only care about certain lines.",
                "The time it last updated and the refresh tap are on that row, so they go too. A warning sign about your station moves to the first line.",
                "Tick Show the station from again to bring the row back.",
            ],
            confirm: "Hide",
            action: hide
        )
    }

    /// What each size means in the circle, where the text always shrinks to fit.
    static func roundSizeDetail(_ density: WidgetDensity) -> String {
        switch density {
        case .compact: return "Smaller text, more air around it"
        case .regular: return "The usual size"
        case .large: return "Larger text, shrunk where it would not fit"
        }
    }

    static let asManyAsFit = "As many as fit"
    static let trainsTitle = "Number of trains to show"
    static let linesTitle = "Number of lines to show"
    /// The last tip of every count's explanation.
    static let typingTip = "Tap the number to type it. Save keeps it; Cancel, or a touch anywhere else, puts back the number from before."

    /// A preset's name under its card, and as VoiceOver reads it.
    static func presetName(_ name: String, isEdited: Bool) -> (text: String, spoken: String) {
        isEdited ? ("\(name) · Edited", "\(name), edited") : (name, name)
    }

    /// What names a shape's "Restore preset" button for tests.
    static func restoreIdentifier(_ shape: WidgetShape) -> String {
        switch shape {
        case .rectangle: return "restorePreset"
        case .round: return "restoreRoundPreset"
        case .inline: return "restoreInlinePreset"
        }
    }

    /// Beside "Font" and "Font Size" on the Round widget: its own choice, or that it
    /// takes the Rectangle's.
    static func sourceValue(usesRectangle: Bool, own: String) -> String {
        usesRectangle ? "Same as Rectangle" : own
    }

    /// Beside "Line Format" on a one-line widget: how its lines are set, then the line
    /// it follows.
    static func lineValue(_ summary: String, following line: Station?) -> String {
        "\(summary), \(line?.name ?? "first preferred")"
    }

    /// The count row being typed into after a row says it has begun or ended typing:
    /// only the row that holds the place can give it up.
    static func typingRow(_ current: String?, row id: String, isTyping: Bool) -> String? {
        if isTyping { return id }
        return current == id ? nil : current
    }

    /// How many lines the station has trains on, as the Inline preview's face tells it:
    /// two when the two-line form was made (`leading` candidates) or was not asked for,
    /// two as well before there is a face at all.
    static func inlineStationLines(leading: Int?, showsTwoLines: Bool) -> Int {
        leading.map { $0 > 0 || !showsTwoLines ? 2 : 1 } ?? 2
    }

    /// What sits under the Inline trains stepper: the limit, or how many the preview
    /// can fit now. `fitted` is how many it has room for, when that could be told.
    static func inlineTrainsNote(maxTrains: Int, showsBoth: Bool, fitted: Int?) -> String {
        if showsBoth, maxTrains > 1 { return SettingNotes.inlineTrainsWithTwoLines }
        if let fitted, fitted < min(maxTrains, InlineLook.mostTrains) {
            return "The line has room for \(fitted) now. A train is dropped before any text is cut off."
        }
        return "The line above the clock holds four at most."
    }

    /// What an option does, for its long-press explanation: the widget's lines with the
    /// option off and on. `set` is handed `false` for the first and `true` for the second.
    static func pair<Look>(_ look: Look, _ set: (inout Look, Bool) -> Void) -> (off: Look, on: Look) {
        var before = look, after = look
        set(&before, false)
        set(&after, true)
        return (before, after)
    }
}

extension WidgetStyle {
    /// The lines asked for, within what the stepper offers.
    var linesSet: Int { min(max(lines, 1), WidgetStyle.mostLines) }
}

extension RoundLook {
    /// A font of its own is the one chosen: not while it takes the Rectangle's.
    func owns(_ style: WidgetFontStyle) -> Bool { !usesRectangleFont && font == style }
    func owns(_ density: WidgetDensity) -> Bool { !usesRectangleSize && self.density == density }

    /// Choosing one of its own is choosing its own.
    mutating func choose(_ style: WidgetFontStyle) {
        font = style
        usesRectangleFont = false
    }

    mutating func choose(_ density: WidgetDensity) {
        self.density = density
        usesRectangleSize = false
    }
}
