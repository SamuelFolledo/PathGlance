import Foundation
import SwiftUI
import Testing
import UIKit
@testable import PathGlance

/// The Rectangle and Inline previews draw a line as separate parts, so that a word a
/// setting adds or removes makes the others slide (the owner, 2026-12-03). The parts
/// must spell exactly the line the widget draws as one text, take the same room, and
/// keep their identity from one look to the next.
@Suite("A line drawn as parts that slide")
struct LinePartsTests {
    private func ids(
        _ text: String,
        name: Int = 0
    ) -> [String] { LineParts.parts(text, nameLength: name).map(\.id) }
    private func texts(
        _ text: String,
        name: Int = 0
    ) -> [String] { LineParts.parts(text, nameLength: name).map(\.text) }

    /// Every look worth trying on the Rectangle: each preset, and each option that
    /// changes the words, off and on.
    private static var rectangleLooks: [WidgetLook] {
        var looks = WidgetPreset.builtIn.map(\.look)
        let changes: [(inout WidgetStyle) -> Void] = [
            { $0.showsPeriod = true }, { $0.showsPeriod = true; $0.periodOnEvery = true }, { $0.showArrival = true },
            { $0.showArrival = true; $0.showsPeriod = true }, { $0.showsMinutes = true }, { $0.showsMinutes = true; $0.showsUnits = false },
            { $0.showsMinutes = true; $0.unitStyle = .short }, { $0.showsMinutes = true; $0.showsRide = true },
            { $0.showsMinutes = true; $0.showsRide = true; $0.unitStyle = .short; $0.isCompact = true }, { $0.isCompact = true },
            { $0.skipNext = true }, { $0.maxTimes = 2 }, { $0.lines = 1 }, { $0.lines = 1; $0.fillsRoom = false },
            { $0.showsHeader = false; $0.lines = 3 },
        ]
        for change in changes {
            var look = WidgetLook()
            change(&look.style)
            looks.append(look)
        }
        return looks
    }

    private static var inlineLooks: [InlineLook] {
        var looks = InlinePreset.builtIn.map(\.look)
        let changes: [(inout InlineLook) -> Void] = [
            { $0.showsPeriod = true }, { $0.showArrival = true }, { $0.showArrival = true; $0.isCompact = true }, { $0.showsMinutes = true; $0.showsUnits = false },
            { $0.showsMinutes = true; $0.unitStyle = .short }, { $0.showsMinutes = true; $0.showsRide = true }, { $0.isCompact = true },
            { $0.showsFrom = false }, { $0.skipNext = true }, { $0.maxTrains = 4 }, { $0.lines = 2 }, { $0.lines = 2; $0.showsMinutes = true },
        ]
        for change in changes {
            var look = InlineLook()
            change(&look)
            looks.append(look)
        }
        return looks
    }

    private func inlineFace(_ look: InlineLook) -> InlineFace? {
        InlineFace.make(
            board: SampleBoard.board(style: look.boardStyle),
            look: look,
            line: nil,
            now: SampleBoard.now
        )
    }

    // MARK: The same words

    @Test func thePartsSpellTheLineExactly() {
        for text in ["33rd 9:20, 9:40, 9:50", "33rd 9:20 :40 :50 10:00", "WTC 7:16→7:35, 7:30 AM", "33rd 4 min→22 min, 14, 24", "33rd 4m→22m,14,24",
                     "33rd 20 min, 50, 1 hr 20 min, 1 hr 50", "33rd 20m, 50, 1h 20m, 1h 50", "33rd Now, 14 min", "33rd Suspended", "JSQ+HOB 11:50 PM, 12:10 AM",
                     "JSQ → 33rd 9:20 → 9:42, 9:40", "JSQ → 33rd in 4 min, 24", "33rd 4m · WTC 7m", "10:00, 10:10, 10:20", "", "  odd  spaces  "] {
            #expect(texts(text).joined() == text, "\(text)")
            #expect(Set(ids(text)).count == ids(text).count, "No two parts of \(text) share an id")
        }
    }

