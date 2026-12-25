import SwiftUI

// A footer pinned over the bottom of a tab's page: it slides up from the tab bar when
// the page has something to offer (Cancel and Save while a change is not saved) and
// slides back when it has not. A page says what its footer is and draws it itself, over
// its own bottom edge and under anything it opens over itself (its sheets and popups),
// so a sheet covers the footer (the owner, 2026-12-13; `ScreenLayers`). The screen's
// root, which owns the tab bar, hears which footer there is, and while a keyboard is up
// draws it in the tab bar's place, riding on the keyboard.
//
//     // A page: the built-in form, one or more buttons. Before its sheets.
//     page.pinnedFooter(id: "look", isShown: hasChanges, buttons: [.cancel(id: "cancelLook") { … }, .save(id: "saveLook") { … }])
//         .appSheet(item: $sheet, …)
//     // Or any content.
//     page.pinnedFooter(id: "tip", isShown: true) { Text("3 of 5 chosen") }
//
//     // The root: tells its pages whether a keyboard is up, hears where the footer stands,
//     // and draws the footer on its bottom bar while a keyboard is up.
//     pages.pinnedFooterArea(footer, isKeyboardUp: isTyping)          // footer from .onPinnedFooterChange
//     AppTabBar().pinnedFooterBar(footer, isKeyboardUp: isTyping)
//
// It matches UsualSpots' pinned footers in look and words (`uiPinnedBarBottom`,
// `UI.Stack.buttonPair`, `UI.Sheet.footerTransition`: no strip and no background of its
// own, glass capsules, the content scrolling on under it and showing between them).
// UsualSpots has no footer that belongs to a tab and rises from the tab bar, and none
// that moves over the keyboard: that part is new here.

/* TODO: iOS-65 A tab's pinned footer belongs in FolledoUI, beside its pinned bar for full screens, sheets and cards.
   WHAT IT IS: a footer a tab's page declares (buttons, or any view) and the app's root draws above the tab bar; it slides
   up from the bar when shown, takes the bar's place over the keyboard while one is up, and reports its frame so a field that
   watches touches elsewhere knows a touch on it is not "elsewhere".
   WHY THE PACKAGE SHOULD OWN IT: both apps have "Save once something changed" footers (UsualSpots in sheets and cards, with
   `UI.Sheet.footerTransition`; PathGlance on two tabs). The look (glass capsules, no strip), the transition, the margins
   (`uiPaddingPinnedFooter`), the words "Save" and "Cancel" in every language and the keyboard behaviour should be decided
   once. Today the words are English literals here and the root has to wire the host by hand.
   SUGGESTED DESIGNS:
   1. One modifier family, by container: keep `uiPinnedBarBottom` for a full screen and add `uiPinnedBarBottom(in: .tab)`,
      with the package's tab container (the pager of iOS-69) as the host, so no root wiring is left to an app. Smallest API.
   2. A footer as a value on the screen's configuration, like its header actions: `UI.Tab.screen(footer: .buttons([.cancel,
      .save]))`, built-in actions carrying their words and VoiceOver labels (the two-ways-in rule: a built-in form, and an
      initializer taking any view). Most consistent with FolledoUI's headers owning every button in them.
   3. A preference-based slot, as built here (`pinnedFooter` sets it, a host reads it), generalised to named slots
      (`.uiSlot(.footer) { … }`) that sheets, cards, full screens and tabs all read. Most flexible; the lint must then
      stop a screen from filling a slot its container does not have.
   DEFAULT LOOK: clear. Neither the footer nor the tab bar it rises from has a background or a fade behind it (the owner,
   2026-12-11); the blur of `footerContainer(blurs: true)` (`FooterContainerView`, `BlurView`) is an opt-in the same container offers.
   Whichever is chosen: the keyboard rule (footer in the bar's place while a keyboard is up) and the frame report belong to
   the container, not to the screen. */
