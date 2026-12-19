# Data sources

> **Code:** `Shared/Net.swift`, `Shared/Realtime.swift`, `Shared/SharedFeed.swift`, `Shared/Issues.swift` (`PathAlert`, `PathAlertFeed`, `IssueLog.merge`), `Shared/WidgetPlanner.swift` (`WidgetPlanner.plan`, `WidgetTimeline`), `PathGlance/Data/WebTimetableImporter.swift`, `PathGlance/App/AppModel.swift` (`becameActive`, `downloadSchedule`, `refreshIssues`, `backgroundRefresh`), `PathGlance/Features/Trains/TrainsView.swift` (`reload`), `PathGlance/Features/Widget/PreviewFeed.swift` · tests: `SeamTests`, `LogicGapTests` (`RealtimeFeedTests`, `TimetablePageTests`, `AlertEntryTests`), `CorrectnessTests` (`LiveFeedAgeTests`, `SharedLookTests`, `ImporterGuardTests`, `StoredLogTests`), `TimetableTests` (`ImporterTests`), `IssueTests`

## Summary

- The app reads three things from the network, all from `www.panynj.gov`, all with a plain GET and no key, account or header of its own: the **schedule page** (once a day), the **live feed** and the **issue feed** (together, as one "look").
- None of the three is a documented API. Each answer is checked, and one that does not have the expected shape is refused whole: the app then goes on with what it already has.
- A failure is never read as good news. A live feed that fails means "schedule only", not "no trains". An issue feed that fails means "nothing learned", not "all clear". A schedule page that fails leaves the last good schedule in use.
- The app and its three widgets share one look at the two feeds, kept on the device for a short while, so they do not each ask PATH.
- Nothing is sent anywhere. There is no server of the app's own.

This page is written so that the same behaviour can be built on another platform without reading the Swift. Where a rule is pinned by a unit test, the test is named: those tests are the conformance suite. What each answer becomes on the device is in [Storage](storage.md); how a scheduled time becomes a moment, and the stations and lines, are in [Time, days, stations and lines](time-and-days.md).

## All sources at a glance

