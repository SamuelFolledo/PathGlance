import Foundation

// TODO: iOS-65 The order a tab view's parts stand in belongs to FolledoUI's tab container: the owner's default (2026-12-13)
// is the tab bar over sheets, and a page's footer and floating buttons under them, with a switch to put the bar under too.
/// The order the parts of a screen with tabs stand in, from the bottom up, and what that
/// means for the tab bar while a sheet is up (the owner, 2026-12-13: "the footerview of a
/// FullScreen View like TabViews … should not be on top of any sheet … I actually prefer
/// the tabbar on top of a sheet … but can be toggled off").
///
/// - The page's own content.
/// - What the page pins over its bottom: its footer (Cancel and Save) and what floats
///   (Back to top). They belong to the page, so a sheet over the page covers them.
/// - Sheets and popups.
/// - The tab bar with the button beside it: **over the sheets by default**, so it stays
///   in view and in reach while one is up; with `underSheets` it is under them, and
///   since a sheet covers it there, it is not shown or touched while one is up.
///
/// The footer still slides up from the bar and stands just above it, and while a
/// keyboard is up it stands in the bar's place (`PinnedFooterRules.place`): the bar's
/// layer, over the keyboard.
enum ScreenLayers: Equatable, Sendable {
    /// The tab bar is over every sheet and popup: the default.
    case barAboveSheets
    /// The tab bar is under the sheets.
    case barUnderSheets

    /// One part of the screen.
    enum Layer: Equatable, Sendable {
        case page
        /// The page's pinned footer and its floating buttons.
        case pageFooter
        case sheets
        case tabBar
    }

    /// The layers from the bottom up.
    var order: [Layer] {
        switch self {
        case .barAboveSheets: return [.page, .pageFooter, .sheets, .tabBar]
        case .barUnderSheets: return [.page, .pageFooter, .tabBar, .sheets]
        }
    }

    /// Whether `layer` is drawn over `other`.
    func isAbove(_ layer: Layer, _ other: Layer) -> Bool {
        (order.firstIndex(of: layer) ?? 0) > (order.firstIndex(of: other) ?? 0)
    }

    /// Whether the tab bar is shown and takes touches: always over the sheets; under
    /// them, only while no sheet or popup is up.
    func showsBar(isSheetUp: Bool) -> Bool {
        isAbove(.tabBar, .sheets) || !isSheetUp
    }
}
