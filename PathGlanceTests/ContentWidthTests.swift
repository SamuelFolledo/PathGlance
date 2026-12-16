import CoreGraphics
import Testing
@testable import PathGlance

/// How wide content that spans a page may be: the page between its sides and margins,
/// up to a cap, never under a floor where there is room.
@Suite("Content width")
struct ContentWidthTests {
    @Test func aFootersButtonsFillThePageUprightAndStopAtASheetsWidthOnItsSide() {
        let footer = ContentWidth.footer
        #expect(
            footer.cap == 560 && footer.floor == 374,
            "The sheet's width; the pill and a 54-point button and its 8 at each side"
        )
        // Upright, 402 and 440 wide: all of the page less 16 at each side.
        #expect(footer.width(page: 402, sides: .none, margin: 16) == 370)
        #expect(
            footer.minX(
                width: 370,
                page: 402,
                sides: .none,
                margin: 16
            ) == 16
        )
        #expect(footer.width(page: 440, sides: .none, margin: 16) == 408)
        // On its side, 874 wide with the housing's 62 at the left: 780 of room, 560 taken,
        // centred on the screen like the tab bar.
        let housingLeft = PageSides(leading: 62, trailing: 0)
        #expect(ContentWidth.room(page: 874, sides: housingLeft, margin: 16) == 780)
        #expect(footer.width(page: 874, sides: housingLeft, margin: 16) == 560)
        #expect(
            footer.minX(
                width: 560,
                page: 874,
                sides: housingLeft,
                margin: 16
            ) == 157,
            "(874 - 560) / 2"
        )
    }

    @Test func theFloorWinsOverTheCapButNeverOverThePage() {
        let rule = ContentWidth(cap: 300, floor: 374)
        #expect(rule.width(page: 874, sides: .none, margin: 16) == 374)
        #expect(
            rule.width(page: 402, sides: .none, margin: 16) == 370,
            "No room for the floor: the page's own"
        )
        #expect(
            ContentWidth(cap: 560).width(page: 20, sides: .none, margin: 16) == 0,
            "Never under zero"
        )
    }

    @Test func centredContentIsMovedOnlyAsFarAsItMustToStayInsideThePage() {
        let rule = ContentWidth(cap: 560)
        // A wide inset at the left pushes the centred content right, to the margin past it.
        #expect(
            rule.minX(
                width: 300,
                page: 874,
                sides: PageSides(leading: 400, trailing: 0),
                margin: 16
            ) == 416
        )
        // At the right: pulled left so it ends at the margin.
        #expect(
            rule.minX(
                width: 300,
                page: 874,
                sides: PageSides(leading: 0, trailing: 400),
                margin: 16
            ) == 158,
            "874 - 400 - 16 - 300"
        )
    }
}
