import Foundation

/// Made-up trains for showing what a look is built to show, whatever PATH is doing right
/// now. The Widget tab's previews draw these when "Show live data" is off, and tests and
/// screenshots use them (`-sampleWidgetData YES`): from Journal Square, trains to 33rd
/// Street in 4, 14, 24 minutes, and so on.
///
/// **The trains are counted from a moment, not written out** (the owner, 2026-12-14):
/// `board(style:now:)` puts each train its wait after `now`, and the board goes through
/// the same formatting as the live one (`BoardRow`, `InlineFace.make`), so a setting
/// changes the sample exactly as it changes this phone's trains. The previews count from
/// the present minute (`moment(_:)`); tests count from `now`, a fixed morning, so they
/// read the same every run.
///
/// It is one sample on purpose: every preview, test and screenshot that wants a
/// "typical" board should ask here instead of making up its own.
enum SampleBoard {
    static let station = Station.journalSquare

    /// The minute `date` falls in: what the previews count the sample's trains from, so
    /// a wait reads in whole minutes.
    static func moment(_ date: Date) -> Date {
        Date(timeIntervalSince1970: (date.timeIntervalSince1970 / 60).rounded(.down) * 60)
    }

    /// A fixed moment for tests: 9:16 AM in New York on a weekday with no clock change
    /// near it (Monday 2026-06-15).
    static let now: Date = {
        var parts = DateComponents()
        parts.year = 2026
        parts.month = 6
        parts.day = 15
        parts.hour = 9
        parts.minute = 16
        return PathTime.calendar.date(from: parts) ?? Date(timeIntervalSince1970: 1_781_529_360)
    }()

    /// One line of the sample: where it goes, the waits of its trains in minutes, and
    /// how long the ride to its last stop takes.
    struct Line: Hashable, Sendable {
        var target: Station
        var waits: [Int]
        var ride: Int
    }

    /// 33rd Street first: the round and inline widgets follow the first line.
    static let lines: [Line] = [
        Line(
            target: .thirtyThirdStreet,
            waits: [4, 14, 24, 34, 44, 54, 64, 74, 84, 94, 104, 114, 124, 134, 144, 154],
            ride: 22
        ),
        Line(
            target: .worldTradeCenter,
            waits: [7, 17, 27, 37, 47, 57, 67, 77, 87, 97, 107, 117, 127, 137, 147, 157],
            ride: 12
        ),
        Line(
            target: .newark,
            waits: [9, 24, 39, 54, 69, 84, 99, 114, 129, 144, 159, 174, 189, 204, 219, 234],
            ride: 14
        ),
    ]

    /// The sample as the board a widget with `style` would draw at `now`: each train its
    /// wait after `now`, live times read a moment ago, no delay and no issue.
    static func board(style: WidgetStyle, now: Date = SampleBoard.now) -> Board {
        // One line that fills the room needs enough trains for every row it runs on over.
        let most = style.fillsOneLine ? Board.mostPerLine * WidgetStyle.mostLines : Board.mostPerLine
        let rows = lines.prefix(style.lineCount).map { line -> BoardRow in
            // "Skip the next train": the line starts from its second train.
            let waits = style.skipNext ? Array(line.waits.dropFirst()) : line.waits
            let times = waits.prefix(most).map { now.addingTimeInterval(TimeInterval($0 * 60)) }
            let arrival = times.first?.addingTimeInterval(TimeInterval(line.ride * 60))
            return BoardRow(
                label: line.target.lineLabel,
                target: line.target,
                times: Array(times),
                arrival: style.showArrival && !style.showsMinutes ? arrival : nil,
                timeFormat: style.timeFormat,
                showsPeriod: style.showsPeriod,
                periodOnEvery: style.periodOnEvery,
                compress: style.compress,
                minutesFrom: style.showsMinutes ? now : nil,
                waitFormat: style.waitFormat,
                ride: style.showsRide ? line.ride : nil
            )
        }
        return Board(
            station: station,
            rows: Array(rows),
            perLine: style.timesPerLine,
            singleLine: style.lineCount == 1 && !style.fillsRoom,
            fillRows: style.fillsOneLine ? style.fillRows : 2,
            fillCap: style.fillsOneLine ? style.fillCap : nil
        )
    }
}
