import Foundation

/// Whether a press and hold has opened a view's explanation. The hold ends with the
/// finger lifting on the row, which a button would take as a tap.
final class HoldMark {
    var isOpen = false
    /// When an explanation inside this one last took a hold: this one then stands down.
    var innerHeldAt: Date?

    /// An explanation inside this one took the hold this recently: both heard of the
    /// same hold, and only the inner one may open.
    static let sameHold: TimeInterval = 0.5

    /// Called a moment after a hold: whether this explanation gives way to one inside
    /// it. If it does, the mark is cleared, ready for the next hold.
    func standsDown(now: Date) -> Bool {
        guard let held = innerHeldAt, now.timeIntervalSince(held) < HoldMark.sameHold else { return false }
        innerHeldAt = nil
        isOpen = false
        return true
    }
}

/// The symbol on the round button at a tab's top right, by what the button does.
enum HeaderSymbol {
    /// "Change how this tab looks": the Trains tab's menu of looks and the Issues tab's
    /// switch between stops and a list are the same kind of button, so they carry the
    /// same symbol (the owner, 2026-12-04). Two stacked panes: a layout.
    static let look = "rectangle.grid.1x2"
    /// The Widget tab's button opens Settings.
    static let settings = "gearshape"
}

/// The outline of a check mark. Round in a list of choices; square when the check stands
/// alone in an alert or guide, or beside a section title ("Don't show this again").
enum CheckShape {
    case round, square

    func symbol(isOn: Bool) -> String {
        switch self {
        case .round: isOn ? "checkmark.circle.fill" : "circle"
        case .square: isOn ? "checkmark.square.fill" : "square"
        }
    }
}

/// The lines an explanation shows of what an option does to the widget.
enum EffectLines {
    /// The lines worth drawing: none of them empty. `nil` when nothing is left, and the
    /// explanation then has no preview at all.
    static func shown(_ lines: [AttributedString]?) -> [AttributedString]? {
        guard let lines = lines?.filter(
            { !$0.characters.isEmpty }
        ), !lines.isEmpty else { return nil }
        return lines
    }

    /// What VoiceOver says for the preview.
    static func spoken(_ lines: [AttributedString]) -> String {
        "Preview: " + lines.map { String($0.characters) }.joined(separator: ". ")
    }
}

/// The side-to-side travel of `Shake`: three swings there and back for each shake, and
/// at rest again at every whole number of shakes.
enum ShakeMath {
    static func offset(shakes: CGFloat, distance: CGFloat) -> CGFloat {
        distance * sin(shakes * .pi * 6)
    }
}

/// What a switch and a section that folds say for themselves to VoiceOver.
enum RowWords {
    static func switchValue(isOn: Bool) -> String { isOn ? "On" : "Off" }
    static func foldValue(isOpen: Bool) -> String { isOpen ? "Expanded" : "Collapsed" }
}

/// When a slider hands its value on (stored, drawn with).
enum SliderApply: Equatable, Sendable {
    /// At every stop the finger crosses, as the system's slider does: the default
    /// (the owner, 2026-12-13: "since this is Apple's default behavior, we'll also make
    /// it FolledoUI's default behavior with a param that applies it at the end").
    case whileDragging
    /// Only when the finger lifts: for a value that is costly to apply (the header
    /// blur, which rebuilds every header's blurs).
    case onRelease
}

/// A slider's value while a finger has it. The knob and the value shown follow the
/// finger at once. The value is handed on at every stop by default; with `onRelease`
/// it waits until the drag ends (the owner, 2026-12-12: "have the update wait until the
/// slider has been set before making any changes", for the header blur). A change with
/// no drag under way (a tap on the track, VoiceOver's increment) is handed on at once.
// TODO: iOS-65 FolledoUI's slider applies as it moves by default, as the system's does (2026-12-13); apply-on-release is a parameter.
struct SliderDraft: Equatable, Sendable {
    /// What the knob and the value's text show.
    private(set) var shown: Double
    /// A finger has the knob.
    private(set) var isDragging = false
    /// When the value is handed on.
    var applies = SliderApply.whileDragging

