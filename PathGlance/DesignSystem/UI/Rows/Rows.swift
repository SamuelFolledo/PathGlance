import SwiftUI

extension View {
    /// Explains this when it is pressed and held: a small popover with a title and one tip
    /// per line. Used in place of grey footnotes under sections. VoiceOver reads the tips
    /// as the hint.
    func infoPopover(_ title: String, _ tips: String...) -> some View {
        modifier(InfoPopoverModifier(title: title, tips: tips, effect: nil))
    }

    /// The same, with a picture of what the thing does: lines of text in which what it
    /// adds is green and what it takes away is red. `effect` is worked out when the
    /// popover opens, from how things stand then.
    func infoPopover(
        _ title: String,
        tips: [String],
        effect: (() -> [AttributedString])?
    ) -> some View {
        modifier(InfoPopoverModifier(title: title, tips: tips, effect: effect))
    }
}

private struct InfoPopoverModifier: ViewModifier {
    let title: String
    let tips: [String]
    let effect: (() -> [AttributedString])?
    @State private var isShowing = false
    @State private var hold = HoldMark()
    /// How long an explanation waits to hear that one inside it took the hold: too short
    /// to notice, long enough for both to have heard of the hold.
    static let standDownWait: TimeInterval = 0.08
    /// The mark of an explanation this one sits inside, if any: a legend entry in the legend.
    @Environment(\.holdMark) private var outer

    func body(content: Content) -> some View {
        content
            // The hold opened the popover: the lift that ends it is not a tap on the row.
            .environment(\.holdMark, hold)
            .contentShape(.rect)
            // Recognized alongside the row's own tap, not after it. Most rows are buttons,
            // and a hold that waits for the button to give up only fires once the finger
            // moves. (usualspots met the same thing and does the same.)
            .simultaneousGesture(
                LongPressGesture(minimumDuration: 0.35).onEnded { _ in
                    guard !isShowing else { return }
                    // Marked at once, not on the next redraw: the lift can come before it.
                    hold.isOpen = true
                    // One hold reaches every explanation under the finger, and each hears of
                    // it in its own moment, in no set order. The innermost says so here; the
                    // one around it looks a little later and, finding that, stands down: two
                    // popovers cannot open at once. (Looking one run-loop turn later, as first
                    // built, was too soon whenever the outer one heard first: holding a legend
                    // entry opened the legend's own explanation. Found 2026-12-03. Watching
                    // for the finger landing instead, with `updating`, stopped every drag that
                    // began on an explained view, the preset strip and the sheets among them.)
                    outer?.innerHeldAt = Date()
                    DispatchQueue.main.asyncAfter(
                        deadline: .now() + InfoPopoverModifier.standDownWait
                    ) {
                        if hold.standsDown(now: Date()) { return }
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        isShowing = true
                    }
                }
            )
            .onChange(of: isShowing) { _, showing in
                // Closed again: a tap from now on is a tap.
                if !showing { hold.isOpen = false }
            }
            .popover(isPresented: $isShowing) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(title)
                        .font(.headline)
                    if let lines = EffectLines.shown(effect?()) {
                        EffectPreview(lines: lines)
                    }
                    ForEach(tips, id: \.self) { tip in
                        Text(tip)
                            .font(.callout)
                    }
                }
                // One width, set before the height is asked for. With a range of widths
                // the popover took its height from the text unwrapped and then wrapped
                // it into less room: the title and the last line were cut off.
                .frame(width: 288, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, Theme.Spacing.contentSide)
                // More above and below than at the sides: the popover's corners are
                // round enough to crowd a first or last line set any closer.
                .padding(.vertical, Theme.Spacing.popoverEnds)
                .presentationCompactAdaptation(.popover)
            }
            .accessibilityHint(tips.joined(separator: " "))
            .accessibilityAction(named: "More information") { isShowing = true }
    }
}

extension EnvironmentValues {
    /// The mark of the nearest view above that explains itself on a press and hold.
    @Entry var holdMark: HoldMark?
    /// The row these rows belong to (a radio or a check above them, set in) is off: they
    /// draw greyed, **each keeping its own on or off**, and a tap does not change them.
    /// A press and hold still explains them. The name is UsualSpots' (`\.isSectionOff`),
    /// for the move to FolledoUI.
    @Entry var isSectionOff = false
    /// Set where rows under an off parent may still be used: what a tap on one does
    /// first, turning the parent on. `nil`: such rows are disabled.
    @Entry var turnsSectionOn: SectionTurnOn?
}

