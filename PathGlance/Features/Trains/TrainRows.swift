import SwiftUI
#if DEBUG
import os
#endif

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
/// The list draws `TrainList.slots`: a day's heading, a route note or a train,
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
    var dimsScheduled = TrainDim.none
    /// The train whose stops were opened last, by its `TrainChoice.key`: its row is marked.
    var chosenID: Double?
    /// The child that leads the list: read when the list is first drawn, written as it
    /// is scrolled.
    @Binding var topID: Double?
    /// Whether the way back to the next train is offered where the list stands
    /// (`BackToTop`): written as it is scrolled.
    /// `nil` until the rows have stood somewhere and can say.
    @Binding var isAway: Bool?
    /// This is the list on screen: where it comes to rest is where the others follow.
    /// Compared, so `onSettle` is never an old one.
    var settles = true
    /// What lies over the bottom of the list: the tab bar, which the list runs under.
    var bottomCover: CGFloat = 0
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
    /// The children VoiceOver may read where the list stands, as its scroll view last
    /// said (`ListFrame.heard`): the others drawn are left out of the accessibility tree.
    /// It changes once a row scrolled, and only the blocks at its two ends hear of it.
    @State private var heard: Range<Int>?
    /// Where the list is being put, until it is there.
    @State private var aim: ListAim?
    @State private var memo = SlotMemo()
    /// Carries the list to where it was told to scroll, a frame at a time.
    @State private var runner = ScrollRunner()

    /// Every child of the list is this high: room for a late train's two lines.
    private var rowHeight: CGFloat { look.rowHeight(scale: scale) }

    static func == (lhs: TrainRows, rhs: TrainRows) -> Bool {
        lhs.list.version == rhs.list.version && lhs.skipped == rhs.skipped && lhs.hidesTarget == rhs.hidesTarget && lhs.move == rhs.move
            && lhs.showsPeriod == rhs.showsPeriod && lhs.hasHiddenColumns == rhs.hasHiddenColumns
            && lhs.origin == rhs.origin && lhs.target == rhs.target && lhs.dimsScheduled == rhs.dimsScheduled
            && lhs.look == rhs.look && lhs.chosenID == rhs.chosenID && lhs.settles == rhs.settles && lhs.bottomCover == rhs.bottomCover
    }

    /// What the scroll view says about itself as it scrolls.
    private struct Report: Equatable {
        var window: ListWindow
        var contentHeight: CGFloat
    }

    var body: some View {
        let height = rowHeight
        // The slots, the card's edges and the timeline's rail, worked out once a list
        // and a look (`SlotMemo`).
        let layout = memo.layout(of: list, look: look)
        let slots = layout.slots
        let frame = ListFrame(count: slots.count, rowHeight: height)
        let place = ListPlace(
            version: list.version,
            look: look,
            rowHeight: height,
            move: move
        )
        let first = slots.first?.id, last = slots.last?.id
        // The list's home: the next train, as the list was built.
        let home = list.rowID(for: list.now).map { TrainList.index(of: $0, in: slots) }
        // About to be put in its place (a new list, another look, a move): what will be
        // there is drawn at once.
        let coming = coming(place, slots: slots)
        // What VoiceOver may read, read here in the body and not inside the stack's
        // closure: read only there, a change of it did not draw the rows again, and rows
        // that had gone under the header stayed in the tree (seen 2026-12-20).
        let heard = frame.heard(heard, in: window.window, isShown: settles)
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
                        TrainBlock(
                            slots: slots[range],
                            version: list.version,
                            columns: list.columns,
                            now: list.now,
                            origin: origin,
                            target: target,
                            look: look,
                            rowHeight: height,
                            skipped: skipped,
                            hidesTarget: hidesTarget,
                            showsPeriod: showsPeriod,
                            hasHiddenColumns: hasHiddenColumns,
                            dimsScheduled: dimsScheduled,
                            chosenID: chosenID,
                            first: first,
                            last: last,
                            sectionEnds: layout.sectionEnds,
                            sectionStarts: layout.sectionStarts,
                            rails: layout.rails.isEmpty ? [] : layout.rails[range],
                            heard: ListFrame.heard(heard, in: range),
                            onSelectTrain: onSelectTrain,
                            onMenu: onMenu
                        )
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
            ListAimLog.note(
                "phase \(phase)",
                window: window.window,
                frame: frame,
                home: home
            )
            if phase == .interacting {
                // A finger has the list: wherever it was being put no longer matters.
                runner.stop()
                aim = nil
            } else if phase == .idle {
                track(
                    window.window,
                    slots: slots,
                    frame: frame,
                    home: home
                )
                // Once scrolling settles, the other destinations' lists follow this one.
                if aim == nil, settles, let topID { onSettle(topID) }
            }
        }
        // Where the list stands: for the rows to draw, the child that leads it, and for
        // telling whether the marked row is in view.
        .onScrollGeometryChange(for: Report.self) { geometry in
            // The scroll view gives its size less its insets: the list's whole height
            // on screen is that and the insets together.
            Report(
                window: ListWindow(
                    offset: geometry.contentOffset.y,
                    height: geometry.containerSize.height + geometry.contentInsets.top + geometry.contentInsets.bottom,
                    topInset: geometry.contentInsets.top,
                    bottomInset: geometry.contentInsets.bottom,
                    bottomCover: bottomCover
                ),
                contentHeight: geometry.contentSize.height
            )
        } action: { old, new in
            window.window = new.window
            window.rowHeight = height
            if abs(new.window.offset - old.window.offset) > 150 || new.window.height != old.window.height || new.window.topInset != old.window.topInset {
                ListAimLog.note(
                    "seen offset \(old.window.offset)->\(new.window.offset) height \(old.window.height)->\(new.window.height) inset \(old.window.topInset)/\(old.window.bottomInset)->\(new.window.topInset)/\(new.window.bottomInset) content \(old.contentHeight)->\(new.contentHeight) drawn=\(shown.map { "\($0)" } ?? "none") moving=\(window.isMoving) aimed=\(aim != nil)",
                    window: new.window,
                    frame: frame,
                    home: home
                )
            }
            window.contentHeight = new.contentHeight
            // What is drawn may have changed under the list (another look's heights):
            // then where it stands says nothing until it has been put in its place.
            if settle(
                place,
                slots: slots,
                frame: frame,
                home: home,
                isFresh: true
            ) { return }
            if aim == nil, !window.isMoving, let top = new.window.keepingTop(of: old.window) {
                ListAimLog.note(
                    "keepTop inset \(old.window.topInset)->\(new.window.topInset) to=\(top)",
                    window: new.window,
                    frame: frame,
                    home: home
                )
                position.scrollTo(y: top)
            } else {
                track(
                    new.window,
                    slots: slots,
                    frame: frame,
                    home: home
                )
            }
        }
        .onAppear {
            window.rowHeight = height
            settle(
                place,
                slots: slots,
                frame: frame,
                home: home
            )
        }
        // Another look has rows of another height and other headings, live times change
        // which rows there are, and the text size their height: the list is put again
        // at the child it was on. A move asked for from outside goes where it says.
        .onChange(of: place) {
            window.rowHeight = height
            settle(
                place,
                slots: slots,
                frame: frame,
                home: home
            )
        }
        .onChange(of: bottomCover, initial: true) {
            window.window.bottomCover = bottomCover
            if aim == nil {
                watch(window.window, frame: frame, home: home)
                hear(frame.heard(in: window.window))
            }
        }
        .refreshable { await onRefresh() }
    }

    // MARK: Keeping the list's place

    /// Where the list is about to be put, when what it draws or where it was told to go
    /// has changed and it has not been put there yet.
    private func coming(_ place: ListPlace, slots: [TrainList.Slot]) -> ListAim? {
        switch ListSettle.after(
            window.place,
            place,
            top: topID,
            isAimed: aim != nil
        ) {
        case .go(let id, let animated): return ListAim(
            index: index(of: id, in: slots),
            animated: animated
        )
        case .stay: return ListAim(index: index(of: topID, in: slots))
        case .shift, nil: return nil
        }
    }

    /// The children to draw. Being put somewhere, the list draws what is there; on its
    /// way by an animation, everything from where it stands to there. A long move is
    /// first put at the start of its run (`ListAim.via`): what it leaves is not drawn.
    private func drawn(_ aim: ListAim?, frame: ListFrame) -> [Range<Int>] {
        guard let aim else { return [shown ?? frame.rows(around: window.window)] }
        var start = window.window
        if let via = aim.via { start.offset = via - start.topInset }
        if aim.animated { return frame.rows(scrollingFrom: start, toTop: aim.index) }
        return [frame.rows(top: aim.index, in: window.window)]
    }

    private func index(of id: Double?, in slots: [TrainList.Slot]) -> Int {
        id.map { TrainList.index(of: $0, in: slots) } ?? 0
    }

    /// Puts the list in its place when what it draws, or where it was told to go, is no
    /// longer what it was last put in place for. Says whether it had to. `isFresh` says
    /// the scroll view has just said where it stands with what is drawn now.
    @discardableResult
    private func settle(
        _ place: ListPlace,
        slots: [TrainList.Slot],
        frame: ListFrame,
        home: Int?,
        isFresh: Bool = false
    ) -> Bool {
        guard let step = ListSettle.after(
            window.place,
            place,
            top: topID,
            isAimed: aim != nil
        ) else { return false }
        ListAimLog.note(
            "settle \(step) moving=\(window.isMoving) running=\(runner.isRunning)",
            window: window.window,
            frame: frame,
            home: home
        )
        // Where the list stands is known when its scroll view has just said so, or when
        // nothing but where it is told to go has changed.
        let isFresh = isFresh || (ListSettle.keepsLayout(
            window.place,
            place
        ) && !window.isMoving && !runner.isRunning)
        window.place = place
        switch step {
        case .go(let id, let animated):
            go(
                to: index(of: id, in: slots),
                animated: animated,
                slots: slots,
                frame: frame,
                home: home,
                isFresh: isFresh
            )
        case .stay:
            go(
                to: index(of: topID, in: slots),
                animated: false,
                slots: slots,
                frame: frame,
                home: home,
                isFresh: isFresh
            )
        case .shift:
            let index = index(of: topID, in: slots)
            if index != frame.topIndex(window.window) {
                go(
                    to: index,
                    part: frame.part(window.window),
                    animated: false,
                    slots: slots,
                    frame: frame,
                    home: home,
                    isFresh: false
                )
            } else {
                // Nothing moves, but the next train may be another one now.
                watch(window.window, frame: frame, home: home)
            }
        }
        return true
    }

    /// Puts child `index` at the top of the list, with `part` of it scrolled past.
    private func go(
        to index: Int,
        part: CGFloat = 0,
        animated: Bool,
        slots: [TrainList.Slot],
        frame: ListFrame,
        home: Int?,
        isFresh: Bool
    ) {
        let top = frame.place(top: index, part: part, in: window.window)
        ListAimLog.note(
            "go index=\(index) part=\(part) animated=\(animated) fresh=\(isFresh) to=\(top)",
            window: window.window,
            frame: frame,
            home: home
        )
        // Already on its way there by a run: the rows were rebuilt under it (a new
        // minute began as "Back to now" was tapped) and it is told the same place
        // again. The run goes on; putting the list there now would cut it short.
        if !animated, runner.isRunning, let aim, ListAim.keepsRunning(
            aim,
            to: index,
            part: part
        ) { return }
        runner.stop()
        if isFresh, abs(window.window.top - top) <= 1 {
            // It was laid out there: nothing is on its way.
            position.scrollTo(y: top)
            aim = nil
            track(
                window.window,
                slots: slots,
                frame: frame,
                home: home
            )
            return
        }
        guard animated else {
            aim = ListAim(index: index, part: part)
            position.scrollTo(y: top)
            return
        }
        // Too far to scroll the whole way, the list is put at the start of its run at
        // once and scrolls the rest: the same move, however many days it crosses.
        let start = frame.runUp(to: top, from: window.window.top, in: window.window)
        aim = ListAim(
            index: index,
            part: part,
            animated: true,
            via: start
        )
        if let start { position.scrollTo(y: start) }
        let room = window.window.height - window.window.topInset - max(
            window.window.bottomInset,
            window.window.bottomCover
        )
        runner.start(ScrollRun(from: start ?? window.window.top, to: top, room: room)) { place in
            position.scrollTo(y: place)
        }
    }

    /// The scroll view said where the list stands: other rows may be needed and another
    /// child may lead it. While the list is being put somewhere, nothing is read from
    /// where it stands until it is there.
    private func track(
        _ place: ListWindow,
        slots: [TrainList.Slot],
        frame: ListFrame,
        home: Int?
    ) {
        if let pending = aim {
            switch pending.step(
                frame: frame,
                window: place,
                isMoving: window.isMoving || runner.isRunning
            ) {
            case .arrived:
                aim = nil
            case .follow:
                show(frame.rows(around: place))
                hear(frame.heard(in: place))
                watch(place, frame: frame, home: home)
                return
            case .again(let top):
                ListAimLog.note(
                    "again try=\(pending.tries + 1) index=\(pending.index) to=\(top)",
                    window: place,
                    frame: frame,
                    home: home
                )
                aim?.tries += 1
                position.scrollTo(y: top)
                return
            case .giveUp:
                aim = nil
            }
        }
        show(frame.rows(around: place))
        hear(frame.heard(in: place))
        watch(place, frame: frame, home: home)
        guard !slots.isEmpty else { return }
        let top = slots[frame.topIndex(place)].id
        if topID != top { topID = top }
    }

    /// Says whether the way back to the next train is offered where the list stands.
    private func watch(_ place: ListWindow, frame: ListFrame, home: Int?) {
        let away = home.map { frame.backToTop(home: $0, in: place).isShown } ?? false
        if isAway != away { isAway = away }
    }

    private func show(_ rows: Range<Int>) {
        guard shown != rows else { return }
        // Which children are drawn changes once a block (`ListFrame.step`) is scrolled:
        // logged with where the list stood, so a jump right after it can be told from one
        // that follows the header's day (the owner's landscape report, 2026-12-14).
        ListAimLog.note(
            "drawn \(shown.map { "\($0)" } ?? "none")->\(rows) at offset \(window.window.offset)"
        )
        shown = rows
    }

    private func hear(_ rows: Range<Int>) {
        if heard != rows { heard = rows }
    }

    /// Between two cards of the Cards look.
    static let cardGap: CGFloat = 8
    /// How strong the brand color lies behind the marked row.
    static let chosenTint = 0.2
}

