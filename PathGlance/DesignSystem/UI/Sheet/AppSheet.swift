import SwiftUI
import UIKit

/* TODO: iOS-69 AppSheet gives way to FolledoUI's sheet (UsualSpots' SheetView / uiSheetHost, where the nearest host draws the
   sheet and sheets stack). Call sites to change: every .appSheet(item:…) (TrainsView, IssuesView, WidgetView, SettingsSheet,
   ContentView's AppPopup and guides). PathGlance's own look (the sheet running on under the tab bar, the half and full rests
   of SheetMetrics) becomes its theme's values, not code here. The header is glass, as every pinned header is (2026-12-12). */
// TODO: iOS-65 The header's X is drawn here with the English-only label "Close": FolledoUI's headers own that button as a built-in action with its words in every language; no screen or app sheet names it.
extension View {
    /// Presents `content` over this view and nothing else. Attached to a tab's screen, the
    /// sheet covers that screen and runs on underneath the tab bar, which stays in view
    /// and in reach.
    ///
    /// Dragging works the way a system sheet does, and there is only ever one gesture: the
    /// content's own scroll drag (`SheetScrollBridge`). The content scrolls at either
    /// height; a pull down from its top lowers or closes the sheet, and a push up from its
    /// end raises a half-height sheet to full. A drag never also
    /// taps what it started on. The grabber and title drag the sheet too; tapping the
    /// dimmed area, the X and VoiceOver's escape gesture close it.
    ///
    /// `subtitle` says under the title what the sheet is for. `accessory` puts a control
    /// beside the X.
    ///
    /// A sheet that another sheet opens over says so with `isCovered` while that one is
    /// up: it stops being modal, so the one on top is the only modal and VoiceOver stays
    /// in it.
    func appSheet<Item: Identifiable, Content: View>(
        item: Binding<Item?>,
        style: AppSheetStyle = .sheet,
        isCovered: Bool = false,
        title: @escaping (Item) -> String,
        subtitle: @escaping (Item) -> String? = { _ in nil },
        accessory: @escaping (Item) -> AnyView? = { _ in nil },
        @ViewBuilder content: @escaping (Item) -> Content
    ) -> some View {
        modifier(
            AppSheetModifier(
                item: item,
                style: style,
                isCovered: isCovered,
                title: title,
                subtitle: subtitle,
                accessory: accessory,
                sheetContent: content
            )
        )
    }
}

/// Whether any sheet or popup is up, anywhere under the view that asks.
private struct SheetUpKey: PreferenceKey {
    static let defaultValue = false
    static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}

extension View {
    /// For the screen's root: hears whether a sheet or popup is up on any of its pages.
    func onSheetUpChange(_ action: @escaping (Bool) -> Void) -> some View {
        onPreferenceChange(SheetUpKey.self, perform: action)
    }
}

private struct AppSheetModifier<Item: Identifiable, SheetContent: View>: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding var item: Item?
    let style: AppSheetStyle
    let isCovered: Bool
    let title: (Item) -> String
    let subtitle: (Item) -> String?
    let accessory: (Item) -> AnyView?
    let sheetContent: (Item) -> SheetContent

    func body(content: Content) -> some View {
        content
            // A popup leaves what is under it alone: its card is modal, which is enough for
            // VoiceOver. Hiding the screen here as well, on top of a sheet that has already
            // hidden its own, left controls under both with the whole screen as their frame.
            // Nor does a sheet that another lies over: the one on top hides the screen, and
            // hiding it twice is what breaks the frames. The covered card itself is never
            // hidden (switching that on and off stretches its X's frame across the header);
            // it only stops being modal, so VoiceOver stays in the sheet on top.
            .accessibilityHidden(item != nil && style == .sheet && !isCovered)
            .overlay {
                ZStack {
                    if let item {
                        Color.black.opacity(0.35)
                            .ignoresSafeArea()
                            .contentShape(.rect)
                            .onTapGesture { close() }
                            .accessibilityHidden(true)
                            .transition(.opacity)
                        AppSheetCard(
                            style: style,
                            isCovered: isCovered,
                            title: title(item),
                            subtitle: subtitle(item),
                            accessory: accessory(item),
                            close: close
                        ) {
                            sheetContent(item)
                        }
                        // One card per kind of sheet, so content that changes inside it
                        // (the next train's stops) does not slide the sheet away and back.
                        .transition(
                            style == .sheet ? .move(edge: .bottom).combined(with: .opacity) : .scale(scale: 0.92).combined(with: .opacity)
                        )
                    }
                }
                // While it fades out, the sheet no longer takes touches meant for what is under it.
                .allowsHitTesting(item != nil)
                .animation(reduceMotion ? nil : Theme.Motion.sheet, value: item != nil)
            }
            // The screen's root hears that a sheet is up, for the tab bar's accessories
            // (hidden under sheets) and a tab bar put under the sheets
            // (`ScreenLayers.barUnderSheets`). Added to what the sheets inside say, never
            // put over it: a plain `preference` here let the last sheet modifier of a
            // page (closed) speak for the one open inside it (2026-12-13).
            .transformPreference(SheetUpKey.self) { $0 = $0 || item != nil }
    }

    private func close() {
        item = nil
    }
}

