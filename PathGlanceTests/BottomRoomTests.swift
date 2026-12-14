import CoreGraphics
import Testing
@testable import PathGlance

@Suite("The room under a screen's scrolling content")
struct BottomRoomTests {
    /// A 874-point screen with a 34-point home indicator area.
    static let screen: CGFloat = 874
    static let home: CGFloat = 34
    static let bar = CGRect(x: 76, y: 780, width: 250, height: 54)
    static let footer = CGRect(x: 16, y: 728, width: 370, height: 40)
    static let lifted = CGRect(x: 332, y: 662, width: 54, height: 54)

    @Test(arguments: [
        // Nothing but the home indicator: the padding over the safe edge.
        (nil, nil, [], 874 - 34 - 12),
        // The tab bar's row.
        (bar, nil, [], 780 - 12),
        // A footer over the bar.
        (bar, footer, [], 728 - 12),
        // Accessories lifted above the footer.
        (bar, footer, [lifted], 662 - 12),
        // A lifted accessory over the bar, no footer.
        (bar, nil, [CGRect(x: 332, y: 714, width: 54, height: 54)], 714 - 12),
    ] as [(CGRect?, CGRect?, [CGRect], CGFloat)])
    func theContentEndsTheTopPaddingAboveWhateverIsHighestAtTheBottom(bar: CGRect?, footer: CGRect?, lifted: [CGRect], end: CGFloat) {
        let room = BottomRoom(screenBottom: Self.screen, safeBottom: Self.home, barRow: bar, footer: footer, lifted: lifted)
        #expect(room.contentEnd(padding: 12) == end)
        #expect(room.inset(padding: 12) == Self.screen - end)
    }

    @Test func aPhoneWithAHomeButtonKeepsOnlyThePaddingOverTheScreensEdge() {
        // No home indicator: the safe edge is the screen's edge.
        let room = BottomRoom(screenBottom: 667, safeBottom: 0)
        #expect(room.inset(padding: 12) == 12)
        #expect(BottomRoom(screenBottom: 667, safeBottom: -5).inset(padding: -3) == 0, "Nothing below zero")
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
        var withFooter = BottomRoom(screenBottom: Self.screen, safeBottom: Self.home, barRow: Self.bar)
        let before = withFooter.contentEnd(padding: 12)
        withFooter.footer = Self.footer
        #expect(withFooter.contentEnd(padding: 12) < before, "The footer showing raises the content's end")
    }
}
