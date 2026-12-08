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

    /// The train on a track `width` long: as long as the share of it the design page's
    /// screen gives it (96 of 176), at the figure's own proportions, and no longer than
    /// the track.
    static func trainSize(trackWidth width: CGFloat, cars: Int) -> CGSize {
        let length = min(width, width * 96 / 176)
        return CGSize(width: length, height: length * TrainFigure.height / TrainFigure.width(cars: cars))
    }
}
