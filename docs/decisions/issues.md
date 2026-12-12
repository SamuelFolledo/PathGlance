# Decisions: Issues

Decisions about the Issues tab: the line tabs, the list view, an issue's sheet, the archive, and how an issue is sorted and kept.

Newest first, one bullet per decision, worded as it was written on the day. A bullet marked **Replaced** links to the decision that took its place. The index of every decision is [`README.md`](README.md); the owning doc under [`app/`](../app/README.md) or [`shared/`](../shared/README.md) says how it works now and wins when the two disagree.

## 2026-12-12

- <a id="d-20261212-03"></a>**A closure with a date is planned before its day and Closed during it.** The owner chose reading the date over "a date means planned". `ClosureDates` reads four forms (a day, a day with hours, a range of days, a range with times), takes the year from the posting, checks a written weekday, and gives no window when anything does not add up: never Closed by a guess. Replaces the date part of [d-20261211-42](#d-20261211-42). → [Rules: issues](../shared/rules-issues.md#closures-with-a-date)

## 2026-12-11

- <a id="d-20261211-42"></a>**The model reads stretches, however PATH writes them, and a suspended stretch suspends only the trips along it.** The owner: "Make sure it handles ranges of stops/stations in the issues as well when we receive something from path. Add 100% coverage in these". Wordings from PATH's stored alerts ("between HAR, JSQ", "NWK-HAR suspended") and four more forms; asides ("via HOB", cross-honoring, "please use") no longer name places; a closure with a date is planned, not closed now; a suspension whose latest word is "resuming with delays" is delays. All 100 stored incidents are a fixture with their readings kept; `IssueEffect.swift` and `IssueMatch.swift` are held to 100% coverage. → [Rules: issues](../shared/rules-issues.md#stretches)
- <a id="d-20261211-43"></a>**The owner's picks on the model's three questions.** "Closed" for a station and "Suspended" for a line; live trains listed at the rider's own closed station are greyed like the scheduled rows (changed); stops after a closed one keep the schedule's time marked "Scheduled". → [Rules: issues](../shared/rules-issues.md#what-each-surface-does-with-it)

- <a id="d-20261211-36"></a>**One model says what an issue does and to whom (`IssueEffect`); every surface asks it.** The owner, on trains listed as normal from a closed station and an unmarked time at a closed stop: "really? Can we fix this? Let's come up with a way to tell the affected stations/stops and handle accordingly. Come up with a robust and scalable solution". Built: "Closed" on the tabs of a closed station or destination, greyed rows from a closed station, a red status tag and a struck time on a train's affected stops with "Scheduled" on the stops after a closed one, a line's suspension as one card with every stop marked. → [Rules: issues](../shared/rules-issues.md#what-an-issue-does-and-to-whom)
- <a id="d-20261211-37"></a>**An alert that names a line marks a rider only when one of its stops is on the way from their station to their destination, or it names no stop.** The owner accepted it "if we have no issues and edge cases"; the edge cases are a table in the rule page, six of them guesses. Replaces the part of [down the line](#d-20261211-24) that let any named line mark both its directions. → [Rules: issues](../shared/rules-issues.md#edge-cases-and-what-the-model-answers)

- <a id="d-20261211-26"></a>**In the issue's sheet an open suspension's kind tag reads "Suspended", the banner's word; the title stays PATH's.** The owner's answer (option 3). `Issue.kindTag`. → [Issues](../app/issues.md#an-issues-sheet)
- <a id="d-20261211-27"></a>**Muting Notices never silences a big one.** "Notice" is whatever names no other kind, so a closed station was muted with the customer-service notes. `Issue.isSilenced(by:)`: a kind that is muted silences its issues, except a big issue of kind Notice. The guide for Notices gains a point that says so. → [Issues](../app/issues.md#muting)

- <a id="d-20261211-23"></a>**A station followed by "bound" is a direction, never where an issue is.** From the owner's phone on the night of 2026-12-10: PATH's "All service at Newport temporarily runs from JSQ-bound track" hung on Journal Square as well as Newport, raised a banner on every tab from Journal Square and put the sign beside "From J Sq" on the lock screen; the 14 St alert hung on 33rd Street too. `IssueMatcher.withoutDirections` removes a station name followed by "bound" (hyphen, dash, space or nothing between) before stations are read. Of the 73 real alerts stored on the simulator, 13 say "bound" and 9 readings changed, all three kinds losing only the direction's station. → [Issue rules](../shared/rules-issues.md), [pictures](../visuals/owner-phone-2026-12-11/README.md)
- <a id="d-20261211-24"></a>**An issue at a station down a line marks that line: its tab's banner and its widget row, not the station you leave from.** The owner: "what Im expecting is only the 33rd gets a warning, not the from station". Until now an issue that named another station and no line code was shown only on the Issues tab; with the direction fix alone, Newport's alert would have shown nothing at all from Journal Square. New rule, said openly: a station that the trains from yours to a destination call at after yours makes the issue that line's (`IssueMatcher.touches`). It replaces "an issue that only names other stations is not shown on the widget" of [2026-12-02](widget.md) for stations on your own lines. An alert that names a line code still marks that whole line, even when its stations are not on your stretch (the Newark and Harrison platform alert marks Journal Square's World Trade Center row): asked of the owner. → [Widget](../app/widget.md#the-warning-sign), [Trains](../app/trains.md#banners)

## 2026-12-03

*Fourth round of feedback on the dev build. Built and seen in the simulator; not yet seen on the owner's phone.*

- <a id="d-20261203-14"></a>**An issue update's date stands above its time**, not beside it, on the Issues tab. → [Issues](../app/issues.md)

## 2026-11-29 (evening)

### Faults found by reading the code (third pass)

*Two reviews of the code (a lead engineer's and a tester's who tries to break things) listed faults. These are the ones that were bugs and not choices. All fixed with a test each; none seen on a real lock screen.*

- <a id="d-20261129-22"></a>A delay the app measured itself ends when nothing has measured it for 40 minutes, is only closed by a look at its own line, and keeps its first and latest reading, not every one. → [Issues](../app/issues.md#where-an-issue-goes-issueboard)
- <a id="d-20261129-23"></a>The issue log and the day-type log are changed under a file lock, so the app and a widget do not undo each other. The archive keeps 90 days, not 400. → [Issues](../app/issues.md#archived)
- <a id="d-20261129-24"></a>Issue kinds are read by whole words, and trains stopped or late come before a passing mention of an elevator; a heading still decides planned work and elevator notices. A line said to be fine again is not marked. → [Issues](../app/issues.md#where-an-issue-goes-issueboard)
- <a id="d-20261129-25"></a>One alert the app cannot read no longer loses the whole feed, and a damaged day-type file can no longer stop the app or a widget. → [Issues](../app/issues.md#where-an-issue-goes-issueboard)

### Settings, schedules and wording (same feedback, second pass)

- <a id="d-20261129-49"></a>An issue opened from the Issues tab can be tagged "Your line", not only "Your station". → [Issues](../app/issues.md)

## 2026-11-29

- <a id="d-20261129-79"></a>The Issues tab has a second view: a plain list of the tab's issues, newest first. A round button beside the title switches between it and the stops; the choice is remembered. Built. → [Issues](../app/issues.md#list-view)
- <a id="d-20261129-82"></a>Confirmed by the owner: an issue that names two stops is written out in full at both. → [Issues](../app/issues.md)

## 2026-11-27

- <a id="d-20261127-01"></a>Issues tab is IG's line tabs with IH-b's content: a tab per line (the two Hoboken lines share one), the line as its stops, every update written out at the stop, tap for the sheet. Unplaced issues go under "Other" on every tab; ended ones are one "Archived" row. Built. → [Issues](../app/issues.md)
- <a id="d-20261127-11"></a>Issue sheet brought to the DA drawing: no subtitle, no sort row, no bell beside the X; the time PATH puts in front of its text is dropped, since the rail shows it; the day shows only when it is not today. Built. → [Issues](../app/issues.md)

## 2026-11-26

- <a id="d-20261126-06"></a>An issue opens as design DA: tags, a time rail of PATH's updates, mute at the bottom. Built. → [Issues](../app/issues.md)

## 2026-11-25

- <a id="d-20261125-05"></a>Issues detail sheet is DA, the timeline. **Drawing only.** → will be owned by [Issues](../app/issues.md); tracked in [`todos.md`](../todos.md) **Replaced** by [An issue opens as design DA: tags, a time rail, mute at the bottom](issues.md#d-20261126-06) (2026-11-26).
