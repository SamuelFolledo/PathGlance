import CoreGraphics

// TODO: iOS-69 SheetMetrics, SheetRest, SheetScrollEdges and SheetDragTracker are replaced by FolledoUI's sheet detents and metrics; the numbers here that differ from UsualSpots' (the half rest, the grabber, the corner radius) go into PathGlance's theme. Their unit tests (SheetMetricsTests) are the behaviour to keep.
/// How a sheet sits on its screen.
enum AppSheetStyle {
    /// From the bottom edge: about half height, pull up for full, pull down to close.
    case sheet
    /// A small card in the middle of the screen, for one quick choice (a date).
    case popup
}

/// Where a sheet can come to rest.
enum SheetRest: Equatable {
    case expanded, half, closed

    /// A release faster than this, in points a second, is a flick.
    static let flick: CGFloat = 500

    /// Where the card comes to rest after being let go. A flick decides by its direction:
    /// down goes one step down (full to half, half to closed), up goes to full. A slow
    /// release goes to whichever resting place is nearest. `translation` is how far the
    /// finger moved the card (down is positive), `halfRest` how far below full height the
    /// card rests at half (zero when it has no half height).
    static func target(
        translation: CGFloat,
        velocity: CGFloat,
        isExpanded: Bool,
        full: CGFloat,
        halfRest: CGFloat
    ) -> SheetRest {
        let rest = isExpanded ? 0 : halfRest
        let position = rest + translation
        let hasHalf = halfRest > 0
        if velocity > flick {
            return isExpanded && hasHalf ? .half : .closed
        } else if velocity < -flick {
            return .expanded
        } else if !hasHalf {
            return position > full * 0.35 ? .closed : .expanded
        } else if position < halfRest / 2 {
            return .expanded
        } else if position < halfRest + (full - halfRest) * 0.4 {
            return .half
        } else {
            return .closed
        }
    }
}

/// The sizes of a sheet on its screen. The card is always laid out at full height and
/// only ever moved, never resized, so following the finger costs nothing.
struct SheetMetrics: Equatable {
    /// The card at full height: the screen's, less a gap at the top.
    let full: CGFloat
    /// How far below full height the card rests at half height. Zero when it has none.
    let halfRest: CGFloat
    let bottomInset: CGFloat
    /// A phone on its side has little height: the sheet is always full height there.
    let onlyFull: Bool
    /// The gap kept above a full-height card, and how far over full height it may be pulled.
    let topGap: CGFloat
    /// The room kept under the content, over the tab bar.
    let spare: CGFloat

    init(
        height: CGFloat,
        bottomInset: CGFloat,
        onlyFull: Bool,
        topGap: CGFloat,
        spare: CGFloat
    ) {
        self.bottomInset = bottomInset
        self.onlyFull = onlyFull
        self.topGap = topGap
        self.spare = spare
        full = height + bottomInset - topGap
        halfRest = onlyFull ? 0 : full - (height * 0.56 + bottomInset)
    }

    /// How far down from full height the card rests.
    func rest(isExpanded: Bool) -> CGFloat {
        isExpanded || onlyFull ? 0 : halfRest
    }

    /// Where the card is drawn while the finger has moved it by `drag`. It does not go
    /// above full height.
    func offset(isExpanded: Bool, drag: CGFloat) -> CGFloat {
        max(rest(isExpanded: isExpanded) + drag, -topGap)
    }

    /// The card runs under the tab bar and, at half height, off the screen: the content
    /// ends above both, with some room to spare.
    func bottomPadding(isExpanded: Bool) -> CGFloat {
        bottomInset + spare + rest(isExpanded: isExpanded)
    }

    /// Pushing up at the content's end may raise the card.
    func canGrow(isExpanded: Bool) -> Bool {
        !(isExpanded || onlyFull)
    }
}

/// Where a sheet's content stands in its scroll view: the two offsets it can be held at.
struct SheetScrollEdges: Equatable {
    var offsetY: CGFloat
    var contentHeight: CGFloat
    var boundsHeight: CGFloat
    var insetTop: CGFloat
    var insetBottom: CGFloat

    /// Within this of an edge counts as at it.
    static let tolerance: CGFloat = 0.5

    var top: CGFloat { -insetTop }

    /// Content that fits without scrolling has its end where its top is.
    var bottom: CGFloat { max(contentHeight + insetBottom - boundsHeight, -insetTop) }

    var isAtTop: Bool { offsetY <= top + SheetScrollEdges.tolerance }
    var isAtBottom: Bool { offsetY >= bottom - SheetScrollEdges.tolerance }
}

/// One drag on a sheet's content, as its scroll view's pan reports it. The content
/// scrolls until it reaches an edge in the drag's direction; from then on the card moves:
///
/// - pulling down at the content's top lowers or closes the card;
/// - pushing up at the content's end raises it, while it is not at full height;
/// - content that fits without scrolling is at both edges, so it always moves the card;
/// - a sideways drag (turning a page inside the sheet) never moves it.
struct SheetDragTracker: Equatable {
    enum Edge: Equatable { case top, bottom }

    /// The edge the card took this drag over from; `nil` while the content scrolls.
    private(set) var edge: Edge?
    /// The finger's translation when the card took over.
    private var anchor: CGFloat = 0
    private var lastTranslation: CGFloat = 0
    private var isIgnored = false
    private var hasCheckedDirection = false

    /// A finger went down, `y` from where the pan counts.
    mutating func began(y: CGFloat) {
        self = SheetDragTracker()
        lastTranslation = y
    }

    /// The finger moved. Returns the edge to hold the content at and how far the card
    /// has been moved, once the card has the drag.
    mutating func changed(
        x: CGFloat,
        y: CGFloat,
        isAtTop: Bool,
        isAtBottom: Bool,
        canGrow: Bool
    ) -> (edge: Edge, drag: CGFloat)? {
        guard !isIgnored else { return nil }
        if !hasCheckedDirection, x != 0 || y != 0 {
            hasCheckedDirection = true
            if abs(x) > abs(y) {
                isIgnored = true
                return nil
            }
        }
        if edge == nil {
            let delta = y - lastTranslation
            if delta > 0, isAtTop {
                edge = .top
                anchor = y
            } else if delta < 0, isAtBottom, canGrow {
                edge = .bottom
                anchor = y
            }
        }
        lastTranslation = y
        return edge.map { ($0, y - anchor) }
    }

    /// The finger lifted. Returns the edge and how far the card was moved if the card
    /// had the drag, and forgets the drag.
    mutating func ended(y: CGFloat) -> (edge: Edge, drag: CGFloat)? {
        defer { self = SheetDragTracker() }
        return edge.map { ($0, y - anchor) }
    }
}
