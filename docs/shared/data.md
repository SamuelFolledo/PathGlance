# Data

> **Code:** `Shared/` (compiled into the app and the widget): `ScheduleData.swift`, `Board.swift`, `Realtime.swift`, `Issues.swift`, `IssueWording.swift`, `IssueMatch.swift`, `DayTypes.swift`, `Station.swift`, `SharedStore.swift`, `SharedFeed.swift`, `LiveGap.swift`, `Net.swift`, `Log.swift` · app only: `PathGlance/Data/WebTimetableImporter.swift`, `TimetableArchive.swift`, `TrainList.swift`, `LocationService.swift`

## Summary

- Train times are PATH's published schedule, read from PATH's website about once a day.
- The next train or two per line are replaced by PATH's live prediction. Everything later is the schedule.
- Nothing leaves the phone: no account, no analytics. Location is used only to pick the nearest station.

This page is the overview and the reasons. The exact rules, written so the app can be rebuilt on another platform without reading the Swift, are on three pages:

| Page | What's in it |
|---|---|
| [Data sources](data-sources.md) | Every URL, each answer field by field, how it is parsed and what makes it refused, the importer step by step, how often each thing is asked, what the rider sees when something is old or failed, location |
| [Storage](storage.md) | Every preference key, every file in the shared container with its JSON shape, locking, the limits (90 days of ended issues), the schedule archive, migrations |
| [Time, days, stations and lines](time-and-days.md) | New York time, clock-change days, day types, holidays and how a day's schedule is learned, the 13 stations, the lines and head signs |

## Reaching PATH's website