    @Test func everyRectangleLookSpellsItsLinesAtEveryCount() {
        for look in LinePartsTests.rectangleLooks {
            let board = SampleBoard.board(style: look.style)
            for count in board.counts(cap: look.style.maxTimes) {
                for line in board.lines(perLine: count) {
                    let parts = LineParts.parts(line.text, nameLength: line.nameLength)
                    #expect(parts.map(\.text).joined() == line.text)
                    #expect(Set(parts.map(\.id)).count == parts.count, "\(line.text)")
                    // The name is one part, so it is drawn heavy as one piece.
                    if line.nameLength > 0 { #expect(
                        parts.first?.text == line.label && parts.first?.offset == 0
                    ) }
                    // Every part knows where it starts, which is how it finds its color and weight.
                    let characters = Array(line.text)
                    for part in parts {
                        let core = part.text.trimmingCharacters(in: .whitespaces)
                        #expect(
                            String(characters[part.offset..<part.offset + core.count]) == core,
                            "\(part.id) in \(line.text)"
                        )
                    }
                }
            }
        }
    }

    @Test func everyInlineLookSpellsEveryCandidate() throws {
        for look in LinePartsTests.inlineLooks {
            let face = try #require(inlineFace(look))
            for candidate in face.candidates {
                let parts = LineParts.parts(candidate)
                #expect(parts.map(\.text).joined() == candidate)
                #expect(Set(parts.map(\.id)).count == parts.count, "\(candidate)")
            }
        }
    }

    // MARK: What is a part

    @Test func aTimeAUnitAnArrowAndACommaAreEachAPart() {
        #expect(texts("33rd 9:20, 9:40", name: 4) == ["33rd", " 9:20", ",", " 9:40"])
        #expect(texts("33rd 9:20 :40", name: 4) == ["33rd", " 9:20", " :40"])
        #expect(texts("7:16→7:35, 7:30 PM") == ["7:16", "→", "7:35", ",", " 7:30", " PM"])
        // A unit is its own part, written out or as a letter, so turning units off slides the numbers together.
        #expect(texts("4 min, 14") == ["4", " min", ",", " 14"])
        #expect(texts("4m→22m,14") == ["4", "m", "→", "22", "m", ",", "14"])
        #expect(texts("1h 5m") == ["1", "h", " 5", "m"])
        // A name that starts with a number is not a number and a unit.
        #expect(
            texts("33rd 4m") == ["33rd", " 4", "m"] && texts("JSQ → 33rd") == ["JSQ", " →", " 33rd"]
        )
        // The first characters given as the name are one part, whatever they hold.
        #expect(
            texts(
                "JSQ+HOB 9:20",
                name: 7
            ) == ["JSQ+HOB", " 9:20"] && texts("J Sq 9:20", name: 4) == ["J Sq", " 9:20"]
        )
        #expect(ids("9:20, 9:40, 9:50") == ["9:20#0", ",#0", "9:40#0", ",#1", "9:50#0"])
    }

    // MARK: Identity: what stays slides, what leaves fades

    /// The ids both lines have, which are the parts that slide; the rest fade in or out.
    private func kept(_ old: String, _ new: String, name: Int = 0) -> Set<String> { Set(ids(old, name: name)).intersection(ids(new, name: name)) }

    @Test func aWordThatComesOrGoesLeavesTheOthersTheirIdentity() {
        // AM and PM.
        #expect(
            Set(ids("33rd 9:20, 9:40", name: 4)).isSubset(of: ids("33rd 9:20, 9:40 AM", name: 4))
        )
        #expect(
            Set(
                ids("33rd 9:20, 9:40 AM", name: 4)
            ).subtracting(ids("33rd 9:20, 9:40", name: 4)) == ["AM#0"]
        )
        // The arrival: the arrow and the second time come in, every train stays.
        #expect(
            Set(
                ids("33rd 9:20→9:42, 9:40", name: 4)
            ).subtracting(ids("33rd 9:20, 9:40", name: 4)) == ["→#0", "9:42#0"]
        )
        // Units off: only "min" goes.
        #expect(
            Set(
                ids("33rd 4 min, 14, 24", name: 4)
            ).subtracting(ids("33rd 4, 14, 24", name: 4)) == ["min#0"]
        )
        #expect(Set(ids("33rd 4m, 14", name: 4)).subtracting(ids("33rd 4, 14", name: 4)) == ["m#0"])
        // The ride time.
        #expect(
            Set(
                ids("33rd 4 min→22 min, 14", name: 4)
            ).subtracting(ids("33rd 4 min, 14", name: 4)) == ["→#0", "22#0", "min#1"]
        )
        // The station on Inline: the line's name and its trains stay.
        #expect(
            kept(
                "JSQ → 33rd 9:20, 9:40",
                "33rd 9:20, 9:40"
            ) == ["33rd#0", "9:20#0", ",#0", "9:40#0"]
        )
        // Compact text: the first time and the name stay, the hours that repeat go.
        #expect(kept("33rd 9:20, 9:40, 9:50", "33rd 9:20 :40 :50", name: 4) == ["33rd#0", "9:20#0"])
    }

    @Test func whenFewerTrainsFitTheOnesThatStayKeepTheirIdentity() {
        let four = ids(
            "33rd 9:20, 9:40, 9:50, 10:00",
            name: 4
        ), three = ids("33rd 9:20, 9:40, 9:50", name: 4)
        #expect(
            Array(four.prefix(three.count)) == three,
            "The trains that stay are the same parts, in the same order"
        )
        #expect(
            Set(four).subtracting(three) == [",#2", "10:00#0"],
            "Only the train that leaves, and its comma, go"
        )
        // Skip the next train: the trains that are still there slide left.
        #expect(
            kept(
                "33rd 9:20, 9:40, 9:50",
                "33rd 9:40, 9:50, 10:00",
                name: 4
            ).isSuperset(of: ["33rd#0", "9:40#0", "9:50#0"])
        )
    }

    @Test func aRealChangeOfFitKeepsTheTrainsThatStay() {
        // The sample board at every count the widget may choose: each shorter line's
        // parts are the start of the longer one's.
        for look in LinePartsTests.rectangleLooks where !look.style.showsPeriod {
            let board = SampleBoard.board(style: look.style)
            let counts = board.counts(cap: look.style.maxTimes)
            for (more, fewer) in zip(counts, counts.dropFirst()) {
                let long = board.lines(perLine: more), short = board.lines(perLine: fewer)
                guard long.count == short.count else { continue }
                for (a, b) in zip(long, short) where b.times.count < a.times.count && a.times.starts(with: b.times) {
                    let longIDs = LineParts.parts(a.text, nameLength: a.nameLength).map(\.id), shortIDs = LineParts.parts(b.text, nameLength: b.nameLength).map(\.id)
                    #expect(
                        Array(longIDs.prefix(shortIDs.count)) == shortIDs,
                        "\(b.text) within \(a.text)"
                    )
                }
            }
        }
    }

    @Test func theRowsOfABlockKeepTheirIdentityToo() {
        // Two lines; then the first carrying on over a second and a third row.
        #expect(LineParts.rowIDs([("33", false), ("wtc", false)]) == ["33", "wtc"])
        #expect(
            LineParts.rowIDs([("33", false), ("33", true), ("33", true)]) == ["33", "33+1", "33+2"]
        )
        #expect(
            LineParts.rowIDs([("33", false), ("33", true), ("wtc", false)]) == ["33", "33+1", "wtc"]
        )
        // Going from two lines to one that fills the room, the first row is the same row.
        let style = WidgetStyle(), one = WidgetStyle(lines: 1)
        func rows(_ style: WidgetStyle) -> [String] {
            LineParts.rowIDs(
                SampleBoard.board(style: style).lines.map { (name: $0.target.map { "\($0.rawValue)" } ?? $0.label, continues: $0.label.isEmpty) }
            )
        }
        #expect(
            rows(style).first == rows(one).first && Set(rows(one)).count == rows(one).count && Set(rows(style)).count == 2
        )
    }

    @Test func aPartTakesTheColorOfItsOwnWord() {
        let styled = TextDiff.attributed(
            "33rd 9:20, 9:40 AM",
            comparedTo: "33rd 9:20, 9:40",
            color: .green
        )
        let colors = LineParts.colors(of: styled)
        #expect(colors.count == "33rd 9:20, 9:40 AM".count)
        let parts = LineParts.parts("33rd 9:20, 9:40 AM", nameLength: 4)
        let colored = parts.filter { colors[$0.offset] != nil }.map(\.id)
        #expect(colored == ["AM#0"], "Only what the change added is green")
        #expect(LineParts.colors(of: AttributedString("9:20")).allSatisfy { $0 == nil })
    }
}

