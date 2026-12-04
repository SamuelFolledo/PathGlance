# Issues

> **Where:** second tab · **Code:** `PathGlance/Features/Issues/IssuesView.swift` (the tab), `IssueViews.swift` (rows, the sheet), `IssueWords.swift` (what they say and what muting asks) · data: `IssueLog`, `IssueKind` (`Shared/Issues.swift`), `IssueBoard`, `IssueMatcher` (`PathGlance/Data/`)

## Summary

- A tab per line; under it the line drawn as its stops, with every open issue written out at the stop it names. (decided and built 2026-11-27: design IG's tabs with IH-b's content)
- Tapping an issue opens its sheet.
- A round button beside the title switches to a plain list of the tab's issues and back. (2026-11-29)
- The tab's red badge counts open issues whose kind is not muted.
- Muting a kind keeps it listed but takes it off the badge, the tabs' counts and the widget; it is explained first.
- Elevator and escalator notices start muted.

## Title

"Issues", small and centered (`TabTitle`). (decided 2026-11-23) At its right, a round button switches between the stops and the list. It carries the same symbol as the Trains tab's button (`HeaderSymbol.look`), since both change how their tab looks; until 2026-12-04 it showed the view a tap goes to. VoiceOver reads where the tap goes ("Show issues as a list", "Show issues by stop"). (2026-11-29, symbol 2026-12-04)

## Tabs

Underline tabs (`UnderlineTabs`), the same as on Trains, with pages that slide sideways by tap or swipe.

- **Three tabs:** JSQ–33rd, NWK–WTC, and Hoboken, which holds the two Hoboken lines (HOB–33rd, then HOB–WTC), each under its own small heading.
- **Under each name:** "Good" in green, or "2 issues" in orange: the open issues on that tab's lines whose kind is not muted. Issues in "Other" are no line's and are not counted.
- **Order** follows Settings > Lines preferred: a tab stands where the first of its lines' ends stands in that list (`IssueBoard.tabs`). The standard order gives the three above.

## A line's card

The line's stops on a vertical rail in its map colour (`IssueStrip`).

- **A stop with nothing wrong** is one dim line. Your station carries a "You" tag.
- **A stop with an issue** gets a filled marker in the kind's colour, and under its name each issue: icon, title, then every update PATH sent, newest first, each with its time (when it is not today, the date above the time in the same narrow column, `PathFormat.stampLines`; they stood side by side until the owner's word of 2026-12-03). PATH's own leading time is dropped, as in the sheet.
- **"Whole line"**, above the stops, holds issues that name the line and none of its stops.
- **"Good service"** heads a card with no issues at all.
- **A muted kind** is still written out, with a struck bell.
- **JSQ–33rd shows Hoboken** only when an issue on that line names it; the line calls there only at nights and weekends.

### Where an issue goes (`IssueBoard`)

| PATH's text names | It shows |
|---|---|
| A line and one or more of its stops | At those stops, on that line only |
| A line and no stop | Under "Whole line" on that line |
| A station and no line (an elevator) | At that stop on every line that calls there |
| Neither | Under "Other" on every tab |

A delay the app noticed itself sits at the station it was seen from. It is one issue with its first reading and its latest, not one line per reading. It ends when a look at that same line finds it on time, or when nothing has measured it for 40 minutes (the widget that saw it may have moved station or been removed). Before 2026-11-30 only the widget at that station could end it, so it could stay open for good. (`IssueLog.noteDetectedDelays`, `expireDetected`)

