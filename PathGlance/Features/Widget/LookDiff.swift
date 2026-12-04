import SwiftUI
import Combine

/// What changed between two lines of widget text, word by word. The previews use it to
/// show a change as it happens, and the long-press explanations to show what an option does.
enum TextDiff {
    enum Kind: Hashable, Sendable {
        case same, added, removed
    }

    struct Token: Hashable, Sendable {
        var text: String
        var kind: Kind
    }

    /// What an option adds, and what it takes away.
    static let addedColor = Color.green
    static let removedColor = Color.red

    /// `text` cut into the pieces a reader sees as one thing: a time ("9:20", ":40",
    /// "9:20→9:43"), a word, a number. Everything else is a piece on its own.
    static func tokens(_ text: String) -> [String] {
        var result: [String] = []
        var word = ""
        for character in text {
            if character.isLetter || character.isNumber || character == ":" || character == "→" {
                word.append(character)
            } else {
                if !word.isEmpty { result.append(word); word = "" }
                result.append(String(character))
            }
        }
        if !word.isEmpty { result.append(word) }
        return result
    }

    /// Both texts as one run of pieces: what only `old` had is `removed`, what only `new`
    /// has is `added`, and the rest is `same`, in reading order.
    static func diff(from old: String, to new: String) -> [Token] {
        let a = tokens(old), b = tokens(new)
        // Longest common run of pieces, worked back from the ends.
        var length = Array(repeating: Array(repeating: 0, count: b.count + 1), count: a.count + 1)
        for i in stride(from: a.count - 1, through: 0, by: -1) {
            for j in stride(from: b.count - 1, through: 0, by: -1) {
                length[i][j] = a[i] == b[j] ? length[i + 1][j + 1] + 1 : max(length[i + 1][j], length[i][j + 1])
            }
        }
        var result: [Token] = []
        var i = 0, j = 0
        while i < a.count, j < b.count {
            if a[i] == b[j] {
                result.append(Token(text: a[i], kind: .same)); i += 1; j += 1
            } else if length[i + 1][j] >= length[i][j + 1] {
                result.append(Token(text: a[i], kind: .removed)); i += 1
            } else {
                result.append(Token(text: b[j], kind: .added)); j += 1
            }
        }
        result += a[i...].map { Token(text: $0, kind: .removed) }
        result += b[j...].map { Token(text: $0, kind: .added) }
        return result
    }

    /// Whether going from `old` to `new` takes anything away that a reader would miss.
    static func removesText(from old: String, to new: String) -> Bool {
        diff(from: old, to: new).contains { $0.kind == .removed && !$0.text.allSatisfy(\.isWhitespace) }
    }

    /// `text` with the pieces `other` does not have in `color`.
    static func attributed(_ text: String, comparedTo other: String, color: Color) -> AttributedString {
        var result = AttributedString()
        for token in diff(from: other, to: text) where token.kind != .removed {
            var piece = AttributedString(token.text)
            if token.kind == .added { piece.foregroundColor = color }
            result += piece
        }
        return result
    }

    /// Both texts in one line: what goes is red and struck through, what comes is green.
    static func merged(from old: String, to new: String) -> AttributedString {
        var result = AttributedString()
        for token in diff(from: old, to: new) {
            var piece = AttributedString(token.text)
            switch token.kind {
            case .same: break
            case .added: piece.foregroundColor = addedColor
            case .removed:
                piece.foregroundColor = removedColor
                piece.strikethroughStyle = .single
            }
            result += piece
        }
        return result
    }

    /// A merged line read the other way: what was green is red and struck through, and
    /// what was red is green.
    static func reversed(_ line: AttributedString) -> AttributedString {
        var result = AttributedString()
        for run in line.runs {
            var piece = AttributedString(line[run.range].characters)
            if run.strikethroughStyle != nil {
                piece.foregroundColor = addedColor
            } else if run.foregroundColor != nil {
                piece.foregroundColor = removedColor
                piece.strikethroughStyle = .single
            }
            result += piece
        }
        return result
    }

