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
    func infoPopover(_ title: String, tips: [String], effect: (() -> [AttributedString])?) -> some View {
        modifier(InfoPopoverModifier(title: title, tips: tips, effect: effect))
    }
}

private struct InfoPopoverModifier: ViewModifier {
    let title: String
    let tips: [String]
    let effect: (() -> [AttributedString])?
    @State private var isShowing = false
    @State private var hold = HoldMark()
    @GestureState private var isPressing = false
    /// How long a press is held before it explains.
    static let holdTime: TimeInterval = 0.35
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
            .simultaneousGesture(LongPressGesture(minimumDuration: InfoPopoverModifier.holdTime)
                .updating($isPressing) { pressing, state, _ in
                    state = pressing
                    // One hold reaches every explanation under the finger. The innermost
                    // tells the one around it as the finger lands, long before either
                    // hold is up, so the outer one knows to stand down: two popovers
                    // cannot open at once. (Telling it when the hold ended was too late
                    // whenever the outer one's hold ended first. 2026-12-03)
                    if pressing { outer?.innerPressedAt = Date() }
                }
                .onEnded { _ in
                    guard !isShowing else { return }
                    if let pressed = hold.innerPressedAt, Date().timeIntervalSince(pressed) < InfoPopoverModifier.holdTime + 0.3 { return }
                    // Marked at once, not on the next redraw: the lift can come before it.
                    hold.isOpen = true
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    isShowing = true
                })
            .onChange(of: isShowing) { _, showing in
                // Closed again: a tap from now on is a tap.
                if !showing { hold.isOpen = false }
            }
            .popover(isPresented: $isShowing) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(title)
                        .font(.headline)
                    if let lines = effect?().filter({ !$0.characters.isEmpty }), !lines.isEmpty {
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
                .padding(.horizontal, 16)
                // More above and below than at the sides: the popover's corners are
                // round enough to crowd a first or last line set any closer.
                .padding(.vertical, 22)
                .presentationCompactAdaptation(.popover)
            }
            .accessibilityHint(tips.joined(separator: " "))
            .accessibilityAction(named: "More information") { isShowing = true }
    }
}

/// Whether a press and hold has opened a view's explanation. The hold ends with the
/// finger lifting on the row, which a button would take as a tap.
final class HoldMark {
    var isOpen = false
    /// When a finger last landed on an explanation inside this one: that one takes the hold.
    var innerPressedAt: Date?
}

extension EnvironmentValues {
    /// The mark of the nearest view above that explains itself on a press and hold.
    @Entry var holdMark: HoldMark?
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
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            LinearGradient(colors: [Color(red: 0.10, green: 0.14, blue: 0.28), Color(red: 0.04, green: 0.05, blue: 0.12)], startPoint: .top, endPoint: .bottom),
            in: .rect(cornerRadius: 12)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Preview: " + lines.map { String($0.characters) }.joined(separator: ". "))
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

