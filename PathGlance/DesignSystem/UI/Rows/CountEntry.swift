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
        String(raw.compactMap { character -> Character? in
            guard character.unicodeScalars.count == 1, let scalar = character.unicodeScalars.first,
                  scalar.properties.numericType == .decimal, let value = character.wholeNumberValue, (0...9).contains(value) else { return nil }
            return Character(String(value))
        })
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
            return Typed(text: held, value: Int(held).flatMap { (1...most).contains($0) ? $0 : nil }, refused: true)
        }
        if number > most { return Typed(text: "\(most)", value: most, corrected: true) }
        return Typed(text: text, value: number)
    }

    /// The count kept when typing ends.
    struct Saved: Equatable {
        var value: Int
        /// It is not the number that was in the field: under 1 or over the most.
        var corrected = false
    }

    /// What is kept of the field when typing ends, by Save or by a touch anywhere else:
    /// an empty field keeps the count from `before` the edit, and a number is held to 1
    /// through the most (the field never holds one outside it, see `typed`).
    func saved(_ text: String, before: Int) -> Saved {
        guard let number = Int(CountEntry.digits(text).prefix(CountEntry.maxDigits)) else { return Saved(value: clamped(before)) }
        let value = clamped(number)
        return Saved(value: value, corrected: value != number)
    }

    /// What the field holds when editing starts, and what the row reads at rest: the number.
    func editing(_ value: Int) -> String { "\(clamped(value))" }

    /// Whether the field no longer reads the row's number from `before` typing began,
    /// which is when Cancel and Save are offered. An emptied field counts: Cancel is
    /// then the plain way back.
    func differs(_ text: String, before: Int) -> Bool {
        text != editing(before)
    }

    /// What the field holds after a change the keyboard proposes, before the row's rules
    /// are applied (`typed`), or `nil` when the change is refused. Something with no
    /// digit in it at all (a pasted word) changes nothing: it does not even clear what
    /// it was pasted over. The first thing typed into a field just opened (`isFresh`)
    /// takes the place of the whole number, as if it had been selected.
    static func proposed(current: String, range: NSRange, replacement: String, isFresh: Bool) -> String? {
        guard let swiftRange = Range(range, in: current), takes(replacement) else { return nil }
        return isFresh && !replacement.isEmpty ? replacement : current.replacingCharacters(in: swiftRange, with: replacement)
    }

    /// The stepper moved while the field was open: what the field must read to stay in
    /// step with it, or `nil` when it already does.
    func inStep(text: String, count: Int) -> String? {
        Int(text) != clamped(count) ? editing(count) : nil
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
    mutating func began(at point: CGPoint, field: CGRect, bar: CGRect?) -> Bool {
        guard start == nil, !field.contains(point), !(bar?.contains(point) ?? false) else { return false }
        start = point
        return true
    }

    /// The finger moved. Returns `true` once, when it has travelled far enough to be a
    /// scroll or a swipe: the keypad goes now.
    mutating func moved(to point: CGPoint) -> Bool {
        guard let start, hypot(point.x - start.x, point.y - start.y) > OutsideTouch.slop else { return false }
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

/// The one count being typed, if any. The screen's root owns it; the row that is being
/// edited hands it what Save and Cancel do.
@MainActor
final class CountEditSession: ObservableObject {
    /// A field holds the keypad.
    @Published private(set) var isEditing = false
    /// The field no longer reads the row's number: Cancel and Save are offered.
    @Published private(set) var hasChange = false
    /// The row being edited, by its id.
    private(set) var owner: String?
    /// Where the Cancel and Save bar is on screen, so a touch on it is not taken for a
    /// touch elsewhere. The bar says so itself.
    var barFrame: CGRect?
    private var onSave: (() -> Void)?
    private var onCancel: (() -> Void)?

    /// The bar's place while it can be touched.
    var shownBarFrame: CGRect? { hasChange ? barFrame : nil }

    /// A row's field took the keyboard. A row still being edited keeps its number first.
    func begin(_ id: String, save: @escaping () -> Void, cancel: @escaping () -> Void) {
        if owner != nil, owner != id { self.save() }
        owner = id
        onSave = save
        onCancel = cancel
        hasChange = false
        isEditing = true
    }

    /// The row being edited says whether its field still reads the number it opened with.
    func changed(_ id: String, differs: Bool) {
        guard owner == id, hasChange != differs else { return }
        hasChange = differs
    }

    /// Save on the bar, a touch anywhere else, another tab: the typed number is kept.
    func save() { finish(onSave) }

    /// Cancel on the bar, the only way to put back the number from before.
    func cancel() { finish(onCancel) }

    private func finish(_ action: (() -> Void)?) {
        guard owner != nil else { return }
        owner = nil
        onSave = nil
        onCancel = nil
        hasChange = false
        isEditing = false
        action?()
    }
}