/// The parts take the room the one text takes, and the preview that draws them is the
/// size of the widget's own drawing, so nothing about what fits changes.
@MainActor @Suite("Parts take the room of the one text")
struct LinePartsFitTests {
    private func width(_ view: some View) -> CGFloat {
        UIHostingController(rootView: view.fixedSize()).sizeThatFits(
            in: CGSize(width: 2000, height: 200)
        ).width
    }

    @Test func aRectangleLineIsAsWideInPartsAsInOneText() {
        for font in WidgetFontStyle.allCases {
            for density in WidgetDensity.allCases {
                for compact in [false, true] {
                    var style = WidgetStyle(density: density)
                    style.isCompact = compact
                    for line in SampleBoard.board(style: style).lines(perLine: 4) {
                        var styled = AttributedString(line.text)
                        let end = styled.index(
                            styled.startIndex,
                            offsetByCharacters: line.nameLength
                        )
                        styled[styled.startIndex..<end].font = font.nameFont(style)
                        let whole = width(
                            Text(styled).font(font.timesFont(style)).tracking(
                                style.compress ? -0.5 : 0
                            ).lineLimit(1)
                        )
                        let parts = width(
                            HStack(alignment: .firstTextBaseline, spacing: 0) {
                                ForEach(
                                    LineParts.parts(line.text, nameLength: line.nameLength)
                                ) { part in
                                    Text(verbatim: part.text)
                                        .font(
                                            part.offset < line.nameLength ? font.nameFont(style) : font.timesFont(style)
                                        )
                                }
                            }.tracking(style.compress ? -0.5 : 0).lineLimit(1)
                        )
                        // Under three quarters of a point a part, three percent of a line: what `PartsRowLayout` takes back.
                        let count = CGFloat(
                            LineParts.parts(line.text, nameLength: line.nameLength).count
                        )
                        #expect(
                            parts >= whole - 0.5 && parts - whole <= 0.75 * count && LineParts.scale(widths: [parts], room: whole) > 0.96,
                            "\(font.name) \(density.name) compact \(compact): \(line.text) is \(whole) as one text and \(parts) in parts"
                        )
                    }
                }
            }
        }
    }

    @Test func anInlineLineIsAsWideInPartsAsInOneText() {
        let font = Font.system(size: InlineRoom.fontSize(), weight: .regular)
        for text in ["JSQ → 33rd 9:20, 9:40", "JSQ → 33rd 9:20 → 9:42", "JSQ → 33rd in 4 min, 24", "33rd 9:20 :40 :50 10:00", "33rd 4m · WTC 7m", "33rd 9:20, 9:40 AM"] {
            let whole = width(Text(text).font(font).lineLimit(1))
            let parts = width(
                HStack(alignment: .firstTextBaseline, spacing: 0) {
                    ForEach(LineParts.parts(text)) { Text(verbatim: $0.text) }
                }.font(font).lineLimit(1)
            )
            #expect(
                parts >= whole - 0.5 && parts - whole <= 0.5 * CGFloat(LineParts.parts(text).count),
                "\(text): \(whole) as one text, \(parts) in parts"
            )
        }
    }

    /// Laid out as a row, the parts take exactly the one text's room: the last part
    /// ends where the text ends.
    @Test func theRowOfPartsIsExactlyAsWideAsTheOneText() {
        let font = WidgetFontStyle.rounded, style = WidgetStyle(density: .regular)
        for line in SampleBoard.board(style: style).lines(perLine: 4) {
            let whole = Text(line.text).font(font.timesFont(style)).lineLimit(1)
            let row = PartsRowLayout {
                whole.hidden()
                ForEach(
                    LineParts.parts(line.text, nameLength: line.nameLength)
                ) { Text(verbatim: $0.text).font(font.timesFont(style)).fixedSize() }
            }
            #expect(width(row) == width(whole), "\(line.text)")
        }
        #expect(LineParts.scale(widths: [10, 20, 10.5], room: 40) == 40 / 40.5)
        #expect(
            LineParts.scale(widths: [], room: 40) == 1 && LineParts.scale(
                widths: [10],
                room: 0
            ) == 1
        )
    }

    /// The preview that slides is laid out by the widget's own text: same height and
    /// width as the widget's drawing for every preset, at both widget sizes.
    @Test func theSlidingPreviewIsTheSizeOfTheWidgetsDrawing() {
        func size(_ look: WidgetLook, width: CGFloat, slides: Animation?) -> CGSize {
            let view = BoardWidgetView(
                board: SampleBoard.board(style: look.style),
                fetchedAt: SampleBoard.now,
                fontStyle: look.font,
                style: look.style,
                slides: slides
            ) {
                $0
            } tapArea: { _ in
                EmptyView()
            }
            .frame(width: width)
            return UIHostingController(rootView: view).sizeThatFits(
                in: CGSize(width: width, height: 1000)
            )
        }
        for preset in WidgetPreset.builtIn {
            for width: CGFloat in [144, 156, 160, 172] {
                #expect(
                    size(
                        preset.look,
                        width: width,
                        slides: .default
                    ) == size(preset.look, width: width, slides: nil),
                    "\(preset.name) at \(width)"
                )
            }
        }
    }
}