/// What turns a parent row on, handed down to the rows under it (`dependent(on:turningOn:)`).
final class SectionTurnOn {
    let run: () -> Void
    init(_ run: @escaping () -> Void) { self.run = run }
}

// TODO: iOS-65 This rule will also be transferred and become default behavior in FolledoUI
/// What a radio or a check row under a parent row does (the owner, 2026-12-10): obvious
/// and clear behaviour for options that only mean something while the option above them
/// is chosen.
///
/// - The parent on: the row is as any other.
/// - The parent off: the row looks disabled and a tap changes nothing, but a press and
///   hold still explains it. What it is set to is kept, and ignored while the parent is off.
/// - The parent off, with the parent's turn-on handed down (`turningOn`): the row does not
///   look disabled, and a tap turns the parent on (a radio parent is chosen, so the one
///   chosen before is not) and then this row on, if it was off.
enum DependentRule {
    enum Tap: Equatable {
        /// The row's own action.
        case own
        /// Nothing: the row is disabled.
        case ignored
        /// The parent is turned on first, then the row's own action if the row was off.
        case parentFirst
    }

    static func tap(sectionOff: Bool, canTurnSectionOn: Bool) -> Tap {
        guard sectionOff else { return .own }
        return canTurnSectionOn ? .parentFirst : .ignored
    }

    /// Whether the row draws as disabled.
    static func looksDisabled(sectionOff: Bool, canTurnSectionOn: Bool) -> Bool {
        sectionOff && !canTurnSectionOn
    }

    /// Whether the row's own action runs after the parent was turned on: only to turn
    /// it on, never off.
    static func runsOwnAfterParent(rowIsOn: Bool) -> Bool { !rowIsOn }
}

extension View {
    // TODO: iOS-65 This rule will also be transferred and become default behavior in FolledoUI
    /// Rows that belong to the row above them: set in under it, and disabled while it is
    /// off (`DependentRule`). `turningOn`, when given, lets them be used anyway: a tap
    /// turns the parent on first. Rows under rows under a parent are off when either is.
    func dependent(on parentIsOn: Bool, turningOn: (() -> Void)? = nil) -> some View {
        modifier(DependentRows(parentIsOn: parentIsOn, turningOn: turningOn))
    }
}

/// How far a dependent row sits in under its parent: the width of a row's mark and the
/// gap after it, so its own mark lines up with the parent's label.
enum DependentRowMetrics {
    static let indent: CGFloat = 34
}

private struct DependentRows: ViewModifier {
    let parentIsOn: Bool
    let turningOn: (() -> Void)?
    @Environment(\.isSectionOff) private var outerOff
    @Environment(\.turnsSectionOn) private var outerTurn

    func body(content: Content) -> some View {
        content
            .padding(.leading, DependentRowMetrics.indent)
            .environment(\.isSectionOff, outerOff || !parentIsOn)
            .environment(\.turnsSectionOn, combinedTurn)
    }

    /// What turns on everything above these rows that is off, outermost first. `nil`
    /// when one of them cannot be turned on from here.
    private var combinedTurn: SectionTurnOn? {
        var steps: [SectionTurnOn] = []
        if outerOff {
            guard let outerTurn else { return nil }
            steps.append(outerTurn)
        }
        if !parentIsOn {
            guard let turningOn else { return nil }
            steps.append(SectionTurnOn(turningOn))
        }
        return steps.isEmpty ? nil : SectionTurnOn { steps.forEach { $0.run() } }
    }
}

/// A plain button that does nothing while its own explanation is open, so that pressing
/// and holding a row explains it without also doing what a tap does.
struct HoldSafeButton<Label: View>: View {
    let action: () -> Void
    @ViewBuilder let label: Label
    @Environment(\.holdMark) private var hold

    var body: some View {
        Button {
            if hold?.isOpen != true { action() }
        } label: {
            label
        }
    }
}

