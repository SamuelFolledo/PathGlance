import Foundation
import Combine

/// What may be typed into a count's field and what it becomes: digits only, 1 to `most`.
struct CountEntry: Equatable {
    /// The largest value. The smallest is always 1.
    var most: Int
    /// What the largest value reads as at rest when it means more than its number:
    /// "As many as fit". `nil` when it is only a number.
    var topMeans: String?

    /// No count in the app is near this long; a pasted telephone number stops here.
    static let maxDigits = 3

    init(most: Int, topMeans: String? = nil) {
        self.most = max(most, 1)
        self.topMeans = topMeans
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
    }

    /// What the field holds once `raw` has been typed or pasted into it: its digits, no
    /// zero in front of another digit, and a number over the most turned into the most.
    /// Empty and "0" are left alone while typing: they are settled on Save.
    func typed(_ raw: String) -> Typed {
        var text = String(CountEntry.digits(raw).prefix(CountEntry.maxDigits))
        while text.count > 1, text.hasPrefix("0") { text.removeFirst() }
        guard let number = Int(text) else { return Typed(text: "", value: nil) }
        if number > most { return Typed(text: "\(most)", value: most, corrected: true) }
        return Typed(text: text, value: number >= 1 ? number : nil)
    }

    /// The count Save keeps.
    struct Saved: Equatable {
        var value: Int
        /// It is not the number that was in the field: under 1 or over the most.
        var corrected = false
    }

    /// What Save makes of the field: an empty field keeps the count from `before` the
    /// edit, a number under 1 becomes 1, one over the most becomes the most.
    func saved(_ text: String, before: Int) -> Saved {
        guard let number = Int(CountEntry.digits(text).prefix(CountEntry.maxDigits)) else { return Saved(value: clamped(before)) }
        let value = clamped(number)
        return Saved(value: value, corrected: value != number)
    }

    /// What the row reads at rest: the number, or what the top value means.
    func resting(_ value: Int) -> String {
        let value = clamped(value)
        if let topMeans, value >= most { return topMeans }
        return "\(value)"
    }

    /// What the field holds when editing starts: always the digits.
    func editing(_ value: Int) -> String { "\(clamped(value))" }

    /// Whether `value` reads as words at rest.
    func readsAsWords(_ value: Int) -> Bool { topMeans != nil && clamped(value) >= most }

    /// Everything the row can ever read, for holding its room: the widest number and
    /// the words, each as it is laid out.
    var widest: [String] {
        Array(Set(["\(most)", resting(most)].map(CountEntry.stacked))).sorted()
    }

    /// A value of several words on two lines beside the stepper, so the title keeps its
    /// room: "As many" over "as fit". A number stays as it is.
    static func stacked(_ value: String) -> String {
        let words = value.split(separator: " ")
        guard words.count > 2 else { return value }
        let half = (words.count + 1) / 2
        return words[..<half].joined(separator: " ") + "\n" + words[half...].joined(separator: " ")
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

/// The one count being typed, if any. The screen's root owns it; the row that is being
/// edited hands it what Save and Cancel do.
@MainActor
final class CountEditSession: ObservableObject {
    @Published private(set) var isEditing = false
    /// The row being edited, by its id.
    private(set) var owner: String?
    private var onSave: (() -> Void)?
    private var onCancel: (() -> Void)?

    /// A row's field took the keyboard. A row still being edited is cancelled first.
    func begin(_ id: String, save: @escaping () -> Void, cancel: @escaping () -> Void) {
        if owner != nil, owner != id { self.cancel() }
        owner = id
        onSave = save
        onCancel = cancel
        isEditing = true
    }

    /// Save, on the bar.
    func save() { finish(onSave) }

    /// Cancel on the bar, or a touch anywhere else.
    func cancel() { finish(onCancel) }

    private func finish(_ action: (() -> Void)?) {
        guard owner != nil else { return }
        owner = nil
        onSave = nil
        onCancel = nil
        isEditing = false
        action?()
    }
}
