import Foundation

/// One widget shape's presets as the Widget tab works on them: what the widget has
/// **saved**, the preset being **viewed**, and the **drafts** (unsaved changes) each
/// preset holds.
///
/// - **Saved** is `book` (which preset the widget is on, and the looks saved over the
///   built-in ones) with `savedLine` (the line a one-line widget follows). Only `save`
///   changes it, and only it reaches the real widgets.
/// - **A draft** is what was changed on a preset and not saved: its look, and the line
///   when that was changed too. A preset's card always draws saved-plus-draft (`look`).
///   Drafts live while the app lives: nothing here is stored.
/// - **Cancel and Save are offered** exactly while what is viewed differs from what the
///   widget has saved: the viewed preset holds a draft, or it is not the preset in use
///   (`showsButtons`). Both act on the viewed preset only; the others keep their drafts
///   and are marked unsaved while they are not viewed (`isUnsaved`).
struct PresetDesk<Look: Hashable & Codable>: Hashable {
    /// Unsaved changes to one preset.
    struct Draft: Hashable {
        var look: Look
        /// The line chosen on this preset, when it is not the saved one. The outer `nil`
        /// is "not changed"; the inner one is "my first preferred line".
        var line: Station??
    }

    /// The presets of the shape as they are built, by id.
    let builtIn: [String: Look]
    private(set) var book: PresetBook<Look>
    private(set) var savedLine: Station?
    private(set) var viewed: String
    private(set) var drafts: [String: Draft] = [:]

    init(book: PresetBook<Look>, line: Station? = nil, builtIn: [(id: String, look: Look)]) {
        self.builtIn = Dictionary(builtIn.map { ($0.id, $0.look) }) { first, _ in first }
        self.book = book
        savedLine = line
        viewed = book.selected
    }

    // MARK: Reading

    /// The preset the widget is on.
    var inUse: String { book.selected }

    /// What the widget has for preset `id`: its saved edits, or the way it is built.
    func savedLook(_ id: String) -> Look? {
        builtIn[id].map { book.look(id, builtIn: $0) }
    }

    /// What preset `id`'s card draws: saved plus draft.
    func look(_ id: String) -> Look? {
        drafts[id]?.look ?? savedLook(id)
    }

    /// The line preset `id` would follow: its draft's, or the saved one.
    func line(_ id: String) -> Station? {
        drafts[id]?.line ?? savedLine
    }

    /// The preset holds changes that were not saved.
    func hasDraft(_ id: String) -> Bool { drafts[id] != nil }

    /// A card that is not being viewed and holds unsaved changes: it carries the mark.
    func isUnsaved(_ id: String) -> Bool { id != viewed && hasDraft(id) }

    /// What is viewed is not what the widget has saved.
    var showsButtons: Bool { hasDraft(viewed) || viewed != book.selected }

    /// Any preset holds a draft, or another preset than the one in use is viewed.
    var hasAnythingUnsaved: Bool { !drafts.isEmpty || viewed != book.selected }

    // MARK: Changing

    /// Turns to another preset. Nothing is dropped: the one left behind keeps its draft.
    mutating func view(_ id: String) {
        guard builtIn[id] != nil else { return }
        viewed = id
    }

    /// The viewed preset now looks like `look`. Back at what is saved, the draft is gone.
    mutating func edit(_ look: Look) {
        settle(viewed, look: look, line: drafts[viewed]?.line)
    }

    /// The viewed preset now follows `line`.
    mutating func choose(line: Station?) {
        guard let look = look(viewed) else { return }
        settle(viewed, look: look, line: .some(line))
    }

    /// Puts the viewed preset back the way it is built, as a draft like any other.
    mutating func restore() {
        if let look = builtIn[viewed] { edit(look) }
    }

    /// Whether the viewed preset differs from the way it is built.
    func differsFromBuiltIn(_ id: String) -> Bool {
        look(id) != builtIn[id]
    }

    /// Save: the viewed preset, with its draft, is the one in use. Its draft is cleared;
    /// the other presets keep theirs.
    mutating func save() {
        guard let own = builtIn[viewed], let look = look(viewed) else { return }
        savedLine = line(viewed)
        book.save(look, for: viewed, builtIn: own)
        drafts[viewed] = nil
        // A draft elsewhere that chose the line now saved has no line of its own left.
        for (id, draft) in drafts { settle(id, look: draft.look, line: draft.line) }
    }

    /// Cancel: the viewed preset's draft is dropped, and the strip is back on the preset
    /// the widget is on, so what is viewed is what is saved (unless that preset holds a
    /// draft of its own, which only its own Cancel drops).
    mutating func cancel() {
        drafts[viewed] = nil
        viewed = book.selected
    }

    private mutating func settle(_ id: String, look: Look, line: Station??) {
        let ownLine: Station?? = line == .some(savedLine) ? nil : line
        drafts[id] = look == savedLook(id) && ownLine == nil ? nil : Draft(
            look: look,
            line: ownLine
        )
    }
}
