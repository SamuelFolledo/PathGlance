import SwiftUI

/// One piece of a line of widget text that can move by itself: a time, a unit, AM or
/// PM, an arrow, a comma, a name. The app's previews draw a line as its parts side by
/// side, so that when a setting adds or removes one, the parts to its right slide to
/// make room and the new one fades in, instead of the whole line fading into the next
/// (the owner, 2026-12-03).
///
/// The widgets themselves never draw parts: they draw the line as one text, and which
/// line fits is decided by that one text, in the previews too (`SlidingFit`).
struct LinePart: Identifiable, Hashable, Sendable {
    /// What the part says, without the space before it, and which of the line's parts
    /// saying the same it is: "9:20#0", ",#1". A part that is in the line before and
    /// after a change has the same id on both sides, so it is the same view and slides.
    let id: String
    /// The part with the space that stands before it in the line: " 9:40".
    let text: String
    /// Where its first character that is not a space is in the line, in characters.
    let offset: Int
}

enum LineParts {
    /// The letters that are a unit when they follow a number directly: "4m", "1h", and
    /// (never written without a space today) "4min", "1hr". They are parts of their own,
    /// so turning units off slides the numbers together.
    static let units: Set<String> = ["m", "h", "min", "hr"]

    /// `text` cut into its parts, in order. Joined, their texts spell `text` exactly.
    ///
    /// A run of letters, digits and colons is one part ("9:20", ":40", "33rd", "PM"),
    /// except that a unit straight after a number is its own ("4" and "m"). Every other
    /// character that is not a space is a part alone (",", "→", "·", "+"). A space
    /// belongs to the part after it. The first `nameLength` characters are one part,
    /// whatever they hold: the line's name.
    static func parts(_ text: String, nameLength: Int = 0) -> [LinePart] {
        var pieces: [(text: String, offset: Int)] = []
        var space = ""
        var word = ""
        var wordStart = 0

        func isWordCharacter(_ character: Character) -> Bool {
            character.isLetter || character.isNumber || character == ":"
        }
        func add(_ piece: String, at offset: Int) {
            pieces.append((space + piece, offset))
            space = ""
        }
        func closeWord() {
            guard !word.isEmpty else { return }
            // "4m": the number, then its unit.
            let digits = word.prefix { $0.isNumber }
            let rest = word.dropFirst(digits.count)
            if !digits.isEmpty, units.contains(String(rest)) {
                add(String(digits), at: wordStart)
                add(String(rest), at: wordStart + digits.count)
            } else {
                add(word, at: wordStart)
            }
            word = ""
        }

        let characters = Array(text)
        var index = 0
        let name = min(max(nameLength, 0), characters.count)
        if name > 0 {
            add(String(characters[..<name]), at: 0)
            index = name
        }
        while index < characters.count {
            let character = characters[index]
            if isWordCharacter(character) {
                if word.isEmpty { wordStart = index }
                word.append(character)
            } else {
                closeWord()
                if character.isWhitespace { space.append(character) } else { add(String(character), at: index) }
            }
            index += 1
        }
        closeWord()
        // A space at the very end has no part after it: it stays with the last one.
        if !space.isEmpty, let last = pieces.popLast() { pieces.append((last.text + space, last.offset)) }

        var seen: [String: Int] = [:]
        return pieces.map { piece in
            let core = piece.text.trimmingCharacters(in: .whitespaces)
            let count = seen[core, default: 0]
            seen[core] = count + 1
            return LinePart(id: "\(core)#\(count)", text: piece.text, offset: piece.offset)
        }
    }

    /// The color of each character of `styled`, in order: what the preview's red and
    /// green lay over the words a change takes away or adds. `nil` where it has none.
    static func colors(of styled: AttributedString) -> [Color?] {
        var colors: [Color?] = []
        for run in styled.runs {
            colors += Array(repeating: run.swiftUI.foregroundColor, count: styled[run.range].characters.count)
        }
        return colors
    }