/* TODO: iOS-69 Call sites that change when PathGlance adopts the package: WidgetView's `.pinnedFooter(id: "look", …)`,
   TrainsView's `.pinnedFooter(id: "station", …)` (each placed before the tab's sheets, which cover it: 2026-12-13), and ContentView
   (`onPinnedFooterChange`, `pinnedFooterArea`, `BottomBar.pinnedFooterBar`, `ScreenLayers`),
   which goes away when the package's tab container hosts the footer. `PinnedFooterButton.cancel/.save` become the package's
   built-in actions. */

/// What a page's footer is, handed up to whoever draws it. Two are the same footer when
/// their ids and tokens match: the token says its content changed.
struct PinnedFooterItem: Equatable {
    let id: String
    var token: AnyHashable
    var buttons: [PinnedFooterButton]?
    var content: AnyView?

    static func == (lhs: PinnedFooterItem, rhs: PinnedFooterItem) -> Bool {
        lhs.id == rhs.id && lhs.token == rhs.token && lhs.buttons == rhs.buttons && (lhs.content == nil) == (rhs.content == nil)
    }
}

private struct PinnedFooterKey: PreferenceKey {
    static let defaultValue: PinnedFooterItem? = nil
    static func reduce(value: inout PinnedFooterItem?, nextValue: () -> PinnedFooterItem?) {
        // One footer at a time: the first page that has one. Pages that are not on
        // screen say they have none.
        value = value ?? nextValue()
    }
}

extension View {
    /// Gives this page a footer of buttons (the built-in form), shown while `isShown`.
    /// The page draws it over its bottom edge: put this before the page's sheets, so
    /// they cover it.
    func pinnedFooter(
        id: String,
        isShown: Bool,
        buttons: [PinnedFooterButton]
    ) -> some View {
        modifier(
            PinnedFooterHost(
                footer: isShown ? PinnedFooterItem(
                    id: id,
                    token: AnyHashable(0),
                    buttons: buttons,
                    content: nil
                ) : nil
            )
        )
    }

    /// Gives this page a footer of any content, shown while `isShown`. `token` changes
    /// when what the content shows does.
    func pinnedFooter<Content: View>(
        id: String,
        isShown: Bool,
        token: AnyHashable = AnyHashable(0),
        @ViewBuilder content: () -> Content
    ) -> some View {
        modifier(
            PinnedFooterHost(
                footer: isShown ? PinnedFooterItem(
                    id: id,
                    token: token,
                    buttons: nil,
                    content: AnyView(content())
                ) : nil
            )
        )
    }

    /// For the root: hears which footer its pages have.
    func onPinnedFooterChange(_ action: @escaping (PinnedFooterItem?) -> Void) -> some View {
        onPreferenceChange(PinnedFooterKey.self, perform: action)
    }

    /// For the root's pages (the area above its bottom bar): tells them whether a
    /// keyboard is up, and tells the root, through `onFrame`, where the footer a page
    /// draws stands while it is above the bar (`nil` otherwise), for the tab bar's
    /// accessories that rise over it (`TabBarStack`). Each page draws its own footer
    /// (`pinnedFooter`), under its sheets.
    func pinnedFooterArea(
        _ footer: PinnedFooterItem?,
        isKeyboardUp: Bool,
        onFrame: @escaping (CGRect?) -> Void = { _ in }
    ) -> some View {
        modifier(
            PinnedFooterArea(
                footer: footer,
                isKeyboardUp: isKeyboardUp,
                onFrame: onFrame
            )
        )
    }

    /// For the root's bottom bar: while a keyboard is up the bar's room stays, empty (the
    /// bar is taken out, so VoiceOver cannot find it), and `footer` stands in it, riding
    /// on the keyboard. `onFrame` is told where the footer is on screen while it can be
    /// touched there, and `nil` when it cannot.
    func pinnedFooterBar(
        _ footer: PinnedFooterItem?,
        isKeyboardUp: Bool,
        onFrame: @escaping (CGRect?) -> Void = { _ in }
    ) -> some View {
        modifier(
            PinnedFooterBar(
                footer: footer,
                isKeyboardUp: isKeyboardUp,
                onFrame: onFrame
            )
        )
    }
}