private struct AppSheetCard<Content: View>: View {
    let style: AppSheetStyle
    /// Another sheet lies over this one.
    var isCovered = false
    let title: String
    let subtitle: String?
    let accessory: AnyView?
    let close: () -> Void
    @ViewBuilder let content: Content

    /// Pulled up to full height.
    @State private var isExpanded = false
    /// How far the finger has moved the card from where it rests (down is positive).
    @State private var drag: CGFloat = 0
    /// How tall a popup's content is, so the popup is no taller than it.
    @State private var popupContentHeight: CGFloat = 0
    /// How tall the header over it is.
    @State private var headerHeight: CGFloat = 0
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    var body: some View {
        GeometryReader { proxy in
            if style == .popup {
                popup
            } else {
                sheet(in: proxy)
            }
        }
        // A container of its own, so its traits and escape action do not get mixed up
        // with those of a control inside it.
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(isCovered ? [] : .isModal)
        .accessibilityAction(.escape) { close() }
    }

    private var popup: some View {
        // As tall as what it holds while that fits; on a short screen (a phone on its
        // side) it stops above the tab bar and what it holds scrolls, up under the
        // header and showing through it, instead of every line being cut to one.
        ScrollView {
            content
                // Clear of the header's fade at rest, as on a tab (`contentStart`).
                .firstUnderGlassHeader()
                .padding([.horizontal, .bottom], Theme.Spacing.contentSide)
                .onGeometryChange(
                    for: CGFloat.self
                ) { $0.size.height } action: { popupContentHeight = $0 }
        }
        .scrollBounceBehavior(.basedOnSize, axes: .vertical)
        .underGlassHeader(color: AppSheetCard.surface)
        .frame(maxHeight: popupContentHeight + headerHeight)
        .glassHeaderInContainer(bottomPadding: AppSheetCard.headerBottom) {
            header
                .onGeometryChange(
                    for: CGFloat.self
                ) { $0.size.height.rounded() } action: { headerHeight = $0 }
        }
        .frame(maxWidth: 420)
        .background(AppSheetCard.surface)
        // What has scrolled past the card's edges, and the header's fade, end at its corners.
        .clipShape(.rect(cornerRadius: Theme.Radius.sheet))
        .shadow(color: .black.opacity(0.25), radius: 24, y: 8)
        .padding(.horizontal, Theme.Spacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// The room the header keeps under its title row, inside its own frame.
    private static var headerBottom: CGFloat { Theme.Spacing.sm }

    /// What a sheet's card stands on: the colour behind it and in its header's fade.
    private static var surface: Color { Color(.secondarySystemBackground) }

    /// The card is always laid out at full height and only ever moved, never resized,
    /// so following the finger costs nothing. The part of it that hangs below the screen
    /// while it rests at half height is made up for with padding under the content, so
    /// everything in it can be scrolled into view, clear of the tab bar, at either height.
    private func sheet(in proxy: GeometryProxy) -> some View {
        // A phone on its side has little height: the sheet is always full height there.
        let metrics = SheetMetrics(
            height: proxy.size.height,
            bottomInset: proxy.safeAreaInsets.bottom,
            onlyFull: verticalSizeClass == .compact,
            topGap: Theme.Spacing.sm,
            spare: Theme.Spacing.xl
        )
        let full = metrics.full, halfRest = metrics.halfRest
        let offset = metrics.offset(isExpanded: isExpanded, drag: drag)

        // The header lies over the content, glass as on the tabs: what scrolls passes
        // up under it and shows through the same fade (the owner, 2026-12-12). The
        // scroll view is inset by the header's height, so content that fitted under
        // a header that was a block above it still fits, at half height too, and a
        // push up on it still raises the card (`SheetScrollBridge` reads the insets).
        return ScrollView {
            content
                // Clear of the header's fade at rest, as on a tab (`contentStart`).
                .firstUnderGlassHeader()
                .padding(.horizontal, Theme.Spacing.contentSide)
                // The card runs under the tab bar and, at half height, off the screen:
                // the content ends above both, with some room to spare.
                .padding(.bottom, metrics.bottomPadding(isExpanded: isExpanded))
                .background(
                    SheetScrollBridge(canGrow: metrics.canGrow(isExpanded: isExpanded)) {
                        drag = $0
                    } onEnd: {
                        settle(
                            translation: $0,
                            velocity: $1,
                            full: full,
                            halfRest: halfRest
                        )
                    }
                )
        }
        // Short content still bounces, so a drag on it can move the card.
        .scrollBounceBehavior(.always, axes: .vertical)
        .scrollIndicators(.hidden)
        .underGlassHeader(color: AppSheetCard.surface)
        .glassHeaderInContainer(bottomPadding: AppSheetCard.headerBottom) {
            header
                .gesture(headerDrag(full: full, halfRest: halfRest))
        }
        .frame(maxWidth: Theme.Size.readableWidth)
        .frame(height: full, alignment: .top)
        .background(AppSheetCard.surface)
        // The fade and what scrolls under the header end at the card's corners.
        .clipShape(
            .rect(topLeadingRadius: Theme.Radius.sheet, topTrailingRadius: Theme.Radius.sheet)
        )
        .shadow(color: .black.opacity(0.25), radius: 24, y: -4)
        // Placed by layout, not by a drawing offset, so what is touched is always what is seen.
        .padding(.top, Theme.Spacing.sm + offset)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .ignoresSafeArea(edges: .bottom)
    }

    /// The grabber, title, what the sheet is for, any accessory, and the X.
    private var header: some View {
        VStack(spacing: 6) {
            if style == .sheet {
                Capsule()
                    .fill(.secondary)
                    .frame(width: 36, height: 5)
                    .padding(.top, Theme.Spacing.sm)
                    .accessibilityHidden(true)
            }
            HStack(spacing: Theme.Spacing.sm) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                    if let subtitle {
                        Text(subtitle)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                if let accessory { accessory }
                RoundButton(symbol: "xmark", label: "Close", action: close)
            }
            .padding(.horizontal, Theme.Spacing.contentSide)
            .padding(.top, style == .popup ? Theme.Spacing.underHeader : 0)
            .padding(.bottom, AppSheetCard.headerBottom)
        }
        .contentShape(.rect)
    }

    private func headerDrag(full: CGFloat, halfRest: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { drag = $0.translation.height }
            .onEnded { settle(
                translation: $0.translation.height,
                velocity: $0.velocity.height,
                full: full,
                halfRest: halfRest
            ) }
    }

    /// The card was let go: it goes to where `SheetRest.target` says.
    private func settle(
        translation: CGFloat,
        velocity: CGFloat,
        full: CGFloat,
        halfRest: CGFloat
    ) {
        let target = SheetRest.target(
            translation: translation,
            velocity: velocity,
            isExpanded: isExpanded,
            full: full,
            halfRest: halfRest
        )
        withMotion(Theme.Motion.sheet) {
            drag = 0
            switch target {
            case .expanded: isExpanded = true
            case .half: isExpanded = false
            case .closed: close()
            }
        }
    }
}

/// Lets a sheet follow drags on its content the way a system sheet does, by listening to
/// the content scroll view's own pan gesture. There is no second gesture competing with
/// it, which is what makes a card stutter or move the wrong way. The content scrolls until
/// it reaches an edge in the drag's direction; from then on the content is held at that
/// edge and the card moves:
///
/// - pulling down at the content's top lowers or closes the card;
/// - pushing up at the content's end raises it, while it is not at full height;
/// - content that fits without scrolling is at both edges, so it always moves the card.
///
/// Because it is the scroll view's pan, a drag cancels the touch on whatever row or button
/// it started on, so nothing is tapped by a swipe. Which drag moves the card is
/// `SheetDragTracker`'s to say.
private struct SheetScrollBridge: UIViewRepresentable {
    /// Pushing up at the content's end may raise the card.
    let canGrow: Bool
    let onDrag: (CGFloat) -> Void
    let onEnd: (_ translation: CGFloat, _ velocity: CGFloat) -> Void

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> ProbeView {
        let view = ProbeView()
        view.isUserInteractionEnabled = false
        view.onWindow = { [weak coordinator = context.coordinator] probe in
            coordinator?.attach(from: probe)
        }
        return view
    }

    func updateUIView(_ view: ProbeView, context: Context) {
        context.coordinator.canGrow = canGrow
        context.coordinator.onDrag = onDrag
        context.coordinator.onEnd = onEnd
    }

    final class ProbeView: UIView {
        var onWindow: ((UIView) -> Void)?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            if window != nil { onWindow?(self) }
        }
    }

    final class Coordinator: NSObject {
        var canGrow = false
        var onDrag: (CGFloat) -> Void = { _ in }
        var onEnd: (CGFloat, CGFloat) -> Void = { _, _ in }

        private weak var scrollView: UIScrollView?
        private var tracker = SheetDragTracker()

        func attach(from probe: UIView) {
            guard scrollView == nil else { return }
            var view = probe.superview
            while let current = view, !(current is UIScrollView) { view = current.superview }
            guard let found = view as? UIScrollView else { return }
            scrollView = found
            // Short content must still produce a pan to move the card with.
            found.alwaysBounceVertical = true
            found.panGestureRecognizer.addTarget(self, action: #selector(pan(_:)))
        }

        @objc private func pan(_ recognizer: UIPanGestureRecognizer) {
            guard let scrollView else { return }
            // In window coordinates: the scroll view's own shift as the card moves.
            let translation = recognizer.translation(in: nil)

            switch recognizer.state {
            case .began:
                tracker.began(y: translation.y)
            case .changed:
                let edges = edges(of: scrollView)
                if let moved = tracker.changed(
                    x: translation.x,
                    y: translation.y,
                    isAtTop: edges.isAtTop,
                    isAtBottom: edges.isAtBottom,
                    canGrow: canGrow
                ) {
                    pin(scrollView, at: moved.edge)
                    onDrag(moved.drag)
                }
            case .ended, .cancelled, .failed:
                if let moved = tracker.ended(y: translation.y) {
                    // Also stops the scroll view coasting on with the release.
                    pin(scrollView, at: moved.edge)
                    onEnd(moved.drag, recognizer.velocity(in: nil).y)
                }
            default:
                break
            }
        }

        private func edges(of scrollView: UIScrollView) -> SheetScrollEdges {
            let insets = scrollView.adjustedContentInset
            return SheetScrollEdges(
                offsetY: scrollView.contentOffset.y,
                contentHeight: scrollView.contentSize.height,
                boundsHeight: scrollView.bounds.height,
                insetTop: insets.top,
                insetBottom: insets.bottom
            )
        }

        private func pin(_ scrollView: UIScrollView, at edge: SheetDragTracker.Edge) {
            let edges = edges(of: scrollView)
            scrollView.setContentOffset(
                CGPoint(x: scrollView.contentOffset.x, y: edge == .top ? edges.top : edges.bottom),
                animated: false
            )
        }
    }
}