Every request, from the app and from the widgets, goes through `Net.fetch` (`Shared/Net.swift`): the schedule page, the live feed and the issue feed. There is one place to change how the app talks to the network, and a test replaces it with a stand-in, so no test makes a real request. Core Location is behind `LocationManaging` for the same reason. (2026-11-30) Every request is a plain GET that never uses a cached answer; the timeouts are in [Data sources](data-sources.md#how-every-request-is-made).

## Schedule

The app reads the weekday, Saturday and Sunday schedules behind PATH's Schedules and Maps web pages (`WebTimetableImporter`) and reduces them to a compact `schedule.json` in the App Group container. It downloads the page again each time the app comes to the foreground with a schedule more than 24 hours old, and in the background check when it is more than 20 hours old (`AppModel.needsDownload`); the widgets never download it. This is not a documented API: if the page changes shape the import fails and the last good schedule stays in use. Every distinct schedule is kept (`TimetableArchive`). The importer's steps and every refusal are in [Data sources](data-sources.md#the-schedule-page); the file's shape is in [Storage](storage.md#schedulejson); how a scheduled time becomes a moment, clock-change days included, is in [Time and days](time-and-days.md#a-scheduled-time-is-a-clock-time).

## Live times

`RealtimeFeed` (`Shared/Realtime.swift`) reads the Port Authority feed behind PATH's schedules page. It covers only the next train or two per direction. `BoardPlan.apply(realtime:)` puts each live train in place of the one scheduled train it is and marks it live (see [Trains](../app/trains.md#train-rows)). The app and the three widgets share one look at the two feeds, `SharedFeed` (`Shared/SharedFeed.swift`), kept in the App Group for a short while so they do not each ask PATH (see [Widget](../app/widget.md#one-look-at-path-shared)). Failures are written to the system log (`Log`, `Shared/Log.swift`) and nowhere else. (2026-11-30) The feed's fields, the three-minute age limit on a message and the rules of a shared look are in [Data sources](data-sources.md#the-live-feed); which destination a head sign serves is in [Time and days](time-and-days.md#head-signs-which-train-serves-which-destination). In the app a live train has a green dot, or a yellow one when it is late. On the widgets a line whose next live train is 10 to 29 minutes behind the schedule gets the outline warning sign, and one 30 minutes or more behind gets the filled sign (`BoardPlan.smallDelay`, `bigDelay`; see [Widget](../app/widget.md#the-warning-sign)).

- **How the minutes are measured.** The next live train is compared with the latest scheduled train it could be: the last one at or before it, allowing three minutes early. On a line with a train every ten minutes a train ten minutes late therefore looks like the next one on time, which is why PATH's own issues count as well.
- **Until 2026-12-02** the marks were "?" after the line's name from 5 minutes and "!" from 10, and a gap of 30 minutes or more was not marked at all, as "a break in service, not a late train". It is marked now, as the big sign. It can be wrong where the schedule itself has a gap that long and the live train is the next one running more than three minutes early.
- A delay of 10 minutes or more is also written to the issue log as one the app measured itself (`IssueLog.noteDetectedDelays`), as before.

The welcome note therefore says "the next train or two", not "the next two". (decided 2026-11-23)

## Two signals that a line is not running

Proposed 2026-11-30; confirmed by the owner on 2026-12-02, when how they are drawn was also decided (the warning sign, no "~"). Asked for by the owner: "how do we know if it's suspended? … if we don't have the 2 live trains coming, then we can assume that it is suspended".

PATH has no field anywhere that says "this line is suspended". The app has two independent signals, and words them differently because one is PATH's own statement and the other is a guess.

| | Signal 1: **Suspended** | Signal 2: **No live trains** |
|---|---|---|
| Source | PATH's alert feed (`/bin/portauthority/alerts`) | PATH's live feed (`/bin/portauthority/ridepath.json`) against the saved schedule |
| Certainty | PATH said so | Inferred from an absence |
| Code | `IssueWording.saysSuspended` → `IssueKind.suspension`; `PathLines.affected`; `BoardPlan.apply(issues:)`; `BoardPlan.Group.status` | `LiveGap.isMissing`, `LiveGap.confirm`, `LiveGapLog.targets` (`Shared/LiveGap.swift`); called from `WidgetPlanner.plan` and `TrainsView.reload` |
| Shown as | "33rd Suspended" in place of the times, with no sign on the Rectangle's row and the filled sign on Round and Inline; a red "Suspended" banner on the Trains tab | The schedule's times with the outline warning sign on the line; an orange "No live trains" banner. (The times were marked "~" until 2026-12-02; that mark is gone everywhere.) |
| Tests | `LineStatusTests` | `LiveGapTests` |

### Signal 1: PATH's alert says the line is suspended

- **Why it exists.** A suspension is the one case where listing scheduled trains is plainly wrong: a rider would walk to a platform no train will come to. Before this, a suspension only added a mark beside times that were not going to happen (found by the break-it review, 2026-11-30).
- **What triggers it, exactly.** All of:
	1. An alert thread in the feed that is still open (`Issue.isActive`).
	2. Its kind is `suspension`: its messages say so (`IssueWording.saysSuspended`: the whole words "suspend", "suspended", "suspending", "suspension"; a heading that says planned work or elevator wins first, `IssueLog.kind(of:)` in `Shared/Issues.swift`).
	3. A sentence that reports the suspension names a line code (`JSQ-33`, `NWK-WTC`, `HOB-33`, `HOB-WTC`), and that line serves both the rider's station and the destination (`PathLines.affected`, `Issue.affects`). A sentence saying the line is fine again ("JSQ-33 service has resumed") does not count (`IssueWording.saysOver`). Since 2026-12-11 the reading is `IssueEffect`'s, asked by every surface (`IssueEffect.answer(from:to:)`): a suspension PATH gives as a stretch ("NWK-HAR suspended", "between X and Y") suspends only the trips that run along part of it, not the whole line ([Rules: issues](rules-issues.md#what-an-issue-does-and-to-whom)).
	4. The user has not muted suspensions.
	5. The live feed has **no** train for that destination at that station. A live train is better evidence than an alert that may be stale, so one live train puts the times back (`Group.status`).
- **What was observed.** No suspension was open in PATH's feed while this was written, so the trigger was exercised with made-up issues in unit tests only. The line codes and the "suspended" wording are those seen in PATH's real alerts in the archive on 2026-11-29.
- **If PATH changes something:**
	- *Alerts stop being classed as suspensions* (new wording such as "no service"): add the phrase in `IssueWording.saysSuspended` and a case in `IssueTests`. Symptom: the Issues tab shows the alert as a Notice or Delay and the line still lists times.
	- *Line codes change* (for example "JSQ-33 via HOB"): update `PathLines.stations`. Symptom: the issue lands under "Other" on the Issues tab and no line is marked.
	- *PATH adds a real status field*: read it in `PathAlert` and set `isSuspended` from it; the wording rules can then go.

### Signal 2: the live feed has nothing for a line that should be running

- **Why it exists.** PATH does not always post an alert, or posts it late. The owner's idea: if the live trains are not there, say so. It is worded "No live trains", never "Suspended", because the feed's silence has other causes.
- **What the real feed looks like** (read 2026-11-30, 3:28 PM, a normal weekday): for each station, one or two directions (`ToNY`, `ToNJ`), each a list of two to five messages with a head sign, `secondsToArrival` and `lastUpdated`. Examples: Journal Square `ToNY` listed 33rd Street at 61 s and 661 s and World Trade Center at 883 s and 1783 s; Grove Street `ToNY` listed only World Trade Center at 330 s and 33rd Street at 415 s. **A destination with no train is simply absent.** Nothing says "none", "suspended" or "out of service", and mid-line stations list as few as one train per destination. So one look cannot tell "not running" from "not listed yet".
- **What triggers it, exactly** (`LiveGap.isMissing`, all of):
	1. The live feed answered this look, and lists at least one train at the rider's station that is not more than 30 seconds overdue (otherwise the feed may be down for that station, and nothing is inferred).
	2. It lists **no** train whose head sign serves the destination.
	3. The schedule has **two or more** trains to that destination due in the next 20 minutes (`LiveGap.window`). One train, or none, means a long headway or the line's off hours, where a gap is normal.
	4. The feed lists a train for **another** destination later than this line's first scheduled train plus 5 minutes (`LiveGap.tolerance`). The feed lists the soonest trains first, so if it reaches past the moment this line's train was due, that train would have been in the list.
	
	and then (`LiveGap.confirm`): the same has held for **4 minutes** or more (`confirmAfter`), counted from the first look that saw it, kept in `livegaps.json` in the App Group ([Storage](storage.md#livegapsjson)). The first sighting and the last look that saw the gap are both kept. A gap that every look keeps seeing shows for as long as it lasts; one that no look has seen for more than 40 minutes (`forgetAfter`) is forgotten, and seen again it is a new gap that has to last its 4 minutes. (Until 2026-12-05 the 40 minutes were counted from the first sighting, so a gap that really lasted longer lost its mark at 40 minutes and got it back at 44.) The moment a train for the line is listed, the mark goes.
- **What was observed.** On the normal weekday above the rule fired for no station. It has never been seen firing on a real outage: there was none to watch. Treat its thresholds as untested guesses.
- **If PATH changes something:**
	- *False alarms on a line that is running* (most likely at mid-line stations, where few trains are listed): raise `tolerance` or `confirmAfter`, or require three scheduled trains. Symptom: the outline sign and the orange banner while trains arrive normally.
	- *It never fires during a real outage*: PATH may keep listing phantom trains for a dead line. Then this signal cannot work and signal 1 is all there is; look at the feed for that station during the outage before changing anything.
	- *PATH starts listing every destination* (with an empty list or a status): replace rule 2 with that field and drop rules 3 and 4.
	- *PATH adds a per-line status to the live feed*: use it, and delete `LiveGap`.
	- *Head signs change*: `RealtimeFeed.serves` decides which sign serves which destination; a new sign that it does not know looks like "no train for this line" and would trigger this falsely. Symptom: the mark on one destination at every station, all day.
- **To see either signal without waiting for PATH:** the unit tests build both from made-up data. Nothing in the app fakes them on screen yet.

## Day types and holidays

PATH does not publish holiday schedules on those pages. `DayTypeLog` (`Shared/DayTypes.swift`) scores each day's live arrivals against the three schedules and switches to the one that clearly fits. What a holiday runs is decided in this order (`DayTypeLog.resolution(forYMD:)`):

1. **Today's live trains**, once there are enough of them over enough time (`DayObservation.matched`: at least 40 trains from at least 3 looks spread over at least 30 minutes). Not a guess, so nothing is flagged. When they match the calendar's own schedule the calendar stands, even on a holiday, and the steps below are not reached.
2. **The same holiday in an earlier year**, up to two years back, when it ran something other than its calendar day's schedule. Flagged as a guess: the outline warning sign on the widgets, a note on the Trains tab.
3. **A major US holiday with nothing learned: the weekend schedule, and no warning sign** (the owner, 2026-12-02; `Holiday.isMajor`, `DayResolution.Source.assumedWeekend`). The Trains tab still carries a note ("Thanksgiving: showing the Sunday schedule, as on most major holidays").
	- The eleven: New Year's Day, Martin Luther King Jr. Day, Presidents' Day, Memorial Day, Juneteenth, Independence Day, Labor Day, Columbus Day, Veterans Day, Thanksgiving, Christmas Day. Columbus Day and Veterans Day were added to `Holiday` for this.
	- **Which weekend schedule.** PATH publishes a Saturday and a Sunday schedule and the app keeps them apart, so one had to be picked: **Sunday** (`DayResolution.holidaySchedule`), the lighter of the two. That is my choice; the owner said "the weekend schedule".
	- A major holiday that falls on a Saturday or Sunday runs that day's own schedule, with nothing said.
	- Until 2026-12-02 such a day showed the calendar's schedule (a weekday one on a Friday Christmas) with the warning triangle.
4. **Any other day the app knows as a holiday** (the day after Thanksgiving, Christmas Eve, New Year's Eve): the calendar's schedule, flagged as a guess, as before.

Whether PATH really runs a weekend schedule on these days, or a special one, has not been checked with PATH: see [todos](../todos.md). `HolidayRuleTests` holds the rule. The full specification (every holiday and its date, how a look is scored, the sentences shown, worked examples) is in [Time and days](time-and-days.md#which-schedule-a-day-runs).

## Station

Nearest of the 13 stations (`Station`). The widget reads its own location when allowed, and the app updates it in the background through station geofences with "Always" permission (`LocationService`). A station can also be pinned in the app. A fix names a station only when it is accurate to 1 000 m and within 30 km of one; the rules are in [Data sources](data-sources.md#location), and every station's id, names, feed code and coordinates are in [Time and days](time-and-days.md#stations).

## Issues

PATH's alert feed is fetched with each shared look, and by itself when the app comes to the foreground, on pull to refresh and in the background check (`IssueLog`, `Shared/Issues.swift`). A widget that made the look merges its issues into the log; the app merges only what it fetched by itself (`AppModel.refreshIssues`) and uses a look for its live times alone. Changes to the log go through `IssueLog.update`, which holds the file while it reads, changes and writes. Open issues show in the app; ended ones move to Archived with their start and end times and are kept for 90 days. Elevator notices start muted. The feed's fields and the merge are in [Data sources](data-sources.md#the-issue-feed); the log's shape is in [Storage](storage.md#issuesjson-and-issues-activejson).

**On the widgets** an open issue whose kind is not muted (a big Notice counts even with Notices muted, `Issue.isSilenced(by:)`, 2026-12-11) puts a [warning sign](../app/widget.md#the-warning-sign) where it applies (`BoardPlan.apply(issues:)`, 2026-12-02):

- **How big it is** comes from the words of its latest update (`Issue.severity`, `IssueWording.saysBig`). Big, the filled sign: "suspend", "suspended", "suspending", "suspension", "no service", "not running", "bypass", "bypassing", "bypassed", "single-track", "single tracking", and a station said to be closed ("station closed", "station is closed", "station remains closed", "station has been closed", "station will be closed"; a closed elevator or entrance does not count). Anything else is small, the outline sign. The list is `IssueWording.bigWords`, the one place to add wording; `SeverityTests` has a case for each.
- **Where it applies** is read from the wording too, since PATH's alerts have no field for it (`IssueMatcher.place`, which the Issues tab already used and which moved to `Shared/` for this):
	- it names a **line code** ("JSQ-33") that runs from the rider's station to a line shown: that line's sign. When PATH reports lines as delayed or suspended (`Issue.affectedLines`), those are the lines. A line named with stops, none of which is on the rider's way, is not that line's (2026-12-11);
	- it names **a station that a line's trains call at after the rider's** (single-tracking at Newport, seen from Journal Square): that line's sign, and not the station's (2026-12-11; `IssueEffect.answer(from:to:)`);
	- it names the rider's **station**: the station's sign. One issue can be both. A station named only as a direction ("JSQ-bound track") is not named;
	- it names **no line and no station**: taken to be about all of PATH, so the station's sign;
	- it only names **other lines, or stations none of the rider's trains shown call at**: nothing on the widget. Until 2026-12-02 any issue that named no line put a triangle in the top row.
- A delay the app measured itself is not an issue here: it already marks its line through the minutes.

## Privacy

`Shared/PrivacyInfo.xcprivacy`: no tracking, no collected data. The App Store answer is "Data Not Collected".
