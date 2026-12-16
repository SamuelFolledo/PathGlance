import SwiftUI

/// What the Widget tab says, away from its view: the legend and what holding an entry
/// explains, the names of its rows, the notes that depend on what the preview can fit,
/// and the guide it asks before hiding the station row.
enum WidgetWords {
    /// The marks each widget can show, most often seen first. The warning sign has two
    /// entries, one for each weight; with no sign, all is well.
    static func legend(_ shape: WidgetShape) -> [IssueBannerItem] {
        func item(
            _ id: String,
            _ symbol: String,
            _ title: String,
            _ subtitle: String
        ) -> IssueBannerItem {
            IssueBannerItem(
                id: "legend-\(id)",
                symbol: symbol,
                color: .gray,
                title: title,
                subtitle: subtitle,
                time: ""
            )
        }
        // Until 2026-12-02 these were "33rd?" and "33rd!", and a third entry for the
        // triangle in the top row. One sign in two weights says all three now.
        let small = item(
            "small",
            WarningSign.small,
            "Outline warning sign",
            "Small issue or short delay"
        )
        let big = item(
            "big",
            WarningSign.big,
            "Filled warning sign",
            "Big issue or long delay"
        )
        switch shape {
        case .rectangle:
            return [
                item(
                    "refresh",
                    "arrow.clockwise",
                    "Refresh button",
                    "Refreshes the times shown."
                ),
                small,
                big,
                item(
                    "arrival",
                    "arrow.right",
                    "7:16→7:35",
                    "Arrival time at that line's last stop."
                ),
            ]
        case .round:
            return [
                item(
                    "now",
                    "clock",
                    "Now",
                    "Under a minute away."
                ),
                small,
                big,
                item(
                    "from",
                    "arrow.up",
                    "JSQ above the number",
                    "The station you leave from."
                ),
            ]
        case .inline:
            return [
                item(
                    "from",
                    "arrow.right",
                    "JSQ → 33rd",
                    "Your station, then the line's last stop."
                ),
                item(
                    "arrival",
                    "arrow.right",
                    "9:20 → 9:42",
                    "Arrival time at that line's last stop."
                ),
                small,
                big,
                item(
                    "fit",
                    "scissors",
                    "Fewer trains than you set",
                    "The line ran out of room."
                ),
            ]
        }
    }