/// DEBUG builds only: every time the list is put somewhere by code, with why and where
/// it stood, so a jump seen on a phone can be read back (`log stream --predicate
/// 'category == "listAim"'`, or Console.app with the phone attached). The owner's report
/// of the list going back to now in landscape (2026-12-13) is what it is for.
enum ListAimLog {
    #if DEBUG
    private static let log = Logger(subsystem: "com.samuelfolledo.PathGlance", category: "listAim")
    #endif

    /// A move asked for from outside the list, with nothing of the list's own to add.
    static func note(_ reason: @autoclosure () -> String) {
        #if DEBUG
        let text = reason()
        log.notice("\(text, privacy: .public)")
        #endif
    }

    static func note(
        _ reason: @autoclosure () -> String,
        window: ListWindow,
        frame: ListFrame,
        home: Int?
    ) {
        #if DEBUG
        let text = reason()
        let room = window.height - window.topInset - max(window.bottomInset, window.bottomCover)
        let line = "\(text) | offset=\(window.offset) top=\(window.top) inset=\(window.topInset)/\(window.bottomInset) height=\(window.height) room=\(room) count=\(frame.count) row=\(frame.rowHeight) home=\(home ?? -1) topIndex=\(frame.topIndex(window))"
        log.notice("\(line, privacy: .public)")
        #endif
    }
}