    init(_ value: Double, applies: SliderApply = .whileDragging) {
        shown = value
        self.applies = applies
    }

    /// The slider moved to `value`. Returns the value to hand on now, or `nil` while
    /// a drag that hands on only at its end goes on.
    mutating func moved(to value: Double) -> Double? {
        shown = value
        return isDragging && applies == .onRelease ? nil : value
    }

    /// A drag began or ended. Ending a drag that hands on at its end, it returns the
    /// value to hand on; one that hands on as it moves has nothing left to give.
    mutating func dragging(_ dragging: Bool) -> Double? {
        let ended = isDragging && !dragging
        isDragging = dragging
        return ended && applies == .onRelease ? shown : nil
    }

    /// The value was changed from outside (Restore defaults): the knob follows, unless
    /// a finger has it.
    mutating func follow(_ stored: Double) {
        if !isDragging { shown = stored }
    }
}

/// The stops of a stepped slider. The system's slider is run on whole numbers, one a
/// stop, and never on the values themselves: a range and a step that are decimal
/// fractions do not divide evenly as binary numbers (0.15 to 0.70 by 0.05 is 10.99…
/// steps), and the slider then stops one short of its upper end (the owner, 2026-12-12:
/// "I cant put it all the way to the right, theres a small gap").
// TODO: iOS-65 FolledoUI's stepped slider counts its stops in whole numbers, so both ends are always reachable; this is its default slider.
struct SliderSteps: Equatable, Sendable {
    let range: ClosedRange<Double>
    let step: Double

    /// How many steps lie between the two ends: at least one.
    var count: Int {
        guard step > 0 else { return 1 }
        return max(1, Int(((range.upperBound - range.lowerBound) / step).rounded()))
    }

    /// What the system's slider runs over: one whole number a stop.
    var indices: ClosedRange<Double> { 0...Double(count) }

    /// The value at stop `index`, counted from the lower end. The last stop is the
    /// upper end exactly; a stop off either end is that end.
    func value(at index: Double) -> Double {
        let stop = min(max(index.rounded(), 0), Double(count))
        if stop >= Double(count) { return range.upperBound }
        return ((range.lowerBound + stop * step) * 1_000_000).rounded() / 1_000_000
    }

    /// The stop nearest to `value`.
    func index(of value: Double) -> Double {
        guard step > 0, value.isFinite else { return 0 }
        return min(max(((value - range.lowerBound) / step).rounded(), 0), Double(count))
    }
}

// TODO: iOS-65 A FolledoUI slider row may mark stops with a word under the track (PathGlance's Header blur marks Apple's look, 2026-12-15).
/// A word under a slider's track at one of its stops: "Apple's look" at the Header
/// blur's middle stop (the owner, 2026-12-15).
struct SliderMark: Equatable, Sendable {
    /// The value the mark stands under.
    var value: Double
    /// What it says.
    var word: String

    /// How far in from each end of the slider's frame the knob's centre stands at the
    /// first and the last stop: half the system's knob (iOS 26, measured in a simulator
    /// picture of Settings › Header, 2026-12-15).
    static let knobInset: CGFloat = 19

    /// Where the mark stands across a slider `width` points wide with these stops: the
    /// knob's centre when the slider is at the mark's value.
    func x(width: CGFloat, steps: SliderSteps) -> CGFloat {
        let inset = min(SliderMark.knobInset, width / 2)
        let fraction = CGFloat(steps.index(of: value) / Double(steps.count))
        return inset + fraction * (width - 2 * inset)
    }
}

/// The way back under a slider: a row that puts the slider at its default, with nothing
/// to do while it is there already.
// TODO: iOS-65 A FolledoUI slider row's built-in reset action; its words come from the package in every language ("Reset to default"), or from the caller.
struct SliderReset: Equatable, Sendable {
    /// "Reset to default".
    var title: String
    /// Where it puts the slider.
    var value: Double
    var identifier = "sliderReset"

    /// Whether there is anything to reset while the slider shows `shown`, in a slider
    /// of these stops: not when it stands on the default's own stop.
    func isNeeded(shown: Double, steps: SliderSteps) -> Bool {
        steps.index(of: shown) != steps.index(of: value)
    }
}
