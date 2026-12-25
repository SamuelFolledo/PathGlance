import Foundation
import Combine
import CoreGraphics

/// What may be typed into a count's field and what it becomes: digits only, 1 to `most`.
struct CountEntry: Equatable {
    /// The largest value. The smallest is always 1.
    var most: Int

    /// No count in the app is near this long; a pasted telephone number stops here.
    static let maxDigits = 3

    init(most: Int) {
        self.most = max(most, 1)
    }

    /// `value` held to 1 through `most`.
    func clamped(_ value: Int) -> Int { min(max(value, 1), most) }

    /// Only the digits of `raw`, as 0 to 9, whatever script they were typed, pasted or
    /// dictated in. Everything else is dropped: letters, spaces, signs, a decimal point.
    static func digits(_ raw: String) -> String {
        String(
            raw.compactMap { character -> Character? in
                guard character.unicodeScalars.count == 1, let scalar = character.unicodeScalars.first,
                      scalar.properties.numericType == .decimal, let value = character.wholeNumberValue, (0...9).contains(value) else { return nil }
                return Character(String(value))
            }
        )
    }

    /// Whether typing or pasting `replacement` over part of the field does anything:
    /// a deletion does, and so does anything with a digit in it. A word does not.
    static func takes(_ replacement: String) -> Bool {
        replacement.isEmpty || !digits(replacement).isEmpty
    }

    /// The field after a change, while typing.
    struct Typed: Equatable {
        /// What the field shows.
        var text: String
        /// The count it stands for, when it is one that can be used as it is.
        var value: Int?
        /// The text was changed to a number other than the one typed: over the most.
        var corrected = false
        /// The change was not made at all, and the field holds what it held: a zero.
        var refused = false

        /// Either way the field does not read what was typed, and the phone says so.
        var warns: Bool { corrected || refused }
    }

    /// What the field holds once `raw` has been typed or pasted into a field that held
    /// `current`: its digits, and a number over the most turned into the most.
    ///
    /// **Zero is never a count.** A change that would leave the field reading zero ("0",
    /// "00") is refused: the field goes back at once to what it held. A zero in front of
    /// another digit is only dropped, so a pasted "05" is 5, and a zero typed in front
    /// of a number changes nothing and warns of nothing. A zero after a digit is part of
    /// the number ("10"), and is held to the most like any other.
    ///
    /// An empty field is left alone while typing: it is settled when typing ends.
    func typed(_ raw: String, from current: String = "") -> Typed {
        var text = String(CountEntry.digits(raw).prefix(CountEntry.maxDigits))
        while text.count > 1, text.hasPrefix("0") { text.removeFirst() }
        guard let number = Int(text) else { return Typed(text: "", value: nil) }
        if number == 0 {
            let held = CountEntry.digits(current)
            return Typed(
                text: held,
                value: Int(held).flatMap { (1...most).contains($0) ? $0 : nil },
                refused: true
            )
        }
        if number > most { return Typed(
            text: "\(most)",
            value: most,
            corrected: true
        ) }
        return Typed(text: text, value: number)
    }

    /// What a row's count becomes when its field has been typed into: the number the
    /// field reads; the **saved** number while the field is empty (so an erased field is
    /// no change, and shows the saved number again once the keypad goes); and `nil`,
    /// nothing to write, when the change was refused.
    func count(after typed: Typed, saved: Int) -> Int? {
        typed.refused ? nil : typed.value ?? clamped(saved)
    }

    /// What the field holds when editing starts, and what the row reads at rest: the number.
    func editing(_ value: Int) -> String { "\(clamped(value))" }

    /// Whether the next digit typed takes the place of the whole number (`proposed`'s
    /// `isFresh`) after `typed`. A number the field was corrected to is not one the rider
    /// typed, so the next digit replaces it: the owner's sequence of 2026-12-04, 9 read
    /// as 8 and then 2 read as 2 (until 2026-12-24 it joined it, "82", and read 8 again).
    /// A refused zero typed nothing and leaves it as it was; anything else was typed.
    static func isFresh(after typed: Typed, wasFresh: Bool) -> Bool {
        typed.corrected || (typed.refused && wasFresh)
    }