    /// Lines paired up by position, each merged. A line only one side has is all red or all green.
    static func merged(from old: [String], to new: [String]) -> [AttributedString] {
        (0..<max(old.count, new.count)).map { index in
            merged(from: index < old.count ? old[index] : "", to: index < new.count ? new[index] : "")
        }
    }
}

/// Walks a preview from one look to the next so the change can be seen: what goes turns
/// red first, then the new look arrives with what it added in green, then the colors settle.
@MainActor
final class LookChange<Look: Equatable>: ObservableObject {
    enum Phase: Equatable {
        case idle
        /// Still drawing the old look; `next` is on its way.
        case removing(next: Look)
        /// Drawing the new look; `previous` is what it replaced.
        case inserting(previous: Look)
    }

    /// The look the preview draws. It trails the look it is given while a change is shown.
    @Published private(set) var shown: Look
    @Published private(set) var phase = Phase.idle
    private var task: Task<Void, Never>?

    init(_ look: Look) {
        shown = look
    }

    /// `removes` says whether anything is lost on the way; if not, the red step is skipped.
    /// `restyles` says the change redraws the text instead of adding or removing words (a
    /// font, a size, bold, compact text): the old look then fades into the new one with no
    /// colors, since every word would light up and fight the change of shape.
    /// With `animated` off (Reduce Motion) the new look is simply drawn.
    func move(to new: Look, animated: Bool, restyles: Bool = false, removes: (Look, Look) -> Bool) {
        task?.cancel()
        let old = shown
        guard old != new else { phase = .idle; return }
        guard animated else {
            shown = new
            phase = .idle
            return
        }
        if restyles {
            withAnimation(PreviewMotion.swap) {
                shown = new
                phase = .idle
            }
            return
        }
        let loses = removes(old, new)
        task = Task { [weak self] in
            if loses {
                withAnimation(PreviewMotion.tint) { self?.phase = .removing(next: new) }
                try? await Task.sleep(for: .milliseconds(PreviewMotion.removingHold))
                if Task.isCancelled { return }
            }
            withAnimation(PreviewMotion.swap) {
                self?.shown = new
                self?.phase = .inserting(previous: old)
            }
            try? await Task.sleep(for: .milliseconds(PreviewMotion.insertedHold))
            if Task.isCancelled { return }
            withAnimation(PreviewMotion.tint) { self?.phase = .idle }
        }
    }
}

/// The one set of timings every preview uses for every change, on all three shapes.
///
/// A preview changes in three ways, all on the one quick ease (`swap`):
/// - a color comes or goes on words that stay where they are (`tint`);
/// - a row or a word is added or taken away (the Rectangle's station row, a second or
///   third line, the Round's station; AM and PM, units, an arrival, a ride time, a
///   train, the station on Inline, a warning sign): the drawing stays the same view,
///   the new part fades in and what is beside or under it slides to make room. On the
///   Rectangle and Inline a line is drawn for this as separate parts (`LineParts`,
///   `SlidingFit`; since 2026-12-04);
/// - a change of typeface, size or weight (`styleKey` changes): the old drawing fades
///   out as the new one fades in.
///
/// Sliding the words of a line was first tried on 2026-12-03 with
/// `contentTransition(.interpolate)` and taken back: a line is the first of several
/// candidates that fits, and when the change picked another candidate the two were
/// drawn over each other half way. The parts are one view whatever fits, so they move.
enum PreviewMotion {
    /// How long one change takes, in seconds.
    static let duration: Double = Theme.Motion.shortest
    /// One look turning into the next.
    static var swap: Animation { .easeInOut(duration: duration * slowdown) }
    /// Red or green arriving on words, or leaving them.
    static let tint: Animation = .easeInOut(duration: Theme.Motion.shortest)
    /// Debug builds only: `-motionScale 8` runs the change eight times slower, so a
    /// screenshot can catch it half way.
    static var slowdown: Double {
        #if DEBUG
        let scale = UserDefaults.standard.double(forKey: "motionScale")
        return scale > 0 ? scale : 1
        #else
        return 1
        #endif
    }
    /// How long what is about to go stays red, in milliseconds.
    static let removingHold = 380
    /// How long what arrived stays green.
    static let insertedHold = 800
}

