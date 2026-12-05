import SwiftUI

/// What the list on screen last reported about itself, for working out whether a row is
/// in view (`ListWindow`) and which rows to draw (`ListFrame`). A plain box, not view
/// state: it changes with every point scrolled, and nothing is redrawn for it.
final class ListWindowBox {
    var window = ListWindow()
    /// The height of every child of the list, at the text size in use.
    var rowHeight: CGFloat = 44
    /// The height of everything that scrolls, as the scroll view measures it.
    var contentHeight: CGFloat = 0
    /// An animation or a finger is moving the list.
    var isMoving = false
    /// What the list was last put in its place for.
    var place: ListPlace?
}

/// The scrolling rows of a train list, in the look chosen for the tab. Redrawn only when
/// the list itself, the look or the marked train changes, or when scrolling has gone far
/// enough for other rows to be needed.
///
/// The list draws `TrainList.slots`: a day's heading, an hour's, a route note or a train,
/// every one at the look's one height. What a look changes is a train's row
/// (`TrainsLook.row`) and what lies behind the rows; the taps, the menu, the marks of a
/// live, late or departed train and the marked row are the same in all of them.
///
/// Only the children near where the list stands are in the stack, with room of the
/// others' height above and below, and the list is kept in its place by distance, not by
/// a child's id: where everything lies is `ListFrame`'s to say.
struct TrainRows: View, Equatable {
    let list: TrainList
    let origin: Station
    let target: Station
    let look: TrainsLook
    /// Leading columns left out because they do not fit.
    let skipped: Int
    /// The destination's column was hidden with a tap on its name.
    let hidesTarget: Bool
    /// Where the list was last told to go from outside, which must reach the scroll view.
    let move: ListMove
    /// AM and PM after each time.
    let showsPeriod: Bool
    let hasHiddenColumns: Bool
    /// The line is suspended or has no live trains: scheduled rows are greyed.
    var dimsScheduled = false
    /// The train whose stops were opened last, by its `TrainChoice.key`: its row is marked.
    var chosenID: Double?
    /// The child that leads the list: read when the list is first drawn, written as it
    /// is scrolled.
    @Binding var topID: Double?
    let window: ListWindowBox
    let onSelectTrain: (TrainTime) -> Void
    let onMenu: (TrainRowAction) -> Void
    let onSettle: (Double) -> Void
    let onRefresh: () async -> Void

    /// How much the text size scales a row's height, in hundredths.
    @ScaledMetric(relativeTo: .body) private var scale: CGFloat = 100
    @State private var position = ScrollPosition()
    /// The children drawn for where the list stands, as its scroll view last said.
    @State private var shown: Range<Int>?
    /// Where the list is being put, until it is there.
    @State private var aim: ListAim?
    @State private var memo = SlotMemo()

    /// Every child of the list is this high: room for a late train's two lines.
    private var rowHeight: CGFloat { look.rowHeight(scale: scale) }

    static func == (lhs: TrainRows, rhs: TrainRows) -> Bool {
        lhs.list.version == rhs.list.version && lhs.skipped == rhs.skipped && lhs.hidesTarget == rhs.hidesTarget && lhs.move == rhs.move
            && lhs.showsPeriod == rhs.showsPeriod && lhs.hasHiddenColumns == rhs.hasHiddenColumns
            && lhs.origin == rhs.origin && lhs.target == rhs.target && lhs.dimsScheduled == rhs.dimsScheduled
            && lhs.look == rhs.look && lhs.chosenID == rhs.chosenID
    }

    /// What the scroll view says about itself as it scrolls.
    private struct Report: Equatable {
        var window: ListWindow
        var contentHeight: CGFloat
    }