extension EnvironmentValues {
    /// A keyboard is up: a page's footer then stands in the tab bar's place, drawn by
    /// the root, and not over the page.
    @Entry var pinnedFooterKeyboardUp = false
}

/// Where the footer a page draws stands on screen, for the root's tab bar accessories.
private struct PinnedFooterFrameKey: PreferenceKey {
    static let defaultValue: CGRect? = nil
    static func reduce(value: inout CGRect?, nextValue: () -> CGRect?) {
        value = value ?? nextValue()
    }
}

/// A page's footer: said to the root, and drawn over the page's bottom edge while no
/// keyboard is up, sliding up from the bar.
private struct PinnedFooterHost: ViewModifier {
    let footer: PinnedFooterItem?
    @Environment(\.pinnedFooterKeyboardUp) private var isKeyboardUp
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var frame: CGRect?

    private var place: PinnedFooterRules.Place {
        PinnedFooterRules.place(hasFooter: footer != nil, isKeyboardUp: isKeyboardUp)
    }

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .bottom) {
                ZStack {
                    if place == .aboveBar, let footer {
                        FooterLane {
                            PinnedFooterRow(footer: footer, place: .aboveBar)
                                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global).integral } action: { frame = $0 }
                        }
                        .padding(.bottom, Theme.Spacing.md)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .animation(reduceMotion ? nil : Theme.Motion.sheet, value: place)
                .animation(reduceMotion ? nil : Theme.Motion.sheet, value: footer?.id)
            }
            .preference(key: PinnedFooterKey.self, value: footer)
            .preference(key: PinnedFooterFrameKey.self, value: place == .aboveBar ? frame : nil)
    }
}

private struct PinnedFooterArea: ViewModifier {
    let footer: PinnedFooterItem?
    let isKeyboardUp: Bool
    let onFrame: (CGRect?) -> Void
    /// Where the footer a page draws rests on screen, as last measured.
    @State private var frame: CGRect?

    private var place: PinnedFooterRules.Place {
        PinnedFooterRules.place(hasFooter: footer != nil, isKeyboardUp: isKeyboardUp)
    }

    func body(content: Content) -> some View {
        content
            .onPreferenceChange(PinnedFooterFrameKey.self) { frame = $0 }
            // The pages are told whether a keyboard is up.
            .environment(\.pinnedFooterKeyboardUp, isKeyboardUp)
            // The root hears where the footer stands while it is above the bar.
            .onChange(
                of: PinnedFooterRules.frame(place: place, footer: frame),
                initial: true
            ) { _, shown in onFrame(shown) }
    }
}

private struct PinnedFooterBar: ViewModifier {
    let footer: PinnedFooterItem?
    let isKeyboardUp: Bool
    let onFrame: (CGRect?) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The bar's height, as last measured on screen.
    @State private var barHeight: CGFloat?

    private var place: PinnedFooterRules.Place {
        PinnedFooterRules.place(hasFooter: footer != nil, isKeyboardUp: isKeyboardUp)
    }