**What kind an issue is** (`IssueLog.kind`, reworked 2026-11-30). Words are matched whole, so "unplanned" is not "planned". A heading (PATH's template or subject) that says planned work, or elevator or escalator, decides it. Otherwise trains suspended come first, then delayed, then an elevator or escalator, then planned work. Before, any mention of an elevator anywhere made the whole thread an elevator notice, which is muted by default, so a suspension that told riders which escalator to use could vanish from the badge and the widgets. **This order is a judgement about PATH's wording, not something checked against many real alerts.** A line is marked delayed only by a sentence that says so and does not also say it is over ("JSQ-33 delays have cleared").

**Reading the feed.** An alert the app cannot read is skipped and the rest still count; before, one bad entry lost them all. The log is changed under a file lock (`IssueLog.update`), so the app and a widget writing at the same moment do not undo each other, and a small second file holds only the open issues for a widget that is just drawing.

## List view

The second way to read a tab, asked for on 2026-11-29. The round button beside the title switches every tab at once, and the app remembers the choice (`AppModel.issuesAsList`; Restore defaults goes back to the stops).

- **One card** per tab: every open issue on the tab's lines, once each however many stops or lines it names, the one PATH spoke about most recently first (`IssueBoard.list`).
- **Each issue** is written as it is at a stop: icon, title, every update newest first. Tapping it opens its sheet.
- **"Good service"** when the tab has none.
- **"Other" and "Archived"** sit under it exactly as under the stops. There is no "Whole line" heading: in a list every issue is just an issue.
- The tabs and their counts do not change.

## Other

Issues whose wording names no line and no station, listed under every tab so nothing PATH says is hidden.

## Archived

One row at the bottom of every tab, with the count. It opens a sheet of ended issues grouped by day, most recent first; tapping one opens its sheet. An ended issue is kept for 90 days (400 until 2026-11-30: the file is read whole by the app and by a widget, and a year of PATH's alerts is a lot to read on a lock screen's allowance).

The issue's sheet lies over the archive: closing it goes back to the archive, and closing that goes back to the tab. They are two sheets (`archive`, `opened` in `IssuesView`), not one that changes what it shows; when it was one, closing the issue closed everything. `testClosingAnArchivedIssueGoesBackToTheArchive` covers it. (fixed 2026-11-29)

## An issue's sheet

Tapping an issue, here or on a Trains banner, opens design DA (`IssueDetailView`). (decided 2026-11-25, built 2026-11-26)

- **Tags:** "Your station" or "Your line" when the text names one (`IssueMatcher`; from the Issues tab "Your line" means any line from your station that you have not hidden, since 2026-11-30), the kind, each line with its map colour, and "Still open" or when it ended.
- **Time rail:** every update PATH sent about the incident, newest first, each with its time on the left; the day is added only when it is not today. The newest of an open issue has the filled dot. PATH's feed gives every update of one incident the same id, so the rail is real history, not a guess.
- **PATH's own time is dropped.** PATH starts each message with the time ("04:12 PM: JSQ-33 delayed"). The rail already shows it, so the text starts after it (`IssueUpdate.body`). The banners do the same. (decided 2026-11-27)
- **Mute issues like this** at the bottom mutes or unmutes every issue of this kind. Muting raises the `mute-issues` guide. Unmuting just happens, except for elevator notices, which raise `unmute-elevator` because they start muted for a reason. See [guides](welcome-and-guides.md).
- **Not there, on purpose:** a subtitle under the title, a sort button, and a bell beside the X. The drawing has none of them, and the row at the bottom does the bell's job. (removed 2026-11-27)

## Open questions

- **A long incident makes a long stop.** Every update is written out at each stop the issue names, so an issue naming two stops is written twice. The owner is fine with the repeat (2026-11-29); the list view shows it once. Collapsing older updates is an idea, not asked for.
- **Press and hold** on an issue does nothing; muting is in the issue's sheet. Issues never had a press-and-hold menu.
- **Matching** (`IssueMatcher`): reads station names and line codes out of PATH's text. It does not read direction, and wording it does not know (a new abbreviation, a place that is not a station) matches nothing.

## When an issue is a suspension

A suspension that names a line takes that line's times off the widgets and puts a "Suspended" strip on the Trains tab, unless a live train says the line is running. The app also infers "No live trains" from the live feed alone. Both signals, what triggers each, what was seen in PATH's real feeds, and what to change if PATH changes them are in [Shared data](../shared/data.md#two-signals-that-a-line-is-not-running). Proposed 2026-11-30, awaiting the owner.
