import SwiftUI

// One train's row, as each look of the Trains tab draws it. A look is one case of
// `TrainsLook` and one view here, chosen in `TrainsLook.row`. Everything a row shows is
// handed to it in a `TrainRowContext`, worked out once by the list: no look works out a
// time, a wait or a ride for itself.

/// What a look is given to draw one train.
struct TrainRowContext {
    let look: TrainsLook
    let train: TrainTime
    /// The arrival at each column's stop after the first, `nil` where the train does not call.
    let cells: [Date?]
    /// Those columns' stops.
    let stops: [Station]
    let origin: Station
    /// The widest a time gets, for sizing the columns.
    let sample: String
    let clock: (Date) -> String
    /// "in 4 min" or "Now", while the train is under an hour away.
    let wait: String?
    /// Minutes to the destination, by the schedule.
    let ride: Int?
    /// Where the train ends: "33rd", "J Sq via Hob".
    let route: String
    /// Its stops were the last opened: the row is marked.
    let isChosen: Bool

    /// How far behind the schedule the train runs, in seconds.
    var delay: TimeInterval { TimeInterval(train.isLate ? train.delayMinutes * 60 : 0) }
}

extension TrainsLook {
    /// The font of the times in a row, and of the first column where it differs.
    var timeFont: Font {
        self == .compact ? .subheadline.weight(.semibold) : TrainTimeText.font
    }

    var firstTimeFont: Font {
        self == .countdown ? .title2.weight(.bold) : timeFont
    }

    /// This look's row for one train.
    @ViewBuilder
    func row(_ context: TrainRowContext) -> some View {
        switch self {
        case .standard, .plain, .hourly, .timeline, .compact: TrainTimesLine(context: context)
        case .countdown: CountdownTrainRow(context: context)
        case .cards: CardTrainRow(context: context)
        }
    }
}

/// The times of one train under the pinned column names: when it leaves, then when it
/// reaches each column's stop. The row of the default look, and a line of most others.
struct TrainTimesLine: View {
    let context: TrainRowContext

    var body: some View {
        let look = context.look
        HStack(alignment: .center, spacing: 0) {
            TrainColumn(header: context.origin.shortName, sample: context.sample, place: .first, font: look.firstTimeFont, overflows: look.keepsTimesOnOneLine) {
                TrainTimeText(time: context.train.time, lateBy: context.delay, clock: context.clock, font: look.firstTimeFont, inline: look.keepsTimesOnOneLine)
            }
            ForEach(Array(context.cells.enumerated()), id: \.offset) { index, arrival in
                // The last column is pushed to the right edge.
                let isLast = index == context.cells.count - 1
                Spacer(minLength: 4)
                TrainColumn(header: index < context.stops.count ? context.stops[index].shortName : "", sample: context.sample,
                            place: isLast ? .last : .middle, font: look.timeFont, overflows: look.keepsTimesOnOneLine) {
                    if let arrival {
                        TrainTimeText(time: arrival, lateBy: context.delay, clock: context.clock, isTrailing: isLast, font: look.timeFont, inline: look.keepsTimesOnOneLine)
                    } else {
                        Text("—")
                            .font(look.timeFont)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .monospacedDigit()
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }
}

/// "in 4 min": the wait in a small capsule, green, or yellow for a train running late.
struct WaitChip: View {
    let text: String
    let isLate: Bool

    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .monospacedDigit()
            .foregroundStyle(isLate ? .yellow : .green)
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background((isLate ? Color.yellow : Color.green).opacity(0.16), in: .capsule)
            .lineLimit(1)
            .fixedSize()
    }
}

/// Countdown: the departure large, with the minutes left under it; under each arrival,
/// how long the ride there takes.
struct CountdownTrainRow: View {
    let context: TrainRowContext

    var body: some View {
        let late = context.delay > 0
        HStack(alignment: .center, spacing: 0) {
            TrainColumn(header: context.origin.shortName, sample: context.sample, place: .first, font: context.look.firstTimeFont, overflows: true) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(context.clock(context.train.time))
                        .font(context.look.firstTimeFont)
                        .foregroundStyle(late ? .yellow : .primary)
                    HStack(spacing: Theme.Spacing.xs) {
                        if late {
                            // The schedule's time, struck through, as in every look.
                            Text(context.clock(context.train.time.addingTimeInterval(-context.delay)))
                                .font(.caption)
                                .strikethrough()
                                .foregroundStyle(.secondary)
                        }
                        if let wait = context.wait {
                            WaitChip(text: wait, isLate: late)
                        } else if !late {
                            Text(context.route.isEmpty ? " " : "To \(context.route)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .fixedSize()
                }
            }
            ForEach(Array(context.cells.enumerated()), id: \.offset) { index, arrival in
                let isLast = index == context.cells.count - 1
                Spacer(minLength: 4)
                TrainColumn(header: index < context.stops.count ? context.stops[index].shortName : "", sample: context.sample,
                            place: isLast ? .last : .middle, font: context.look.timeFont, overflows: false) {
                    VStack(alignment: isLast ? .trailing : .center, spacing: 1) {
                        if let arrival {
                            Text(context.clock(arrival))
                                .font(context.look.timeFont)
                                .foregroundStyle(late ? .yellow : .primary)
                            if late {
                                Text(context.clock(arrival.addingTimeInterval(-context.delay)))
                                    .font(.caption)
                                    .strikethrough()
                                    .foregroundStyle(.secondary)
                            } else {
                                Text(TrainList.rideText(TrainList.rideMinutes(from: context.train.time, to: arrival)) ?? " ")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        } else {
                            Text("—")
                                .font(context.look.timeFont)
                                .foregroundStyle(.secondary)
                            Text(" ")
                                .font(.caption)
                        }
                    }
                }
            }
        }
        .monospacedDigit()
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }
}

/// Cards: the train's times on the first line; on the second, where it goes and how long
/// it rides, with the minutes left at the right.
struct CardTrainRow: View {
    let context: TrainRowContext

    private var detail: String {
        var parts: [String] = []
        if !context.route.isEmpty { parts.append("To \(context.route)") }
        if let ride = TrainList.rideText(context.ride) { parts.append("\(ride) ride") }
        if context.train.isLate { parts.append("\(TrainTime.delayText(context.train.delayMinutes)) late") }
        return parts.joined(separator: " · ")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            TrainTimesLine(context: context)
            HStack(spacing: Theme.Spacing.sm) {
                Text(detail.isEmpty ? " " : detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 0)
                if let wait = context.wait {
                    WaitChip(text: wait, isLate: context.train.isLate)
                }
            }
        }
    }
}
