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

    /// How far something that floats over the page (a "Back to top" button) has to rise
    /// to stand clear above the footer: by exactly as much as its own frame, with `gap`
    /// under it, reaches down past the footer's top, and **only when the two meet
    /// sideways**. Beside each other (a phone on its side, a wide screen) nothing moves.
    /// Both frames are in one coordinate space, the floating one where it rests with
    /// no footer. `footer` is `nil` while there is none, or while it stands over a
    /// keyboard, where the page's bottom is the keyboard's.
    static func lift(of floating: CGRect, over footer: CGRect?, gap: CGFloat) -> CGFloat {
        guard let footer, !floating.isEmpty, !footer.isEmpty else { return 0 }
        let sideways = min(floating.maxX, footer.maxX) - max(floating.minX, footer.minX)
        guard sideways > 0, floating.minY < footer.maxY else { return 0 }
        return max(0, floating.maxY + max(0, gap) - footer.minY)
    }

    /// The frame the footer's container tells its pages: the footer's own while it
    /// stands above the bar, none otherwise.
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
    var symbol: String
    var role: Role
    /// What VoiceOver reads when the title alone would not say enough ("Cancel changes").
    var spoken: String?
    /// The identifier while the footer stands over a keyboard, when tests tell the two apart.
    var keyboardID: String?
    let action: () -> Void

    static func == (lhs: PinnedFooterButton, rhs: PinnedFooterButton) -> Bool {
        lhs.id == rhs.id && lhs.title == rhs.title && lhs.symbol == rhs.symbol && lhs.role == rhs.role && lhs.spoken == rhs.spoken && lhs.keyboardID == rhs.keyboardID
    }

    /// "Cancel", with the app's turn-back arrow.
    static func cancel(id: String, spoken: String? = "Cancel changes", keyboardID: String? = nil, action: @escaping () -> Void) -> PinnedFooterButton {
        PinnedFooterButton(id: id, title: "Cancel", symbol: "arrow.uturn.backward", role: .cancel, spoken: spoken, keyboardID: keyboardID, action: action)
    }

    /// "Save", with a tick.
    static func save(id: String, keyboardID: String? = nil, action: @escaping () -> Void) -> PinnedFooterButton {
        PinnedFooterButton(id: id, title: "Save", symbol: "checkmark", role: .confirm, keyboardID: keyboardID, action: action)
    }
}