    /// One id for each row of a block of lines, the same before and after a change for
    /// the rows that stay: the line's own name, and a number for each row on which the
    /// line above carries on.
    static func rowIDs(_ rows: [(name: String, continues: Bool)]) -> [String] {
        var ids: [String] = []
        var seen: [String: Int] = [:]
        for row in rows {
            let count = seen[row.name, default: 0]
            seen[row.name] = count + 1
            ids.append(count == 0 && !row.continues ? row.name : "\(row.name)+\(count)")
        }
        return ids
    }
}

/// Lays a line's parts side by side in exactly the room the line takes as one text.
///
/// The first subview is the line as the widget draws it, one text, unseen: it gives the
/// row its size and its baseline. The others are the parts. Each part measured alone
/// is a hair wider than it is inside the one text (every text is rounded up to a whole
/// pixel, and a comma no longer tucks under the digit before it), a point or two over
/// a line; that surplus is taken back from each part in proportion, so the last part
/// ends where the one text ends and none is more than a fraction of a point from where
/// the widget draws it.
struct PartsRowLayout: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        subviews.first?.sizeThatFits(.unspecified) ?? .zero
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let whole = subviews.first else { return }
        whole.place(at: bounds.origin, proposal: .unspecified)
        let baseline = whole.dimensions(in: .unspecified)[.firstTextBaseline]
        let parts = subviews.dropFirst()
        let widths = parts.map { $0.sizeThatFits(.unspecified).width }
        let scale = PartsRowLayout.scale(widths: widths, room: whole.sizeThatFits(.unspecified).width)
        var x = bounds.minX
        for (part, width) in zip(parts, widths) {
            let rise = part.dimensions(in: .unspecified)[.firstTextBaseline]
            part.place(at: CGPoint(x: x, y: bounds.minY + baseline - rise), proposal: .unspecified)
            x += width * scale
        }
    }

    /// What each part's width is multiplied by to find where the next one starts, so
    /// that together they take `room`. Never far from 1; 1 when there is nothing to fit.
    static func scale(widths: [CGFloat], room: CGFloat) -> CGFloat {
        let sum = widths.reduce(0, +)
        return sum > 0 && room > 0 ? room / sum : 1
    }
}

/// Says which of the candidates a `ViewThatFits` chose, so the preview can draw that
/// one as parts over it.
struct FittedChoiceKey: PreferenceKey {
    static let defaultValue: Int? = nil
    static func reduce(value: inout Int?, nextValue: () -> Int?) {
        value = nextValue() ?? value
    }
}

/// Draws what `chooser` chose as separate parts laid over it, for the app's previews.
///
/// `chooser` is the widget's own drawing: a `ViewThatFits` whose candidates each say
/// which one they are (`FittedChoiceKey`). It keeps deciding what fits, exactly as on
/// the lock screen, and keeps its size, but is not seen; `parts` draws the candidate it
/// chose over it. Because the parts are the same views before and after a change, they
/// slide, where two candidates of a `ViewThatFits` can only be swapped (drawn over each
/// other half way, which is what the first attempt at this did on 2026-12-03).
///
/// The widgets never use it, and neither does a preview under Reduce Motion: they draw
/// the `ViewThatFits` alone. A chooser that reports nothing is shown as it is: text
/// shrunk because not even one train fits.
struct SlidingFit<Chooser: View, Parts: View>: View {
    /// How a change of what fits is animated.
    let animation: Animation
    var alignment: Alignment = .topLeading
    @ViewBuilder let chooser: Chooser
    @ViewBuilder let parts: (Int) -> Parts
    @State private var choice: Int?

    var body: some View {
        chooser
            .opacity(choice == nil ? 1 : 0)
            .overlay(alignment: alignment) {
                if let choice {
                    parts(choice)
                        .fixedSize()
                }
            }
            .onPreferenceChange(FittedChoiceKey.self) { [choice = $choice] in choice.wrappedValue = $0 }
            // A change that makes another candidate fit: the trains that stay slide,
            // the ones that leave fade out.
            .animation(animation, value: choice)
    }
}