    var body: some View {
        HoldSafeButton(action: action) {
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
            .padding(.vertical, 11)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottom) { Divider() }
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// One of several: the picked option carries the filled mark.
struct RadioRow<Label: View>: View {
    let isSelected: Bool
    let action: () -> Void
    @ViewBuilder let label: Label

    var body: some View {
        ChoiceRow(onSymbol: "largecircle.fill.circle", offSymbol: "circle", isOn: isSelected, action: action) { label }
    }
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

/// Any number of several: a check mark that toggles.
struct CheckRow<Label: View>: View {
    let isOn: Bool
    var shape: CheckShape = .round
    let action: () -> Void
    @ViewBuilder let label: Label

    var body: some View {
        ChoiceRow(onSymbol: shape.symbol(isOn: true), offSymbol: shape.symbol(isOn: false), isOn: isOn, action: action) { label }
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

extension View {
    /// Pins `bar` above this scrolling screen with nothing behind it: the content scrolls
    /// up under the bar and fades out there, so it can still be made out around whatever
    /// the bar holds. Put it on the scroll view or list. (As usualspots pins Month / Week.)
    func pinnedBarTop<Bar: View>(@ViewBuilder _ bar: () -> Bar) -> some View {
        scrollEdgeEffectStyle(.soft, for: .top)
            .safeAreaBar(edge: .top, spacing: 0) { bar() }
    }

    /// A screen's header (its title, its tabs) laid over the content instead of stacked
    /// above it. The pages under it run to the very top of the screen, and each page's
    /// scroll view takes the header's height, and whatever it pins under the header, as
    /// one top bar (`underGlassHeader`). The system then softens what scrolls under that
    /// bar in a single sweep from the top of the screen to the bar's lower edge: no
    /// block behind the title or the tabs, and no seam between them and a pinned bar.
    /// This is usualspots' Calendar header (one `safeAreaBar` with the soft scroll edge
    /// effect), reached from a sideways pager. Put it on the view that holds the pages.
    ///
    /// (A pager let up under a `safeAreaBar` of its own gives its pages neither the
    /// bar's inset nor the scroll edge effect, which is why the header is an overlay
    /// with a measured height and the bar belongs to each page. Tried 2026-12-02.)
    func glassHeader<Header: View>(@ViewBuilder _ header: () -> Header) -> some View {
        modifier(GlassHeaderModifier(header: header()))
    }

    /// For a page's scroll view inside a `glassHeader` screen: starts its content clear
    /// of the header and of `bar`, which is pinned right under the header, while what
    /// scrolls passes up under both and shows through, softened.
    func underGlassHeader<Bar: View>(@ViewBuilder bar: () -> Bar) -> some View {
        modifier(UnderGlassHeaderModifier(bar: bar()))
    }

    func underGlassHeader() -> some View {
        modifier(UnderGlassHeaderModifier(bar: EmptyView()))
    }
}

extension EnvironmentValues {
    /// How far down from the top of the screen a `glassHeader` ends, status bar
    /// included, for the pages under it.
    @Entry var glassHeaderInset: CGFloat = 0
}

private struct GlassHeaderModifier<Header: View>: ViewModifier {
    let header: Header
    @State private var inset: CGFloat = 0

    func body(content: Content) -> some View {
        ZStack(alignment: .top) {
            content
                // The pages reach the top of the screen, so rows pass under the status bar too.
                .ignoresSafeArea(.container, edges: .top)
                .environment(\.glassHeaderInset, inset)
            header
                .padding(.bottom, Theme.Spacing.sm)
                .frame(maxWidth: .infinity)
                // Where the header ends, measured from the top of the screen.
                .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY.rounded() } action: { inset = $0 }
        }
    }
}

private struct UnderGlassHeaderModifier<Bar: View>: ViewModifier {
    let bar: Bar
    @Environment(\.glassHeaderInset) private var inset
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        content
            .scrollEdgeEffectStyle(.soft, for: .top)
            // One bar for the header's room and the pinned bar: one effect over both.
            .safeAreaBar(edge: .top, spacing: 0) {
                VStack(spacing: 0) {
                    // The header itself lies over this, in the screen's overlay.
                    Color.clear
                        .frame(height: inset)
                        .allowsHitTesting(false)
                    bar
                }
                .frame(maxWidth: .infinity)
                .background {
                    // Reduce Transparency: nothing shows through, the page's color instead.
                    if reduceTransparency {
                        Color(.systemGroupedBackground)
                            .allowsHitTesting(false)
                    }
                }
            }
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
            .padding(.top, Theme.Spacing.sm)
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
            LinkRowLabel(title: title, symbol: symbol, color: color, opensOutside: opensOutside)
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
    @ViewBuilder let content: Content

    @EnvironmentObject private var model: AppModel

    private var isOpen: Bool { !model.foldedSections.contains(id) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(Theme.Motion.sheet) {
                    if isOpen { model.foldedSections.insert(id) } else { model.foldedSections.remove(id) }
                }
            } label: {
                HStack {
                    Text(title)
                        .font(.title3.weight(.bold))
                    Spacer()
                    if !isOpen {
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
            .accessibilityValue(isOpen ? "Expanded" : "Collapsed")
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
        .accessibilityValue(isOn ? "On" : "Off")
        .accessibilityAddTraits(.isButton)
    }
}

/// A station as a round badge with its two or three characters, like a person's avatar.
struct StationBadge: View {
    let station: Station
    var size: CGFloat = 44

    var body: some View {
        Text(station.badge)
            .font(.system(size: size * (station.badge.count > 2 ? 0.3 : 0.4), weight: .bold, design: .rounded))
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
            .frame(width: mark == nil ? Theme.Size.dot : 18, height: mark == nil ? Theme.Size.dot : 18)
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
        ProjectionTransform(CGAffineTransform(translationX: distance * sin(shakes * .pi * 6), y: 0))
    }
}
