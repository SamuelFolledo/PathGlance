import Foundation

/// The numbers typed or stepped into count rows and not yet saved, by row id.
///
/// A count row has two numbers. The **saved** one is what Save last kept: the row's own
/// value, which everything else reads (on the Widget tab, the previews and the widgets).
/// The **pending** one is what the row's field shows. Typing, the stepper, a touch
/// elsewhere, the keypad going and the field being opened again change only the pending
/// one. Save makes the pending numbers the saved ones; Cancel forgets them.
///
/// **Cancel and Save are offered exactly while some row's pending number is a number
/// and is not its saved one** (`hasChange`). That one comparison is the whole rule,
/// with the keypad up or down, the first time a field is opened or the tenth. An empty
/// field is not a number, so it offers nothing.
struct CountDrafts: Equatable {
    /// What a row's field holds, and the saved number it was typed over.
    struct Draft: Equatable {
        /// Digits, or nothing: the field has already held them to the row's range (`CountEntry.typed`).
        var text: String
        var saved: Int

        /// The number the field reads, when it reads one.
        var number: Int? { Int(text) }
        /// It reads a number, and not the saved one.
        var differs: Bool { number.map { $0 != saved } ?? false }
    }

    private(set) var drafts: [String: Draft] = [:]

    /// The field of row `id` now reads `text`, over the saved number `saved`.
    mutating func type(_ id: String, text: String, saved: Int) {
        drafts[id] = Draft(text: text, saved: saved)
    }

    /// What the field of row `id` reads: what was typed, or the saved number.
    func text(_ id: String, saved: Int) -> String {
        drafts[id]?.text ?? "\(saved)"
    }

    /// The row's pending number: the one typed, or the saved one while the field is
    /// empty or untouched. It is what the stepper counts from.
    func pending(_ id: String, saved: Int) -> Int {
        drafts[id]?.number ?? saved
    }

    /// The row's field gave the keypad up, or its stepper was pressed with the keypad
    /// down. A pending number that differs stays in the field, unsaved. An empty field,
    /// or one that reads the saved number, is forgotten: the row shows the saved number.
    mutating func rest(_ id: String) {
        if drafts[id]?.differs != true { drafts[id] = nil }
    }

    /// The pending numbers that differ from their saved ones: what Save keeps.
    var changes: [String: Int] {
        drafts.compactMapValues { $0.differs ? $0.number : nil }
    }

    /// Whether Cancel and Save are offered.
    var hasChange: Bool { drafts.values.contains(where: \.differs) }

    /// Save or Cancel was tapped, or the saved numbers changed under the rows (another
    /// preset was chosen): nothing is pending.
    mutating func clear() { drafts = [:] }
}
