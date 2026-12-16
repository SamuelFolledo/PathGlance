import CoreGraphics
import Testing
@testable import PathGlance

@Suite("The room under a screen's scrolling content")
struct BottomRoomTests {
    /// A phone with a 34-point home indicator area; PathGlance's bar: its row's top 56
    /// above the safe edge (2 under it, 54 high), Cancel and Save 52 high standing 12 over
    /// the bar's 62-point region, a lifted "Now" 66 over the row (12 and its 54).
    static let home: CGFloat = 34
    static let row: CGFloat = 56
    static let footer: CGFloat = 62 + 12 + 52
    static let lifted: CGFloat = 56 + 66

    @Test(
        arguments: [
            ([], 34 + 12),
            ([row], 34 + 56 + 12),
            ([row, footer], 34 + 126 + 12),
            ([row, footer, lifted + 64], 34 + 186 + 12),
            ([row, lifted], 34 + 122 + 12),
        ] as [([CGFloat], CGFloat)]
    )
    func theContentEndsTheTopPaddingAboveWhateverIsHighestAtTheBottom(
        tops: [CGFloat],
        inset: CGFloat
    ) {
        // The home indicator alone; the tab bar's row; a footer over it; accessories
        // lifted above the footer; an accessory lifted over the bar with no footer.
        #expect(BottomRoom(safeBottom: Self.home, tops: tops).inset(padding: 12) == inset)
    }

    @Test func aPhoneWithAHomeButtonKeepsOnlyThePaddingOverTheScreensEdge() {
        #expect(BottomRoom(safeBottom: 0).inset(padding: 12) == 12)
        #expect(
            BottomRoom(safeBottom: -5, tops: [-3]).inset(padding: -3) == 0,
            "Nothing below zero"
        )
    }

    @Test func aScrollViewAddsOnlyWhatTheSystemDoesNotAlreadyKeepClear() {
        // The Trains list ignores the bottom safe area: all of the room is its margin.
        #expect(BottomRoom.margin(room: 106, scrollSafeBottom: 0, padding: 12) == 106)
        // A page whose safe area already holds the bar's 94 points: the padding over it.
        #expect(BottomRoom.margin(room: 106, scrollSafeBottom: 94, padding: 12) == 12)
        // A keyboard up keeps more than the room: nothing is added.
        #expect(BottomRoom.margin(room: 106, scrollSafeBottom: 336, padding: 12) == 0)
        // No screen said what room to keep: the padding over the safe area.
        #expect(BottomRoom.margin(room: nil, scrollSafeBottom: 34, padding: 12) == 12)
    }

    @Test func theFooterShowingRaisesTheContentsEnd() {
        // (A lifted accessory counts by its resting place: `TabBarRow` reports it shown or
        // not, so "Now" appearing as a list moves never moves the list's end.)
        var room = BottomRoom(safeBottom: Self.home, tops: [Self.row])
        let before = room.inset(padding: 12)
        room.tops.append(Self.footer)
        #expect(room.inset(padding: 12) > before, "The footer showing raises the content's end")
    }
}