    func body(content: Content) -> some View {
        ZStack {
            // The bar's room stays while a keyboard is up, empty: the bottom edge keeps
            // one height and nothing above it is laid out again. The bar itself is taken
            // out: kept there transparent and hidden from VoiceOver (until 2026-12-24),
            // its buttons stayed in the accessibility tree, where XCTest found them and
            // VoiceOver could have read them, as "Now" behind the bar did (2026-12-18).
            if isKeyboardUp, let barHeight {
                Color.clear
                    .frame(maxWidth: .infinity)
                    .frame(height: barHeight)
            } else {
                content
                    .onGeometryChange(
                        for: CGFloat.self
                    ) { $0.size.height } action: { barHeight = $0 }
                    // Before its first measure (a keyboard up at the very start), unseen.
                    .opacity(isKeyboardUp ? 0 : 1)
                    .allowsHitTesting(!isKeyboardUp)
                    .accessibilityHidden(isKeyboardUp)
            }
        }
        .overlay {
            ZStack {
                if place == .overKeyboard, let footer {
                    FooterLane {
                        PinnedFooterRow(footer: footer, place: .overKeyboard)
                            .onGeometryChange(
                                for: CGRect.self
                            ) { $0.frame(in: .global) } action: { onFrame($0) }
                    }
                    .onDisappear { onFrame(nil) }
                    .transition(.opacity)
                }
            }
            .animation(reduceMotion ? nil : Theme.Motion.mark, value: place)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

/// The footer's lane: as wide as `ContentWidth.footer` allows in the page (all of the
/// page between its sides and margins upright; capped at a sheet's width on its side, and
/// never under the tab bar's row), centred on the screen like the tab bar.
private struct FooterLane<Content: View>: View {
    @ViewBuilder let content: Content
    @Environment(\.screenTurn) private var turn
    @State private var room = LaneRoom()

    var body: some View {
        let housing = SensorHousing(
            turn: turn,
            left: room.left,
            right: room.right
        )
        let sides = PageSides(
            left: room.left,
            right: room.right,
            housing: housing
        )
        let rule = ContentWidth.footer
        let width = rule.width(
            page: room.width,
            sides: sides,
            margin: Theme.Spacing.contentSide
        )
        content
            .frame(width: room.width > 0 ? width : nil)
            .padding(
                .leading,
                room.width > 0 ? rule.minX(
                    width: width,
                    page: room.width,
                    sides: sides,
                    margin: Theme.Spacing.contentSide
                ) : 0
            )
            .frame(maxWidth: .infinity, alignment: room.width > 0 ? .leading : .center)
            .onGeometryChange(for: LaneRoom.self) { proxy in
                LaneRoom(
                    width: proxy.size.width.rounded(),
                    left: proxy.safeAreaInsets.leading.rounded(),
                    right: proxy.safeAreaInsets.trailing.rounded()
                )
            } action: { room = $0 }
            // From screen edge to screen edge: the lane keeps to the page's sides itself.
            .ignoresSafeArea(.container, edges: .horizontal)
    }
}

private struct LaneRoom: Equatable {
    var width: CGFloat = 0
    var left: CGFloat = 0
    var right: CGFloat = 0
}

/// A footer's content in a row: its buttons, side by side and sharing its width, or
/// whatever the page gave.
private struct PinnedFooterRow: View {
    let footer: PinnedFooterItem
    let place: PinnedFooterRules.Place

    var body: some View {
        if let buttons = footer.buttons {
            HStack(spacing: Theme.Spacing.sm) {
                ForEach(buttons) { button in
                    PinnedFooterButtonView(
                        button: button,
                        identifier: PinnedFooterRules.identifier(button, place: place)
                    )
                }
            }
        } else if let content = footer.content {
            content
        }
    }
}

/// One built-in button: a glass capsule with its word only, the confirming one filled
/// with the tint; the buttons of a row share its width.
private struct PinnedFooterButtonView: View {
    let button: PinnedFooterButton
    let identifier: String

    var body: some View {
        let label = Group {
            if let symbol = button.symbol { Label(
                button.title,
                systemImage: symbol
            ) } else { Text(button.title) }
        }
            .font(.headline)
            .lineLimit(1)
            .frame(maxWidth: .infinity)
            .frame(height: Theme.Size.footerButton)
        Group {
            if button.role == .confirm {
                Button(action: button.action) { label }.buttonStyle(.glassProminent)
            } else {
                Button(action: button.action) { label }.buttonStyle(.glass)
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityLabel(button.spoken ?? button.title)
        .accessibilityIdentifier(identifier)
    }
}
