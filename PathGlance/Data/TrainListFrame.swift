import CoreGraphics
import Foundation

/// Where every child of a train list lies, by distance from the list's top, and which of
/// them are handed to the stack to draw.
///
/// A list has about 2,260 children for its 22 days. A lazy stack told to stand at one of
/// them by its id lays out every child above it, each time it is laid out afresh: a third
/// of a second at the present, twice that two weeks ahead (measured 2026-12-04). So the
/// list is carried by distance instead. Only the children near where it stands are
/// drawn (`rows`), plain room of the others' height stands above and below them
/// (`pieces`), and the list is put at a child by the distance worked out here
/// (`offset(top:in:)`).
///
/// That works because every child is one height in a look: a train, a day's heading and
/// a route note are each `TrainsLook.rowHeight` high, and the gap between two cards of the Cards look is inside that height
/// (`TrainRows.cardGap`). The height is the one the rows themselves are given, at the
/// text size in use (`TrainsLook.rowHeight(scale:)`).
struct ListFrame: Equatable, Sendable {
    /// How many children the list has: `TrainList.slots().count`.
    var count: Int
    /// The height of each, at the text size in use.
    var rowHeight: CGFloat

    /// How far beyond each end of the screen children are kept drawn, so a fast scroll
    /// does not outrun them: a row or two, whatever the rows' height. Every child drawn is
    /// made, and the screen's own height already holds the rows under the header and the
    /// tab bar, so the margin is small (2026-12-15; 600 points, two thirds of a screen,
    /// while the blocks were lazy).
    static let marginHeight: CGFloat = 50
    /// The children are drawn in blocks of this many, so what is drawn changes once in
    /// that many rows scrolled and not with every row. A block is a plain stack, every
    /// row of it made (`TrainBlock`), so blocks are small: 4 since 2026-12-15, when the
    /// blocks stopped being lazy stacks of 20 (the fall on its side, docs/app/trains.md).
    static let step = 4
    /// The height taken for the screen before the scroll view has said its own.
    static let assumedHeight: CGFloat = 1000

    init(count: Int, rowHeight: CGFloat) {
        self.count = max(count, 0)
        self.rowHeight = max(rowHeight, 1)
    }

    /// The frame of a list of `count` children in `look`, at a text size that scales a
    /// row by `scale` hundredths.
    init(count: Int, look: TrainsLook, scale: CGFloat) {
        self.init(count: count, rowHeight: look.rowHeight(scale: scale))
    }

    /// How many children the margin is, at this height of row.
    var margin: Int { Int((ListFrame.marginHeight / rowHeight).rounded(.up)) }

    /// The height of the whole list.
    var height: CGFloat { CGFloat(count) * rowHeight }

    /// How far down the list child `index` begins.
    func top(of index: Int) -> CGFloat {
        CGFloat(index) * rowHeight
    }

    /// The child that lies `y` down the list. Above the list it is the first, below it
    /// the last.
    func index(at y: CGFloat) -> Int {
        min(max(Int((y / rowHeight).rounded(.down)), 0), max(count - 1, 0))
    }

    /// The child that leads the list: the one at the top of what the header and the
    /// pinned column names leave free. Half a point of slack, since positions are
    /// rounded to pixels.
    func topIndex(_ window: ListWindow) -> Int {
        index(at: window.top + 0.5)
    }

    /// How far down the list its free top has to be (`ListWindow.top`) for child `index`
    /// to lead it, right under the header and the column names, with `part` of that
    /// child's height already scrolled past. Near the end the list stops where it has
    /// no more to show, as a scroll by hand does.
    func place(top index: Int, part: CGFloat = 0, in window: ListWindow) -> CGFloat {
        let wanted = top(of: min(max(index, 0), max(count - 1, 0))) + min(max(part, 0), rowHeight)
        guard window.height > 0 else { return wanted }
        let most = max(0, height - (window.height - window.topInset - window.bottomInset))
        return min(wanted, most)
    }

    /// How much of the child that leads the list has been scrolled past, under the
    /// header: kept when the rows change under a list at rest, so nothing is seen to move.
    func part(_ window: ListWindow) -> CGFloat {
        min(max(window.top - top(of: topIndex(window)), 0), rowHeight)
    }