/// A look that can say whether a change to it only redraws the same words.
protocol PreviewLook: Hashable {
    /// Whether going from `old` to this look changes how the text is drawn (its font,
    /// size, weight or spacing) and not only which words it has.
    func restyles(from old: Self) -> Bool
    /// Everything about the look that cannot change in place. While it stays the same
    /// a preview animates where it stands; when it changes, one drawing fades into the next.
    var styleKey: AnyHashable { get }
}

extension WidgetLook: PreviewLook {
    func restyles(from old: WidgetLook) -> Bool {
        font != old.font || style.density != old.style.density || style.boldStations != old.style.boldStations
            || style.boldTimes != old.style.boldTimes || style.isCompact != old.style.isCompact
    }
}

extension WidgetLook {
    /// Rows and words come and go in place, each line being drawn as parts that slide
    /// (`LineParts`). Only what changes the shape of every letter fades one drawing
    /// into the next: the typeface, its size and its weights.
    var styleKey: AnyHashable {
        AnyHashable([font.rawValue, style.density.rawValue, "\(style.boldStations)", "\(style.boldTimes)"])
    }
}

extension RoundLook {
    /// The circle's pieces are separate rows, so all but the typeface changes in place.
    var styleKey: AnyHashable { AnyHashable([font.rawValue, density.rawValue, "\(boldStations)", "\(boldTimes)"]) }
}

extension InlineLook {
    /// One line in the system's font, drawn as parts that slide: nothing about an
    /// Inline look redraws every letter, so no change fades the whole line.
    var styleKey: AnyHashable { AnyHashable(0) }
}

extension RoundLook: PreviewLook {
    func restyles(from old: RoundLook) -> Bool {
        font != old.font || density != old.density || boldStations != old.boldStations || boldTimes != old.boldTimes
            || showsCircle != old.showsCircle
    }
}

extension InlineLook: PreviewLook {
    func restyles(from old: InlineLook) -> Bool {
        isCompact != old.isCompact
    }
}

extension View {
    /// Draws a preview so that a change of `key` (a look's `styleKey`) fades the old
    /// drawing into the new one. Any other change is made in place and animated there.
    /// Both run with whatever animation the change was made in (`PreviewMotion.swap`),
    /// so it is the same on every shape.
    func swapsOnChange<Look: Hashable>(of look: Look) -> some View {
        ZStack {
            self
                .id(look)
                .transition(.opacity)
        }
    }
}

/// What every mark in a widget means, all at once in one grey banner. Its X puts the
/// whole legend away for good. Pressing and holding one entry's text explains that mark
/// at more length.
struct LegendBanner: View {
    let items: [IssueBannerItem]
    /// The longer explanation of one entry, shown when its text is pressed and held.
    var tips: (IssueBannerItem) -> [String] = { _ in [] }
    let dismiss: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(items) { item in
                    // The symbol sits midway between the entry's two lines, in the text's
                    // own color: it is the mark itself, as the widget draws it.
                    HStack(alignment: .center, spacing: Theme.Spacing.md) {
                        Image(systemName: item.symbol)
                            .font(.body.weight(.semibold))
                            .foregroundStyle(.primary)
                            .frame(width: 24)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.title)
                                .font(.subheadline.weight(.bold))
                            Text(item.subtitle)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        // Each mark explains itself; the banner around it explains the legend.
                        .infoPopover(item.title, tips: tips(item), effect: nil)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier(item.id)
                }
            }
            .padding(.leading, Theme.Spacing.md)
            .padding(.vertical, 10)

            Button(action: dismiss) {
                Image(systemName: "xmark")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 40, height: 40)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close the legend")
            .accessibilityIdentifier("widgetLegendDismiss")
        }
        .background(Color.gray.opacity(0.14), in: .rect(cornerRadius: Theme.Radius.banner))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.Radius.banner)
                .strokeBorder(Color.gray.opacity(0.45), lineWidth: 1)
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("widgetLegend")
    }
}