    /// The longer explanation of one legend entry, shown when the entry is pressed and
    /// held: a sentence or two that says plainly what the mark means on this widget.
    static func legendTips(_ id: String, shape: WidgetShape) -> [String] {
        let place: String
        switch shape {
        case .rectangle: place = "It stands left of the line's name, or left of From when it is about the station you leave from."
        case .round: place = "It leads the small top row of the circle, or sits alone at the top when there is no top row."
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

    static let trainsTitle = "Number of trains to show"
    static let linesTitle = "Number of lines to show"
    /// The last tip of every count's explanation.
    static let typingTip = "Tap the number to type it. The preview changes at once; the widget changes when you tap Save. Cancel puts back the saved number."

    /// A preset's name under its card, and as VoiceOver reads it.
    static func presetName(_ name: String, isEdited: Bool) -> (text: String, spoken: String) {
        isEdited ? ("\(name) · Edited", "\(name), edited") : (name, name)
    }

    /// How a preset that holds unsaved changes is marked while it is not being viewed.
    /// One of three, chosen in one place (`unsavedStyle`).
    enum UnsavedStyle: CaseIterable {
        /// A dashed outline in the accent colour, where the viewed card's solid one stands.
        case dashedOutline
        /// A solid outline in a colour of its own.
        case colouredOutline
        /// A small dot before the name, and no outline.
        case dot
    }

    /// The mark in use. The owner's to switch.
    static let unsavedStyle = UnsavedStyle.dashedOutline

    /// The outline round a preset's card.
    enum PresetOutline: Equatable {
        case none
        /// Solid, in the accent colour: the preset being viewed.
        case viewed
        /// Dashed, in the accent colour: unsaved changes, not viewed.
        case dashed
        /// Solid, in the unsaved mark's own colour: unsaved changes, not viewed.
        case coloured
    }

    /// Everything that marks one preset's card: its outline, its name, a dot before the
    /// name, and what VoiceOver reads.
    struct PresetMark: Equatable {
        var outline: PresetOutline
        var showsDot: Bool
        var text: String
        var spoken: String
    }

    /// How a preset's card is marked.
    ///
    /// - **Viewed**: the solid accent outline, and "· Edited" after the name while it
    ///   differs from the way it is built. Its unsaved changes are said by Cancel and
    ///   Save being there, so it carries no unsaved mark.
    /// - **Not viewed, with unsaved changes**: the unsaved mark, and "· Unsaved" after the
    ///   name. "Unsaved" stands in place of "Edited": a card has room for one word, and
    ///   the one that asks for something to be done wins. Saved, it reads "· Edited".
    /// - **Otherwise**: no outline, and "· Edited" when its saved look differs from the
    ///   way it is built.
    static func presetMark(
        _ name: String,
        isViewed: Bool,
        isEdited: Bool,
        isUnsaved: Bool,
        style: UnsavedStyle = unsavedStyle
    ) -> PresetMark {
        if isViewed {
            let named = presetName(name, isEdited: isEdited)
            return PresetMark(
                outline: .viewed,
                showsDot: false,
                text: named.text,
                spoken: named.spoken
            )
        }
        guard isUnsaved else {
            let named = presetName(name, isEdited: isEdited)
            return PresetMark(
                outline: .none,
                showsDot: false,
                text: named.text,
                spoken: named.spoken
            )
        }
        let outline: PresetOutline
        switch style {
        case .dashedOutline: outline = .dashed
        case .colouredOutline: outline = .coloured
        case .dot: outline = .none
        }
        return PresetMark(
            outline: outline,
            showsDot: style == .dot,
            text: "\(name) · Unsaved",
            spoken: "\(name), unsaved changes"
        )
    }

    /// The last line of every preset strip's explanation: what the unsaved mark means.
    static func unsavedTip(style: UnsavedStyle = unsavedStyle) -> String {
        let sign: String
        switch style {
        case .dashedOutline: sign = "A dashed outline and Unsaved under a preset mean"
        case .colouredOutline: sign = "A purple outline and Unsaved under a preset mean"
        case .dot: sign = "A dot and Unsaved under a preset mean"
        }
        return "\(sign) it has changes you have not saved. Go back to it to save or cancel them. Unsaved changes are dropped when the app closes."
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

    /// The count rows of a shape's page, by id: a page brings only its own into view.
    static func countRows(_ shape: WidgetShape) -> [String] {
        switch shape {
        case .rectangle: return ["maxTimesStepper", "linesStepper"]
        case .round: return ["roundMaxTrains", "roundLines"]
        case .inline: return ["inlineMaxTrains", "inlineLines"]
        }
    }

    /// Whether a page's bottom inset says the keypad is up or on its way up: the page
    /// is told the keypad's full height in one step as it starts to rise. The tab bar
    /// and the home indicator are under 100 points together; a keypad is over 200.
    static func keypadIsUp(bottomInset: CGFloat) -> Bool {
        bottomInset > 150
    }

    /// How many lines the station has trains on, as the Inline preview's face tells it:
    /// two when the two-line form was made (`leading` candidates) or was not asked for,
    /// two as well before there is a face at all.
    static func inlineStationLines(leading: Int?, showsTwoLines: Bool) -> Int {
        leading.map { $0 > 0 || !showsTwoLines ? 2 : 1 } ?? 2
    }

    /// What an option does, for its long-press explanation: the widget's lines with the
    /// option off and on. `set` is handed `false` for the first and `true` for the second.
    static func pair<Look>(
        _ look: Look,
        _ set: (inout Look, Bool) -> Void
    ) -> (off: Look, on: Look) {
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
