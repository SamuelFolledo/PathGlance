import SwiftUI

/// Each distinct schedule downloaded from PATH's website. In a debug build a row opens
/// to show what the schedule holds, line by line.
struct TimetableArchiveView: View {
    @State private var entries: [TimetableArchive.Entry] = []
    @State private var opened: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if entries.isEmpty {
                Text("No schedule downloaded yet.")
                    .foregroundStyle(.secondary)
            }
            ForEach(entries) { entry in
                row(entry)
                Divider()
            }
        }
        .onAppear { entries = TimetableArchive.entries() }
    }

    @ViewBuilder
    private func row(_ entry: TimetableArchive.Entry) -> some View {
        let label = VStack(alignment: .leading, spacing: 2) {
            Text(entry.label)
                .font(.subheadline.weight(.semibold))
            Text(entry.useText)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(entry.departuresText)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        #if DEBUG
        HoldSafeButton {
            withMotion(Theme.Motion.several) { opened = opened == entry.id ? nil : entry.id }
        } label: {
            HStack {
                label
                Image(systemName: opened == entry.id ? "chevron.down" : "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("storedSchedule-\(entry.id)")
        if opened == entry.id, let schedule = TimetableArchive.schedule(for: entry) {
            ScheduleContentView(schedule: schedule)
                .padding(.leading, Theme.Spacing.md)
                .accessibilityIdentifier("storedScheduleContent")
        }
        #else
        label.accessibilityElement(children: .combine)
        #endif
    }
}

/// What a schedule holds: for each day type, each line's first and last train and how
/// many run. Debug builds only.
struct ScheduleContentView: View {
    let schedule: ScheduleData

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(DayType.allCases, id: \.self) { day in
                Text(day.name)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                    .padding(.top, Theme.Spacing.xs)
                ForEach(ScheduleSummary.lines(schedule, day: day)) { line in
                    VStack(alignment: .leading, spacing: 1) {
                        Text(line.title).font(.caption.weight(.semibold))
                        Text(line.detail).font(.caption2).foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// What live arrivals have shown about which schedule ran on which day. This is how a
/// holiday is recognised, and what next year's holiday starts from. A day opens to show
/// how the schedule it ran differs from the one the calendar gives it.
struct DayTypeLogView: View {
    @EnvironmentObject private var model: AppModel
    @State private var log = DayTypeLog()
    @State private var opened: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if log.observations.isEmpty {
                Text("Nothing recorded yet. Days appear here once a widget has seen live arrivals.")
                    .foregroundStyle(.secondary)
            }
            ForEach(log.observations, id: \.ymd) { day in
                HoldSafeButton {
                    withMotion(Theme.Motion.several) { opened = DayTypeText.toggled(
                        day.ymd,
                        opened: opened
                    ) }
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                Text(DayTypeText.title(ymd: day.ymd))
                                    .font(.subheadline.weight(.semibold))
                                if let holiday = Holiday.on(ymd: day.ymd) {
                                    Text(holiday.name)
                                        .font(.caption)
                                        .foregroundStyle(.orange)
                                }
                            }
                            Text(DayTypeText.summary(day))
                                .font(.caption)
                                .foregroundStyle(
                                    DayTypeText.isUnusual(day) ? Color.orange : Color.secondary
                                )
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Image(systemName: opened == day.ymd ? "chevron.down" : "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.tertiary)
                            .accessibilityHidden(true)
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .combine)
                .accessibilityValue(RowWords.foldValue(isOpen: opened == day.ymd))
                .accessibilityIdentifier("dayType-\(day.ymd)")
                if opened == day.ymd {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(
                            DayTypeText.details(day, schedule: model.schedule),
                            id: \.self
                        ) { line in
                            Text(line)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .padding(.leading, Theme.Spacing.md)
                    .accessibilityIdentifier("dayTypeDetail")
                }
                Divider()
            }
        }
        .infoPopover(
            "Learned day types",
            "Each day's live arrivals are compared with the weekday, Saturday and Sunday schedules.",
            "The closest one is taken as the schedule PATH ran that day.",
            "That is how a holiday is recognised, and what next year's holiday starts from.",
            "Tap a day to see how it differed from its usual schedule."
        )
        .onAppear { log = DayTypeLog.load() }
    }
}