    /// The children to draw while the list stands at `window`: what is on screen, the
    /// margin beyond each end, out to the next step.
    func rows(around window: ListWindow) -> Range<Int> {
        guard count > 0 else { return 0..<0 }
        let height = window.height > 0 ? window.height : ListFrame.assumedHeight
        let first = index(at: window.offset), last = index(at: window.offset + height)
        let step = ListFrame.step
        let lower = max(Int((Double(first - margin) / Double(step)).rounded(.down)) * step, 0)
        let upper = min(Int((Double(last + 1 + margin) / Double(step)).rounded(.up)) * step, count)
        return lower..<max(upper, lower)
    }

    /// The children VoiceOver may read while the list stands at `window`: those that can
    /// be seen, with at least half their height in the room the header, the pinned column
    /// names and the tab bar leave free (the owner, 2026-12-20: "VoiceOver should only
    /// say the currently visible trains, not including the items behind the header").
    /// The others drawn, under the header, behind the tab bar or in the margin beyond the
    /// screen, are left out of the accessibility tree. Before the scroll view has said
    /// its height nothing is known, and every child is.
    func heard(in window: ListWindow) -> Range<Int> {
        guard count > 0, window.height > 0 else { return 0..<count }
        let top = window.top
        let bottom = window.offset + window.height - max(window.bottomInset, window.bottomCover)
        // A child's middle, (i + ½) × height, lies between the room's top and its bottom.
        let lower = Int((top / rowHeight - 0.5).rounded(.up))
        let upper = Int((bottom / rowHeight - 0.5).rounded(.down)) + 1
        let first = min(max(lower, 0), count), last = min(max(upper, 0), count)
        return first..<max(first, last)
    }

    /// The part of `heard` inside one block of children, as the block is told it: an
    /// empty part is always written at the block's start, so a block wholly out of the
    /// room is the same block whichever side of the room it lies on, and is not drawn
    /// again for passing from one side to the other.
    static func heard(_ heard: Range<Int>, in block: Range<Int>) -> Range<Int> {
        let part = heard.clamped(to: block)
        return part.isEmpty ? block.lowerBound..<block.lowerBound : part
    }

    /// What VoiceOver may read of the list now: what was last worked out where it stood
    /// (`remembered`), or, before that, what `window` gives. A list that is not the one on
    /// screen (`isShown` false: another destination's page, which the pager keeps drawn
    /// beside the screen) is heard nowhere; it is heard once it is chosen.
    func heard(
        _ remembered: Range<Int>?,
        in window: ListWindow,
        isShown: Bool
    ) -> Range<Int> {
        guard isShown else { return 0..<0 }
        return remembered ?? heard(in: window)
    }

    /// The children to draw for the list to be put with child `index` leading it.
    func rows(top index: Int, in window: ListWindow) -> Range<Int> {
        var there = window
        there.offset = place(top: index, in: window) - window.topInset
        return rows(around: there)
    }

    /// The children to draw for the list to scroll from where it stands to child
    /// `index` leading it: what is on screen now, what will be, and everything between,
    /// so no empty room passes by on the way.
    func rows(from window: ListWindow, toTop index: Int) -> Range<Int> {
        let here = rows(around: window), there = rows(top: index, in: window)
        return min(here.lowerBound, there.lowerBound)..<max(here.upperBound, there.upperBound)
    }

    /// The children to draw for an animated move from `window` to child `index`
    /// leading the list: everything on the way when that is within `longestRun`
    /// screens, otherwise only the two ends.
    func rows(scrollingFrom window: ListWindow, toTop index: Int) -> [Range<Int>] {
        if runUp(to: place(top: index, in: window), from: window.top, in: window) == nil {
            return [rows(from: window, toTop: index)]
        }
        return [rows(around: window), rows(top: index, in: window)]
    }

    /// The most a list is scrolled by an animation, in screens: what lies between is
    /// drawn for the move, and a list is not drawn by the thousand rows.
    static let longestRun: CGFloat = 2