    /// What the field holds after a change the keyboard proposes, before the row's rules
    /// are applied (`typed`), or `nil` when the change is refused. Something with no
    /// digit in it at all (a pasted word) changes nothing: it does not even clear what
    /// it was pasted over. The first thing typed into a field just opened (`isFresh`)
    /// takes the place of the whole number, as if it had been selected.
    static func proposed(
        current: String,
        range: NSRange,
        replacement: String,
        isFresh: Bool
    ) -> String? {
        guard let swiftRange = Range(range, in: current), takes(replacement) else { return nil }
        return isFresh && !replacement.isEmpty ? replacement : current.replacingCharacters(
            in: swiftRange,
            with: replacement
        )
    }
}

/// A touch that lands anywhere but the field or the Cancel and Save bar while a count is
/// typed. It only watches: the touch goes on to whatever it landed on, so a tap taps, a
/// scroll scrolls and a swipe swipes. What it decides is when the keypad goes:
///
/// - a touch that travels (`slop`) is a scroll or a swipe: the keypad goes as it starts;
/// - a touch that lifts where it landed is a tap: the keypad goes as it lifts, in the
///   same turn as the tap is counted, so what was tapped has not moved under the finger.
///
/// Either way it says so once for each touch.
struct OutsideTouch: Equatable {
    /// How far a finger travels before a touch is no longer a tap.
    static let slop: CGFloat = 10

    /// Where the touch being followed landed; `nil` when none is, or it has had its say.
    private(set) var start: CGPoint?

    /// A finger landed. Returns whether it is followed: not on the field, not on the bar
    /// (`nil` while the bar is not showing), and not while another finger is followed.
    @discardableResult
    mutating func began(
        at point: CGPoint,
        field: CGRect,
        bar: CGRect?
    ) -> Bool {
        guard start == nil, !field.contains(point), !(
            bar?.contains(point) ?? false
        ) else { return false }
        start = point
        return true
    }

    /// The finger moved. Returns `true` once, when it has travelled far enough to be a
    /// scroll or a swipe: the keypad goes now.
    mutating func moved(to point: CGPoint) -> Bool {
        guard let start, hypot(
            point.x - start.x,
            point.y - start.y
        ) > OutsideTouch.slop else { return false }
        self.start = nil
        return true
    }

    /// The finger lifted, or the system took the touch away. Returns `true` when the
    /// keypad has not gone for this touch yet.
    mutating func ended() -> Bool {
        defer { start = nil }
        return start != nil
    }
}

/// The count rows of one screen: which one holds the keypad, and what its field reads
/// while it is typed into. The screen's root owns it.
///
/// A row writes its count as it is typed or stepped, so whatever draws from the count
/// (on the Widget tab, the preset's preview) shows it at once. Whether that is a change
/// waiting for Save, and Save and Cancel themselves, are the screen's: it shows them in
/// its pinned footer (`pinnedFooter`), which stands over the keypad while it is up, and
/// its buttons put the keypad away with `finish`.
@MainActor
final class CountEditSession: ObservableObject {
    /// The row whose field holds the keypad, by its id.
    @Published private(set) var owner: String?
    /// What that field reads once something has been typed into it: digits, or nothing.
    /// `nil` until then, and the field reads the row's count.
    @Published private(set) var typed: String?
    /// Where the screen's footer is while it stands over the keypad, so a touch on it is
    /// not taken for a touch elsewhere. The footer's host says so, and says `nil` when
    /// it is not there.
    var barFrame: CGRect?

    /// A field holds the keypad.
    var isEditing: Bool { owner != nil }

    /// What the field of row `id` reads: what was typed while it holds the keypad (an
    /// erased field is empty), and the row's count otherwise.
    func text(_ id: String, count: Int) -> String {
        owner == id ? typed ?? "\(count)" : "\(count)"
    }

    /// A row's field took the keypad. Nothing has been typed into it yet.
    func begin(_ id: String) {
        owner = id
        typed = nil
    }

    /// A row's field gave the keypad up, however that came about: a touch elsewhere,
    /// another field, another tab. The field reads the row's count again.
    func end(_ id: String) {
        guard owner == id else { return }
        owner = nil
        typed = nil
    }

    /// The keypad is put away from outside: another tab came forward, or the screen's
    /// Save or Cancel was tapped.
    func finish() {
        owner = nil
        typed = nil
    }

    /// The field of row `id` now reads `text`.
    func type(_ id: String, text: String) {
        if owner == id { typed = text }
    }

    /// The stepper of row `id` was pressed: with the keypad up its field follows.
    func step(_ id: String, to value: Int) {
        if owner == id { typed = "\(value)" }
    }
}
