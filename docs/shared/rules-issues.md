# Rules: issues

> **Code:** `Shared/Issues.swift` (`Issue`, `IssueUpdate`, `IssueKind`, `PathLines`, `IssueLog`), `Shared/IssueWording.swift`, `Shared/IssueMatch.swift` (`IssueMatcher`, `IssuePlace`, `IssueRelevance`), `Shared/IssueEffect.swift` (`IssueEffect`: what an issue does and to whom), `Shared/LiveGap.swift`, `Shared/Board.swift` (`DelayLevel`, `LineStatus`, `BoardPlan.Group.status`) · app: `PathGlance/Data/IssueBoard.swift`, `BannerRules.swift`, `IssueSamples.swift`, `PathFormat.swift`, `PathGlance/Features/Issues/IssueWords.swift`, `PathGlance/Features/Trains/TrainBanners.swift`, `TrainsBoard.swift`, `PathGlance/DesignSystem/UI/Banner/IssueBannerItem.swift` (`BannerPaging`), `PathGlance/DesignSystem/UI/Popover/StationChoice.swift` (`TabBadge`), `PathGlance/App/AppModel.swift` · tests: `PathGlanceTests/IssueTests.swift`, `IssueMatchTests.swift`, `IssueBoardTests.swift`, `IssueWordsTests.swift`, `BannerRulesTests.swift`, `CorrectnessTests.swift` (`StoredLogTests`), `SignsAndFormatTests.swift` (`SeverityTests`), `TimeFormatTests.swift` (`LineStatusTests`, `LiveGapTests`), `TrainsTabTests.swift` (`TrainBannersTests`), `AppModelTests.swift`, `PreviewAndMenuTests.swift`