    /// Where an animated move to `wanted` starts from when the list stands at `top`,
    /// further away than `longestRun` screens: that far short of `wanted`, on the side
    /// the list comes from. The list is put there at once and scrolls the rest, so a
    /// move across days reads as one scroll and takes no longer than a short one. `nil`
    /// when the list is near enough to scroll the whole way.
    func runUp(to wanted: CGFloat, from top: CGFloat, in window: ListWindow) -> CGFloat? {
        let most = (window.height > 0 ? window.height : ListFrame.assumedHeight) * ListFrame.longestRun
        guard abs(wanted - top) > most else { return nil }
        return wanted > top ? wanted - most : wanted + most
    }

    /// Whether the way back to child `home` is offered while the list stands at
    /// `window` (`BackToTop`): the home is the next train, an item is a row of the look
    /// at the text size in use, and the room is what the header, the column names and
    /// the tab bar leave free.
    func backToTop(home: Int, in window: ListWindow) -> BackToTop {
        BackToTop(
            top: window.top,
            home: place(top: home, in: window),
            height: window.height,
            covered: window.topInset + max(window.bottomInset, window.bottomCover),
            homeHeight: rowHeight,
            itemHeight: rowHeight
        )
    }

    /// One stretch of the list as it is handed to the stack.
    enum Piece: Equatable, Identifiable, Sendable {
        /// Room for children that are not drawn, as high as they are together. `id`
        /// counts the gaps from the top.
        case gap(id: Int, height: CGFloat)
        /// Children drawn: one block of `step` of them (fewer at the list's end). `id`
        /// is the block's number in the list, so a block is the same piece for as long
        /// as it is drawn, whatever is drawn around it.
        case rows(id: Int, Range<Int>)

        /// Blocks count up from zero, gaps down from minus one.
        var id: Int {
            switch self {
            case .gap(let id, _): return -1 - id
            case .rows(let id, _): return id
            }
        }

        /// How high the piece is in a list whose children are `rowHeight` high.
        func height(rowHeight: CGFloat) -> CGFloat {
            switch self {
            case .gap(_, let height): return height
            case .rows(_, let range): return CGFloat(range.count) * rowHeight
            }
        }
    }

    /// The whole list, top to bottom, with `ranges` drawn and room for the rest. What is
    /// drawn is widened to whole blocks of `step` children, and each block is a piece of
    /// its own: a block that stays drawn as the list scrolls is not touched by the ones
    /// that come and go. The pieces together are always exactly as high as the list, so
    /// nothing that is drawn or not changes where anything lies.
    func pieces(_ ranges: [Range<Int>]) -> [Piece] {
        let step = ListFrame.step
        var blocks = Set<Int>()
        for range in ranges.map({ $0.clamped(to: 0..<count) }) where !range.isEmpty {
            blocks.formUnion(range.lowerBound / step...(range.upperBound - 1) / step)
        }
        var pieces: [Piece] = []
        var reached = 0, gaps = 0
        for block in blocks.sorted() {
            let rows = block * step..<min((block + 1) * step, count)
            if rows.lowerBound > reached {
                pieces.append(.gap(id: gaps, height: top(of: rows.lowerBound - reached)))
                gaps += 1
            }
            pieces.append(.rows(id: block, rows))
            reached = rows.upperBound
        }
        if reached < count {
            pieces.append(.gap(id: gaps, height: top(of: count - reached)))
        }
        return pieces
    }
}

/// Where a list is being put from code, until its scroll view says it is there.
struct ListAim: Equatable, Sendable {
    /// The child that is to lead the list.
    var index: Int
    /// How much of that child's height is to be scrolled past already.
    var part: CGFloat = 0
    /// The list scrolls there; otherwise it is simply put there.
    var animated = false
    /// How many times the scroll view has been asked again.
    var tries = 0
    /// A long animated move starts from here (`ListFrame.runUp`): the list is put at
    /// this distance at once and scrolls from it, and what lies between here and its
    /// end is drawn for the whole of the way. `nil` for any other move.
    var via: CGFloat?

    /// A scroll view that has not gone where it was told is asked this many times more.
    static let mostTries = 4

    /// Whether a run under way for `aim` goes on when the list is told, without an
    /// animation, to stand at child `index`: only when that is where the run ends.
    static func keepsRunning(_ aim: ListAim, to index: Int, part: CGFloat) -> Bool {
        aim.animated && aim.index == index && aim.part == part
    }

