import CoreGraphics
import Foundation

/// What a pinned footer decides away from its views: where it stands, and which of
/// several footers is the one showing.
enum PinnedFooterRules {
    /// Where the footer stands.
    enum Place: Equatable {
        /// Nothing to show.
        case hidden
        /// Over the bottom of the page, just above the bar it slid up from.
        case aboveBar
        /// In the bar's own place, riding on the keyboard, while one is up: the bar is
        /// out of sight then and the footer is the bottom edge of the screen.
        case overKeyboard
    }

    /// Where a footer stands: nowhere when there is none; in the bar's place while a
    /// keyboard is up; above the bar otherwise.
    static func place(hasFooter: Bool, isKeyboardUp: Bool) -> Place {
        guard hasFooter else { return .hidden }
        return isKeyboardUp ? .overKeyboard : .aboveBar
    }

    /// The frame the footer's container tells the root: the footer's own while it
    /// stands above the bar, none otherwise (over a keyboard it is in the bar's place).
    static func frame(place: Place, footer: CGRect?) -> CGRect? {
        place == .aboveBar ? footer : nil
    }

    /// The identifier a built-in button answers to for tests: its own, or the one it
    /// carries for when it stands over a keyboard.
    static func identifier(_ button: PinnedFooterButton, place: Place) -> String {
        place == .overKeyboard ? button.keyboardID ?? button.id : button.id
    }
}

/// One built-in button of a pinned footer.
struct PinnedFooterButton: Identifiable, Equatable {
    /// How the button looks and reads.
    enum Role: Equatable {
        /// The quiet one: backs out. Glass, at the leading side.
        case cancel
        /// The one the footer is there for: filled with the tint.
        case confirm
        /// Any other action, drawn like `cancel`.
        case plain
    }

    let id: String
    var title: String
    /// A symbol before the word, for a button that wants one; the built-in pair has none.
    var symbol: String?
    var role: Role
    /// What VoiceOver reads when the title alone would not say enough ("Cancel changes").
    var spoken: String?
    /// The identifier while the footer stands over a keyboard, when tests tell the two apart.
    var keyboardID: String?
    let action: () -> Void

    static func == (lhs: PinnedFooterButton, rhs: PinnedFooterButton) -> Bool {
        lhs.id == rhs.id && lhs.title == rhs.title && lhs.symbol == rhs.symbol && lhs.role == rhs.role && lhs.spoken == rhs.spoken && lhs.keyboardID == rhs.keyboardID
    }

    /// "Cancel", its word only (the owner, 2026-12-13: "remove the cancel and save
    /// button's icon and just keep the text").
    static func cancel(
        id: String,
        spoken: String? = "Cancel changes",
        keyboardID: String? = nil,
        action: @escaping () -> Void
    ) -> PinnedFooterButton {
        PinnedFooterButton(
            id: id,
            title: "Cancel",
            symbol: nil,
            role: .cancel,
            spoken: spoken,
            keyboardID: keyboardID,
            action: action
        )
    }

    /// "Save", its word only.
    static func save(
        id: String,
        keyboardID: String? = nil,
        action: @escaping () -> Void
    ) -> PinnedFooterButton {
        PinnedFooterButton(
            id: id,
            title: "Save",
            symbol: nil,
            role: .confirm,
            keyboardID: keyboardID,
            action: action
        )
    }
}
