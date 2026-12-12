# Issues

> **Where:** second tab · **Code:** `PathGlance/Features/Issues/IssuesView.swift` (the tab), `IssueViews.swift` (rows, the sheet), `IssueWords.swift` (what they say and what muting asks) · data: `IssueLog`, `IssueKind` (`Shared/Issues.swift`), `IssueMatcher` (`Shared/IssueMatch.swift`), `IssueWording` (`Shared/IssueWording.swift`), `IssueBoard`, `BannerRules` (`PathGlance/Data/`) · **Rules:** [Rules: issues](../shared/rules-issues.md) has every rule on this page as a specification with worked examples

## Summary

- A tab per line; under it the line drawn as its stops, with every open issue written out at the stop it names. (decided and built 2026-11-27: design IG's tabs with IH-b's content)
- Tapping an issue opens its sheet.
- A round button beside the title switches to a plain list of the tab's issues and back. (2026-11-29)
- The tab's red badge counts open issues whose kind is not muted.
- Muting a kind keeps it listed but takes it off the badge, the tabs' counts and the widget; it is explained first.
- Elevator and escalator notices start muted.
- This page says what is on the screen and what each touch does. How an issue's kind, size and place are read from PATH's words, and every exact string, are in [Rules: issues](../shared/rules-issues.md), and are not repeated here.

## Top to bottom