The rules behind the [Issues tab](../app/issues.md) and the banners on the [Trains tab](../app/trains.md#banners), written without Swift so they can be rebuilt on another platform. Each rule gives its inputs, its output, its steps and its edge cases, then worked examples from the unit tests. The test named beside an example is the conformance test for that rule.

## Summary

- An issue is one PATH incident with all its updates, or one delay the app measured itself.
- PATH's alerts are free text. Everything the app knows about an issue (its kind, how big it is, which lines and stations it is about, whether it is over) is read from the wording. **None of the word lists has been checked with PATH.**
- Kinds: delay, suspension, planned work, elevator or escalator, notice. Read by whole words.
- Big or small: big when the latest update says trains are suspended, not running, bypassing, single-tracking, or a station is closed.
- An issue becomes a banner on Trains only when its text names your station, a line from it to the destination on screen, or a station those trains call at on the way ([What an issue does, and to whom](#what-an-issue-does-and-to-whom)).
- Muting a kind keeps it listed and takes it off the badge, the tab counts, the banners and the widgets. Elevator notices start muted. A big Notice is never silenced by muting Notices.

Fetching the alert feed, the shape of its entries and how the log is stored are in [Data](data.md#issues). This page starts from the alerts already read.

## Shapes

### Issue

| Field | Type | Meaning |
|---|---|---|
| `id` | text | PATH's incident id (the feed's `ebid`, as text), shared by every update about one incident. For a delay the app measured: `live-<origin raw value>-<target raw value>-<seconds since 1970 when first seen>`. |
| `kind` | IssueKind | See [Kinds](#kinds). |
| `title` | text | See [Title](#title). |
| `updates` | list of IssueUpdate | Oldest first. |
| `startedAt` | instant | When the first update was sent. |
| `endedAt` | instant or none | None while the issue is open. |
| `affectedLines` | list of line codes | The lines the **latest** update reports as delayed or suspended. Empty once the issue has ended. |
| `detected` | boolean | True when the app measured it from live arrivals. |

Derived: `isActive` = `endedAt` is none. `latestMessage` = the last update's `message`, or empty.

### IssueUpdate

| Field | Type | Meaning |
|---|---|---|
| `id` | integer | PATH's message id. For the app's own updates: the time in milliseconds since 1970, rounded. |
| `date` | instant | When it was sent. |
| `subject` | text | PATH's subject line. |
| `message` | text | PATH's message, as sent. |

`body` is what the app shows: the message with PATH's own leading time removed, and when that leaves nothing, the subject. The leading time is matched once at the start by this pattern (regular expression): optional whitespace; optionally a date `d/d` or `d/d/yy` or `d/d/yyyy` followed by whitespace; a time `h:mm` or `hh:mm`; optional whitespace; optionally `AM`/`PM` in any case with optional dots; optional whitespace; one of `:`, `-`, `–`; optional whitespace. The result is trimmed. Examples: `"04:12 PM: JSQ-33 delayed"`, `"4:12PM - ..."`, `"11/21 04:12 PM: ..."` all lose their prefix.

### IssueKind

| Raw value | `title` | `pluralTitle` | Symbol (SF Symbols name) | Colour in the app |
|---|---|---|---|---|
| `delay` | Delay | Delays | `hourglass` | yellow |
| `suspension` | Suspension | Suspensions | `xmark.octagon.fill` | red |
| `plannedWork` | Planned work | Planned work | `wrench.and.screwdriver.fill` | orange |
| `elevator` | Elevator or escalator | Elevator and escalator notices | `figure.stairs` | the brand colour |
| `other` | Notice | Notices | `megaphone.fill` | grey |

Tests: `IssueWordsTests.everyKindAndLineHasAColorOfItsOwn`, `AlertEntryTests.kindsAreNamedInThePluralForSettings`.

### Lines

`PathLines.stations`: the four line codes PATH uses in its alerts, each with the stations on it in order.

| Code | Name on the Issues tab | Map colour | Stations |
|---|---|---|---|
| `NWK-WTC` | NWK–WTC | red `#EF3941` | Newark, Harrison, Journal Square, Grove Street, Exchange Place, World Trade Center |
| `JSQ-33` | JSQ–33rd | yellow `#FDB827` | Journal Square, Grove Street, Newport, Hoboken, Christopher Street, 9th Street, 14th Street, 23rd Street, 33rd Street |
| `HOB-33` | HOB–33rd | blue `#0082C6` | Hoboken, Christopher Street, 9th Street, 14th Street, 23rd Street, 33rd Street |
| `HOB-WTC` | HOB–WTC | green `#009E58` | Hoboken, Newport, Exchange Place, World Trade Center |

A strip's colours are `IssueStrip.lines`: its line's, or for `JSQ-33` drawn with Hoboken among its stops the two of the combined service, `[JSQ-33, HOB-33]`, its own first ([Rules: trains](rules-trains.md#the-colours-of-a-service); test `PathLineTests.theIssuesDiagramIsItsLinesColourAndBothWhenHobokenIsOnJournalSquares`).

The names use an en dash. An unknown code is drawn grey and named by the code itself. "The lines from A to B" (`IssueMatcher.lines(from:to:)`) are the codes whose station list contains both, in alphabetical order of the code: Journal Square to 33rd is `JSQ-33`; Journal Square to World Trade Center is `NWK-WTC`; Hoboken to 33rd is `HOB-33`, `JSQ-33`. Test: `IssueMatchTests.linesBetweenTwoStations`.

### Other shapes

| Shape | Fields |
|---|---|
| `IssuePlace` | `stations`: set of Station; `lines`: set of line codes |
| `IssueRelevance` | `station` (tag `"Your station"`) or `line` (tag `"Your line"`) |
| `IssueTab` | `journalSquare33` (lines `JSQ-33`; title `"JSQ–33rd"`; spoken `"Journal Square to 33rd Street line"`; ends Journal Square, 33rd Street) · `newarkWorldTrade` (`NWK-WTC`; `"NWK–WTC"`; `"Newark to World Trade Center line"`; ends Newark, World Trade Center) · `hoboken` (`HOB-33` then `HOB-WTC`; `"Hoboken"`; `"Hoboken lines"`; end Hoboken) |
| `IssueStrip` | `code`; `wholeLine`: issues that name the line and none of its stops; `stops`: list of (station, issues). `issues` = whole-line issues then each stop's, each issue once. |
| `IssueBannerItem` | `id`, `symbol`, `color`, `title`, `subtitle`, `time` |
| `BannerDismissal` | `day` (`yyyymmdd`, New York time); `update`: the id of the issue's latest update when its banner was closed, none for a banner that is not an issue |
| `DelayLevel` | `none`, `minor`, `major` |
| `LineStatus` | `suspended` (`"Suspended"`), `noLive` (`"No live trains"`) |

## Reading PATH's words

All matching is case-insensitive. `IssueWording.hasWord(word, endings, text)` is true when the text contains the word as a whole word, optionally followed by one of the endings: the regular expression `\b<word>(<ending1>|<ending2>|...)?\b`.

| Reading | True when the text has |
|---|---|
| `saysSuspended` | `suspend`, `suspends`, `suspended`, `suspending`, `suspension`, `suspensions` |
| `saysDelayed` | `delay`, `delays`, `delayed`, `delaying` |
| `saysPlanned` | `planned` (so not "unplanned") |
| `saysElevator` | `elevator`, `elevators`, `escalator`, `escalators` |

### "It is over"

`IssueWording.saysOver(text)`, on the lowercased text, by plain substring (not whole words):

1. If the text contains any of the **still affected** phrases, it does not say it is over: `residual`, `expect delays`, `still delayed`, `remains suspended`, `remain suspended`.
2. Otherwise it says it is over when it contains any of the **endings**: `final update`, `resolved`, `has resumed`, `have resumed`, `service resumed`, `resumed normal`, `resuming normal`, `normal service`, `operating normally`, `on or close to schedule`, `back in service`, `has been cleared`, `have been cleared`, `have cleared`, `has cleared`, `all clear`, `has ended`, `is over`.

Examples (`BannerRulesTests.readingThatAnIssueIsOver`):

| Text | Over |
|---|---|
| PATHAlert Final Update: Signal Problem | yes |
| The earlier signal problem has been resolved. | yes |
| NWK-WTC service has resumed. | yes |
| Trains are operating on or close to schedule. | yes |
| JSQ-33 resuming normal service. | yes |
| The elevator is back in service. | yes |
| JSQ-33 delayed up to 15 min. Crews on site. | no |
| NWK-WTC running normally, JSQ-33 delayed. | no |
| Service has resumed with residual delays. | no |
| HOB-33 remains suspended. | no |

## From alerts to issues

`IssueLog.merge(alerts:now:)`. Input: every entry of one answer from the alert feed (each with a message id, an incident id, a subject, a message, a template name, open or not, and when it was sent), and `now`.

1. Group the entries by incident id. Within a group, sort by when sent.
2. Each group is one issue:
	- `id` = the incident id; `kind` = [the kind of the group](#kinds); `title` = [its title](#title);
	- `updates` = one per entry (message id, sent, subject, message);
	- `startedAt` = the first entry's time;
	- open when **any** entry of the group is open; `endedAt` = none when open, otherwise the last entry's time;
	- `affectedLines` = when open, [the lines affected](#lines-reported-as-delayed-or-suspended) by the **last** entry's message; when closed, empty.
3. An issue with that id already in the log is replaced whole; otherwise it is added.
4. An open issue from PATH (not `detected`) whose id is no longer in the feed has ended: `endedAt = now`, `affectedLines` emptied.
5. Close measured delays nobody has confirmed lately ([below](#delays-the-app-measures-itself)).
6. Drop ended issues whose `endedAt` is more than 90 days before `now` (`IssueLog.retention`).

`active` = the open issues, the most recently started first. `archived` = the ended ones, the most recently ended first.

Examples (`IssueTests`), six entries in four incidents on 2026-11-21:

| Test | Result |
|---|---|
| `updatesAboutOneIncidentBecomeOneIssue` | Incident 100 (three closed entries: "delayed", "suspended", "resuming normal service", template `PATH - Signal Problem`) is one archived issue: kind suspension, title `"Signal Problem"`, 3 updates, started 4:12 PM, ended 6:13 PM, no affected lines |
| `openIssuesAreSortedNewestFirstAndClassified` | The open ones, newest first, are a delay (police activity, 9:02 PM), planned work (7:19 PM), an elevator notice (6:51 PM). "NWK-WTC delayed. PAPD responding at Grove St. JSQ-33 running normally." gives affected lines `NWK-WTC` only |
| `anIssueThatLeavesTheFeedIsArchivedNow` | Incident 400 dropped from the feed at 10:00 PM: ended at 10:00 PM |
| `mergingTheSameFeedTwiceChangesNothing` | The log is identical |
| `oldArchivedIssuesAreDropped` | An empty feed in 2028: incident 100 is gone; the three that were open end now and stay |
| `StoredLogTests.theArchiveKeepsNinetyDays` | Ended 91 days ago: dropped; 29 days ago: kept |
| `StoredLogTests.oneUnreadableAlertDoesNotLoseTheRest` | One good entry, one with a bad id, one with no date: one alert is read |

### Kinds

`IssueLog.kind(of: messages)`. Build two texts from every entry of the incident: **headings** = each entry's template and subject, joined by spaces; **text** = each entry's template, subject and message, joined by spaces. The first rule that matches decides:

| Order | Condition | Kind |
|---|---|---|
| 1 | headings `saysPlanned` | planned work |
| 2 | headings `saysElevator`, and headings neither `saysSuspended` nor `saysDelayed` | elevator |
| 3 | text `saysSuspended` | suspension |
| 4 | text `saysDelayed` | delay |
| 5 | text `saysElevator` | elevator |
| 6 | text `saysPlanned` | planned work |
| 7 | otherwise | notice (`other`) |

Because every entry of the incident is read, an incident keeps the worst kind it ever had: one that went from delayed to suspended to resumed is a suspension.

Examples (`StoredLogTests.issuesAreSortedByWholeWordsAndTrainsStoppedComeFirst`):

| Subject | Message | Kind |
|---|---|---|
| PATHAlert | Unplanned service suspension on JSQ-33 due to a track condition. | suspension |
| PATHAlert | NWK-WTC service is suspended. Use the escalator at the north end to exit. | suspension |
| PATHAlert | JSQ-33 delayed up to 15 minutes. | delay |
| Elevator Outage | The Grove Street elevator is out of service. | elevator |
| PATHAlert | The Grove Street elevator is out of service. | elevator |
| Planned Service Change | HOB-33 service is suspended this weekend for track work. | planned work |
| PATHAlert | Planned track work this weekend. | planned work |
| PATHAlert | Holiday schedule on Friday. | notice |

### Title

From the **first** entry of the incident: when the kind is neither elevator nor planned work and the template starts with `"PATH - "`, the title is the template without that prefix (`"PATH - Signal Problem"` gives `"Signal Problem"`). Otherwise it is the subject, or the kind's `title` when the subject is empty.

### Lines reported as delayed or suspended

`PathLines.affected(in: message)`:

1. Split the message into sentences at `". "` (a full stop and a space).
2. Keep a sentence only when it `saysDelayed` or `saysSuspended`, and does not `saysOver`.
3. In each kept sentence, uppercased, collect the line codes it contains, trying the codes in alphabetical order (`HOB-33`, `HOB-WTC`, `JSQ-33`, `NWK-WTC`), each code once.

`Issue.affects(from: origin, to: target)`: some affected line has both stations on it.

Examples (`IssueTests.affectedLinesComeFromDelayAndSuspensionSentences`, `StoredLogTests.aLineSaidToBeFineAgainIsNotMarked`, `AlertEntryTests.anIssueAffectsOnlyTripsOnItsLines`):

| Message | Affected |
|---|---|
| 04:55 PM: JSQ-33, HOB-33 resuming with delays. Work is ongoing. | HOB-33, JSQ-33 |
| 06:13 PM: JSQ-33, HOB-33 resuming normal service. | none |
| NWK-WTC suspended. HOB-WTC running normally. | NWK-WTC |
| JSQ-33 delays have cleared. | none |
| JSQ-33 is delayed. NWK-WTC delays have cleared. | JSQ-33 |
| HOB-WTC service has resumed after an earlier suspension. | none |
| NWK-WTC suspended. Expect delays on JSQ-33. | NWK-WTC, JSQ-33 |

## Big or small

`Issue.severity`, `IssueWording.saysBig`. Output: `major` (big) or `minor` (small). An issue is never `none`.

1. Take the **latest** update as `"<subject>. <message>"`. With no update at all, take the title.
2. Split at `". "` into sentences.
3. The issue is big when some sentence does not `saysOver` and has one of the big words as a whole word. Otherwise it is small.

The big words (`IssueWording.bigWords`), each a word or phrase with the endings it may carry:

| Word or phrase | Endings | Matches |
|---|---|---|
| `suspend` | `s`, `ed`, `ing` | suspend, suspends, suspended, suspending |
| `suspension` | `s` | suspension, suspensions |
| `no service` | | no service |
| `not running` | | not running |
| `bypass` | `es`, `ed`, `ing` | bypass, bypasses, bypassed, bypassing |
| `single[- ]track` | `s`, `ed`, `ing` | single-track, single track, single-tracking, single tracked, ... |
| `station (is \|are \|remains \|remain \|has been \|will be )?closed` | | "station closed", "station is closed", "station remains closed", "station has been closed", ... |

The last entry is **a closed station**: it needs the word "station" directly before, so a closed elevator, entrance or stairway stays small.

Only the latest update counts, so an issue that began as a suspension and is down to residual delays is small again.

Where it is used: the weight of the warning sign on the widgets ([Widget](../app/widget.md#the-warning-sign)). In the app, since 2026-12-11, a big issue is drawn red with the filled warning sign whatever its kind (a suspension keeps its octagon) in its banner, its entry on the Issues tab and the marker at its stop (`Issue.color`, `Issue.symbolName`); a small one keeps its kind's symbol and colour. Until then the app showed kind, not size. A big Notice is also never silenced by muting ([Muting](#muting)).

Examples (`SeverityTests.theseWordsMakeABigIssue`, `theseDoNot`, `onlyTheLatestUpdateDecidesTheWeight`, `theWordListIsInOnePlace`):

| Text | Big |
|---|---|
| JSQ-33 service is suspended due to a track condition. | yes |
| A suspension of HOB-WTC service is in effect. | yes |
| PATH is suspending service between Journal Square and Newark. | yes |
| There is no service between Hoboken and 33rd Street. | yes |
| HOB-33 is not running this weekend. | yes |
| Trains are bypassing Christopher Street. / will bypass 9th Street. / bypassed Grove Street. | yes |
| JSQ-33 is single-tracking ... / Expect single tracking overnight. / Trains are single-tracked ... | yes |
| Journal Square station is closed due to police activity. | yes |
| Christopher Street station closed until further notice. / Grove Street station remains closed. | yes |
| JSQ-33 delayed. Dispatch has reported a signal problem. | no |
| Elevator at Journal Square is out of service. | no |
| JSQ-33 service has resumed after an earlier suspension. | no |
| The suspension has ended. Trains are operating normally. | no |
| An unsuspended, bypassless sentence about trackwork. | no |
| The elevator at Journal Square station is out of service. The Grove Street entrance is closed. | no |
| The 9th Street stairway is closed for repairs. | no |
| Updates "delayed" then "service is suspended" | yes |
| Updates "service is suspended" then "running with residual delays" | no |
| No update, title "No service on HOB-33" | yes |

### Minutes

A line's own lateness, measured from live trains ([Rules: trains](rules-trains.md#line-delay)), uses the same two levels: under 10 minutes nothing, 10 to 29 small, 30 or more big (`BoardPlan.smallDelay` 10, `bigDelay` 30). Test: `SeverityTests.tenMinutesIsSmallAndThirtyIsBig`.

## Which lines and stations an issue is about

`IssueMatcher.place(of: issue)`.

**Directions are taken out first** (2026-12-11). After the line codes are removed and before stations are looked for, every station name directly followed by "bound" is removed, with a hyphen, any dash, spaces or nothing between: the pattern is `(?<![a-z0-9])(<any station name>)\s*[-‐-―]?\s*bound\b` on the lowercased text, longest names first. "JSQ-bound track", "33 St-bound track", "WTC bound" name no station; "trains bound for Newark" still names Newark; "NJ-bound" names nothing either way. Examples (`DirectionWordsTests`, PATH's alerts of 2026-12-10 word for word): "All service at Newport temporarily runs from JSQ-bound track…" → stations {Newport}, no line; "All service at 14 St operates from 33 St-bound track until 5am…" → {14th Street}; "NWK-WTC Service Update - Newark and Harrison track/platform changes … service to/from Harrison runs from WTC-bound track…" → {Newark, Harrison}, line NWK-WTC.

**An issue down the line** (2026-12-11; `IssueMatcher.stops(from:to:)`, `touches`): for someone at station A looking at trains to B, an issue is the line's (`relevance` `.line`) when it names a line code that runs from A to B, **or a station those trains call at after A, B included**, on any line joining the two (the stations between A and B in `PathLines.stations`, either way along it). Journal Square → 33rd Street: Grove Street, Newport, Hoboken, Christopher Street, 9th, 14th, 23rd, 33rd Street. Journal Square → World Trade Center: Grove Street, Exchange Place, World Trade Center. An issue at A itself is `.station`. The widgets' rows use the same test (`BoardPlan.apply(issues:)`).

**A delay the app measured** (`detected`): split the id at `-`. With at least three parts where the second and third are station raw values: stations = the origin; lines = the lines from origin to target. Otherwise an empty place.

**Any other issue:** join the title and every update's subject and message with spaces, then `place(in: text, affectedLines: issue.affectedLines)`:

1. Uppercase the text. For each line code in alphabetical order that the text contains: add it to `lines` and replace every occurrence with a space, so that "JSQ-33" does not also count as Journal Square and 33rd Street.
2. When `affectedLines` is not empty, `lines` becomes exactly those: a line only mentioned as "running normally" is left out.
3. Lowercase what is left. A station is added when any of its names appears as a whole word (the characters before and after the match are not a letter or a digit):

| Station | Names |
|---|---|
| Newark | newark, nwk |
| Harrison | harrison |
| Journal Square | journal square, journal sq, jsq |
| Grove Street | grove street, grove st, grove |
| Exchange Place | exchange place, exchange pl |
| World Trade Center | world trade center, wtc |
| Newport | newport |
| Hoboken | hoboken, hob |
| Christopher Street | christopher street, christopher st, christopher |
| 9th Street | 9th street, 9th st, 9 st, ninth street |
| 14th Street | 14th street, 14th st, 14 st |
| 23rd Street | 23rd street, 23rd st, 23 st |
| 33rd Street | 33rd street, 33rd st, 33 st |

A station named as a direction is not a place (above); the direction itself is recorded and not used (`IssueEffect.toward`). Wording the matcher does not know (a new abbreviation, a place that is not a station) matches nothing.

Examples (`IssueMatchTests`):

| Text | Lines | Stations |
|---|---|---|
| 04:12 PM: JSQ-33, HOB-33 delayed. Dispatch has reported signal problem at 33 St. | JSQ-33, HOB-33 | 33rd Street |
| PATH Journal Square elevator is out of service. | none | Journal Square |
| JSQ elevator is temporarily out of service | none | Journal Square |
| PAPD responding at Grove St. | none | Grove Street |
| Escalator at 14th Street and WTC | none | 14th Street, World Trade Center |
| Hobart Newportal 233 st | none | none |
| NWK-WTC delayed. JSQ-33 running normally. (affected: NWK-WTC) | NWK-WTC | none |
| Expect crowding this evening. | none | none |
| Detected, id `live-journalSquare-thirtyThirdStreet-1795300000` | JSQ-33 | Journal Square |

### Why an issue is shown to a rider

`IssueMatcher.relevance(of: issue, station:, target:)`:

1. The issue's stops (`IssueEffect.stops`) contain the rider's station, and the issue is not `detected`: **station**.
2. Otherwise, a target is given and [the answer](#the-question-a-rider-at-s-going-to-d) for station to target is anything but `nothing`: **line**. (Until 2026-12-11: the place's lines share a code with the lines from the station to the target.)
3. Otherwise none.

`relevance(of:station:targets:)`, for someone not looking at one line: **station** by rule 1; otherwise **line** when rule 2 holds for any of the targets; otherwise none.

Examples (`IssueMatchTests.anIssueAtYourStationIsYours`, `anIssueOnTheLineToYourDestinationIsYours`, `textThatNamesNothingMatchesNothing`, `aDelayTheAppNoticedCarriesItsOwnPlace`):

| Issue | At | To | Relevance |
|---|---|---|---|
| Journal Square elevator | Journal Square | 33rd | station |
| Journal Square elevator | Hoboken | 33rd | none |
| JSQ-33 delayed. Signal problem at 33 St. | Journal Square | 33rd | line |
| same | Journal Square | World Trade Center | none |
| same | Journal Square | no target | none |
| "Expect crowding this evening." | Journal Square | 33rd | none |
| Detected delay Journal Square to 33rd | Journal Square | 33rd | line (never station) |

### The "Your line" and "Your station" tags

An issue's sheet shows the tag of the relevance it was opened with:

- **From a Trains banner** (`TrainBanners.opened`): look for the issue among those relevant to the station with no target, then among those relevant to the station and the destination on screen, and use the relevance found. An issue found in neither (it is open but the text does not place it) is tagged `line`. An id that is no issue opens the banner's own note.
- **From the Issues tab:** `relevance(of:station:targets:)` with the targets being the five terminals in the user's "Lines preferred" order without the hidden ones (`IssueBoard.shownTargets`). So "Your line" there means any line from your station to a line end you have not hidden. No tag when neither applies.

Tests: `TrainBannersTests.aTapOpensTheIssueWithWhyItIsShown`, `IssueBoardWordsTests.yourLinesAreTheOnesNotHiddenInYourOrder`, `IssueWordsTests.whyAnIssueIsShownIsATag`.

## What an issue does, and to whom

`IssueEffect` (`Shared/IssueEffect.swift`; the owner, 2026-12-11: "Let's come up with a way to tell the affected stations/stops and handle accordingly"). One reading of an issue, made once, that every surface asks. It took the place of four separate checks (the matcher's "touches", the banner rule, the widgets' sign rule, the Issues tab's stop markers), which could disagree.

### The shape

| Field | Type | Read from |
|---|---|---|
| `kind` | `information` < `delayed` < `closed` < `suspended` | below |
| `lines` | set of line codes | the lines PATH reports as delayed or suspended, else the codes it names ([above](#which-lines-and-stations-an-issue-is-about)) |
| `stops` | set of stations | the stations it names as places (not directions, not asides: below); for each stretch, its two ends and every stop between them |
| `stretches` | list of pairs of stations | every stretch the text gives ([below](#stretches)), each as its two ends in the order written; those of the latest update when it has any, else of everything said |
| `isPartial` | boolean | a **stretch** is suspended, not whole lines |
| `toward` | a station or none | the one station followed by "bound"; none when there are two or more. **Recorded and not used**: nobody is left out for travelling the other way |

A delay the app measured is `delayed` on its lines at its station, with no stretch.

### Stretches

`IssueEffect.stretches(in:)` (the owner, 2026-12-11: "Make sure it handles ranges of stops/stations"). With X and Y any name or short form PATH uses for a station (the word "station(s)" may follow X):

| Wording | Example (PATH's own where marked) |
|---|---|
| `between X and Y`, `between X, Y`, `between X & Y` | "signal problem between HAR, JSQ" (PATH, 2026-11) · "all stations between Grove St & Exchange Place" |
| `from X to Y`, `X to Y`, `X through Y`, `X thru Y` | "from Hoboken to 33rd Street" |
| `X-Y`, `X – Y` (hyphen or dash) when it is not one of the four line codes | "NWK-HAR suspended" (PATH, 2026-11) |
| `X-bound [trains/service] from Y` | "33 St-bound trains from Newport": from Newport towards 33rd Street |

Before matching, the four line codes, directions ("33 St-bound") and asides are taken out, so "JSQ-33", "JSQ-bound track" and "cross honoring at HOB, NWK" give nothing. Each pair counts once, whichever way round. **A stretch is every stop between its ends, ends included, on each line that calls at both** (on the lines the issue names when one of them has both, otherwise on every line that has both). **Two ends no line joins** (Newark and Hoboken) are just the two stations as places. Not built, because no stored alert has it: a stretch given by a line and one end ("JSQ-33 service east of Grove St").

**Asides** (`IssueMatcher.withoutAsides`, read from PATH's real alerts): `via X` (how a service runs: "JSQ-33 via HOB delayed"); `(trains to … )` (which trains an elevator serves); and everything from `cross honoring`, `NJT`, `NJ Transit`, `HBLR`, `alternate travel` or `please use` to the end of the sentence (where another carrier takes PATH's fares; the stations PATH sends riders to instead). Station names there are not where the issue is. Short forms added from the alerts: `HAR`, `NWPT`, `EXPL`, `Ex Pl`.

`kind`, first match:

1. **suspended, a stretch** (`isPartial`): the issue is open and a sentence of its latest update that says suspended (and does not say it is over) gives a stretch. `stops` are that stretch's, `lines` the lines that run along it. "NWK-HAR suspended. HAR-WTC, JSQ-33 via HOB operating." suspends Newark to Harrison and nothing else.
2. **suspended, whole lines**: the issue's kind is suspension, `affectedLines` is not empty, and a sentence of the latest update says suspended and not over. ("Resuming with delays" after a suspension is delays. An issue with no update at all goes by its kind.)
3. **closed**: the latest update (subject and message) says a station is closed or passed (`IssueWording.saysClosed`: `bypass`, `bypasses`, `bypassed`, `bypassing`, or `station` + optional `is`/`are`/`remains`/`remain`/`has been`/`will be` + `closed`), the issue names a stop, and **either the text names no calendar day, or the day it names is now** ([Closures with a date](#closures-with-a-date)). The closed stops are the ones the latest update names, when it names any.
4. **delayed**: its kind is delay or suspension, or the latest update has a delay word.
5. **information**: everything else (an elevator, planned work, a notice).

### Closures with a date

`ClosureDates` (`Shared/ClosureDates.swift`; the owner, 2026-12-12: read the date and show Closed on that day). A closure PATH announces with a calendar day ("9 St Station closed Sun, Dec 6, 3-9 AM", posted three days before) is **planned** (information) until its window opens, **closed** while it is open, and information again after it. Inputs: the latest update's subject and message, the time that update was posted (the issue's start when it has no update), and now. Output: one window (start, end), or none.

A **day** as written: an optional weekday (three letters or the full name), then either a month (three letters or the full name, optional full stop), a day number and an optional four-digit year, or `m/d`, or `mm-dd` with two digits in both parts ("12-01"; so "3-9 AM" and "10-12 PM" stay hours), each optionally followed by `-yyyy` or `/yyyy` ("12-05-2026"). A **time**: an hour 1 to 12, optional `:mm`, then `a` or `p` with optional `m` and full stops.

The first of these that the text fits (case does not matter; "to" is any of `-`, an en or em dash, `to`, `until`, `through`, `thru`):

| # | Form | Example | Window |
|---|---|---|---|
| 1 | time day "to" time day | "from 11:59 PM Fri, Dec 11 until 5 AM Mon, Dec 14" · "9am Thu 11/26-7am Fri 11/27" (PATH) | from the first moment to the second |
| 1b | day, time "to" day, time | "from 12-01, 11:00pm to 12-02, 1:00am" (PATH) | from the first moment to the second |
| 2 | day "to" day | "Saturday, Dec 12 through Sunday, Dec 13" | the start of the first day to the end of the last |
| 3 | day, hour "to" time | "Sun, Dec 6, 3-9 AM" (PATH) · "Dec 8 from 1-4 p.m." | those hours of that day; the first hour takes the second's AM or PM when it has none |
| 4 | day | "closed Sun, Dec 6" | the whole day, midnight to midnight |

Then, or there is **no window** and the station is never shown closed:

- the text writes no other day than the ones the form used (the same day twice, as in a subject and its message, is one);
- a written weekday is that date's weekday;
- the day exists, the hour is 1 to 12, the minutes under 60;
- the window ends after it begins.

**The year** is the written one; otherwise the posting's year, or the next when that would put the day more than 60 days before the posting (an alert of December about "Jan 2" means next January; one about "Dec 1" posted on Dec 3 means the 1st just gone). **Time is New York's**, and a day is a calendar day there ([Time and days](time-and-days.md)).

Not read, by choice or for want of an example: "this weekend", "Saturday and Sunday" with no date (no stored alert has them); "every night from about 11:59 PM to 5:00 AM" (PATH's standing notice for 9 St and 23 St: it has no date, so it is no dated closure, and "stations close every night" is not read as closed either, since PATH posts "will remain open" as a separate alert beside it). Tests: `ClosureDatesTests` (a table of 30 wordings with their windows, the drill's alert word for word among them; before, during and after; the model on the day). 100% line coverage is required of the file.

### The question: a rider at S going to D

`answer(from: S, to: D)`, the heaviest last: `nothing`, `information`, `delays`, `stopClosed`, `destinationClosed`, `originClosed`, `lineSuspended`. Of several issues the heaviest answer counts.

1. *Between* = the line codes whose station list has both S and D. If there is none: `originClosed` / `delays` / `information` by kind when the issue names S, else `nothing`.
2. A **suspended** issue. Whole lines: `lineSuspended` when one of its lines is in *between*, wherever along the line PATH puts the cause. A stretch (`isPartial`): `lineSuspended` when, on one of its lines in *between*, the trip from S to D runs over **two stops of the stretch in a row** (it cannot be made); a trip that only touches the stretch, or a suspension of other lines, goes on as a delayed issue.
3. *Codes* = the issue's lines that are in *between*, or all of *between* when the issue names no line. None: `nothing`.
4. *Stretch* = on each of *codes*, the stops from S to D, **both ends included**.
5. The issue names **no stop**: `delays` when it is delayed and names a line (the whole line); `information` when it names a line otherwise; `nothing` when it names neither (it is about all of PATH: the widgets put it on the station, the Issues tab under "Other").
6. *Hit* = its stops on the stretch. For an issue that names stops and no line and is not a closure, S itself is taken out: an elevator at your own station is the station's business (its tag, its sign), not a line's. No hit: `nothing`. **This is the rule for a line named with stops off your stretch** (the owner, 2026-12-11): PATH's Newark and Harrison alert names NWK–WTC; from Journal Square it is nothing towards World Trade Center and information towards Newark.
7. A hit: for a closure, `originClosed` when S is hit, else `destinationClosed` when D is, else `stopClosed`; `delays` for a delayed issue; `information` otherwise.

`status(at: stop, on: codes)`, for a line's drawing and a train's stops: **Suspended** for every stop of a suspended line among *codes* (of a suspended stretch, only its own stops); **Closed** for a closed stop, on every line that calls there; none otherwise. Suspended outweighs Closed. The two words are constants (`IssueEffect.suspendedWord`, `closedWord`).

### What each surface does with it

| Surface | Rule |
|---|---|
| Banner on a Trains tab, the "Your line" tag | shown when the issue names S (`Your station`) or the answer is not `nothing` (`IssueMatcher.relevance`) |
| A destination's tab on Trains | "Suspended" for `lineSuspended` with no live train; "Closed" for `originClosed` and `destinationClosed`; the wait otherwise (`TrainsBoard.tabWait`) |
| The rows of a Trains list | the scheduled rows greyed for a suspended or quiet line (a live train is running, whatever the line says); **every row, live trains too,** for `originClosed` (`TrainsBoard.dimsTrains`, `TrainDim`) |
| A train's stops | each stop with a status carries a red tag with the word and its time struck through; the stops after the first **closed** one show the schedule's time with the word "Scheduled" unless the train is a live one (`TrainStops.rows`). No time is made up: PATH's live feed lists arrivals by station and head sign with no train number, so the app cannot say when *this* train reaches a later stop |
| The Issues tab, by stop | a suspension of whole lines is one card under "Whole line", not on the stop its text names, and every stop is marked and tagged "Suspended"; a closed station's issue stays on its stop, tagged "Closed" (`IssueBoard.strip`, `IssueStop.status`) |
| Widgets | a line's sign when the answer is not `nothing` (and not `originClosed` from an issue that names no line: that is the station's sign); "Suspended" in place of times for `lineSuspended`; the station's sign when the issue names S or names nothing at all. Size of the sign as before (`Issue.severity`); nothing new is drawn for a closed stop or destination |

### Edge cases, and what the model answers

`IssueEffectTests.cases` is this table, run. "Guess" marks an answer nobody has checked against a real day ([watchlist](../watchlist.md#reading-paths-words)).

| Wording | Rider | Answer |
|---|---|---|
| "JSQ-33 service is suspended … at 14th Street" | Journal Square to 33rd, either way | line suspended |
| the same | Journal Square to WTC; Hoboken to WTC | nothing |
| the same | Hoboken to 33rd | line suspended. **Guess:** JSQ-33's list has Hoboken; HOB-33 may be running (the live feed then says so and the tab keeps its wait) |
| "Christopher Street station remains closed. JSQ-33 and HOB-33 trains are bypassing…" | Journal Square or Hoboken to 33rd, 33rd to Hoboken | stop closed |
| the same | from Christopher Street | origin closed |
| "Journal Square station remains closed. Trains are bypassing Journal Square." | from Journal Square | origin closed |
| the same | 33rd to Journal Square | destination closed |
| the same | Newark to WTC | stop closed |
| "All service at Newport … runs from JSQ-bound track" (direction only names Journal Square) | Journal Square to 33rd; Hoboken to WTC | information |
| the same | Journal Square to WTC | nothing |
| the same | from Newport | nothing for the line; "Your station" |
| "NWK-WTC Service Update - Newark and Harrison …" | Journal Square to WTC | nothing |
| the same | Journal Square or WTC to Newark; Newark to WTC (a terminal that is your own station) | information |
| "JSQ-33 is single-tracking between Newport and Christopher Street" | Journal Square or Hoboken to 33rd | information |
| the same | Hoboken to WTC | nothing. **Guess:** PATH named one line; another calls at Newport too |
| "JSQ-33 and HOB-33 delayed" (two lines, no stop) | either line | delays |
| "JSQ-33 delayed … signal problem at Grove St" | Journal Square to 33rd, either way | delays |
| the same | Hoboken to 33rd | nothing. **Guess:** PATH says the line is delayed; Grove Street is not on this stretch |
| names nothing ("The customer service line is closed") | anyone | nothing |
| a direction and nothing else ("33 St-bound trains") | anyone | nothing. **Guess** |
| an elevator at 33rd Street | Journal Square to 33rd | information |
| the same | from 33rd | nothing for the line; "Your station" |
| a stop-only issue at Hoboken | Journal Square to 33rd | information. **Guess:** JSQ-33 calls at Hoboken only at nights and weekends; the model does not know the day |
| a delay the app measured, Journal Square to 33rd | that trip | delays |

| "NWK-HAR suspended. HAR-WTC, JSQ-33 via HOB operating." (PATH) | Journal Square to Newark, Newark to WTC, Harrison to Newark | line suspended |
| the same | Harrison to WTC (touches the stretch at one end) | delays |
| the same | Journal Square to WTC or 33rd; Hoboken to WTC | nothing |
| "NWK-WTC delayed … signal problem between HAR, JSQ" (PATH) | Journal Square to Newark, Newark to WTC, Journal Square to WTC (shares its end) | delays |
| the same | Grove Street to WTC; Journal Square to 33rd | nothing |
| "9 St Station closed Sun, Dec 6, 3-9 AM" (PATH, days ahead) | from 9th Street | information before 3 AM on Dec 6 and after 9 AM; origin closed between |

### Every stored alert, read

`RealAlerts` (`PathGlanceTests/RealAlerts.swift`) is every incident the app had stored on 2026-12-11, word for word: 100 incidents, 134 updates, public text from PATH's feed. `IssueEffectTests.everyStoredAlertOfPathsReadsAsItDidWhenItWasLookedOver` reads each incident as it stood after each of its updates and compares the reading (kind, lines, stops, stretches, direction) with the line kept in `RealAlertReadings.swift`; a change in how PATH's words are read fails with the old and the new line. Looked over on 2026-12-11, four kinds of reading still look wrong or doubtful ([watchlist](../watchlist.md#reading-paths-words)):

1. An ended incident keeps places and lines from its earlier updates: the Dock Bridge's final update reads Newark, Harrison **and World Trade Center** on NWK-WTC **and JSQ-33** ("HAR-WTC, JSQ-33 via HOB operating" was said once). Harmless: an ended issue marks nothing.
2. Final updates of several incidents list lines that were only ever "running" (same cause). Harmless for the same reason.
3. The Thanksgiving schedule's note "9 St & 23 St open 24/7" puts a notice on those two stops on all four lines: information on trips through them, for stations that are simply open.
4. "Overnight trains subject to delays of up to 10 minutes" is a delay with no line and no stop: it marks nobody. Right as built, but the kind "delay" is generous.

Both directions: an issue is never limited to one direction. Tests: `IssueEffectTests` (the table, the stretch wordings and cases, the reading, stop statuses, the tab's word, a train's rows, the Issues strip, every stored alert); both files are held to 100% line coverage, `DirectionWordsTests`, `StagedSceneTests`.

## A suspended line

PATH has no field that says a line is suspended. The app has two signals; both are written up in full, with what was seen in PATH's real feeds and what to change if PATH changes them, in [Data: two signals that a line is not running](data.md#two-signals-that-a-line-is-not-running). In short:

### Suspended (PATH said so)

On the Trains tab (`TrainsBoard.status`), the line to the destination on screen is suspended when all hold:

1. An open issue that muting does not silence, and that is relevant to this station and destination (it would be a banner);
2. [its answer](#the-question-a-rider-at-s-going-to-d) for this station and destination is `lineSuspended`: a sentence of the latest update reports the suspension of a whole line with both stations on it, or of a stretch the trip runs along (2026-12-11; until then: its `affectedLines` include a line with both the station and the destination on it);
3. the live feed lists no train for that destination at this station due later than 30 seconds ago (`TrainsBoard.liveGrace`). One live train outweighs the alert: PATH's alerts often stay open after service is back.

Then a red "Suspended" banner leads the banners (it is the issue's own banner, retitled: [below](#which-there-are-and-in-what-order)) and the scheduled rows are dimmed. The widgets apply the same test with their own data (`BoardPlan.Group.status`) and write "Suspended" in place of the times.

Tests: `TrainsBoardTests.aLineIsSuspendedOnlyWhileNoLiveTrainSaysOtherwise` (the table is in [Rules: trains](rules-trains.md#a-lines-status-on-the-trains-tab)), `LineStatusTests.aSuspensionTakesTheTimesOffItsLineOnly`, `aLiveTrainOutweighsTheAlert`, `theTrainsTabHasAStripForEach`.

### No live trains (inferred)

`LiveGap.isMissing`, `LiveGap.confirm`, `LiveGapLog.targets`.

**One look** (`isMissing`). Inputs: how many live trains at the station serve the target; the arrival instants of the live trains at the station that do **not** serve it; the scheduled departures toward the target; `now`. True only when all hold:

1. No live train serves the target.
2. Two or more scheduled departures fall in `(now, now + 20 min]` (`window`).
3. The station has at least one other live train.
4. The latest of those other trains is later than the first of those scheduled departures plus 5 minutes (`tolerance`).

**Across looks** (`confirm`). Inputs: whether it is missing now, what is remembered of the gap (a `Sighting`, kept per station and target: `since`, when it was first seen, and `seen`, the last look that saw it), `now`. Output: whether to show it, and the sighting to keep.

| Case | Shows | Keeps |
|---|---|---|
| Not missing | no | nothing (a listed train ends it at once) |
| Missing, nothing remembered; or `since` or `seen` is in the future; or `seen` is more than 40 minutes ago (`forgetAfter`) | no | `since` = `seen` = `now` |
| Missing, `since` under 4 minutes ago (`confirmAfter`) | no | `since`, `seen` = `now` |
| Missing, `since` 4 minutes ago or more | yes | `since`, `seen` = `now` |

**For a station** (`LiveGapLog.targets`): take the live arrivals at the station with `arrival > now − 30 s`; with none, nothing is inferred for any target. Otherwise run the two steps for each target. The sightings are kept in a small shared file keyed `"<station raw value>><target raw value>"`, and written only by the process that made the look itself.

**A gap that continues shows for as long as it continues** (2026-12-05). The 40 minutes are counted from the last look that saw the gap, not from the first: they only tell a gap that is still being watched from one left over from hours ago. Until then they were counted from the first sighting, so a gap still there stopped showing at 40 minutes and came back at 44.

Examples (`LiveGapTests`): missing at every look, one look a minute for 90 minutes: shows at minutes 4 to 90 without a break, and the first sighting is kept throughout. One look every 20 minutes for two hours: no, then yes six times. Last seen at minute 30 and looked at again at minute 70: still the same gap; one second later: a new gap, not shown. A look in which the feed lists nothing at the station at all infers nothing and changes nothing that is remembered.

On the Trains tab the line then gets an orange "No live trains" banner and its scheduled rows are dimmed; "Suspended" wins when both apply.

Tests: `LiveGapTests.itTakesALiveFeedTwoScheduledTrainsAndNoneListed`, `itIsShownOnlyOnceItHasLasted`:

| Other trains at | Ours scheduled at | Ours listed | Missing |
|---|---|---|---|
| +3, +14 min | +4, +14 | 0 | yes |
| +3, +14 | +4, +14 | 1 | no |
| none | +4, +14 | 0 | no |
| +3, +14 | +4, +34 | 0 | no (one train due in 20 minutes) |
| +3, +14 | none | 0 | no |
| +2, +6 | +4, +14 | 0 | no (6 is not past 4 + 5) |

First sighting: not shown, remembered. Two minutes on: not shown. Five minutes on: shown. A train appears: forgotten. A sighting three hours old: starts over from now.

## Delays the app measures itself

`IssueLog.noteDetectedDelays`, `expireDetected`. These are issues with `detected` true and kind delay.

**Who records them.** Only a look at PATH made on behalf of a widget (`WidgetPlanner`), when it made the look itself, live times are on and the feed listed at least one train. The app does not record them from the Trains tab; it reads them from the shared log. A port without widgets has to decide who makes these measurements.

**What is recorded.** After the live trains are merged, every line at the station whose [line delay](rules-trains.md#line-delay) is 10 minutes or more gives one reading: (origin, target, minutes). The call also names the station looked at and the targets that were measured (`checked`).

**Steps**, for readings `delays` at station `origin`, with `checked` (every station when not given) and `now`:

1. For each reading, the key is `live-<origin raw value>-<target raw value>`. Build an update: id = `now` in milliseconds, date = `now`, subject `"Running late"`, message `"Live arrivals from <origin name> to <target name> are about <minutes> min behind the schedule."`
2. If an open detected issue's id starts with that key: when it already has more than one update, **replace the last**; otherwise append. So an issue holds its first reading and its latest, never more than two.
3. Otherwise add a new issue: id `"<key>-<now in whole seconds>"`, kind delay, title `"<origin shortName> to <target shortName> running late"` (for example `"J Sq to 33rd running late"`), that one update, `startedAt = now`, `detected` true.
4. Then, for every open detected issue: it was **looked at** when its id starts with `live-<origin>-<t>-` for some `t` in `checked`. If it was looked at and no reading in `delays` has its key, it ends: `endedAt = now`. One nobody looked at this time is left as it is.

**The 40-minute end** (`expireDetected`, run on every load of the log and every merge): an open detected issue whose last update (or start, with no update) is more than 40 minutes before `now` (`detectedLifetime`) ends, with `endedAt` = that last update's time, not `now`. The widget that saw it may have moved station or been removed.

**Elsewhere:** a detected issue is placed at its origin station on its lines ([above](#which-lines-and-stations-an-issue-is-about)); it is `line`-relevant, never `station`; it does not put a second warning sign on the widgets (the line's minutes already do); its closed banner is not brought back by a new reading ([below](#dismissal)); PATH's feed dropping an incident never closes it, and it never closes a PATH issue. Its sheet says `"Noticed by the app from live arrival times, not announced by PATH."`

Examples (`IssueTests.delaysTheAppNoticesOpenAndCloseTheirOwnIssue`, `StoredLogTests.aMeasuredDelayIsOneIssueWithItsLatestReading`, `aMeasuredDelayIsOnlyClosedByALookAtItsLine`, `aMeasuredDelayNobodyConfirmsEndsByItself`, `IssueBoardTests.aDelayTheAppNoticedSitsAtItsStation`):

| Steps | Result |
|---|---|
| 12 minutes late Journal Square to 33rd; 20 minutes later 15 minutes late | One issue with 2 updates |
| A look from Hoboken with no delays | Still open |
| A look from Journal Square with no delays | Ended at that look |
| Ten readings a minute apart, 10 up to 19 minutes | One issue, 2 updates, the last says "19 min" |
| Delay to World Trade Center; a look at Journal Square that checked only 33rd | Still open |
| A look at Journal Square that checked World Trade Center, no delay | Ended |
| A reading, then nothing: 30 minutes later / 41 minutes later | Open / ended, with `endedAt` the reading's time |

## Muting

`mutedKinds`: a set of kinds, stored and shared with the widgets. **On a fresh install it is {elevator}.** Unmuting everything is stored as an empty set, not as "never chosen".

**Silenced** (`Issue.isSilenced(by: muted)`, 2026-12-11): an issue is silenced when its kind is muted, with one exception: **a big issue of kind Notice is never silenced**. Notice is every alert whose words name no other kind, so it also holds a station PATH says is closed; with Notices muted such an issue still counts on the badge, shows its banner and puts its sign on the widgets. A muted Suspension or Delay is silenced big or small. "Muted" below means silenced.

A muted kind's issues:

| Where | Effect |
|---|---|
| Issues tab | Still listed, with a struck bell (`bell.slash.fill`, spoken `"Muted"`) beside the title |
| A tab's count ("2 issues") | Not counted |
| A stop's marker colour | Passed over for the first issue at the stop that is not muted; if all are muted, the first |
| The tab bar's badge | Not counted |
| Trains banners, and the "Suspended" banner | Not shown |
| Widgets | No warning sign; muting delays also clears the signs worked out from live lateness (`BoardPlan.apply(issues:muted:)`) |

**The button** at the foot of an issue's sheet (`IssueKind.muteButton`): not muted: `"Mute issues like this"`, symbol `bell.slash.fill`. Muted: `"Unmute <pluralTitle in lowercase>"` (for example `"Unmute delays"`, `"Unmute elevator and escalator notices"`), symbol `bell.fill`.

**What a tap does** (`IssueKind.muteStep`):

| Case | Step |
|---|---|
| Not muted | Ask first with guide `mute-issues`; on confirm, mute |
| Muted, any kind but elevator | Unmute at once |
| Muted, elevator | Ask first with guide `unmute-elevator`; on confirm, unmute |

Guide `mute-issues`: title `"Mute <pluralTitle in lowercase>?"`; confirm `"Mute"`; points:

1. `"Issues of this kind will still be listed in the Issues tab."`
2. `"They will no longer count on the Issues badge or show as banners on Trains."`
3. `"They will no longer show on the lock screen widgets."` and, for delays only, the same line continues `" That includes the warning signs for late trains."`
4. For Notices only (`IssueKind.muteLimit`, 2026-12-11): `"Notices are everything PATH posts that is not a delay, a suspension, planned work or an elevator. A big one, such as a station closed or trains bypassing a stop, is never muted."`
5. `"Unmute here or in Settings, under Muted issues."` (the fourth point for every other kind)

Guide `unmute-elevator`: title `"Unmute elevator and escalator notices?"`; confirm `"Unmute"`; points:

1. `"PATH posts these often, and several are usually open at once."`
2. `"Each will count on the Issues badge, show as a banner on Trains and put a warning sign on the lock screen widgets."`

How a guide is shown and silenced is in [Welcome note and guides](../app/welcome-and-guides.md).

Tests: `IssueWordsTests.theMuteButtonNamesWhatItWillDo`, `mutingIsExplainedFirstAndUnmutingJustHappens`, `unmutingElevatorNoticesIsExplainedSinceTheyStartMutedForAReason`; `StoredState.MuteTests`; `AppModelTests.mutingAKindIsRememberedAndElevatorsStartMuted`.

## The tab badge

`AppModel.badgeIssues`, `TabBadge`.

- The count is the number of open issues in the log that muting does not silence. It includes delays the app measured and issues that name no line and no station. (The made-up sample issues used by UI tests are not counted.)
- Only the Issues tab shows it, as a red capsule with the number, and only when it is over 0.
- The tab's spoken label: `"Issues, <n> open"`, or just `"Issues"` at 0.

Test: `StationChoiceTests.onlyTheIssuesTabCountsAndSaysSo`.

## The Issues tab's layout

### Tabs and their order

`IssueBoard.tabs(order:)`. Input: the user's "Lines preferred" order (a list of terminals). A tab's rank is the lowest position in that order of any of its ends (the order's length when none is in it). Tabs are sorted by rank, and by their declared order (`journalSquare33`, `newarkWorldTrade`, `hoboken`) on a tie.

Examples (`IssueBoardTests.tabsFollowTheLinesPreferred`): the standard order (33rd, WTC, Journal Square, Hoboken, Newark) gives JSQ–33rd, NWK–WTC, Hoboken. The order WTC, Hoboken, 33rd, Journal Square, Newark gives NWK–WTC, Hoboken, JSQ–33rd.

### A tab's count

`IssueBoard.count(tab, issues, muted)`: the number of distinct issues on the strips of the tab's lines whose kind is not muted. Issues under "Other" are no line's and are not counted. Text (`countText`): `"Good"` at 0, `"1 issue"`, `"<n> issues"`. Colour: green at 0, otherwise orange.

Examples (`IssueBoardTests.aTabCountsItsLinesUnmutedIssuesOnce`, `IssueBoardWordsTests.aTabReadsHowManyIssuesItsLinesHave`): a signal problem on JSQ-33 and HOB-33 at 33 St, a Hoboken elevator and an unplaced notice: JSQ–33rd counts 1; Hoboken counts 2 (the elevator is on both Hoboken lines and counts once), or 1 with elevators muted; NWK–WTC counts 0.

### By line and stop

`IssueBoard.stations(of:on:)`, `strip`. Where an issue goes on one line (`code`), from its place:

| The place has | On this line? | At which stops |
|---|---|---|
| No lines, some stations | Yes when one of those stations is on the line | Those of its stations that are on the line |
| Lines that include this code | Yes | Those of its stations that are on the line; **none means the whole line** |
| Lines that do not include this code | No | |
| No lines and no stations | No (it is "Other") | |

Building a strip, with the issues in the order given (open issues, most recently started first):

1. Each issue on the line goes under "Whole line" when it has no stops there, otherwise into each of its stops' lists.
2. The stops drawn are the line's stations in order, with one exception: `JSQ-33` is drawn **without Hoboken** unless an issue that names a line (not a station-only issue) sits at Hoboken on it. The line calls there only at nights and weekends.
3. A stop's marker takes the colour of the kind of the first issue there that is not muted, or of the first when all are muted (`IssueStop.marked`).

**Other** (`IssueBoard.other`): the issues whose place has no lines and no stations. They are listed under every tab.

Examples (`IssueBoardTests`):

| Issue | Result |
|---|---|
| "JSQ-33 delayed. Signal problem at Grove St." (affected JSQ-33) | On JSQ-33 at Grove Street only; not on NWK-WTC although Grove Street is on it |
| "NWK-WTC delayed up to 10 min." | Whole line of NWK-WTC |
| "Journal Square elevator is out of service." | At Journal Square on JSQ-33 and on NWK-WTC; not on HOB-33; not Other |
| "The customer service line is closed for the holiday." | Other; on no strip |
| "Hoboken elevator is out of service." | JSQ-33 is still drawn without Hoboken |
| "JSQ-33 via HOB trains delayed at Hoboken." | JSQ-33 is drawn with Hoboken, the issue there |
| Elevator and delay at one stop, elevators muted | The marker is the delay's colour (`IssueBoardWordsTests.aStopsMarkerIsForItsFirstIssueThatIsNotMuted`) |

### As a plain list

`IssueBoard.list(tab, issues)`: every issue on the strips of the tab's lines, once each, sorted by the time of its latest update (its start, with no update), newest first. "Other" and the archive row follow as in the other view.

Example (`IssueBoardTests.aTabAsAListHasEachIssueOnceNewestFirst`): on the Hoboken tab, a HOB-33 problem at two stops (9:00), a HOB-WTC delay (10:00) and a Hoboken elevator (9:30) list as the delay, the elevator, the HOB-33 problem; an NWK-WTC delay and an unplaced notice are not in it.

### What an entry shows

At a stop, under "Whole line", under "Other" and in the list, an issue is written the same way: the kind's symbol in its colour, the title, the muted bell when muted, then **every update, newest first**, each with its stamp and its `body`.

The stamp (`PathFormat.stampLines(date, now)`): an update sent today (same New York day as now) shows the time alone, `"4:12 PM"`; any other day shows two lines, the date `"Nov 21"` above the time.

## Ended issues and the archive

- An issue ends when PATH closes every entry of its incident (end = the last entry's time), when it drops out of the feed (end = the moment the app noticed), or, for a measured delay, as described above. Ended issues are kept 90 days.
- The archive row at the foot of every tab reads `"Archived"` with the count: `"None"` at 0, otherwise the number (`IssueBoard.archivedText`).
- `IssueBoard.archiveDays(issues)`: group the ended issues by the New York day of `endedAt` (of `startedAt` when there is no end); days newest first; within a day, the most recently ended first.
- A day's heading (`archiveTitle`): `"Sat, Nov 21, 2026"`.
- A row in the archive shows the kind's symbol, the title (two lines at most), the span, and the latest message (two lines at most; the raw message, with PATH's own leading time still on it).
- The span (`PathFormat.span`): open: `"Since Nov 24 at 4:12 PM"`. Begun and ended on one day: `"4:12 PM – 6:13 PM"`. Over midnight: `"Nov 24 at 4:12 PM – Nov 25 at 1:05 AM"`. The dash is an en dash with a space each side.
- Empty: `"Nothing archived yet"`.

Tests: `IssueBoardWordsTests.theArchiveIsByDayMostRecentDayAndEndFirst` (an issue from 11 PM to 12:30 AM is filed under the day it ended), `anIssueWithNoEndIsFiledUnderTheDayItBegan`, `aDayOfTheArchiveIsHeadedWithItsYear`, `theArchiveRowReadsHowManyAreInIt`; `PathFormatTests.anIssuesSpanSaysTheDayOnlyWhenItNeedsTo`.

## An issue's sheet

| Part | Rule |
|---|---|
| Title | The issue's title |
| Relevance tag | `"Your station"` or `"Your line"`, when it was opened with a relevance |
| Kind tag | The kind's `title`, symbol and colour; an open suspension reads `"Suspended"` in place of "Suspension" (`Issue.kindTag`, 2026-12-11) |
| Line tags (`shownLines`) | The `affectedLines` when there are any, otherwise the lines its place names; alphabetical; each with its map colour |
| State tag | `"Still open"` while open; otherwise `"Ended <Mon D> at <h:mm AM>"`, for example `"Ended Nov 24 at 6:13 PM"` |
| Measured delay only | `"Noticed by the app from live arrival times, not announced by PATH."` |
| Rail (`Issue.rail`) | Every update, newest first. Each row: the time `"4:12 PM"`; under it the day when it is not today (`PathFormat.railDay`: `"Yesterday"`, `"Tomorrow"`, or `"Fri, Nov 20"`); the update's `body`. The **newest** row has the filled dot and semibold text only while the issue is open; once ended no row stands out. |
| Mute button | See [Muting](#muting) |

Tests: `IssueWordsTests.theSheetTagsTheLinesPathReportsOrFailingThoseTheOnesItNames`, `theSheetSaysWhenItEnded`, `theRailIsNewestFirstAndOnlyAnOpenIssuesNewestIsFilled`; `PathFormatTests.anUpdatesDayIsOnTheRailOnlyWhenItIsNotTodays`.

## Banners on the Trains tab

### Which there are, and in what order

`TrainBanners.items`, `AppModel.relevantIssues`. For the station and the destination on screen, in this order:

| Order | Banner | When | Id | Symbol, colour | Title | Subtitle |
|---|---|---|---|---|---|---|
| 1 | Line status | The line is [suspended](#suspended-path-said-so) | the id of the issue behind it; `suspended-<target raw value>-<today ymd>` only when no issue is known behind it | `xmark.octagon.fill`, red | `Suspended` | the issue's latest `body` and its time; `PATH says trains to <target name> are not running. The times below are the schedule.` when there is no issue or its body is empty |
| 1 | Line status | The line has [no live trains](#no-live-trains-inferred) | `nolive-<target raw value>-<today ymd>` | `antenna.radiowaves.left.and.right.slash`, orange | `No live trains` | `PATH's live feed shows no trains to <target name> right now. The times below are the schedule.` |
| 2 | Issues | Each open issue that muting does not silence and that has a [relevance](#why-an-issue-is-shown-to-a-rider) for this station and destination; those with relevance `station` before those with `line` | the issue's id | red and the filled warning sign for a big issue (a suspension keeps its octagon), else the kind's symbol and colour (`Issue.symbolName`, `Issue.color`) | the issue's title | the latest update's `body`; time = `latestTime` |
| 3 | Day note | The day at the top of the list has a note | `daynote-<that day's ymd>` | `calendar.badge.exclamationmark`, orange | the note up to its first `": "` | the rest, with its first letter capitalised; a note with no colon is all title |
| 4 | Old schedule | `AppModel.scheduleWarning` gives text | `schedule-old-<today ymd>` | `clock.badge.exclamationmark`, orange | `Schedule may be out of date` | the warning |

- An issue's `latestTime(now)`: the time of its latest update (its start, with none): `"4:20 PM"` when that is today, otherwise `"Nov 23 at 10:05 PM"`. The other banners have no time.
- **One banner for one thing** (2026-12-11; `TrainBanners.status(_:target:day:shown:suspension:)`, `items`): a line PATH has suspended is the issue's own banner under the status's title, symbol and red, first in the order and not listed again among the issues. It keeps the issue's id, so a tap opens that issue's sheet and the X puts that issue's banner away by the issue's rule; put away, there is no status banner either. No id shows twice. A train's stops sheet shows the same retitled banner (`TrainBanners.issues`).
- An issue the text does not place (no relevance) is not a banner: it stays on the Issues tab.
- Banners 1 (when it is the app's own), 3 and 4 are left out while they are dismissed for the day. Issues are sifted by their own rule ([below](#dismissal)) before the list is put together.
- **The schedule warning** (`AppModel.scheduleWarning(now)`): with no schedule, none. When the schedule was imported more than 3 days ago (or dated more than 3 days in the future; `oldSchedule`): `"Last checked <Mon D>. PATH may have changed it since."` Otherwise, when the last check failed: `"The latest check failed. Showing the schedule from <Mon D>."` Otherwise none.
- **The day notes** (`DayResolution.note`), where `<label>` is the holiday's name or `"Today"` and `<type>` is the schedule's name: `"<label>: live trains match the <type> schedule"` · `"<label>: using <year>'s schedule (<type>) until live trains are seen"` · `"<label>: holiday schedule not known yet, showing <type>"` · `"<label>: showing the <type> schedule, as on most major holidays"`. How a day gets one is in [Data](data.md#day-types-and-holidays).
- **A train's stops sheet** shows the issue banners only (row 2), for that train's destination.

Examples (`TrainBannersTests`): `"Thanksgiving: using 2025's schedule (Sunday) until live trains are seen"` gives title `"Thanksgiving"`, subtitle `"Using 2025's schedule (Sunday) until live trains are seen"`, id `daynote-20261126`; `"A: b: c"` gives `"A"` and `"B: c"`; with all present the order is status, issue 1, issue 2, note, warning; with status and warning dismissed: issue 1, issue 2, note. `IssueWordsTests.aBannerCarriesPathsLatestWordsAndWhenTheyCame`: updates "JSQ-33 delayed." (4:12) and "04:20 PM: Crews on site." (4:20) give subtitle `"Crews on site."` and time `"4:20 PM"`. `CorrectnessTests` (`SharedLookTests.anOldOrFailedScheduleIsSaidOnTheTrainsTab`): an hour-old schedule gives no warning; a failed check gives the "failed" text; four days on gives "Last checked".

### Paging

One banner shows at a time, full width; a sideways swipe turns to the next; dots under them when there is more than one. `BannerPaging`:

- **After a dismissal** (`page(afterDismissing: id, in: ids)`): the banner after it takes its place; when it was the last, the one before; none when it was the only one or is not among them.
- **When the banners change under the stack** (`page(keeping: current, in: ids)`): it stays on its banner while that is still there; otherwise it goes to the first. With no current page it stays unset, which shows the first.

The dots say `"Notice <n> of <count>"` to a screen reader.

### What a tap opens

`TrainBanners.opened`: an issue's banner opens the [issue's sheet](#an-issues-sheet) with its relevance tag. Any other banner opens a small sheet of its own, told by the banner's id (`TrainBanners.note`): a title, the banner's words in bold, and a paragraph in grey. (2026-12-05; until then every one of them opened the holiday note's sheet.)

| Banner (id begins) | Title | In bold | Paragraph |
|---|---|---|---|
| `suspended-` | `Suspended` | the banner's subtitle | `PATH has posted an issue that says this line is suspended, and its live feed lists no train for it from your station. The schedule's times stay in the list, greyed, so you can see what would be running. This goes when PATH's issue ends or a live train for the line appears. PATH's own words are on the Issues tab.` |
| `nolive-` | `No live trains` | the banner's subtitle | `This is the app's reading, not something PATH has said. The schedule has trains due soon, and for four minutes or more PATH's live feed has listed none for this line while it lists other trains at your station. The line may have stopped, or the feed may only be missing them. The schedule's times stay in the list, greyed. This goes as soon as the feed lists a train for the line.` |
| `schedule-old-` | `Schedule may be out of date` | the banner's subtitle (the warning) | `PATH changes its schedule without notice, so the app checks for a new one by itself when it is opened. To check now, open Settings from the Widget tab and choose Update schedule now.` |
| `daynote-` | `Holiday schedule` | the title, or `"<title>: <subtitle>"` (`noteText`) | `PATH runs a different schedule on some holidays and does not always publish which. The app works it out from the live trains on the day and remembers it for next year.` |
| anything else | the banner's title | its subtitle, or its title when there is none | none |

### Dismissal

`AppModel.dismissBanner`, `isBannerDismissed`, `BannerRules.isHidden`. The X on a banner (spoken `"Hide until tomorrow"`) records, under the banner's id, a `BannerDismissal`: today's `ymd` and, for an issue's banner, the id of the issue's latest update at that moment (none for the other banners). Records of earlier days are dropped whenever one is written and at launch. They are stored on the device and survive a relaunch the same day; Restore defaults clears them.

A banner with a record is hidden (`isHidden(dismissal, issue, today)`) when:

1. there is a record and its `day` is today (otherwise it is not hidden); and
2. either there is no issue behind it, or the issue is `detected`, or the issue has no updates, or its latest update's id **equals** the one recorded: hidden; or
3. the latest update is a different one: hidden only when that update, read as `"<subject> <message>"`, [says it is over](#it-is-over). Otherwise it is news, and the banner is back.

So: closed means closed until tomorrow; **PATH posting something new brings an issue's banner back the same day**, unless the new update only says the issue is over; a measured delay is re-measured every few minutes, which is not news; the app's own line-status banner, the day note and the schedule warning have the day in their id, so they are one a day by construction.

Examples (`BannerRulesTests`, `AppModelTests.aClosedBannerComesBackTomorrowOrOnNews`, `closedBannersFromEarlierDaysAreForgotten`):

| Closed on update 1, then | Hidden |
|---|---|
| nothing new, same day | yes |
| the next day | no |
| update 2 "JSQ-33 delayed up to 20 min. Crews on site." | no |
| ... closed again on update 2 | yes |
| update 2 "JSQ-33 service has resumed." | yes |
| update 2 "JSQ-33 service has resumed with residual delays." | no |
| a measured delay with a new reading | yes |
| a day note (no issue), same day | yes |

## Sample issues

For screenshots and UI tests only (launch argument `-sampleBanners YES`), never stored: two open issues (`sample-signal`, a delay titled "Signal Problem" with three updates and affected line JSQ-33; `sample-track`, a notice titled "Track Change" naming NWK-WTC), one unplaced notice (`sample-notice`, "Customer Service") and one ended issue (`sample-ended`, "Switch Problem", ended two days ago). The two open ones are shown as `line` banners at every station. `PathGlance/Data/IssueSamples.swift`; tests `IssueWordsTests.theSampleIssuesAreOnesTheTabsCanPlace`, `AppModelTests.sampleIssuesShowOnlyWhenAskedFor`. A port can use them as demo data.

## Open questions

- **Every word list here is a judgement about PATH's wording**, not something checked against many real alerts or with PATH: the kinds and their order, the big words, the endings and "still affected" phrases, the station names. They will need tuning against real alerts. The line codes and the "suspended" wording are those seen in PATH's real alerts on 2026-11-29 ([Data](data.md#signal-1-paths-alert-says-the-line-is-suspended)).
- **The "no live trains" thresholds** (20, 5, 4 and 40 minutes) are untested guesses; the rule has never been seen firing on a real outage ([Data](data.md#signal-2-the-live-feed-has-nothing-for-a-line-that-should-be-running)).
- **Not verified:** that two issues with the same relevance keep the order of the open-issues list (most recently started first) among the banners. The code sorts with a comparison that only puts `station` before `line`; whether equal ones keep their order depends on the platform's sort being stable. A port should use a stable sort so that they do.
- **Not verified:** the exact text the system writes for dates with a time (`"Nov 24 at 4:12 PM"`). The tests compare after replacing a narrow no-break space (U+202F) before `PM` with a plain space; the words and order are as given, the spacing character is the platform's.