/// What an option does to the widget, on a strip of stand-in lock screen: green for what
/// it adds, red and struck through for what it takes away.
private struct EffectPreview: View {
    let lines: [AttributedString]

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                Text(line)
                    .font(.system(size: 15, weight: .medium).monospacedDigit())
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
            }
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, Theme.Spacing.compactRow)
        .background(
            LinearGradient(
                colors: [Color(
                    red: 0.10,
                    green: 0.14,
                    blue: 0.28
                ), Color(red: 0.04, green: 0.05, blue: 0.12)],
                startPoint: .top,
                endPoint: .bottom
            ),
            in: .rect(cornerRadius: 12)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(EffectLines.spoken(lines))
        .accessibilityIdentifier("effectPreview")
    }
}

/// The one row every choice in a sheet is made of: a mark, a label, a hairline under it.
/// `RadioRow` and `CheckRow` only differ in the mark, so every list of choices looks alike.
private struct ChoiceRow<Label: View>: View {
    /// The mark when the row is chosen, and the empty outline when it is not.
    let onSymbol: String
    let offSymbol: String
    let isOn: Bool
    let action: () -> Void
    @ViewBuilder let label: Label
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isSectionOff) private var sectionOff
    @Environment(\.turnsSectionOn) private var turnsSectionOn

    private var looksDisabled: Bool {
        DependentRule.looksDisabled(sectionOff: sectionOff, canTurnSectionOn: turnsSectionOn != nil)
    }

    /// A tap, by `DependentRule`: the row's own action, nothing, or the parent first.
    private func tap() {
        switch DependentRule.tap(sectionOff: sectionOff, canTurnSectionOn: turnsSectionOn != nil) {
        case .own: action()
        case .ignored: break
        case .parentFirst:
            turnsSectionOn?.run()
            if DependentRule.runsOwnAfterParent(rowIsOn: isOn) { action() }
        }
    }

    var body: some View {
        HoldSafeButton(action: tap) {
            HStack(spacing: 12) {
                // The mark fills in from its middle and empties the same way, instead
                // of one symbol being swapped for the other.
                ZStack {
                    Image(systemName: offSymbol)
                        .foregroundStyle(.secondary)
                        .opacity(isOn ? 0 : 1)
                    Image(systemName: onSymbol)
                        .foregroundStyle(.tint)
                        .scaleEffect(isOn ? 1 : 0.4)
                        .opacity(isOn ? 1 : 0)
                }
                .font(.title3)
                .animation(reduceMotion ? nil : Theme.Motion.mark, value: isOn)
                .accessibilityHidden(true)
                label
                Spacer(minLength: 0)
            }
            .padding(.vertical, Theme.Spacing.row)
            // Greyed as a disabled control is, but not `.disabled`: a press and hold
            // must still explain the row.
            .opacity(looksDisabled ? 0.4 : 1)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottom) { Divider() }
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityHint(looksDisabled ? "Unavailable while the option above is off" : "")
    }
}

/// One of several: the picked option carries the filled mark.
struct RadioRow<Label: View>: View {
    let isSelected: Bool
    let action: () -> Void
    @ViewBuilder let label: Label

    var body: some View {
        ChoiceRow(
            onSymbol: "largecircle.fill.circle",
            offSymbol: "circle",
            isOn: isSelected,
            action: action
        ) { label }
    }
}

/// Any number of several: a check mark that toggles.
struct CheckRow<Label: View>: View {
    let isOn: Bool
    var shape: CheckShape = .round
    let action: () -> Void
    @ViewBuilder let label: Label

    var body: some View {
        ChoiceRow(
            onSymbol: shape.symbol(isOn: true),
            offSymbol: shape.symbol(isOn: false),
            isOn: isOn,
            action: action
        ) { label }
    }
}

/// A row that does something, with what it is set to (or what a tap will do) on a
/// second line under its title. Text that would otherwise be a row of its own goes here.
struct DetailRow: View {
    let title: String
    var detail: String = ""
    /// Shown at the end. `nil` when the row has nothing to do.
    var symbol: String? = "chevron.right"
    let action: () -> Void