    /// What to do when the scroll view says where it now stands.
    enum Step: Equatable, Sendable {
        /// It is there: the list is its own again.
        case arrived
        /// On its way, by an animation: draw what it passes.
        case follow
        /// Not there and not moving: ask again for this place.
        case again(CGFloat)
        /// Asked often enough, or something else is moving the list: leave it to that.
        case giveUp
    }

    /// `isMoving` says a run of the list (`ScrollRunner`) or a finger is carrying it.
    func step(frame: ListFrame, window: ListWindow, isMoving: Bool) -> Step {
        let wanted = frame.place(top: index, part: part, in: window)
        if abs(window.top - wanted) <= 1 { return .arrived }
        if isMoving { return animated ? .follow : .giveUp }
        return tries < ListAim.mostTries ? .again(wanted) : .giveUp
    }
}

/// A move of the list asked for from outside its rows: where to, and how.
struct ListMove: Equatable, Sendable {
    /// The child to put at the top, by its id.
    var id: Double?
    /// Goes up with each move, so the same place asked for twice is two moves.
    var serial = 0
    var animated = false

    /// The move after this one.
    func next(to id: Double, animated: Bool) -> ListMove {
        ListMove(id: id, serial: serial + 1, animated: animated)
    }
}

extension ListWindow {
    /// How far down the list the top of what is free lies: right under the header and
    /// the pinned column names. This is the distance a scroll view is told to go to.
    var top: CGFloat { offset + topInset }


    /// The header or the column names grew or shrank while the list was at rest (a
    /// banner came or went): where the list's free top has to be put to keep the same
    /// train right under them, or `nil` when it is there already or nothing over the
    /// list changed.
    ///
    /// The room left to the rows between the insets staying the same is not a change
    /// over the list: the scroll view has only begun to count, as its inset, room it
    /// already kept clear. A list's first reports leave the header's room out of both
    /// the inset and the height, and the scroll view counts it in at some later
    /// layout, often the first touch; taken for the header growing, that put the list
    /// back and cancelled the first drag (2026-12-24).
    func keepingTop(of old: ListWindow) -> CGFloat? {
        guard topInset != old.topInset, abs(old.top - top) > 0.5 else { return nil }
        guard abs(rowRoom - old.rowRoom) > 0.5 else { return nil }
        return max(old.top, 0)
    }

    /// The height between the top and bottom insets: what the scroll view itself
    /// reports as its size.
    var rowRoom: CGFloat { height - topInset - bottomInset }
}

/// What says where a list's children lie and where it was last told to go. When it
/// changes, the list is put in its place again (`ListSettle`).
struct ListPlace: Equatable, Sendable {
    var version: UUID
    var look: TrainsLook
    var rowHeight: CGFloat
    var move: ListMove
}

/// What a list does when what it draws has changed.
enum ListSettle: Equatable, Sendable {
    /// Go to the child with this id: the list is new, or was told to move.
    case go(Double?, animated: Bool)
    /// The look or the text size changed the heights, or the list was on its way: put
    /// it again at the child that led it.
    case stay
    /// Other rows at the same heights: the child that led the list is put back exactly
    /// where it stood, so the list moves only by the rows that came or went above it.
    case shift

    /// `old` is what the list was last put in place for, `nil` for a list never drawn.
    /// `top` is the child that leads it; `isAimed` says it was on its way somewhere.
    static func after(
        _ old: ListPlace?,
        _ new: ListPlace,
        top: Double?,
        isAimed: Bool
    ) -> ListSettle? {
        guard let old else { return .go(new.move.id ?? top, animated: false) }
        if old == new { return nil }
        if old.move != new.move { return .go(new.move.id ?? top, animated: new.move.animated) }
        if old.look != new.look || old.rowHeight != new.rowHeight || isAimed { return .stay }
        return .shift
    }
}

extension ListSettle {
    /// Whether where the list was last said to stand still holds for `new`: the same
    /// rows at the same heights, so only where it was told to go has changed. Then a
    /// list told to go where it already stands has arrived, and is not left waiting
    /// for a scroll that will never come: left waiting, it was put back at that place
    /// after the next scroll that no finger made (seen 2026-12-12: a second tap on
    /// the Trains tab at the next train, then a scroll by the screen reader).
    static func keepsLayout(_ old: ListPlace?, _ new: ListPlace) -> Bool {
        guard let old else { return false }
        return old.version == new.version && old.look == new.look && old.rowHeight == new.rowHeight
    }
}