    var body: some View {
        let height = rowHeight
        let slots = memo.slots(of: list, byHour: look.groupsByHour)
        let frame = ListFrame(count: slots.count, rowHeight: height)
        let place = ListPlace(version: list.version, look: look, rowHeight: height, move: move)
        let first = slots.first?.id, last = slots.last?.id
        // About to be put in its place (a new list, another look, a move): what will be
        // there is drawn at once.
        let coming = coming(place, slots: slots)
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(frame.pieces(drawn(coming ?? aim, frame: frame))) { piece in
                    switch piece {
                    case .gap(_, let height):
                        // Room for the rows that are not drawn. Never seen at rest: the
                        // rows drawn reach well past both ends of the screen.
                        Color.clear.frame(height: height)
                    case .rows(_, let range):
                        // Equatable: the blocks drawn change as the list scrolls, and the
                        // ones that stay must not be worked out again for that.
                        TrainBlock(slots: slots[range], version: list.version, columns: list.columns, now: list.now, origin: origin, target: target,
                                   look: look, rowHeight: height, skipped: skipped, hidesTarget: hidesTarget, showsPeriod: showsPeriod,
                                   hasHiddenColumns: hasHiddenColumns, dimsScheduled: dimsScheduled, chosenID: chosenID,
                                   first: first, last: last, onSelectTrain: onSelectTrain, onMenu: onMenu)
                            .equatable()
                            // Said outright, so nothing about where the list lies is a guess.
                            .frame(height: piece.height(rowHeight: height), alignment: .top)
                    }
                }
            }
        }
        .scrollPosition($position)
        // Another look has rows of another height, and so has another text size: the
        // list is laid out afresh, and put at the child it was on (`settle`).
        .id(frame.rowHeight)
        .id(look)
        .onScrollPhaseChange { _, phase in
            window.isMoving = phase != .idle
            if phase == .interacting {
                // A finger has the list: wherever it was being put no longer matters.
                aim = nil
            } else if phase == .idle {
                track(window.window, slots: slots, frame: frame)
                // Once scrolling settles, the other destinations' lists follow this one.
                if aim == nil, let topID { onSettle(topID) }
            }
        }
        // Where the list stands: for the rows to draw, the child that leads it, and for
        // telling whether the marked row is in view.
        .onScrollGeometryChange(for: Report.self) { geometry in
            Report(window: ListWindow(offset: geometry.contentOffset.y, height: geometry.containerSize.height,
                                      topInset: geometry.contentInsets.top, bottomInset: geometry.contentInsets.bottom),
                   contentHeight: geometry.contentSize.height)
        } action: { old, new in
            window.window = new.window
            window.rowHeight = height
            window.contentHeight = new.contentHeight
            // What is drawn may have changed under the list (another look's heights):
            // then where it stands says nothing until it has been put in its place.
            if settle(place, slots: slots, frame: frame, isFresh: true) { return }
            if aim == nil, !window.isMoving, let top = new.window.keepingTop(of: old.window) {
                position.scrollTo(y: top)
            } else {
                track(new.window, slots: slots, frame: frame)
            }
        }
        .onAppear {
            window.rowHeight = height
            settle(place, slots: slots, frame: frame)
        }
        // Another look has rows of another height and other headings, live times change
        // which rows there are, and the text size their height: the list is put again
        // at the child it was on. A move asked for from outside goes where it says.
        .onChange(of: place) {
            window.rowHeight = height
            settle(place, slots: slots, frame: frame)
        }
        .refreshable { await onRefresh() }
    }

    // MARK: Keeping the list's place

    /// Where the list is about to be put, when what it draws or where it was told to go
    /// has changed and it has not been put there yet.
    private func coming(_ place: ListPlace, slots: [TrainList.Slot]) -> ListAim? {
        switch ListSettle.after(window.place, place, top: topID, isAimed: aim != nil) {
        case .go(let id, let animated): return ListAim(index: index(of: id, in: slots), animated: animated)
        case .stay: return ListAim(index: index(of: topID, in: slots))
        case .shift, nil: return nil
        }
    }

    /// The children to draw. Being put somewhere, the list draws what is there; on its
    /// way by an animation, what it leaves as well.
    private func drawn(_ aim: ListAim?, frame: ListFrame) -> [Range<Int>] {
        guard let aim else { return [shown ?? frame.rows(around: window.window)] }
        let there = frame.rows(top: aim.index, in: window.window)
        if aim.animated, let shown { return [shown, there] }
        return [there]
    }

    private func index(of id: Double?, in slots: [TrainList.Slot]) -> Int {
        id.map { TrainList.index(of: $0, in: slots) } ?? 0
    }

    /// Puts the list in its place when what it draws, or where it was told to go, is no
    /// longer what it was last put in place for. Says whether it had to. `isFresh` says
    /// the scroll view has just said where it stands with what is drawn now.
    @discardableResult
    private func settle(_ place: ListPlace, slots: [TrainList.Slot], frame: ListFrame, isFresh: Bool = false) -> Bool {
        guard let step = ListSettle.after(window.place, place, top: topID, isAimed: aim != nil) else { return false }
        window.place = place
        switch step {
        case .go(let id, let animated):
            go(to: index(of: id, in: slots), animated: animated, slots: slots, frame: frame, isFresh: isFresh)
        case .stay:
            go(to: index(of: topID, in: slots), animated: false, slots: slots, frame: frame, isFresh: isFresh)
        case .shift:
            let index = index(of: topID, in: slots)
            if index != frame.topIndex(window.window) {
                go(to: index, part: frame.part(window.window), animated: false, slots: slots, frame: frame, isFresh: false)
            }
        }
        return true
    }

    /// Puts child `index` at the top of the list, with `part` of it scrolled past.
    private func go(to index: Int, part: CGFloat = 0, animated: Bool, slots: [TrainList.Slot], frame: ListFrame, isFresh: Bool) {
        let top = frame.place(top: index, part: part, in: window.window)
        if isFresh, abs(window.window.top - top) <= 1 {
            // It was laid out there: nothing is on its way.
            position.scrollTo(y: top)
            aim = nil
            track(window.window, slots: slots, frame: frame)
            return
        }
        aim = ListAim(index: index, part: part, animated: animated)
        if animated {
            withAnimation(Theme.Motion.scroll) { position.scrollTo(y: top) }
        } else {
            position.scrollTo(y: top)
        }
    }

    /// The scroll view said where the list stands: other rows may be needed and another
    /// child may lead it. While the list is being put somewhere, nothing is read from
    /// where it stands until it is there.
    private func track(_ place: ListWindow, slots: [TrainList.Slot], frame: ListFrame) {
        if let pending = aim {
            switch pending.step(frame: frame, window: place, isMoving: window.isMoving) {
            case .arrived:
                aim = nil
            case .follow:
                show(frame.rows(around: place))
                return
            case .again(let top):
                aim?.tries += 1
                position.scrollTo(y: top)
                return
            case .giveUp:
                aim = nil
            }
        }
        show(frame.rows(around: place))
        guard !slots.isEmpty else { return }
        let top = slots[frame.topIndex(place)].id
        if topID != top { topID = top }
    }

    private func show(_ rows: Range<Int>) {
        if shown != rows { shown = rows }
    }

    /// Between two cards of the Cards look.
    static let cardGap: CGFloat = 8
    /// How strong the brand color lies behind the marked row.
    static let chosenTint = 0.2
}
