import CoreGraphics

/// Where a loading screen puts its name: about a fifth of the way down, never under the
/// status bar, and never so low that the words and the bottom have no room. The words
/// then sit halfway between the name and the bottom (two equal spacers in the view).
enum LoadingLayout {
    /// The share of the screen's height above the name.
    static let titleShare: CGFloat = 0.2
    /// The least room between the status bar and the name.
    static let titleClearance: CGFloat = 24

    /// The space above the name on a screen `height` high whose status bar (safe area)
    /// is `topInset` high. `height` is the whole screen, safe areas included.
    static func titleTop(height: CGFloat, topInset: CGFloat) -> CGFloat {
        max(height * titleShare, topInset + titleClearance)
    }

    /// How much larger than the system's text styles the screen's words are: 75% (the
    /// owner, 2026-12-08). The sizes below are at the phone's default text size; the name,
    /// the words and the credit grow and shrink with it from there, the tabs do not.
    static let textScale: CGFloat = 1.75
    /// The name: a large title (34) made larger.
    static let titleSize: CGFloat = 34 * textScale
    /// The bold line: a headline (17) made larger.
    static let headlineSize: CGFloat = 17 * textScale
    /// The lines under it: a subheadline (15) made larger.
    static let detailSize: CGFloat = 15 * textScale
    /// A tab's name: a caption (12) made larger.
    static let tabTitleSize: CGFloat = 12 * textScale
    /// A tab's symbol (22) made larger, in a frame as much taller (28), so the names line up.
    static let tabSymbolSize: CGFloat = 22 * textScale
    static let tabSymbolHeight: CGFloat = 28 * textScale
    /// The credit at the bottom: its small lead ("Developed by"), a caption (12), over the
    /// maker's name, a subheadline (15), both made larger.
    static let creditLeadSize: CGFloat = 12 * textScale
    static let creditNameSize: CGFloat = 15 * textScale

    /// A screen less high than this (a phone on its side) cannot hold the words at 75%
    /// larger: the credit ran off the bottom (2026-12-12). Every iPhone held upright is
    /// taller (the smallest, 568).
    static let shortScreen: CGFloat = 568

    /// What every size above is multiplied by on a screen `height` high, safe areas
    /// included: 1 on a tall screen; on a short one the words go back to their text
    /// styles' own sizes, so the name, the words, the sections, the train and the credit
    /// all fit.
    static func sizeFactor(height: CGFloat) -> CGFloat {
        height < shortScreen ? 1 / textScale : 1
    }

    /// The train on a track `width` long: as long as the share of it the design page's
    /// screen gives it (96 of 176), at the figure's own proportions, and no longer than
    /// the track.
    static func trainSize(trackWidth width: CGFloat, cars: Int) -> CGSize {
        let length = min(width, width * 96 / 176)
        return CGSize(
            width: length,
            height: length * TrainFigure.height / TrainFigure.width(cars: cars)
        )
    }
}