    var body: some View {
        HoldSafeButton(action: action) {
            HStack(spacing: Theme.Spacing.md) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .foregroundStyle(.primary)
                    if !detail.isEmpty {
                        Text(detail)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if let symbol {
                    Image(systemName: symbol)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                }
            }
            .padding(.vertical, Theme.Spacing.row)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

/// A row that opens a sheet or popup: title, current value, and a chevron pointing right.
struct OpenRow: View {
    let title: String
    var value: String = ""
    let action: () -> Void

    var body: some View {
        HoldSafeButton(action: action) {
            HStack {
                Text(title)
                    .foregroundStyle(.primary)
                Spacer()
                Text(value)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

/// A tab's name, small and centered like "From Journal Square" on Trains, with room for
/// one round button at the right.
struct TabTitle<Accessory: View>: View {
    let title: String
    @ViewBuilder let accessory: Accessory

    var body: some View {
        Text(title)
            .font(.title3.weight(.bold))
            .accessibilityAddTraits(.isHeader)
            .frame(maxWidth: .infinity)
            .frame(minHeight: Theme.Size.roundButton)
            .overlay(alignment: .trailing) { accessory }
            .padding(.horizontal, Theme.Spacing.contentSide)
    }
}

extension TabTitle where Accessory == EmptyView {
    init(title: String) {
        self.init(title: title) { EmptyView() }
    }
}

/// A row that leaves the sheet for something else: mail, the share sheet, a web page.
/// A colored symbol, the title, and an arrow that says whether it leaves the app.
struct LinkRow: View {
    let title: String
    let symbol: String
    let color: Color
    var opensOutside = false
    let action: () -> Void

    var body: some View {
        HoldSafeButton(action: action) {
            LinkRowLabel(
                title: title,
                symbol: symbol,
                color: color,
                opensOutside: opensOutside
            )
        }
        .buttonStyle(.plain)
    }
}

/// What a `LinkRow` looks like, for controls such as `ShareLink` that bring their own button.
struct LinkRowLabel: View {
    let title: String
    let symbol: String
    let color: Color
    let opensOutside: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.title3)
                .foregroundStyle(color)
                .frame(width: 28)
                .accessibilityHidden(true)
            Text(title)
                .foregroundStyle(.primary)
            Spacer()
            Image(systemName: opensOutside ? "arrow.up.right" : "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
        }
        .padding(.vertical, Theme.Spacing.row)
        .contentShape(.rect)
    }
}

/// A titled group in its own card that folds away. Open by default; folding is remembered
/// between launches under `id`. The whole title bar folds and unfolds it.
struct FoldCard<Content: View>: View {
    let id: String
    let title: String
    var value: String = ""
    /// The value stays beside the title while the card is open too: for a card whose
    /// content changes it without saying it (a slider).
    var showsValueWhenOpen = false
    @ViewBuilder let content: Content

    @EnvironmentObject private var model: AppModel

    private var isOpen: Bool { !model.foldedSections.contains(id) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withMotion(Theme.Motion.section) {
                    if isOpen { model.foldedSections.insert(id) } else { model.foldedSections.remove(id) }
                }
            } label: {
                HStack {
                    Text(title)
                        .font(.title3.weight(.bold))
                    Spacer()
                    if !isOpen || showsValueWhenOpen {
                        Text(value)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Image(systemName: "chevron.down")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(.secondary)
                        .rotationEffect(.degrees(isOpen ? 0 : -90))
                }
                .padding(.vertical, Theme.Spacing.md)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityValue(RowWords.foldValue(isOpen: isOpen))
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("fold-\(id)")
            if isOpen {
                content
            }
        }
        .padding(.horizontal, Theme.Spacing.contentSide)
        .padding(.bottom, isOpen ? Theme.Spacing.sm : 0)
        .card()
    }
}

/// A switch whose whole row toggles it.
struct ToggleRow: View {
    let title: String
    @Binding var isOn: Bool

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            HStack {
                Text(title)
                    .foregroundStyle(.primary)
                Spacer()
                Toggle(title, isOn: $isOn)
                    .labelsHidden()
                    .allowsHitTesting(false)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(RowWords.switchValue(isOn: isOn))
        .accessibilityAddTraits(.isButton)
    }
}

/// A station as a round badge with its two or three characters, like a person's avatar.
struct StationBadge: View {
    let station: Station
    var size: CGFloat = 44

    var body: some View {
        Text(station.badge)
            .font(
                .system(
                    size: size * (station.badge.count > 2 ? 0.3 : 0.4),
                    weight: .bold,
                    design: .rounded
                )
            )
            .minimumScaleFactor(0.6)
            .lineLimit(1)
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(.tint, in: .circle)
            .accessibilityLabel(station.name)
    }
}

/// The app's small round button: the X on a sheet, the arrows that step between trains,
/// an icon-only action beside a title.
struct RoundButton: View {
    let symbol: String
    let label: String
    var isOn = false
    /// For UI tests. Set here, on the button itself, so it names nothing else.
    var identifier: String?
    let action: () -> Void

    var body: some View {
        HoldSafeButton(action: action) {
            Image(systemName: symbol)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(isOn ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                .frame(width: Theme.Size.roundButton, height: Theme.Size.roundButton)
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .accessibilityLabel(label)
        .accessibilityIdentifier(identifier ?? "")
    }
}

/// A small colored dot that says something about a train or an issue at a glance.
struct StatusDot: View {
    let color: Color
    let label: String
    /// A character drawn inside, such as "!".
    var mark: String?

    var body: some View {
        Circle()
            .fill(color)
            .frame(
                width: mark == nil ? Theme.Size.dot : 18,
                height: mark == nil ? Theme.Size.dot : 18
            )
            .overlay {
                if let mark {
                    Text(mark)
                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                }
            }
            .accessibilityLabel(label)
    }
}

/// A quick side-to-side shake, for "no, that cannot be done". Raise `shakes` by one
/// inside an animation and the view shakes once.
struct Shake: GeometryEffect {
    var shakes: CGFloat
    var distance: CGFloat = 5

    var animatableData: CGFloat {
        get { shakes }
        set { shakes = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(
            CGAffineTransform(
                translationX: ShakeMath.offset(shakes: shakes, distance: distance),
                y: 0
            )
        )
    }
}

/* TODO: iOS-69 SliderRow becomes FolledoUI's `UI.Form.slider(_:value:in:step:valueText:)`, which UsualSpots has (looked 2026-12-11 and
   2026-12-12): the system slider in the theme's colour, `valueText` read by VoiceOver, a symbol at each end (its one use is brightness),
   written as it moves, no stops counted and no reset. This one is the package's default slider (the owner, 2026-12-12): stepped, with
   its stops drawn, the value beside the title, written when the finger lifts, and a reset row under it. Two ways in: a word at each
   end, or any view at each end. */
/// A value along a range in steps: the system slider in the tint, with a word or any
/// view at each end and, when asked, a row under it that puts it back at its default.
/// `title` and `valueText` are what VoiceOver reads; the value is shown by whoever
/// holds the row (a card's title, through `onShown`).
///
/// The slider runs over its stops (`SliderSteps`), so both ends can be reached. The
/// knob follows the finger at once, and `value` is written only when the drag ends
/// (`SliderDraft`); a tap on the track, an accessibility step or the reset writes at once.
/// `onShown` hears every value the knob passes, for a label beside the row to follow.
struct SliderRow<Lower: View, Upper: View>: View {
    let title: String
    @Binding var value: Double
    let steps: SliderSteps
    /// The words for a value: "35%".
    let valueText: (Double) -> String
    var identifier = "slider"
    var reset: SliderReset?
    /// Words under the track at some of its stops (`SliderMark`); none by default.
    var marks: [SliderMark] = []
    var onShown: (Double) -> Void = { _ in }
    /// When the value is handed on: as the knob moves (the default) or when it is let go.
    var applies = SliderApply.whileDragging
    let lower: Lower
    let upper: Upper

    @State private var draft: SliderDraft?

    private var shown: Double { draft?.shown ?? value }

    /// With any view at each end.
    init(
        title: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        step: Double,
        valueText: @escaping (Double) -> String,
        identifier: String = "slider",
        reset: SliderReset? = nil,
        marks: [SliderMark] = [],
        applies: SliderApply = .whileDragging,
        onShown: @escaping (Double) -> Void = { _ in },
        @ViewBuilder lower: () -> Lower,
        @ViewBuilder upper: () -> Upper
    ) {
        self.title = title
        _value = value
        steps = SliderSteps(range: range, step: step)
        self.valueText = valueText
        self.identifier = identifier
        self.reset = reset
        self.marks = marks
        self.applies = applies
        self.onShown = onShown
        self.lower = lower()
        self.upper = upper()
    }

    var body: some View {
        VStack(spacing: 0) {
            slider
                .padding(.vertical, Theme.Spacing.sm)
            if let reset {
                let isNeeded = reset.isNeeded(shown: shown, steps: steps)
                Divider()
                DetailRow(title: reset.title, symbol: isNeeded ? "arrow.uturn.backward" : nil) {
                    moved(to: reset.value)
                }
                .disabled(!isNeeded)
                .accessibilityIdentifier(reset.identifier)
            }
        }
        .onChange(of: value) { _, stored in
            var next = draft ?? SliderDraft(stored, applies: applies)
            next.follow(stored)
            if next != draft { draft = next }
            onShown(next.shown)
        }
    }

    /// The system's slider over the stops, with the two ends; with marks, the track stands
    /// alone between the ends so the marks can be laid under its stops.
    @ViewBuilder private var slider: some View {
        let position = Binding { steps.index(of: shown) } set: { moved(to: steps.value(at: $0)) }
        if marks.isEmpty {
            Slider(value: position, in: steps.indices, step: 1) {
                Text(title)
            } minimumValueLabel: {
                // The system's slider wants one type for its two ends.
                AnyView(lower)
            } maximumValueLabel: {
                AnyView(upper)
            } onEditingChanged: { editing in
                dragging(editing)
            }
            .modifier(accessibility)
        } else {
            HStack(spacing: Theme.Spacing.sm) {
                lower
                VStack(spacing: Theme.Spacing.xxs) {
                    Slider(value: position, in: steps.indices, step: 1) {
                        Text(title)
                    } onEditingChanged: { editing in
                        dragging(editing)
                    }
                    .modifier(accessibility)
                    SliderMarks(marks: marks, steps: steps)
                }
                upper
            }
        }
    }

    private var accessibility: SliderAccessibility {
        SliderAccessibility(title: title, value: valueText(shown), identifier: identifier)
    }

    private func dragging(_ editing: Bool) {
        var next = draft ?? SliderDraft(value, applies: applies)
        let commit = next.dragging(editing)
        draft = next
        if let commit { value = commit }
    }

    private func moved(to new: Double) {
        var next = draft ?? SliderDraft(value, applies: applies)
        let commit = next.moved(to: new)
        draft = next
        onShown(new)
        if let commit { value = commit }
    }
}

extension SliderRow where Lower == SliderEndWord, Upper == SliderEndWord {
    /// The built-in form: a word at each end.
    init(
        title: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        step: Double,
        valueText: @escaping (Double) -> String,
        lower: String,
        upper: String,
        identifier: String = "slider",
        reset: SliderReset? = nil,
        marks: [SliderMark] = [],
        applies: SliderApply = .whileDragging,
        onShown: @escaping (Double) -> Void = { _ in }
    ) {
        self.init(
            title: title,
            value: value,
            range: range,
            step: step,
            valueText: valueText,
            identifier: identifier,
            reset: reset,
            marks: marks,
            applies: applies,
            onShown: onShown
        ) {
            SliderEndWord(text: lower)
        } upper: {
            SliderEndWord(text: upper)
        }
    }
}

/// What VoiceOver and the UI tests find on a `SliderRow`'s slider.
private struct SliderAccessibility: ViewModifier {
    let title: String
    let value: String
    let identifier: String

    func body(content: Content) -> some View {
        content
            .accessibilityLabel(title)
            .accessibilityValue(value)
            .accessibilityIdentifier(identifier)
    }
}

/// The words under a slider's track at their stops (`SliderMark`), each with a small tick
/// above it pointing at the stop.
private struct SliderMarks: View {
    let marks: [SliderMark]
    let steps: SliderSteps

    var body: some View {
        GeometryReader { proxy in
            ForEach(marks, id: \.value) { mark in
                VStack(spacing: Theme.Spacing.xxs) {
                    Capsule()
                        .frame(width: Theme.Spacing.xxs, height: Theme.Spacing.tight)
                    Text(mark.word)
                        .font(.caption2)
                }
                .foregroundStyle(.secondary)
                .fixedSize()
                .position(
                    x: mark.x(width: proxy.size.width, steps: steps),
                    y: proxy.size.height / 2
                )
            }
        }
        .frame(height: SliderMarks.height)
        .accessibilityHidden(true)
    }

    static let height: CGFloat = 24
}

/// The word at one end of a `SliderRow`.
struct SliderEndWord: View {
    let text: String

    var body: some View {
        Text(text).font(.caption).foregroundStyle(.secondary)
    }
}