| # | Piece | What it is | Section |
|---|---|---|---|
| 1 | Title | "Issues", with the round view button at its right | [Title](#title) |
| 2 | Line tabs | Three tabs, each with "Good" or a count | [Tabs](#tabs) |
| 3 | The page | One per tab, turned sideways, scrolled up and down | below |
| 3a | The lines | Each line of the tab as a card of its stops; or one card listing the tab's issues | [A line's card](#a-lines-card), [List view](#list-view) |
| 3b | Other | Issues that name no line and no station, when there are any | [Other](#other) |
| 3c | Archived | One row that opens the archive | [Archived](#archived) |
| 4 | Tab bar | With the red badge on Issues | [The badge](#the-badge) |

Pieces 1 and 2 lie over the pages, which scroll up under them ([Glass headers](../shared/ui.md#glass-headers)). Over the tab: the archive sheet, and an issue's sheet (over the archive when opened from it).

## States

| State | When | What shows |
|---|---|---|
| Nothing open | No open issue | Every tab reads "Good"; every line's card is headed "Good service" (green, with a check mark) over its stops, each one dim line; no "Other"; the "Archived" row |
| Issues open | | As the sections below describe |
| Only muted kinds open | | The issues are written out with the struck bell; the tabs still read "Good" and the badge is absent |
| Feed not reached | The issue feed did not answer | Nothing changes and nothing says so: the issues last read stay. A network failure is never taken for "all clear" |
| First launch, never read | | The same as nothing open |
| Empty archive | No ended issue kept | The row reads "Archived" with "None"; its sheet says "Nothing archived yet" |

There is no loading state: the tab draws what the log on the phone holds and is redrawn when a read finishes.

## Refreshing

The issue feed is read when the app comes to the front, with each shared look at PATH ([Data](../shared/data.md#issues)), and on **pull down** on any page of this tab or of the Trains tab (`AppModel.refreshIssues`). **Tapping the Issues tab while it is showing** closes any sheet and scrolls the pages to their top (`Theme.Motion.scroll`, 0.45 s).

## Title

"Issues", small and centered (`TabTitle`: bold title-3; a heading for VoiceOver). (decided 2026-11-23) At its right, a round button switches between the stops and the list (`Theme.Motion.content`, 0.35 s). Press and hold it for its explanation: title "List or stops", "Switches between each line drawn as its stops and a plain list of its issues, newest first." and "The app remembers which you chose." It carries the same symbol as the Trains tab's button (`HeaderSymbol.look`), since both change how their tab looks; until 2026-12-04 it showed the view a tap goes to. VoiceOver reads where the tap goes ("Show issues as a list", "Show issues by stop"). (2026-11-29, symbol 2026-12-04)

## Tabs

Underline tabs (`UnderlineTabs`), the same as on Trains, with pages that slide sideways by tap (`Theme.Motion.page`, 0.35 s) or swipe; the underline follows (`Theme.Motion.mark`, 0.25 s). VoiceOver names a tab in full ("Journal Square to 33rd Street line", "Newark to World Trade Center line", "Hoboken lines") with the count as its value.

- **Three tabs:** JSQ–33rd, NWK–WTC, and Hoboken, which holds the two Hoboken lines (HOB–33rd, then HOB–WTC), each under its own small heading.
- **Under each name:** "Good" in green, or "1 issue", "2 issues" in orange (`IssueBoard.countText`): the open issues on that tab's lines whose kind is not muted. Issues in "Other" are no line's and are not counted.
- **Order** follows Settings > Lines preferred: a tab stands where the first of its lines' ends stands in that list (`IssueBoard.tabs`). The standard order gives the three above.

## A line's card

**An issue's symbol and colour follow its size before its kind** (2026-12-11; `Issue.symbolName`, `Issue.color`): a big issue is red with the filled warning sign (a suspension keeps its octagon), a small one keeps its kind's. See [Trains](trains.md#banners). The kind's own tag in the issue's sheet is unchanged.

The line's stops on a vertical rail in the colour PATH's map gives the line ([Tokens](../shared/tokens.md#paths-lines); `IssueStrip.lines`, `PathLine.color`): NWK–WTC red, HOB–WTC green, JSQ–33rd yellow, HOB–33rd blue. The rail is 3 points wide at full strength; each stop has a 14-point ring in the line's colour. **JSQ–33rd drawn with Hoboken on it is the combined service by way of Hoboken and is drawn half and half**: the rail is two strips side by side, yellow and blue (4 points in all), and each ring is yellow on its left half and blue on its right (`SplitRail`, `SplitRing`). (decided 2026-12-11; until then the colours were the system's red, orange and green and the app's accent, and the rail stood at 45%)

- **A stop with nothing wrong** is one dim line: the station's full name in grey. Your station (the one the Trains tab starts from) is semibold and carries a "You" tag in the brand colour, which VoiceOver reads as "Your station".
- **A stop with an issue** has its name semibold and a filled marker, a disc 18 points across with a 2-point edge in the card's colour, in the colour of the kind of the first issue there that is not muted. Filled against hollow is what tells it from a plain stop, so a delay's yellow on the yellow line and a suspension's red on the red line still read as issues; the kind's own symbol and words stand beside it (the colour is of the first issue, when all are muted), and under its name each issue: icon, title, then every update PATH sent, newest first, each with its time (when it is not today, the date above the time in the same narrow column, `PathFormat.stampLines`; they stood side by side until the owner's word of 2026-12-03). PATH's own leading time is dropped, as in the sheet.
- **"Whole line"**, above the stops (a small uppercase heading, then a hairline under its issues), holds issues that name the line and none of its stops.
- **"Good service"** heads a card with no issues at all.
- **A muted kind** is still written out, with a struck bell (`bell.slash.fill`; VoiceOver: "Muted").
- **An issue, as written** (`IssueEntry`): the kind's symbol in its colour (VoiceOver: the kind's name), the title in semibold, a small chevron at the right; then one line per update, newest first: its stamp in a narrow grey column and PATH's words beside it, never cut short. At the largest text sizes the stamp goes above the words. The whole entry is one button (hint "Shows the issue").
- **On the Hoboken tab** each of its two cards has a small heading: a dot in the line's colour and "HOB–33rd" or "HOB–WTC". A tab with one line has none: the tab says it.
- **JSQ–33rd shows Hoboken** only when an issue on that line names it; the line calls there only at nights and weekends.

### Where an issue goes (`IssueBoard`)

**A station named as a direction is not a stop the issue is at** (2026-12-11; `IssueMatcher.withoutDirections`): "All service at Newport temporarily runs from JSQ-bound track" hangs on Newport only, and "All service at 14 St operates from 33 St-bound track" on 14th Street only. Until then each hung on two stops (Journal Square and Newport; 14th Street and 33rd Street), as in the owner's [pictures](../visuals/owner-phone-2026-12-11/README.md).

| PATH's text names | It shows |
|---|---|
| A line and one or more of its stops | At those stops, on that line only |
| A line and no stop | Under "Whole line" on that line |
| A station and no line (an elevator) | At that stop on every line that calls there |
| Neither | Under "Other" on every tab |

A delay the app noticed itself sits at the station it was seen from, on every line that runs from there to its destination. It is titled "J Sq to 33rd running late" and each reading says "Live arrivals from Journal Square to 33rd Street are about 12 min behind the schedule." It is one issue with its first reading and its latest, not one line per reading. It is opened from 10 minutes behind, **by a widget's look at PATH only**: the app does not record one from the Trains tab. It ends when a look at that same line finds it on time, or when nothing has measured it for 40 minutes (the widget that saw it may have moved station or been removed). Before 2026-11-30 only the widget at that station could end it, so it could stay open for good. (`IssueLog.noteDetectedDelays`, `expireDetected`; [Rules: issues](../shared/rules-issues.md#delays-the-app-measures-itself))

**What kind an issue is** (`IssueLog.kind`, reworked 2026-11-30). Words are matched whole, so "unplanned" is not "planned". A heading (PATH's template or subject) that says planned work decides it; so does one that says elevator or escalator, unless the heading also says suspended or delayed. Otherwise trains suspended come first, then delayed, then an elevator or escalator, then planned work. Before, any mention of an elevator anywhere made the whole thread an elevator notice, which is muted by default, so a suspension that told riders which escalator to use could vanish from the badge and the widgets. **This order is a judgement about PATH's wording, not something checked against many real alerts.** A line is marked delayed only by a sentence that says so and does not also say it is over ("JSQ-33 delays have cleared"). The word lists and the order, as a table with examples, are in [Rules: issues](../shared/rules-issues.md#kinds).

**Reading the feed.** An alert the app cannot read is skipped and the rest still count; before, one bad entry lost them all. The log is changed under a file lock (`IssueLog.update`), so the app and a widget writing at the same moment do not undo each other, and a small second file holds only the open issues for a widget that is just drawing.

### A suspended line and a closed station

(2026-12-11; `IssueBoard.strip`, `IssueStop.status`, `IssueEffect`.) A suspension of the line is **one card under "Whole line"**, above the stops, even when its text names a stop as the cause; every stop of the line then has the filled marker in the issue's colour and a red "Suspended" tag beside its name. A closed station's issue stays on its stop, which is tagged "Closed". A muted issue gives no tag and no marker. → [Rules: issues](../shared/rules-issues.md#what-an-issue-does-and-to-whom)

## List view

The second way to read a tab, asked for on 2026-11-29. The round button beside the title switches every tab at once, and the app remembers the choice (`AppModel.issuesAsList`; Restore defaults goes back to the stops).

- **One card** per tab: every open issue on the tab's lines, once each however many stops or lines it names, the one PATH spoke about most recently first (`IssueBoard.list`).
- **Each issue** is written as it is at a stop: icon, title, every update newest first. Tapping it opens its sheet.
- **"Good service"** when the tab has none.
- **"Other" and "Archived"** sit under it exactly as under the stops. There is no "Whole line" heading: in a list every issue is just an issue.
- The tabs and their counts do not change.

## Other

Issues whose wording names no line and no station, listed under every tab so nothing PATH says is hidden: a heading "Other", then one card with each issue written out as at a stop. The block is absent when there are none. Press and hold it for its explanation: "PATH's wording for these names no line and no station, so they are listed under every line."

## Archived

One row at the bottom of every tab: "Archived" with the count at its right ("None" when there is none) and a chevron. It opens a sheet titled "Archived": ended issues grouped by the day they ended, most recent first, each day headed "Sat, Nov 21, 2026"; "Nothing archived yet" when empty. A row there (`IssueRow`) is the kind's symbol, the title, when it ran ("4:12 PM – 6:13 PM", or with both days when it ran over midnight), PATH's last message cut to two lines, and the struck bell when its kind is muted; VoiceOver hint "Shows every update". Tapping one opens its sheet. An ended issue is kept for 90 days (400 until 2026-11-30: the file is read whole by the app and by a widget, and a year of PATH's alerts is a lot to read on a lock screen's allowance).

The issue's sheet lies over the archive: closing it goes back to the archive, and closing that goes back to the tab. They are two sheets (the tab's own `archive`, and the app's shared issue sheet, `AppPopup.issue`), not one that changes what it shows; when it was one, closing the issue closed everything. `testClosingAnArchivedIssueGoesBackToTheArchive` covers it. (fixed 2026-11-29)

## An issue's sheet

**One sheet, shared by both tabs** (decided 2026-12-11): `AppPopup.issue`, hosted once over the tabs in `ContentView` and opened with `model.present(.issue(issue))` from a banner on the Trains tab, a banner in a train's stops, the Issues tab and its archive. It is the same view with the same state wherever it was asked for, and its "Your station" or "Your line" tag is worked out in one place (`AppPopupContentView`: the station first, then any line from it that is not hidden). Opened from a train's stops or from the archive it lies over that sheet. Tapping the tab again, or going to another tab, closes it. Before, each tab had its own sheet state around the same view, and the Trains tab's tag was worked out for the destination on screen only.

Tapping an issue, here or on a Trains banner, opens design DA (`IssueDetailView`). (decided 2026-11-25, built 2026-11-26)

- **Title:** the issue's title, in the sheet's header. It is PATH's own, also for a suspension ("Service Suspended"); the line's word is in the kind tag under it.
- **The kind tag of an open suspension reads "Suspended"** (the owner's choice, 2026-12-11; `Issue.kindTag`): the banner's word, `LineStatus.suspendedText`, in place of the kind's name "Suspension", so a suspended line is called one thing on the tab, the banner, the widgets and this sheet. It is the kind tag reworded, not a second tag: it shows whenever PATH's alert is of the suspension kind and still open, which is one condition short of the banner's (the banner also needs the live feed to have no train for the line). Ended, the tag reads "Suspension". The cards on the Issues tab have no tags; they show PATH's title.
- **Tags:** "Your station" or "Your line" when the text names one (`IssueMatcher`; from the Issues tab "Your line" means any line from your station that you have not hidden, since 2026-11-30), the kind (with its symbol, in its colour), each line code with a dot in its map colour, and "Still open" in orange or "Ended Nov 24 at 6:13 PM".
- **A delay the app measured** says under the tags: "Noticed by the app from live arrival times, not announced by PATH."
- **Time rail:** every update PATH sent about the incident, newest first, each with its time on the left; the day is added only when it is not today. The newest of an open issue has the filled dot. PATH's feed gives every update of one incident the same id, so the rail is real history, not a guess.
- **PATH's own time is dropped.** PATH starts each message with the time ("04:12 PM: JSQ-33 delayed"). The rail already shows it, so the text starts after it (`IssueUpdate.body`). The banners do the same. (decided 2026-11-27)
- **Mute issues like this** (a full-width button with a struck bell; once muted it reads "Unmute delays", "Unmute elevator and escalator notices" and so on, with a bell) at the bottom mutes or unmutes every issue of this kind. Muting raises the `mute-issues` guide. Unmuting just happens, except for elevator notices, which raise `unmute-elevator` because they start muted for a reason. See [guides](welcome-and-guides.md).
- **Not there, on purpose:** a subtitle under the title, a sort button, and a bell beside the X. The drawing has none of them, and the row at the bottom does the bell's job. (removed 2026-11-27)

## Open questions

- **A long incident makes a long stop.** Every update is written out at each stop the issue names, so an issue naming two stops is written twice. The owner is fine with the repeat (2026-11-29); the list view shows it once. Collapsing older updates is an idea, not asked for.
- **Press and hold** on an issue does nothing; muting is in the issue's sheet. Issues never had a press-and-hold menu.
- **Matching** (`IssueMatcher`): reads station names and line codes out of PATH's text. A station named as a direction ("33 St-bound") is not taken as a place (`IssueMatcher.withoutDirections`), and the direction is recorded but never used to leave a rider out (`IssueEffect.toward`, 2026-12-11). Wording it does not know (a new abbreviation, a place that is not a station) matches nothing.

## When an issue is a suspension

A suspension that names a line takes that line's times off the widgets and puts a "Suspended" banner on the Trains tab, unless a live train says the line is running. The app also infers "No live trains" from the live feed alone. Both signals, what triggers each, what was seen in PATH's real feeds, and what to change if PATH changes them are in [Shared data](../shared/data.md#two-signals-that-a-line-is-not-running). Proposed 2026-11-30; confirmed by the owner on 2026-12-02 (as that page records). On this tab a suspension is drawn like any other issue, in red.

## The badge

The red count on the Issues tab in the tab bar: the open issues whose kind is not muted, including delays the app measured and issues under "Other" (`AppModel.badgeIssues`, `TabBadge`). No badge at zero. VoiceOver: "Issues, 3 open". The tabs' own counts leave "Other" out, so the badge can be higher than the three counts together.

## Muting

**Muting is by kind, and there are five**: Delay, Suspension, Planned work, Elevator or escalator, and **Notice**, which is every alert whose words name none of the other four (`IssueLog.kind`). So "Notice" holds customer-service notes, track and platform changes, single-tracking advisories, and also a station PATH says is closed. **A big notice is never muted** (decided 2026-12-11; `Issue.isSilenced(by:)`): with Notices muted, an issue PATH's latest words make big (a station closed, trains bypassing a stop, not running, single-tracking) still counts on the badge, shows its banner and puts its sign on the widgets; the small ones are silenced. Muting Suspensions or Delays silences those kinds big or small, since the rider named them. The guide for Notices says so in a fifth point.

Only from an issue's sheet here; Settings has the same switches under Muted issues ([Settings](settings.md#muted-issues)). What a muted kind loses, the two guides' exact words and when a tap asks first are in [Rules: issues](../shared/rules-issues.md#muting).

## Accessibility

- What VoiceOver says for the title's button, the tabs, a stop, an entry, the bell and the archive is given with each above. "Whole line", "Other", a line's small heading and an archive day are headings.
- The identifiers UI tests use (`issuesViewToggle`, `issueTabs`, `goodService-<code>`, `stopIssue-<id>`, `lineIssue-<id>`, `listIssue-<id>`, `otherIssue-<id>`, `archivedRow`, `archiveList`, `archivedIssue-<id>`, `issueUpdates`, `muteRow`) are not read out.
- **Reduce Motion:** the view switch, the page turn and the scroll to the top do not animate.

## Animations

| What moves | Token | Seconds |
|---|---|---|
| The switch between stops and list | `Theme.Motion.content` | 0.35 |
| The page turning after a tap on a tab | `Theme.Motion.page` | 0.35 |
| A tab's underline | `Theme.Motion.mark` | 0.25 |
| The pages returning to their top when the tab is tapped again | `Theme.Motion.scroll` | 0.45 |
| A sheet rising or closing | `Theme.Motion.sheet` | 0.3 |
