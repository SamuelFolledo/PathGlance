import SwiftUI

struct IssueRow: View {
    let issue: Issue
    /// One of the issues the tab's red badge is counting.
    var countsOnBadge = false
    /// Its kind is silenced: listed, but not counted and not on the widget.
    var isMuted = false
    let open: (Issue) -> Void

    var body: some View {
        Button {
            open(issue)
        } label: {
            HStack(alignment: .center, spacing: Theme.Spacing.md) {
                Image(systemName: issue.symbolName)
                    .font(.title3)
                    .foregroundStyle(issue.color)
                    .frame(width: 28)
                    .accessibilityLabel(issue.kind.title)
                VStack(alignment: .leading, spacing: 2) {
                    Text(issue.title)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(2)
                    Text(PathFormat.span(issue))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    if !issue.latestMessage.isEmpty {
                        Text(issue.latestMessage)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                }
                Spacer(minLength: 0)
                if isMuted {
                    Image(systemName: "bell.slash.fill")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .accessibilityLabel("Muted")
                } else if countsOnBadge {
                    // The same red as the tab's badge: this is one of the issues it counts.
                    StatusDot(color: .red, label: "Counted on the Issues badge", mark: "!")
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Shows every update")
    }
}

/// One issue: why you are seeing it, then every update PATH sent about it on a time
/// rail, newest first, then a way to mute its kind.
struct IssueDetailView: View {
    let issue: Issue
    /// Set when it was opened from somewhere that knows why it matters to the user.
    var relevance: IssueRelevance?

    @EnvironmentObject private var model: AppModel
    private var isMuted: Bool { model.mutedKinds.contains(issue.kind) }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            TagFlow {
                if let relevance {
                    Tag(text: relevance.tag, color: Theme.Colors.brand, isStrong: true)
                }
                Tag(text: issue.kindTag, color: issue.kind.color, symbol: issue.kind.symbolName)
                ForEach(issue.shownLines, id: \.self) { code in
                    Tag(text: code, color: .secondary, dot: PathLines.color(code))
                }
                if let ended = issue.endedText {
                    Tag(text: ended, color: .secondary)
                } else {
                    Tag(text: "Still open", color: .orange, isStrong: true)
                }
            }
            if issue.detected {
                Text("Noticed by the app from live arrival times, not announced by PATH.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            // Newest first, as PATH's own page lists them; the newest is the filled dot.
            VStack(alignment: .leading, spacing: 0) {
                ForEach(issue.rail) { row in
                    RailRow(
                        update: row.update,
                        isNewest: row.isNewest,
                        isFirst: row.isFirst,
                        isLast: row.isLast
                    )
                }
            }
            .accessibilityIdentifier("issueUpdates")
            let mute = issue.kind.muteButton(isMuted: isMuted)
            WideButton(title: mute.title, symbol: mute.symbol, identifier: "muteRow") {
                model.toggleMute(issue.kind)
            }
            .padding(.top, Theme.Spacing.xs)
        }
    }
}

/// One update on the time rail: when, a dot on the line, and what PATH said.
private struct RailRow: View {
    let update: IssueUpdate
    let isNewest: Bool
    let isFirst: Bool
    let isLast: Bool

    @ScaledMetric(relativeTo: .footnote) private var timeWidth: CGFloat = 66

    var body: some View {
        HStack(alignment: .top, spacing: Theme.Spacing.md) {
            VStack(alignment: .trailing, spacing: 0) {
                Text(CompactTimes.clockWithPeriod(update.date))
                    .monospacedDigit()
                // The day only when it is not today's.
                if let day = PathFormat.railDay(update.date, now: AppClock.now()) {
                    Text(day)
                        .font(.caption2)
                }
            }
            .font(.footnote)
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(width: timeWidth, alignment: .trailing)

            Text(update.body)
                .font(.subheadline)
                .fontWeight(isNewest ? .semibold : .regular)
                // Every word of it: an update is never cut short.
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, Theme.Spacing.md + 12)
                .padding(.bottom, isLast ? 0 : Theme.Spacing.lg)
                // The rail: a line the height of this update with its dot at the top.
                .overlay(alignment: .topLeading) {
                    ZStack(alignment: .top) {
                        Rectangle()
                            .fill(.quaternary)
                            .frame(width: 2)
                            .padding(.top, isFirst ? Theme.Spacing.tight : 0)
                            .opacity(isFirst && isLast ? 0 : 1)
                        Circle()
                            .fill(
                                isNewest ? AnyShapeStyle(Theme.Colors.brand) : AnyShapeStyle(
                                    Color(.secondarySystemGroupedBackground)
                                )
                            )
                            .overlay { Circle().strokeBorder(
                                isNewest ? AnyShapeStyle(
                                    Theme.Colors.brand
                                ) : AnyShapeStyle(.secondary),
                                lineWidth: 2
                            ) }
                            .frame(width: 12, height: 12)
                            .padding(.top, Theme.Spacing.nudge)
                    }
                    .frame(width: 12)
                    .frame(maxHeight: isLast ? 18 : .infinity, alignment: .top)
                }
        }
        .accessibilityElement(children: .combine)
    }
}