extension TrainList {
    /// The number of the child with this id among `slots`, or of the first one after it
    /// when the list no longer draws that id (an hour's heading in a look without them).
    /// Past the end it is the last. `slots` are in the order of their ids.
    static func index(of id: Double, in slots: [Slot]) -> Int {
        var low = 0, high = slots.count
        while low < high {
            let middle = (low + high) / 2
            if slots[middle].id < id { low = middle + 1 } else { high = middle }
        }
        return min(low, max(slots.count - 1, 0))
    }
}

/// What a list draws, kept from one drawing to the next: the list is asked again only
/// when it has changed, not each time the drawn children move on. The
/// same for what the look adds to the slots (`SlotLayout`): worked out once a list and a
/// look, not at every block scrolled (2026-12-14: the card's edges were worked out over
/// all 3,000 children each time the drawn blocks changed).
final class SlotMemo {
    private var version: UUID?
    private var slots: [TrainList.Slot] = []
    private var layout: SlotLayout?

    func slots(of list: TrainList) -> [TrainList.Slot] {
        if version != list.version {
            slots = list.slots()
            version = list.version
            layout = nil
        }
        return slots
    }

    /// The slots of `list` in `look`, with what the look draws beside them.
    func layout(of list: TrainList, look: TrainsLook) -> SlotLayout {
        let slots = slots(of: list)
        if let layout, layout.look == look { return layout }
        let made = SlotLayout(slots: slots, look: look)
        layout = made
        return made
    }
}

/// A list's slots as one look draws them: the children that carry a card's ends where a
/// new date starts (`TrainsLook.sectionEdges`) and the Timeline look's rail beside each
/// (`TimelineRail`).
struct SlotLayout {
    let look: TrainsLook
    let slots: [TrainList.Slot]
    /// The ids of the children that end a card, and that start one.
    let sectionEnds: Set<Double>
    let sectionStarts: Set<Double>
    /// The rail beside each slot, at the same index; empty in a look with no rail.
    let rails: [TimelineRail]

    init(slots: [TrainList.Slot], look: TrainsLook) {
        self.look = look
        self.slots = slots
        let edges = look.sectionEdges(
            isDayHeading: slots.map { if case .dayDivider = $0.kind { return true } else { return false } }
        )
        sectionEnds = Set(edges.ends.map { slots[$0].id })
        sectionStarts = Set(edges.starts.map { slots[$0].id })
        rails = look == .timeline ? TimelineRail.rails(slots) : []
    }
}

/// What a line's list puts off while it is not on screen. Each line whose tab has been
/// opened keeps its list, and laying a list out costs the main thread a few hundredths
/// of a second. So a list that cannot be seen is not touched: it takes a new look, and
/// follows the list on screen to another time of day, when it comes on screen (its tab
/// is tapped, or a sideways swipe brings it in), not before.
struct ListStandby: Equatable, Sendable {
    /// The look the list was last drawn in.
    private(set) var drawn: TrainsLook?
    /// The lists were moved while this one was off screen: it has still to follow.
    private(set) var owesMove = false

    /// The look to draw now. `isActive` says the list is on screen or its tab is the
    /// one chosen. A list never drawn takes the look there is.
    mutating func look(wanted: TrainsLook, isActive: Bool) -> TrainsLook {
        if isActive || drawn == nil { drawn = wanted }
        return drawn ?? wanted
    }

    /// The lists were moved to another time. Says whether this one moves now; if not,
    /// it is remembered that it has to.
    mutating func moved(isActive: Bool) -> Bool {
        owesMove = !isActive
        return isActive
    }

    /// The list came on screen. Says whether it has a move to catch up on.
    mutating func cameOnScreen() -> Bool {
        defer { owesMove = false }
        return owesMove
    }
}

/// A `ListStandby` kept beside a view, changed while it draws without drawing it again.
final class ListStandbyBox {
    var value = ListStandby()
}
