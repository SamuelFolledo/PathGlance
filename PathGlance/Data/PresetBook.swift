import Foundation

/// Which preset a widget is on, and the edits saved to each preset. A preset keeps its
/// own edits: there is no separate "custom" look.
struct PresetBook<Look: Hashable & Codable>: Hashable {
    /// The preset the widget is drawing.
    var selected: String
    /// Looks saved over a built-in preset, by the preset's id. A preset at its built-in
    /// values has no entry.
    var edits: [String: Look] = [:]

    /// The look `id` has now: its saved edits, or `builtIn` when it has none.
    func look(_ id: String, builtIn: Look) -> Look {
        edits[id] ?? builtIn
    }

    /// Records `look` as what `id` now is. A look equal to the built-in one clears the edits.
    mutating func save(_ look: Look, for id: String, builtIn: Look) {
        selected = id
        edits[id] = look == builtIn ? nil : look
    }

    /// What was stored, once the presets this build no longer has but knows where to
    /// send (`retired`: the removed preset's id to the id of the one that draws the
    /// same) have been folded into those.
    ///
    /// - A phone **on** a retired preset is on its target from now on, and takes with it
    ///   what it had: its saved edits become the target's, in place of any the target
    ///   had of its own; with no edits, the target is as built. Either way the widget
    ///   goes on showing what it showed, which is the rule everywhere else.
    /// - A retired preset that was **not** the chosen one hands its saved edits to the
    ///   target only when the target has none of its own and is not the chosen preset
    ///   (which would change what the widget shows). Otherwise they are dropped.
    /// - A phone that never had the preset is given back what it stored, unchanged, and
    ///   so is one that has been through this already: there is nothing left to move.
    static func retiring(
        _ retired: [String: String],
        storedID: String?,
        storedEdits: [String: Look]
    ) -> (id: String?, edits: [String: Look]) {
        var id = storedID, edits = storedEdits
        for (old, target) in retired.sorted(by: { $0.key < $1.key }) {
            let own = edits.removeValue(forKey: old)
            if id == old {
                id = target
                edits[target] = own
            } else if let own, edits[target] == nil, id != target {
                edits[target] = own
            }
        }
        return (id, edits)
    }

    /// Works out the book when the app starts.
    ///
    /// - `saved` is the look the widget is drawing with, which always wins.
    /// - `storedID` and `storedEdits` are what this build wrote last time, if it has run.
    /// - `custom` is the one custom look older builds kept, if any.
    ///
    /// `storedID` naming a preset that was since removed selects `fallback`, and what the
    /// widget shows is not kept. An older build's look that matches no preset becomes edits on `fallback`. Its
    /// spare custom look does too, unless `fallback` is the preset in use: a preset
    /// cannot be both as built and edited, and what the widget shows is kept.
    static func resolve(
        saved: Look,
        storedID: String?,
        storedEdits: [String: Look],
        custom: Look?,
        builtIn: [(id: String, look: Look)],
        fallback: String
    ) -> PresetBook {
        func original(_ id: String) -> Look? { builtIn.first { $0.id == id }?.look }

        // A preset this build no longer has: back to the first preset as built. The caller
        // sends that look to the widget, since `saved` is the removed preset's.
        if let storedID, original(storedID) == nil {
            return PresetBook(
                selected: fallback,
                edits: storedEdits.filter { original(
                    $0.key
                ) != nil && original($0.key) != $0.value }
            )
        }
        if let storedID, let own = original(storedID) {
            var book = PresetBook(
                selected: storedID,
                edits: storedEdits.filter { original(
                    $0.key
                ) != nil && original($0.key) != $0.value }
            )
            book.save(saved, for: storedID, builtIn: own)
            return book
        }
        var book = PresetBook(selected: fallback)
        if let match = builtIn.first(where: { $0.look == saved }) {
            book.selected = match.id
            if let custom, match.id != fallback, let own = original(fallback), custom != own {
                book.edits[fallback] = custom
            }
        } else if let own = original(fallback) {
            book.save(saved, for: fallback, builtIn: own)
        }
        return book
    }
}