| Source | URL (exactly as in code) | Format | Asked by | How often |
|---|---|---|---|---|
| Schedule page | `https://www.panynj.gov/content/path/en/schedules-maps.model.json` | JSON holding HTML tables | the app only | when the stored schedule is over 24 hours old (20 hours in the background) |
| Live feed | `https://www.panynj.gov/bin/portauthority/ridepath.json` | JSON | the app and the widgets, through the shared look | at most every 20 seconds in the app, every 120 seconds from a widget |
| Issue feed | `https://www.panynj.gov/bin/portauthority/alerts` | JSON array | the shared look; the app when it opens, in the background, and on pull to refresh | with every look, and at those moments |
| Device location | the operating system | coordinates | the app and the widgets | see [Location](#location) |
| Where the copy was installed from | the operating system's store | one of three values | the app, once at launch | see [Other things the app asks the system](#other-things-the-app-asks-the-system) |

Nothing else is fetched. The website, privacy, support and tip links in Settings (`AppInfo`) are opened in the browser, not read by the app.

## How every request is made

`Net` (`Shared/Net.swift`) is the one way out to the network.

| Property | Value |
|---|---|
| Method | GET |
| Headers | none added by the app; the system's defaults only |
| Body | none |
| Cache | never used: every request asks for a fresh answer (`reloadIgnoringLocalCacheData`) |
| Timeout | per call, see below; the system's default of 60 seconds when none is given |
| Cookies, authentication | none |
| Retries | none inside a request. A failed request is tried again only at the next scheduled moment (see each source) |

| Call | Timeout |
|---|---|
| Live feed | 6 seconds |
| Issue feed, in the foreground or from a widget | 6 seconds |
| Issue feed, background check | 12 seconds |
| Schedule page, in the foreground | the default, 60 seconds |
| Schedule page, background check | 15 seconds |

`Net.fetch` is a replaceable function: tests put a stand-in there (`FakeNet` in `SeamTests.swift`), so no test makes a real request. A port should keep the same seam.

Worked example, `SeamTests.everyRequestAsksForAFreshAnswerWithItsTimeout`: a request for the live feed with timeout 6 has timeout 6 and ignores the cache; a request with no timeout given has 60.

Failures are written to the system log only (`Log`, subsystem `com.samuelfolledo.PathGlance`, categories `feed`, `schedule`, `store`). Nothing is reported off the device.

## The live feed

### Request

GET `https://www.panynj.gov/bin/portauthority/ridepath.json`, timeout 6 seconds. The HTTP status is **not** checked: whatever body comes back is parsed, and a body that is not the feed fails the parse.

### Response

One JSON object. Fields the app reads:

| Path | Type | Required | Meaning | Example |
|---|---|---|---|---|
| `results` | array | yes | one entry per station | |
| `results[].consideredStation` | string | yes | PATH's code for the station (the 13 codes are in [the station table](time-and-days.md#stations)) | `"JSQ"` |
| `results[].destinations` | array | no | one entry per direction | |
| `results[].destinations[].messages` | array | no | one entry per train | |
| `…messages[].headSign` | string | no | where the train says it is going | `"33rd Street"`, `"World Trade Center"`, `"Newark"`, `"Journal Square"`, `"Hoboken"`, `"33rd via HOB"` |
| `…messages[].secondsToArrival` | string or number | no | seconds until the train is at this station, counted from `lastUpdated` | `"120"`, `300`, `" 45 "` |
| `…messages[].lastUpdated` | string | no | when PATH wrote the message, ISO 8601 with an offset and any number of fractional digits | `"2026-11-24T07:00:00.000-05:00"` |

Fields the feed also sends and the app ignores: `destinations[].label` (`"ToNY"`, `"ToNJ"`), `messages[].target`, `messages[].arrivalTimeMessage` (`"2 min"`), `messages[].lineColor` (`"FF9900"`).

Sample (from `RealtimeFeedTests.readsEachTrainWithItsStationSignAndTime`):

```json
{"results":[
  {"consideredStation":"JSQ","destinations":[
    {"label":"ToNY","messages":[
      {"headSign":"33rd Street","secondsToArrival":"120"},
      {"headSign":"World Trade Center","secondsToArrival":300}]},
    {"label":"ToNJ","messages":[{"headSign":"Newark","secondsToArrival":" 45 "}]}]},
  {"consideredStation":"HOB","destinations":[
    {"messages":[{"headSign":"33rd Street","secondsToArrival":"600"}]}]}
]}
```

At 7:00:00 this gives four arrivals: Journal Square "33rd Street" at 7:02:00, Journal Square "World Trade Center" at 7:05:00, Journal Square "Newark" at 7:00:45, Hoboken "33rd Street" at 7:10:00.

What the real feed looked like when it was read by hand (2026-11-30, a normal weekday) is in [Data](data.md#signal-2-the-live-feed-has-nothing-for-a-line-that-should-be-running): two to five messages per direction, and **a destination with no train is simply absent**.

### What the app makes of it

The output is a list of `RealtimeArrival`:

| Field | Type | Meaning | Example |
|---|---|---|---|
| `station` | `Station` | the station the train is arriving at (where the rider boards) | `journalSquare` |
| `headSign` | string | PATH's head sign, kept exactly as sent | `"33rd Street"` |
| `arrival` | moment in time | when the train is due there | 2026-11-24 07:02:00 New York |

Steps (`RealtimeFeed.parse(data, now)`):

1. Decode the body as the object above. If it is not JSON, has no `results` array, or an entry has no `consideredStation`, the whole answer is **refused** (the result is "no answer", not "no trains"). A field of the wrong JSON type (for example a number where `headSign` should be text) also refuses the whole answer; `secondsToArrival` is the one field read leniently.
2. For each station entry, find the station whose feed code equals `consideredStation`. An unknown code skips that entry.
3. For each message in each destination:
	1. Skip it if `headSign` is missing.
	2. Read `secondsToArrival`: a JSON number is used as it is; a string is trimmed of spaces and read as a whole number. Anything else (`"soon"`, `true`, missing) skips the message.
	3. Work out when the message was written:
		- start with `written = now`;
		- if `lastUpdated` can be read (see below) and is not more than 60 seconds in the future: if it is more than **180 seconds** old (`RealtimeFeed.oldestMessage`), skip the message, the train it counted down to has gone; otherwise `written = the earlier of lastUpdated and now`;
		- a missing or unreadable stamp, or one more than 60 seconds ahead of the device's clock, leaves `written = now`.
	4. `arrival = written + max(secondsToArrival, 0)` seconds. A negative count is a train already due: it arrives at `written`, not in the past.
4. Return the arrivals in the order read.

Reading `lastUpdated` (`RealtimeFeed.stamp`): remove every run of "a dot followed by digits" from the text, then read what is left as ISO 8601 with an offset (`2026-11-24T07:00:00-05:00`).

An answer that was read and holds no usable train is an **empty list**, which is different from a refused answer: the feed answered.

| Case | Result | Test |
|---|---|---|
| Seconds as `"120"`, `300`, `" 45 "` | 120, 300, 45 | `RealtimeFeedTests.readsEachTrainWithItsStationSignAndTime` |
| `secondsToArrival` `"-40"` | arrives at `now` | `RealtimeFeedTests.aTrainAlreadyDueArrivesNowNotInThePast` |
| Station code `"XYZ"`; an entry with no destinations; a destination with no messages; a message with no sign, no seconds, `"soon"` or `true` | each left out, the rest kept (one arrival out of the nine things in the sample) | `RealtimeFeedTests.whatCannotBeReadIsLeftOutAndTheRestKept` |
| Empty body, an HTML page, `{"error":"busy"}`, `{"results":[]}` | no arrivals | `RealtimeFeedTests.anAnswerThatIsNotTheFeedGivesNothing` |
| Written 30 seconds ago, 120 seconds to go | arrives 90 seconds from now | `LiveFeedAgeTests.aMessageCountsDownFromWhenItWasWritten` |
| Written 10 minutes ago | left out; the answer still counts as an answer | `LiveFeedAgeTests.aMessageWrittenMinutesAgoIsLeftOut` |
| Stamp 10 minutes in the future, or no stamp | counts from `now` | `LiveFeedAgeTests.aStampFromTheFutureOrNoStampCountsFromNow` |
| `"2026-11-24T07:00:00.123456-05:00"` and `"2026-11-24T07:00:00-05:00"` | both 7:00:00 New York; `"yesterday"` and a missing stamp are unreadable | `LiveFeedAgeTests.stampsAreReadWithAnyFractionOfASecond` |
| Nothing answers, or an HTML page comes back | no arrivals, the schedule stands alone | `SeamTests.theLiveFeedIsReadAndAFailureGivesNoTrains` |

Which destination a head sign serves from a station is a rule of its own (`RealtimeFeed.serves`): see [Head signs](time-and-days.md#head-signs-which-train-serves-which-destination). How a live arrival takes the place of a scheduled train, and how lateness is measured, is in [Rules: trains](rules-trains.md#merging-live-trains), with the reasons in [Data, Live times](data.md#live-times).

The live feed is always on in the app (`AppModel.useRealtime` is the constant `true`). The stored switch `useRealtime` still exists and the widgets read it, but nothing in the app turns it off; see [Storage](storage.md#shared-preferences-read-by-the-app-and-the-widgets).

## The issue feed

### Request

GET `https://www.panynj.gov/bin/portauthority/alerts`. The answer counts only when the HTTP status is exactly **200**; anything else is "no answer".

### Response

A JSON **array**. Each entry is one message PATH sent. Several messages share one incident.

| Field | Type | Required | Meaning | Example |
|---|---|---|---|---|
| `messageid` | number | yes | id of this message | `1` |
| `ebid` | number or string | yes | id of the incident; every update about one incident has the same one. Read as text either way, so `4200` and `"4200"` are the same incident | `100` |
| `Subject` | string | no (empty when missing) | the heading | `"PATHAlert: Signal Problem"` |
| `SentMessage` | string | no (empty) | the text, usually starting with a clock time | `"04:12 PM: JSQ-33, HOB-33 delayed. Dispatch has reported signal problem at 33 St."` |
| `TemplateName` | string | no (empty) | PATH's template for the message | `"PATH - Signal Problem"`, `"PATH Elevator - Journal Square"`, `"PATH - Planned Service Advisory"` |
| `state` | string | no | the incident is open when this is `"open"` in any letter case; anything else, or missing, is closed | `"Open"`, `"Closed"` |
| `sentdate2` | string | yes | when it was sent: `/Date(` milliseconds since 1970-01-01 UTC `)/`. Only the **first run of digits** is the time; an offset after it (`-0500`) is ignored | `"/Date(1795306769581)/"` |

Fields sent and ignored: `SentTo`, `NumSent`.

Sample (shape from `IssueTests` and `FakeNet.alerts`):

```json
[
  {"messageid": 1, "ebid": 100, "Subject": "PATHAlert: Signal Problem",
   "SentMessage": "04:12 PM: JSQ-33, HOB-33 delayed. Dispatch has reported signal problem at 33 St.",
   "TemplateName": "PATH - Signal Problem", "state": "Closed",
   "sentdate2": "/Date(1795306769581)/", "SentTo": "PATH", "NumSent": 0},
  {"messageid": 4, "ebid": 200, "Subject": "JSQ elevator is temporarily out of service",
   "SentMessage": "06:51 PM: PATH Journal Square elevator is out of service.",
   "TemplateName": "PATH Elevator - Journal Square", "state": "Open",
   "sentdate2": "/Date(1795316260000)/"}
]
```

### Parsing and refusals

`PathAlertFeed.alerts(in:)`:

1. The body must be a JSON array. If it is not, the answer is **refused** (the result is "no answer").
2. Each entry is read by itself into a `PathAlert`. An entry is left out, and the rest kept, when `messageid` is missing or not a number, `ebid` is missing, or `sentdate2` is missing or holds no digits. The number left out is logged.
3. An empty array is a real answer: PATH lists no issues.

`PathAlert`, what one entry becomes:

| Field | Type | From |
|---|---|---|
| `messageID` | integer | `messageid` |
| `incidentID` | string | `ebid` |
| `subject` | string | `Subject` |
| `message` | string | `SentMessage` |
| `template` | string | `TemplateName` |
| `isOpen` | boolean | `state` equals "open", ignoring case |
| `sent` | moment in time | `sentdate2` |

| Case | Result | Test |
|---|---|---|
| `ebid` as `4200` or `"4200"` | incident `"4200"` both times | `AlertEntryTests.theIncidentIDReadsAsANumberOrAsText` |
| No `Subject`, `SentMessage`, `TemplateName`, `state` | empty texts, closed; `"OPEN"` is open, `"Closed"` is not | `AlertEntryTests.missingTextIsEmptyAndAnythingButOpenIsClosed` |
| `sentdate2` of `/Date()/`, or missing; `ebid` missing; `messageid` missing | the entry is refused | `AlertEntryTests.anEntryWithNoUsableDateOrIDIsRefused` |
| `/Date(1795306769581)/` and `/Date(1795306769581-0500)/` | both 1 795 306 769.581 seconds after 1970 | `StoredLogTests.anAlertsDateIsItsFirstRunOfDigits` |
| Three entries, one with a text `messageid`, one with no date | one entry read; an HTML body is no answer at all | `StoredLogTests.oneUnreadableAlertDoesNotLoseTheRest` |
| No connection; HTTP 503 with a good body; an HTML body; `[]` | no answer; no answer; no answer; an empty list ("really all clear") | `SeamTests.theIssueFeedSaysNothingRatherThanAllClearWhenItFails` |

### From the feed to the issue log

`IssueLog.merge(alerts, now)` brings the stored log (shape in [Storage](storage.md#issuesjson-and-issues-activejson)) in line with one answer:

1. Group the feed's entries by `incidentID`. Each group is one issue; sort its messages by `sent`, oldest first.
2. For each group build an `Issue`:
	- `id` = the incident id;
	- `kind` = what the messages are about (`IssueLog.kind(of:)`; the wording rules are in [Rules: issues](rules-issues.md#kinds));
	- `title` = for any kind but elevator and planned work, the first message's `TemplateName` with a leading `"PATH - "` removed, when it starts with that; otherwise the first message's `Subject`; when that is empty, the kind's name;
	- `updates` = one per message: `id` = `messageid`, `date` = `sent`, `subject`, `message`;
	- `startedAt` = the first message's `sent`;
	- the issue is **open** when any message of the group is open. `endedAt` is absent while open, and the last message's `sent` once closed;
	- `affectedLines` = while open, the line codes the **last** message reports as delayed or suspended (`PathLines.affected`, described in [Rules: issues](rules-issues.md#lines-reported-as-delayed-or-suspended)); empty once closed.
3. The built issue **replaces** a stored one with the same id, or is added. So merging the same answer twice changes nothing (`IssueTests.mergingTheSameFeedTwiceChangesNothing`).
4. Every stored issue that is still open, was not measured by the app itself (`detected` false) and whose id is **not in this answer** is over: `endedAt = now`, `affectedLines` emptied (`IssueTests.anIssueThatLeavesTheFeedIsArchivedNow`).
5. Close the app's own measured delays that nothing has measured for 40 minutes, and drop ended issues older than 90 days (both in [Storage](storage.md#issuesjson-and-issues-activejson)).

The feed also lists recently closed incidents, so one the app never saw open still lands in the archive with PATH's own start and end times (`IssueTests.updatesAboutOneIncidentBecomeOneIssue`).

**A merge only ever happens with an answer in hand.** When the feed could not be reached or read, the log is left exactly as it was: an open issue is not mistaken for over (`SeamTests.refreshingIssuesMergesThemAndAFailedFetchChangesNothing`).

## One look at both feeds

`SharedFeed` (`Shared/SharedFeed.swift`). A "look" is one request to the live feed and one to the issue feed, made at the same moment, with the answers kept in the file `feed.json` (shape in [Storage](storage.md#feedjson)) so that everything needing a look soon afterwards reads the file and does not ask PATH again.

### Constants

| Name | Value | Meaning |
|---|---|---|
| `SharedFeed.widgetAge` | 120 seconds | how old a stored look a widget accepts |
| `SharedFeed.appAge` | 20 seconds | how old a stored look the app accepts |
| `SharedFeed.liveLifetime` | 30 minutes | past this, the last time the live feed answered is too old to call the times live |
| `RealtimeFeed.oldestMessage` | 180 seconds | a live message older than this is dropped at parse time |

### Getting a look

Inputs: `now`, `maxAge` (one of the two ages above), `usesRealtime` (whether live times are wanted). Output: a `Look`.

1. If a request made by this same process is still in flight, wait for it and use its answer. This caller did not make the look (`isFresh` false).
2. Otherwise read the stored snapshot. Use it, with `isFresh` false, when both hold:
	- `|now − fetchedAt| < maxAge`;
	- the stored look asked the live feed, or this caller does not want live times.
3. Otherwise make a new look: ask the issue feed and (when `usesRealtime`) the live feed at the same time; store the snapshot, **failures included**; this caller made the look (`isFresh` true).

The stored snapshot records `liveAt`: `now` when the live feed answered this time, otherwise the value carried over from the snapshot before.

Turning a snapshot into a `Look`:

| Field | Type | Rule |
|---|---|---|
| `arrivals` | list of `RealtimeArrival` | the snapshot's arrivals when `usesRealtime`, empty when not or when the live feed failed |
| `alerts` | list of `PathAlert`, or absent | the stored issue answer parsed as above; absent when it could not be reached or read |
| `liveAt` | moment, or absent | the snapshot's `liveAt` when it is less than 30 minutes before `now`; absent otherwise |
| `liveMissing` | boolean | `usesRealtime` and (the live feed failed this time, or `liveAt` is absent): live times were wanted and there are none to trust |
| `isFresh` | boolean | this caller made the request |

**Only the caller with `isFresh` writes down what the look taught** (which schedule today runs, the issue log, the "no live trains" sightings). The three widgets are rebuilt at the same moment in one process: the first asks, the other two wait, and the look is counted once.

**A failed look is stored too**, so it is not retried by the next widget a moment later. It is retried when the stored look passes `maxAge`.

| Case | Result | Test |
|---|---|---|
| Three looks at once | two requests in all (one per feed); exactly one look is fresh; past 121 seconds a new look makes two more | `SharedLookTests.threeWidgetsMakeOneSetOfRequests` |
| Nothing answers, then a look 5 seconds later | first: `liveMissing`, no issue answer, no `liveAt`, no arrivals; second: not fresh, no new requests | `SharedLookTests.aFailedLookIsRememberedAndSaysSo` |
| Live answered now | one arrival, an empty list of issue entries, `liveAt = now`, not missing | `TimelineTests.aLookTellsLiveTimesFromTheScheduleAlone` |
| Live failed now, answered 10 minutes ago | no arrivals, no issue answer, `liveMissing`, `liveAt` = 10 minutes ago | same |
| Live last answered an hour ago | no `liveAt` | same |
| Live times not wanted | `liveMissing` false | same |
| A widget that did not make the look | writes nothing to the issue log or the day-type log | `SharedLookTests.aWidgetThatDidNotMakeTheLookWritesNothing` |

## When each thing is refreshed

### In the app

| Moment | What happens | Code |
|---|---|---|
| The app comes to the foreground (every time, including launch) | 1. asks the system for a location fix; 2. reads the schedule and the issue log from their files again (a widget may have changed them); 3. downloads the schedule if it [needs it](#when-the-schedule-is-downloaded); 4. reads the issue feed by itself and merges it; 5. asks the system for a background wake no sooner than 12 hours on | `AppModel.becameActive` |
| The Trains tab is on screen | a look (at most 20 seconds old) when the tab appears, when the station changes, and **every 60 seconds**. The look's live arrivals replace the last ones; a fresh look with trains in it also teaches the day type; a look the live feed answered is checked for lines with no live trains | `TrainsView.reload` |
| Pull to refresh on the Trains tab | the same reload, then the issue feed by itself | `TrainsView`, `AppModel.refreshIssues` |
| Pull to refresh on the Issues tab | the issue feed by itself | `IssuesView` |
| The Widget tab is on screen with "Show live data" on | the previews' clock moves every **15 seconds**; a look (at most 20 seconds old) when the tab appears, when the station changes, and every **2 minutes** | `PreviewFeed.tick`, `PreviewFeed.refreshEvery`, `tickEvery` |
| Settings, the schedule's download button; the "Download schedule" button shown when there is no schedule | downloads the schedule now, whatever its age | `AppModel.downloadSchedule` |
| The system wakes the app in the background | see [The background check](#the-background-check) | `AppModel.backgroundRefresh` |

In the app, the issue log is changed only by `refreshIssues` (the issue feed asked by itself). The looks the Trains and Widget tabs make also fetch the issue feed, because a look always fetches both, but the app uses only their live arrivals; the widgets are the ones that merge a look's issues.

After a schedule download succeeds, and after a refresh of issues that changes which issues are open, the app tells the system to rebuild the widgets.

### In the widgets

Each of the three widgets builds a "timeline" (a list of dated drawings) and asks the system to build it again later. The system decides when it really happens and often does it late.

| Rule | Value | Code |
|---|---|---|
| Asked-for rebuild, live times on | every **30 minutes** | `WidgetTimeline.reloadDate` |
| Asked-for rebuild, live times off | every **60 minutes** | same |
| Asked-for rebuild when there is no schedule yet | **30 minutes** (`WidgetTimeline.retry`) | `WidgetTimeline.retryDate` |
| Why 30 minutes | the system grants each widget roughly 40 to 70 rebuilds a day (Apple's figure); 30 minutes is 48 a day | `TimelineTests.widgetsAskForAReloadNoMoreOftenThanTheirAllowance` |
| The look a rebuild uses | at most 120 seconds old | `WidgetPlanner.plan` |
| Tapping the Rectangle's top row | rebuilds that widget now (ignored by the system while the phone is locked) | `RefreshBoardIntent` |
| The app also asks for a rebuild of all widgets | when the station from location changes, when a setting the widgets read is changed or saved, after a schedule download, after the open issues change, at the end of a background check | `LocationService.update`, `AppModel.reloadWidgets` |

One rebuild (`WidgetPlanner.plan`):

1. Read the schedule file. With none, draw the "open the app" message and ask again in 30 minutes.
2. Pick the station: the one chosen by hand; else whichever is newer of the widget's own location fix and the station the app last saved; else Journal Square (`WidgetPlanner.station`, see [Location](#location)).
3. Get a look, at most 120 seconds old.
4. If this widget made the look and it has arrivals: score them into the day-type log and take the day's schedule from it ([Time and days](time-and-days.md#learning-a-days-schedule-from-live-trains)).
5. Build the board from the schedule, put the live arrivals in, check for lines with no live trains ([Data](data.md#signal-2-the-live-feed-has-nothing-for-a-line-that-should-be-running)).
6. If this widget made the look: merge the look's issues into the issue log (only when the issue feed answered) and record the delays it measured, as one locked read-change-write. If it did not make the look, only read the open issues (`issues-active.json`).
7. Lay the board out as a timeline that stays true when read late: [Widget, Read late](../app/widget.md#read-late).

### The background check

`AppModel.backgroundRefresh`. The system grants the app about half a minute, at a time of its own choosing no sooner than **12 hours** after the app last came to the foreground or last ran this check (task id `com.samuelfolledo.PathGlance.refresh`).

1. Ask for the next wake, 12 hours on.
2. Read the issue feed (timeout 12 seconds). With an answer, merge it into the log. Issues come first: they are small and change by the hour.
3. If the stored schedule is missing, has no ride times, or is more than **20 hours** old: download the page (timeout 15 seconds). On success save it and file it in the archive. On failure do nothing.
4. Ask the system to rebuild the widgets.

| Case | Result | Test |
|---|---|---|
| Schedule one hour old | one request, to the issue feed | `SharedLookTests.theBackgroundCheckReadsIssuesFirstAndLeavesAFreshScheduleAlone` |
| Schedule 25 hours old | two requests: issue feed first, then the schedule page | same |
| The schedule page answers 500 | nothing saved; the issues are still read and saved | `SeamTests.theBackgroundCheckStillReadsIssuesWhenTheSchedulePageFails` |

## What the rider sees when something is old or failed

| Situation | In the app | On the widgets |
|---|---|---|
| No schedule on the device yet | Trains tab: "No schedule yet." and a "Download schedule" button; while downloading, "Downloading the schedule"; a failure's message in red under it | Rectangle: "Open PathGlance to download the schedule". Round: "Open app". Inline: "Open PathGlance". Asks again in 30 minutes |
| The last schedule download failed | banner "Schedule may be out of date", with "The latest check failed. Showing the schedule from Nov 26." (`AppModel.scheduleWarning`). The message is kept only in memory, so it goes when the app is restarted | nothing: the stored schedule is drawn |
| The schedule was last downloaded more than **3 days** ago (`AppModel.oldSchedule`) | the same banner, with "Last checked Nov 26. PATH may have changed it since." | nothing |
| The live feed failed for this look | no train has the live dot; the times are the schedule's. Nothing else is said | the Rectangle's top row shows the time the live feed **last** answered, when that was under 30 minutes ago; otherwise the word "Schedule" in its place |
| The issue feed failed | the issue log stays as it was | the open issues already stored are still shown |
| A widget has not been rebuilt for 2 hours | not applicable | every shape writes clock times, not minute counts, and the Rectangle's top row says "Schedule" |
| A widget has not been rebuilt for 4 hours | not applicable | Rectangle: "Open PathGlance to refresh". Round: "Open app". Inline: "Open PathGlance" |
| A line's live trains are missing | orange "No live trains" strip | the outline warning sign on the line: see [Data](data.md#two-signals-that-a-line-is-not-running) |

Dates in those sentences are written in New York time whatever zone the device is in (`AppModel.dayText`, `stampText`; `ImporterGuardTests.settingsWritesTheDownloadTimeInNewYorkTime`). The schedule-age test is `SharedLookTests.anOldOrFailedScheduleIsSaidOnTheTrainsTab`.

## The schedule page

### Request

GET `https://www.panynj.gov/content/path/en/schedules-maps.model.json`. This is the data behind PATH's "Schedules and Maps" web pages: a content-management export, not a published API.

| Answer | Result |
|---|---|
| HTTP status other than 200 | refused: "Schedule download failed (HTTP 503)." |
| No connection, timeout | refused with the system's network error |
| 200 | the body goes to the importer below |

### When the schedule is downloaded

`AppModel.needsDownload(schedule, now, after)` is true when any of:

- there is no stored schedule;
- `|now − importedAt|` is more than `after` (24 hours in the foreground, 20 hours in the background check). The absolute value matters: a schedule stamped in the future, because the device's clock was wrong when it was saved, counts as old;
- the stored schedule has no ride times (`travel` absent: a file from an early build).

**Once a phone, for the lines** (decided 2026-12-18, the owner: download the schedule once after an update). In the foreground check only, before the rule above: when the stored schedule has no line on any departure (saved before lines were recorded, 2026-12-12) and the app has not asked before, it downloads the schedule now, whatever its age, and records that it asked (`linesDownloadAsked`, `LineDownload.claim`). The record is kept whether the download works or not, so it is one request a phone, once: a failed one is made up by the daily rule, and a page whose tables name no known line is not downloaded at every launch. A phone with a schedule that has lines, or with none, never makes it. Chosen over "after every change of the app's version", which would also ask on every later update for nothing. Worked examples (`LineDownloadTests`): a schedule with no line anywhere and nothing recorded: download, and record it; the same schedule again (the download failed): no; a schedule with even one train's line: no; no schedule: no (the rule above downloads it).

| `importedAt` | Needs a download? |
|---|---|
| 1 hour ago | no |
| 25 hours ago | yes |
| 7 days in the future | yes |
| no schedule | yes |

(`ImporterGuardTests.aScheduleDatedInTheFutureIsStillRefreshed`.)

A download (`AppModel.downloadSchedule`): only one runs at a time. On success the new schedule is saved over `schedule.json`, filed in the archive, read back, any error message is cleared and the widgets are rebuilt. On failure the error is logged, its message is kept to show, and **the schedule in use stays** (`SeamTests.downloadingTheScheduleSavesItOnceAndAFailureKeepsTheOld`).

### The page's shape

Only the parts the importer reads:

```json
{":children": {
  "/path/en/schedules-maps/weekday-schedules": {
    "title": "Weekday Schedules",
    ":items": {"root": {":items": {
      "textblock": {":type": "portauthority/components/TextBlock",
                    "text": "<p><b>Effective November 16, 2026</b></p>"},
      "accordionlist": {":type": "portauthority/components/AccordionList",
        ":items": {
          "accordion_2": {":type": "portauthority/components/Accordion",
            "accordionLabel": "<p>Journal Square - 33 Street</p>",
            ":items": {"text": {":type": "portauthority/components/Text",
              "text": "<table><tbody><tr><td rowspan=\"2\"><b>JSQ<br> Departure</b></td><td><b>Grove St<br> Departure</b></td> … <td><b>Arrival<br> at<br> 33<br> St</b></td></tr><tr></tr><tr><td>6:00 AM</td><td>6:04 AM</td> … <td>6:23 AM</td></tr> … </tbody></table>"}}}}}}}}},
  "/path/en/schedules-maps/weekend-schedules": {
    ":items": {"root": {":items": {
      "saturday": {":type": "portauthority/components/AccordionList", "title": "Saturday Schedule:", ":items": { … }},
      "sunday":   {":type": "portauthority/components/AccordionList", "title": "Sunday Schedule:",   ":items": { … }}}}}}
}}
```

Not verified: the sample's page keys, component keys (`root`, `textblock`, `accordion_2`) and `:type` prefixes are the test fixture's. The importer depends only on what the steps below name: the key endings, the `:type` ending `/AccordionList`, `title`, and strings under `text`. The real page was not read while this was written (no request leaves the device for documentation).

- The top object has `:children`, an object keyed by page path.
- A page holds components nested under `:items`. A component has a `:type`.
- A component whose `:type` ends in `/AccordionList` holds one day's tables: one table per line and direction. On the weekend page it has a `title` saying which day.
- A table is HTML inside a string under a key named `text`. Note that PATH nests the table under a child component that is itself keyed `text`.
- In a table, the first row is the header (one cell per station), and each later row is **one train**: one clock time per station, in travel order.

The made-up page the tests use is built by `Fixture.pageModel()` (`PathGlanceTests/Fixture.swift`): weekdays every 10 minutes, Saturdays every 20 starting 3 minutes later, Sundays every 30 starting 7 minutes later, so the three day types never share a departure time. It also carries an old one-off page (`…/weekend-schedules/Weekend-Apr5-6`) that the importer must ignore.

### The importer, step by step

`WebTimetableImporter.build(pageModel)`. Input: the body. Output: a `ScheduleData` ([shape](storage.md#schedulejson)), or a refusal. **Every refusal leaves nothing behind: there is no partial schedule.** A refusal's message reads `PATH's schedule page has changed (<detail>).`; the details are quoted below.

1. **Find the two pages.** Parse the body as JSON. The top must be an object with an object under `:children`, else refuse with `no pages`. (A body that is not JSON at all is refused with the JSON reader's own error.) Take the page whose key **ends with** `/schedules-maps/weekday-schedules` and the one whose key ends with `/schedules-maps/weekend-schedules`; if either is missing refuse with `missing /schedules-maps/weekend-schedules` (or `…weekday-schedules`). Other pages are ignored.
2. **Find the lists.** In each page, walk every nested object and collect each one whose `:type` ends with `/AccordionList`. Do not look inside a list for further lists.
3. **Name each list's day.**
	- Every list on the weekday page is **weekday** (service 0).
	- On the weekend page, read the list's `title` in lower case: it contains `saturday` → **Saturday** (service 1); else it contains `sunday` → **Sunday** (service 2); else refuse with `unknown day "<title>"`.
4. **Collect the tables.** Under the list, collect every string stored under a key named `text`, at any depth (through objects and arrays; when the value under `text` is not a string, walk into it). In each string find every `<table …>…</table>`, in it every `<tr …>…</tr>`, in that every `<td …>…</td>` or `<th …>…</th>` (case does not matter; contents may span lines). Turn each cell into plain text:
	1. replace every tag with a space;
	2. replace `&nbsp;` and the no-break space character (U+00A0) with a space;
	3. replace `&amp;` with `&`;
	4. collapse every run of white space to one space and trim the ends.

	Rows with no cells are dropped (PATH's header is followed by an empty row).
5. **Read each table's header.** A table with no rows, or a first row of fewer than two cells, is skipped. Each header cell names a station: put it in lower case, remove `departure`, `arrival at` and `arrival`, trim, add one space at the end, and take the first entry of this list that the text **starts with**:

	| Starts with | Station |
	|---|---|
	| `jsq`, `journal` | Journal Square |
	| `grove` | Grove Street |
	| `newport` | Newport |
	| `chris` | Christopher Street |
	| `9 `, `9th` | 9th Street |
	| `14` | 14th Street |
	| `23` | 23rd Street |
	| `33` | 33rd Street |
	| `exchange` | Exchange Place |
	| `wtc`, `world trade` | World Trade Center |
	| `newark` | Newark |
	| `harrison` | Harrison |
	| `hoboken` | Hoboken |

	A header that matches none refuses with `unknown station "<cell>"`. PATH's headers read "JSQ Departure", "9 St Departure", "Arrival at 33 St" and so on (`ImporterTests.columnHeadersMapToStations`).
	<a id="the-line-of-a-table"></a>**The line of the table** (`ScheduleLine.of(header:)`, 2026-12-12). The page has one table per line and direction, so the header row, once it is a list of stations, says which line every train in the table runs on. Take the header's first and last stations, in either order:

	| The two ends | Line | Stored as |
	|---|---|---|
	| Newark, World Trade Center | Newark – World Trade Center (`NWK-WTC`) | `0` |
	| Journal Square, 33rd Street, **no** Hoboken column | Journal Square – 33rd Street (`JSQ-33`) | `1` |
	| Journal Square, 33rd Street, **with** a Hoboken column | Journal Square – 33rd Street by way of Hoboken, the combined service | `2` |
	| Hoboken, 33rd Street | Hoboken – 33rd Street (`HOB-33`) | `3` |
	| Hoboken, World Trade Center | Hoboken – World Trade Center (`HOB-WTC`) | `4` |
	| anything else | none | not written |

	Then every station of the header must be a stop of that line (Journal Square – 33rd Street counted with Hoboken; the stop lists are `PathLines.stations`, in [Issue rules](rules-issues.md)); if one is not, the table has no line. A table with no line is still imported: its trains are stored with three numbers, the app says so in its log (`A schedule table of no known line: …`), and they are coloured by the older rule. The line is never guessed from the trains.

	The line is the same for every departure the table gives, at every station of the row: a train from Journal Square by way of Hoboken is stored as the combined service at Hoboken and at Christopher Street too, which is what the stops alone could not say.

	Not verified: the header rows of PATH's live page. The five shapes were checked on 2026-12-12 against the stop patterns of a real schedule stored on the simulator (every trip has one of them), and the tests read `Fixture`'s made-up page, whose headers are written the way `WebTimetableImporter.station(forHeader:)` reads them. No copy of PATH's page is in the repo and none was downloaded.
6. **Read each train row.**
	1. The row must have as many cells as the header, else refuse with `row with <n> of <m> columns`.
	2. For each cell, left to right:
		- an empty cell, or one made only of dashes (`-`, `–`, `—`, any number of them), means the train **does not stop** there: skip it;
		- otherwise read the clock time (below), or refuse with `unreadable time "<cell>"`;
		- while the minute is smaller than the previous stop's, add 1440. A train that runs past midnight keeps counting up: 11:40 PM then 12:05 AM is 1420 then 1445. The first stop of a row is never raised.
	3. A row with fewer than two stops is ignored (it is not a train).
	4. If the last stop is more than **180 minutes** after the first (`WebTimetableImporter.longestRun`), refuse with `a train taking <n> minutes`. No PATH run is anything like that long: it is a mistyped AM or PM in the row.
	5. Count the train for its day.
	6. Walk the stops from last to first, keeping a bit mask of the stations still ahead ([station bits](time-and-days.md#stations)). For each stop whose mask, with its own bit cleared, is not zero:
		- add a departure at that station: `[minute, service, mask]`, or `[minute, service, mask, line]` when the table has a line;
		- for every later stop at another station, record `later minute − this minute` as a ride-time sample under two keys: `<from>><to>><mask>` (this exact routing) and `<from>><to>` (in general).

		The last stop therefore has no departure: nothing is ahead of it.
7. **Check the whole.** Refuse when:
	- any day has fewer than **100** trains: `only <n> trains for day type <weekday|saturday|sunday>`;
	- any of the 13 stations has no departures: `no trains from <station name>`;
	- on any day, any required run has no departure from its first station that reaches its second: `no <day> trains from <A> to <B>`. The required runs, in both directions: Journal Square ↔ 33rd Street, Newark ↔ World Trade Center, Hoboken ↔ 33rd Street on all three days; Hoboken ↔ World Trade Center on **weekdays only** (it is a weekday line).
8. **Sort** each station's departures by minute, then service, then mask. The page is read in no fixed order, and two downloads of the same schedule must come out the same.
9. **Find the label.** Collect every `text` string on the weekday page, turn each into plain text, and take the first match of the pattern `Effective <letters> <1 or 2 digits>, <4 digits>`, for example "Effective November 16, 2026". None found leaves the label absent.
10. **Build the result.** `importedAt` = now; `feedVersion` = the label; `feedEnd` absent (the page carries no end date); `services` = three calendars, weekday (Monday to Friday), Saturday, Sunday, each with `start` 0 and `end` 99999999; `departures`; `travel` = for each key, the **median** of its samples (sort them and take the one at index `count / 2`, rounding down).

Reading a clock time (`WebTimetableImporter.minutes(fromClock:)`): put the text in upper case; it must contain `AM` or `PM`; remove those letters and trim; what is left must be `hour:minute` with the hour 1 to 12 and the minute 0 to 59. Minutes after midnight = `(hour mod 12 + (12 if PM)) × 60 + minute`.

| Text | Minutes |
|---|---|
| `12:00 AM` | 0 |
| `5:49 AM` | 349 |
| `12:30 PM` | 750 |
| `11:59 PM` | 1439 |
| `---`, `13:00 PM` | not a time |

(`ImporterTests.clockTimesBecomeMinutes`.)

### Worked examples and refusals, by test

| What | Result | Test |
|---|---|---|
| The fixture page | label "Effective November 16, 2026", three services, every station has departures | `ImporterTests.readsEveryStationAndTheEffectiveDate` |
| The 11:40 PM train via Hoboken reaches Christopher Street at 12:05 AM | a weekday departure at Christopher Street with minute 1445 | `ImporterTests.aTrainPastMidnightKeepsCounting` |
| Weekday overnight trains show dashes at 9th and 23rd | nothing leaves 9th Street for 33rd at 12:26 AM; the same train leaves 14th Street at 12:28 | `ImporterTests.aStopTheTrainSkipsHasNoDeparture` |
| Journal Square to 33rd Street, direct and via Hoboken | 23 minutes and 32 minutes: the ride time follows the routing | `ImporterTests.rideTimesFollowTheRouting` |
| `{"other": 1}`; a header reading "Secaucus Departure" | refused | `ImporterTests.aPageThatChangedShapeIsRejected` |
| The weekend page removed | "PATH's schedule page has changed (missing /schedules-maps/weekend-schedules)." | `TimetablePageTests.aMissingPageIsNamed` |
| "Sunday Schedule:" renamed "Holiday Schedule:" | "…(unknown day "Holiday Schedule:")." | `TimetablePageTests.aWeekendListThatIsNeitherSaturdayNorSundayIsRejected` |
| Sunday's list removed | "…(only 0 trains for day type sunday)." | `TimetablePageTests.aDayWithHardlyAnyTrainsIsRejected` |
| One cell removed from a row | "…(row with …" | `TimetablePageTests.aRowThatLostACellIsRejected` |
| A cell reading "soon" | "…(unreadable time "soon")." | `TimetablePageTests.aTimeThatCannotBeReadIsRejectedAndNamed` |
| A cell of `-`, `–`, `—`, `---` or nothing | a skipped stop, not an error | `TimetablePageTests.aDashInACellIsASkippedStopNotAnError` |
| HTTP 503; a body of `[1, 2]` | "Schedule download failed (HTTP 503)."; "…(no pages)." | `TimetablePageTests.downloadErrorsSayWhatHappened`, `SeamTests.theScheduleDownloadReadsThePageOrSaysWhyNot` |
| One direction's table missing on every day ("World Trade Center - Hoboken") | refused, though every station still has trains and every day hundreds | `ImporterGuardTests.aPageMissingOneDirectionIsRefused` |
| "7:08 AM" typed as "7:08 PM" in the middle of a row | refused: a train taking most of a day | `ImporterGuardTests.aRowWithAMistypedHalfOfTheDayIsRefused` |
| A header of Newark … World Trade Center; Journal Square … 33rd Street without and with Hoboken; Hoboken … 33rd Street; Hoboken … World Trade Center; each also reversed | lines 0, 1, 2, 3, 4 | `ScheduleLineTests.aTablesHeaderSaysItsLineInEitherDirection` |
| A header of Newark, Harrison, Journal Square, 33rd Street; of Hoboken, Journal Square, 33rd Street; of Newark, Newport, World Trade Center; of Journal Square, Grove Street; an empty one | no line | the same test |
| The fixture page | every departure has a line, and all five are there; Tuesday 8:00 AM, Exchange Place to World Trade Center has trains of lines 0 and 4, Christopher Street to 33rd Street of 1 and 3; at 11:10 PM from Hoboken and from Christopher Street to 33rd Street the trains are line 2 | `ScheduleLineTests.theImporterWritesEveryDeparturesLine`, `theThreeTripsOnceDrawnInOneColourHaveTheirTrainsOwnLines` |
| The same page built four times; the same trains in another order; one train fewer | one fingerprint; the same fingerprint; a different one | `SeamTests.twoDownloadsOfOnePageAreTheSameSchedule` |

### What the page does not say

- **Holidays.** The page has weekday, Saturday and Sunday tables and nothing about which one a holiday runs. The app assumes and learns: [Time and days](time-and-days.md#which-schedule-a-day-runs).
- **A line, in so many words.** No cell names a train's line; it is read from the shape of the table's header ([the line of a table](#the-line-of-a-table)).
- **An end date.** The page always shows the schedule in effect, with a start date in its text. The app re-reads it daily and keeps every distinct one ([the schedule archive](storage.md#the-schedule-archive-timetables)).
- **Live state.** Whether a line is running is inferred: [Data, Two signals](data.md#two-signals-that-a-line-is-not-running).

## Location

The station the rider starts from is the nearest of the 13, unless one is chosen by hand. Only the resulting station is kept ([Storage](storage.md#shared-preferences-read-by-the-app-and-the-widgets)); coordinates are never stored or sent.

### From a fix to a station

`Station.near(latitude, longitude, accuracy)` gives a station or nothing:

1. The fix's accuracy (metres) must be known (not negative) and at most **1 000 m** (`Station.roughestFix`). A rougher fix cannot tell one station from the next: in Manhattan they are about 400 m apart.
2. Take the nearest station by the flat-earth distance below.
3. It must be within **30 000 m** (`Station.furthestAway`). Further than that from every station, the device is not near PATH at all.

Distance in metres from a station at (`lat₀`, `lon₀`) to a point (`lat`, `lon`), with 111 320 metres to a degree:

```
dLat = (lat − lat₀) × 111320
dLon = (lon − lon₀) × 111320 × cos(lat₀ in radians)
distance = √(dLat² + dLon²)
```

Ties go to the station earlier in [the station list](time-and-days.md#stations). The stations' coordinates are in that table.

| Fix | Station | Test |
|---|---|---|
| (40.7332, −74.0628), (40.7491, −73.9883), (40.7116, −74.0113) | Journal Square, 33rd Street, World Trade Center | `StationTests.nearestStationByCoordinates` |
| At Journal Square, accuracy 50 m | Journal Square | `FixQualityTests.aFixMustBeGoodEnoughToNameAStation` |
| At Journal Square, accuracy −1 or 5 000 m | none | same |
| Los Angeles (34.05, −118.24); (40.90, −74.70) | none | same |
| Bayonne (40.669, −74.114) | a station | same |

### In the app

`LocationService` (`PathGlance/Data/LocationService.swift`). It asks the system for fixes of about 100 m accuracy.

| Rule | Value |
|---|---|
| A fix is used only when | it is at most **5 minutes** old (`LocationService.oldestFix`), its accuracy is known and at most 1 000 m |
| A usable fix that names a station | that station becomes the saved station, with the time; if it differs from the one saved before, the widgets are rebuilt |
| A usable fix that names none (far from PATH) | the last station stays; the app notes it is far from PATH (`isFarFromPath`) |
| A fix that is old or rough, or an error from the system | nothing changes |
| When a fix is asked for | at launch, each time the app comes to the foreground, and when the permission changes |
| Permission | asked only when the rider asks: first "while using the app", and a second ask upgrades to "always" (`requestPermission`; `SeamTests.locationIsOnlyAskedForWhenTheUserAsks`) |
| With "always" permission | the app also watches a circle of **200 m** around each of the 13 stations (entry only, identified by the station's id) and significant changes of place. The system then starts the app in the background on arrival at a station, and the station is saved without the app being opened |

The permission sentences shown by the system: "PathGlance uses your location to show trains from the nearest PATH station." (while using) and "PathGlance keeps the lock screen on your nearest PATH station as you travel." (always).

Tests: `SeamTests.alwaysWatchesEveryStationOnce`, `SeamTests.aFixOrAStationRegionSetsTheStationForTheWidgets`, `FixTests.aRoughOldOrFarFixKeepsTheLastStation`.

### In the widgets

A widget may read the device's last known place itself when the system allows it (`NSWidgetWantsLocation`). The station a widget starts from (`WidgetPlanner.station(manual, saved, savedAt, fix)`):

1. the station chosen by hand, when there is one;
2. else the widget's own fix, when it is **newer than** the time the app last saved a station and `Station.near` names a station from it;
3. else the station the app last saved;
4. else Journal Square.

| Chosen | Saved (at 6:00) | Widget's fix | Station | Test |
|---|---|---|---|---|
| none | none | none | Journal Square | `SeamTests.aWidgetStartsFromTheChosenStationThenTheNewestFix` |
| Newport | Harrison | Hoboken at 6:01 | Newport | same |
| none | Harrison | Hoboken at 6:01 | Hoboken | same |
| none | Newport | Hoboken at 7:00, accuracy 3 000 m | Newport | `FixQualityTests.aWidgetKeepsTheSavedStationWhenItsOwnFixIsRough` |
| none | Newport | Los Angeles at 7:00 | Newport | same |

The app's own choice of station (`AppModel.station(nearest:)`): the station a tapped widget line sent it to; else the one chosen by hand; else the nearest; else Journal Square.

## Other things the app asks the system

- **Where this copy came from** (`AppInfo.distribution`, `AppOrigin`). Asked of the store framework once at launch, by a release build on a real device only. It decides one thing: whether Settings shows the tip links, which the App Store copy must not.

	| Debug build or simulator | Store's answer | Distribution | Tip links shown |
	|---|---|---|---|
	| yes | anything | development | yes |
	| no | Xcode's test store | development | yes |
	| no | sandbox | TestFlight | yes |
	| no | production | App Store | no |
	| no | not known yet, or could not be verified | App Store | no |

	Tests: `DistributionTests` (`TimeFormatTests.swift`), `AppInfoTests.theStoreIsAskedOnceAndOnlyByAReleaseCopyOnAPhone`.
- **Version and build** are read from the app's own bundle and written "1.0 (3)" (`AppInfo.versionText`).
- **Links into the app.** A tap on a widget line opens `pathglance://line?from=<station id>&to=<station id>`, for example `pathglance://line?from=journalSquare&to=thirtyThirdStreet`. The app accepts it only when the scheme is `pathglance`, the host is `line` and both ids are stations (`AppLink`, `StationTests.widgetLinksRoundTrip`).

## If PATH changes something

| Symptom | Likely cause | Where to look |
|---|---|---|
| "PATH's schedule page has changed (…)" in Settings and the "Schedule may be out of date" banner | the page's shape changed; the detail in brackets names the step | the importer steps above |
| No live dots anywhere, widgets say "Schedule" | the live feed moved, changed shape, or sends a wrong type | [The live feed](#the-live-feed) |
| One destination never has live trains, at every station, all day | a new head sign the app does not know | [Head signs](time-and-days.md#head-signs-which-train-serves-which-destination) |
| Issues stop arriving and open ones never close | the issue feed moved or stopped being a JSON array (a failed fetch changes nothing) | [The issue feed](#the-issue-feed) |
| All issues close at once and reappear | the feed answered with an empty or partial list | step 4 of the merge |
