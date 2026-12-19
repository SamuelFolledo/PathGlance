# Storage

> **Code:** `Shared/SharedStore.swift`, `Shared/SharedFeed.swift` (`FeedSnapshot`), `Shared/ScheduleData.swift`, `Shared/DayTypes.swift` (`DayTypeLog`, `DayObservation`), `Shared/Issues.swift` (`IssueLog`, `Issue`, `IssueUpdate`), `Shared/LiveGap.swift` (`LiveGapLog`), `PathGlance/Data/TimetableArchive.swift`, `PathGlance/App/AppModel.swift`, `PathGlance/Data/BannerRules.swift` (`BannerDismissal`), `PathGlance/DesignSystem/UI/Alert/Guide.swift`, `Config/*.entitlements`, `Config/*-Info.plist` · tests: `SharedStoreTests`, `ScheduleArchiveTests`, `AppModelTests`, `PreferenceTests`, `CorrectnessTests` (`StoredLogTests`, `SharedLookTests`), `SeamTests`, `StoredState.swift`

## Summary

- Everything the app keeps is on the device. There is no account and no server.
- There are two stores: **shared** (read and written by the app and by the three widgets) and **the app's own** (the widgets never see it).
- The shared store holds small **preferences** (key and value) and a handful of **JSON files**: the schedule, the last look at PATH's feeds, the issue log, what has been learned about holidays, and the schedule archive.
- Nothing is deleted by "Restore defaults" except preferences: the schedule, the issue history and what was learned about holidays always stay.
- Files that two processes change at once (the issue log, the day-type log) are changed under a file lock as one read-change-write. Everything else is written whole, atomically.
- The only age limits: ended issues are kept **90 days**, learned days **two calendar years back**, a look at the feeds 20 or 120 seconds. The schedule archive is never pruned.

Where each thing comes from is in [Data sources](data-sources.md). Dates and day numbers are explained in [Time, days, stations and lines](time-and-days.md).

## The two stores

| Store | On iOS | Who reads and writes | What is in it |
|---|---|---|---|
| Shared preferences | the defaults suite of the App Group `group.com.samuelfolledo.PathGlance` (`SharedStore.defaults`) | app and widgets | station, favorite stops, lines, muted kinds, the widgets' looks |
| Shared files | the App Group's container folder (`SharedStore.fileURL`) | app and widgets | the JSON files below |
| The app's own preferences | the app's standard defaults (`UserDefaults.standard`) | the app only | how the app itself looks, presets being edited, guides silenced |

The App Group id is declared in both `Config/PathGlance.entitlements` and `Config/PathGlanceWidget.entitlements` and must match `SharedStore.appGroup`. If the shared suite cannot be opened the app falls back to its own preferences and logs a fault: the widgets would then never see a setting. A port needs one store both the app and its widgets (or its other surfaces) can read; on a platform with one process, one store is enough.

Other identifiers a port will meet:

| What | Value | Where |
|---|---|---|
| Bundle ids | `com.samuelfolledo.PathGlance`, with `.Widget` for the widget extension | project settings |
| Widget kinds | `PathBoard` (Rectangle), `PathRound` (Round), `PathInline` (Inline) | `SharedStore.widgetKind`, `roundWidgetKind`, `inlineWidgetKind` |
| Background task | `com.samuelfolledo.PathGlance.refresh` | `AppModel.refreshTaskID`, `Config/PathGlance-Info.plist` |
| URL scheme | `pathglance` | `AppLink.scheme`, `Config/PathGlance-Info.plist` |
| Log subsystem | `com.samuelfolledo.PathGlance`, categories `feed`, `schedule`, `store` | `Shared/Log.swift` |

## How values are written

Every JSON file and every JSON value kept in a preference is written by the platform's default JSON encoder. A port that only has to agree with itself may choose its own encodings; a port that must read these files needs the following.

| Value | Written as | Example |
|---|---|---|
| A moment in time | a number: seconds since **2001-01-01 00:00:00 UTC**, with a fraction | 2026-11-24 07:00:00 New York is `817214400` (Unix time 1 795 521 600 less 978 307 200) |
| Raw bytes (`FeedSnapshot.alerts`) | a base64 string | the two bytes `[]` are `"W10="` |
| A station | its id, a string | `"journalSquare"` |
| An optional value that is absent | the key is left out | |
| A day | an integer `yyyymmdd`, New York time | `20261126` |
| A departure | an array of three integers, or four with the train's line | `[360, 0, 8008]`, `[360, 0, 8008, 1]` |
| A set | an array | |

In preferences, values are stored in the platform's own types (string, boolean, integer, list of strings, date, bytes), not as JSON, except where "JSON" is said below.

Reading is forgiving everywhere: a missing file, a file that cannot be decoded and a stored value this build does not know all read as "nothing stored", so the default applies (`SharedStoreTests.storedValuesThisBuildDoesNotKnowAreDropped`). A failed write of a log is dropped and logged; the logs can be rebuilt.

## Shared preferences, read by the app and the widgets

`SharedStore` (`Shared/SharedStore.swift`). A fresh install reads as the defaults (`SharedStoreTests.aFreshInstallReadsAsTheDefaults`).

| Key | Type | Default when absent | Meaning | Written by | Read by |
|---|---|---|---|---|---|
| `manualStation` | string, a station id | absent: follow location | the station picked by hand | the app (`AppModel.manualStation`) | app, widgets |
| `autoStation` | string, a station id | absent | the last station worked out from location | the app (`LocationService`, through `SharedStore.setAutoStation`) | app, widgets |
| `autoStationDate` | date | absent | when `autoStation` was found; a widget compares its own fix with it | same | widgets |
| `screenWidth` | number | 0 | the phone's screen width held upright, as the app last saw it; says which phone a widget's measurement was taken on | the app (`AppModel.becameActive`) | widgets |
| `measuredRoom-rectangle`, `measuredRoom-round` | JSON: `width`, `height`, `screenWidth` | absent | the room iOS gave the widget's view the last time it drew it ([Widget](../app/widget.md#preview-and-presets)); not a preference, never cleared | the widget (`SharedStore.noteRoom`) | the app's previews |
| `useRealtime` | boolean | `true` | whether live times are used. **Nothing in the app writes it**: the app always uses live times (`AppModel.useRealtime` is the constant `true`), and the widgets read this key, which is therefore always its default outside tests | nothing (tests only) | widgets, the Widget tab's previews |
| `mutedIssueKinds` | list of strings, `IssueKind` raw values, sorted | `["elevator"]` | kinds of issue that are listed but not counted on the badge, not shown as a banner and not shown on the widgets | the app | app, widgets |
| `favoriteStops` | list of station ids, in the order starred | `[]` | stops that get their own column in the train list | the app | app |
| `hiddenTargets` | list of station ids, sorted | `[]` | destinations turned off in the tabs and on the widgets | the app | app, widgets |
| `lineOrder` | list of station ids | `[]`, which reads as the standard order | the lines in the order the rider prefers. Read through `BoardRules.completed`: anything that is not a line's end is dropped and every missing end is added at the back, in the standard order 33rd Street, World Trade Center, Journal Square, Hoboken, Newark (`PreferenceTests.aStoredOrderIsMadeWhole`) | the app | app, widgets |
| `roundLine`, `inlineLine` | string, a station id | absent: the station's first line shown | the line the Round and the Inline widget follow | the app, on Save | widgets, app |
| the widgets' looks | see below | | | the app, on Save | widgets, app |

`IssueKind` raw values: `delay`, `suspension`, `plannedWork`, `elevator`, `other`.

**The widgets' looks** are the remaining shared keys. Their meaning, defaults and migrations belong to [Presets and settings](presets-and-settings.md); they are listed here so a port knows the whole key space:

- Rectangle: `fontStyle`, `widgetDensity`, `widgetTimeFormat`, `showArrivalOnWidget`, `widgetMaxTimes`, `widgetSkipNext`, `widgetShowsPeriod`, `widgetCompress`, `widgetShowsHeader`, `widgetShowsMinutes`, `widgetLines`, `widgetFillsRoom`, `widgetShowsUnits`, `widgetUnitStyle`, `widgetShowsRide`, `widgetBoldStations`, `widgetBoldTimes`, `widgetPeriodOnEvery`, and two older keys still read once and removed on the next save: `widgetThirdLine`, `widgetOnlyFirstLine`.
- Round: `roundFont`, `roundSkipNext`, `roundShowsPeriod`, `roundShowsMinutes`, `roundShowsFrom`, `roundShowsUnit`, `roundUnitStyle`, `roundShowsRide`, `roundMaxTrains`, `roundLines`, `roundShowsArrival`, `roundLineBelow`, `roundDensity`, `roundUsesRectangleFont`, `roundUsesRectangleSize`, `roundBoldStations`, `roundBoldTimes`, `roundShowsCircle`, and one older key read once and removed on the next save: `roundContent`.
- Inline: `inlineLook`, the whole look as JSON bytes in one key.

The station keys `autoStation` and `autoStationDate` are **not** in the list "Restore defaults" clears (`SharedStore.preferenceKeys`): the last station found from location survives a restore.

Worked example, `SharedStoreTests.theStationFromLocationIsKeptWithWhenItWasFound`: saving Grove Street found at 7:05 reads back as Grove Street and 7:05.

## The app's own preferences

`UserDefaults.standard`, the app only. Defaults are what a fresh install reads.

| Key | Type | Default | Meaning | Code |
|---|---|---|---|---|
| `headerShareOfApple` | decimal number, 0.5 to 1.5 on a stop of 0.05 | absent (0.75, `Theme.Header.softness`) | how strongly the custom header fade softens, as a share of Apple's soft edge at every height (1 is Apple's), from the Header blur slider in Settings › Header (2026-12-15); read onto the nearest stop, anything not a number is the default; removed by Restore defaults (`AppModelTests.theHeaderShareOfApplesIsStoredBroughtOntoAStopAndRestored`) | `AppModel.headerSoftness`, `HeaderBlur.storedKey` |
| `headerSoftness` | decimal number | absent | **no longer written** (2026-12-15): the slider's value earlier that day, 0.05 to 0.35 with Apple's look at 0.20, one blur at every height; removed at launch and never read (`AppModelTests.aSoftnessKeptByAnEarlierSliderIsForgottenAtLaunch`) | `AppModel.forgetHeaderBlur` |
| `headerBlurOnAppleScale` | decimal number | absent | **no longer written** (2026-12-14): the Header blur slider's value from 2026-12-13, removed at launch and never read | `AppModel.forgetHeaderBlur` |
| `headerEffect` | string, `system` or `custom` | absent (`custom`, `Theme.Header.effect`) | what softens the content under every header: Apple's soft scroll edge effect or the custom fade (2026-12-13). A word that names neither reads as the default (`AppModelTests.theHeaderEffectIsStoredAndRestored`) | `AppModel.headerEffect` |
| `headerBlur` | decimal number | absent | **no longer written**: the same on the scale before 2026-12-13 (0.15 to 0.70); removed at launch | `AppModel.forgetHeaderBlur` |
| `textSizeOffset` | integer | `0` | steps added to the device's text size across the app. Brought into −3…3 when read (`AppModelTests.aStoredTextSizeOutOfRangeIsBroughtBackIn`) | `AppModel.textSizeOffset` |
| `trainsLook` | string, a `TrainsLook` raw value | `plain` | how the Trains tab draws its lists. A value this build does not know reads as `plain` (Default): that includes `standard`, `compact` and `hourly`, the looks removed on 2026-12-18, which stay stored until the rider chooses a look (`TrainsLookTests.aRiderOnALookRemovedOn20261218GetsTheDefault`). Values: `plain`, `timeline`, `countdown`, `cards` (see [Trains](../app/trains.md#looks)) | `TrainsLook.key` |
| `showsPeriod` | boolean | `true` | AM and PM after times in the train list | `AppModel.showsPeriod` |
| `hiddenColumns` | list of station ids | `[]` | favorite stops whose column is hidden for now, without unfavoriting them | `AppModel.hiddenColumns` |
| `issuesAsList` | boolean | `false` | the Issues tab lists issues plainly instead of on the line's stops | `AppModel.issuesAsList` |
| `rememberedChoices` | JSON object: `tabName`, `shapeName`, `issueTabName` (strings), `targets` (station id to station id), `showsMutedIssues` (boolean) | nothing remembered | where the rider last looked, so the app opens the way it was left ([What is remembered](#what-is-remembered)). Each field is read on its own; a value this build does not know reads as not remembered. | `RememberedChoices`, `AppModel.remembered` |
| `foldedSections` | list of strings | `["settings-lines"]` | the fold cards the rider has folded, by name | `AppModel.foldedSections` |
| `foldedNewSectionsOnce` | boolean | `false` | set once the default folded sections have been added to a set saved by an earlier build (see [Migrations](#migrations-of-stored-data)) | `AppModel.init` |
| `bannerDismissals` | JSON bytes: an object from banner id to `BannerDismissal` | `{}` | banners put away with their X today | `AppModel.dismissedBanners` |
| `widgetLegendHidden` | boolean | `false` | the legend on the Widget tab has been closed | `AppModel.legendHidden` |
| `widgetPreviewLive` | boolean | `false` | the Widget tab's previews draw this device's trains, not the sample ones | `AppModel.showsLiveData` |
| `silencedGuides` | list of strings | `[]` | ids of the guides ticked "Don't show this again" (`welcome` is the welcome note's) | `Guide` |
| `locationOfferDeclined` | boolean | `false` | "Not now" was answered to the location question after the welcome note, so the app never asks by itself again | `Guide.offersLocation` |
| `linesDownloadAsked` | boolean | `false` | set once the app has downloaded the schedule for its lines because the one stored had none (2026-12-18); set whether that download worked or not, so it is asked once a phone ([When the schedule is downloaded](data-sources.md#when-the-schedule-is-downloaded)). Not cleared by Restore defaults | `LineDownload.key` |
| `askedForAlways` | boolean | `false` | Settings has already asked for the upgrade to "always" location once | `SettingsSheet` |
| `widgetPresetID`, `roundPresetID`, `inlinePresetID` | string | the first built-in preset's id | the preset each widget shape is on | [Presets and settings](presets-and-settings.md) |
| `widgetPresetEdits`, `roundPresetEdits`, `inlinePresetEdits` | JSON bytes: an object from preset id to a look | `{}` | the edits saved to each preset | same |

`BannerDismissal`:

| Field | Type | Meaning | Example |
|---|---|---|---|
| `day` | integer `yyyymmdd`, New York time | the day the banner was closed | `20261124` |
| `update` | integer, optional | the id of the issue's latest update when it was closed; absent for a banner that is not an issue (a holiday note) | `2` |

Example: `{"100": {"day": 20261124, "update": 2}}`. Only today's dismissals are kept: at launch, and each time one is added, entries from other days are dropped (`AppModelTests.closedBannersFromEarlierDaysAreForgotten`). When a closed banner comes back is in [Trains](../app/trains.md#banners).

Keys that are only ever **removed** (left by earlier builds): `textSizeStep`, `dismissedBanners`, `customWidgetPreset`, `customRoundPreset`.

**Launch arguments.** These are read through the same preferences interface but are passed on the command line by tests and screenshots, never stored by the app: `-skipWelcome YES`, `-startTab issues|settings|widget`, `-sampleBanners YES`, `-sampleWidgetData YES`, `-resetWidgetLooks YES`, and in debug builds `-motionScale <n>`. A port needs an equivalent only for its own UI tests.

### What is remembered

`RememberedChoices` (`PathGlance/Data/RememberedChoices.swift`), `RememberedChoicesTests` (the owner, 2026-12-11: "Let's also remember what the user has selected (e.g. TrainView's look, last selected segmented tabbar, sections folded/unfolded)"). The app opens the way it was left:

| Remembered | Where it is kept | Since |
|---|---|---|
| The main tab last showing (Trains, Issues, Widget) | `rememberedChoices.tabName` | 2026-12-11 |
| Trains: the destination last looked at, **per station you leave from** (the line taken from Journal Square is not offered at World Trade Center) | `rememberedChoices.targets` | 2026-12-11 |
| Issues: the line tab last showing | `rememberedChoices.issueTabName` | 2026-12-11 |
| Widget: the shape tab last showing | `rememberedChoices.shapeName` | 2026-12-11 |
| Settings: whether "Muted issues" is open | `rememberedChoices.showsMutedIssues` | 2026-12-11 |
| Trains: the look of the lists | `trainsLook` | 2026-12-04 |
| Issues: list or stops | `issuesAsList` | before |
| Folded and unfolded sections, on the Widget tab and in Settings | `foldedSections` | before |
| Widget: the Live switch, the legend closed | `widgetPreviewLive`, `widgetLegendHidden` | before |
| Trains: AM and PM, hidden favorite columns | `showsPeriod`, `hiddenColumns` | before |

- **Restore defaults clears all of it** (the favorite columns only when favorites are not kept). The tab showing stays where it is; the next launch opens on Trains.
- **`-startTab <name>`** on the command line wins over the remembered tab, and **`-forgetChoices YES`** opens every screen on its default segment (the UI tests pass it, so a test never starts where the last one ended).
- **A widget's line, when tapped, wins once** over the destination remembered for that station (`AppModel.open`, `restoreTarget`).
- **Deliberately not remembered:** how far a list is scrolled and the day it shows (the Trains tab always opens at now: an old place would show trains that have left); the preset *viewed* on the Widget tab and every unsaved change (a relaunch drops drafts, the owner's rule); which sheet, popover or keypad was open; a row opened in place in Earlier schedules or Learned day types (a detail looked up once); a station visited by tapping a widget (`visitingStation`), which ends when the app does.

## Restore defaults

`AppModel.restoreDefaults(keeping:)`, `SharedStore.restoreDefaults(keeping:)`. The rider may tick up to three things to keep (`SharedStore.Kept`):

| Kept | Raw value | Keys spared |
|---|---|---|
| Favorite stops | `favoriteStops` | shared `favoriteStops`, `lineOrder`, `hiddenTargets`; the app's `hiddenColumns` |
| Muted issues | `mutedIssues` | shared `mutedIssueKinds` |
| Presets | `presets` | every shared look key, `roundLine`, `inlineLine`; the app's six preset keys |

What a restore does:

1. Removes every shared key in `SharedStore.preferenceKeys` that is not spared: `manualStation`, `useRealtime`, `mutedIssueKinds`, `favoriteStops`, `hiddenTargets`, `lineOrder`, `roundLine`, `inlineLine` and every look key.
2. Clears `silencedGuides`, so every guide shows again.
3. Removes the app's own `headerBlurOnAppleScale`, `headerBlur`, `headerSoftness`, `headerShareOfApple`, `headerEffect`, `textSizeStep`, `textSizeOffset`, `showsPeriod`, `foldedSections`, `dismissedBanners`, `bannerDismissals`, `issuesAsList`, `askedForAlways`, `widgetLegendHidden`, `locationOfferDeclined`, `trainsLook`, `rememberedChoices`; the six preset keys unless presets are kept; `hiddenColumns` unless favorite stops are kept.
4. Reads everything back, so the screens show the defaults at once, and rebuilds the widgets.

It never touches: `autoStation`, `autoStationDate`, `foldedNewSectionsOnce`, `linesDownloadAsked`, and **any file**: the schedule, the schedule archive, the issue log, the day-type log.

Tests: `SharedStoreTests.restoreDefaultsClearsEveryPreference`, `PreferenceTests.eachKeptThingSparesItsOwnKeys`, `AppModelTests.restoreDefaultsPutsEverythingBack`, `keepingFavoriteStopsAlsoKeepsTheLinesPreferred`, `keepingMutedIssuesKeepsOnlyThose`, `keepingPresetsKeepsEveryShapesLookAndLine`.

## Shared files

All in the shared container folder. All JSON.

| File | Holds | Written by | Read by | Locked | Limit |
|---|---|---|---|---|---|
| `schedule.json` | the schedule in use | the app, after a download | app, widgets | no; written whole, atomically | replaced by each download |
| `feed.json` | the last look at PATH's two feeds | whoever makes a look (app or widget) | app, widgets | no; one request at a time inside a process | used for 20 s (app) or 120 s (widget) |
| `issues.json` | every issue seen, open and ended | app, widgets | app, widgets | **yes** | ended issues dropped after 90 days |
| `issues-active.json` | the open issues only | rewritten with every save of `issues.json` | widgets | under the same lock | |
| `daytypes.json` | how each day's live trains matched the three schedules | app, widgets | app, widgets | **yes** | days older than two calendar years dropped |
| `livegaps.json` | when each "no live trains" gap was first and last seen | app, widgets | app, widgets | no | an entry goes when its line has a train again |
| `timetables/index.json` | the list of archived schedules | the app | the app | no | none |
| `timetables/<id>.json` | one archived schedule | the app | the app | no | none |

**Locking** (`SharedStore.coordinate`). `IssueLog.update` and `DayTypeLog.learn` hold the file for writing, across processes, while they read it, change it and write it back. Without that, the app and a widget merging at the same moment would each write over the other's change. If the lock cannot be taken the work still runs, and the failure is logged. A port with several processes needs an equivalent (a file lock or a database transaction); a port with one process needs only to keep the read-change-write on one thread.

**Atomic writes.** Every file is written to a temporary place and moved over the old one, so a reader never sees half a file.

### `schedule.json`

`ScheduleData`. Written by `SharedStore.save` after a successful download; read by `SharedStore.loadSchedule`, which then fills in the day overrides from `daytypes.json` (they are **not** in the file).

| Field | Type | Meaning | Example |
|---|---|---|---|
| `importedAt` | moment | when the page was downloaded | `817214400` |
| `feedVersion` | string, optional | PATH's own label from the page | `"Effective November 16, 2026"` |
| `feedEnd` | integer `yyyymmdd`, optional | last day the schedule covers. The page states none, so the importer never writes it | absent |
| `services` | array of `ServiceCalendar` | the day types, by position: 0 weekday, 1 Saturday, 2 Sunday | see below |
| `departures` | object: station id → array of `Departure` | every scheduled departure from each station, sorted by minute, then service, then downstream, then line (a departure with no line first) | see below |
| `travel` | object: travel key → integer, optional | typical ride time in minutes. Absent only in a file from an early build, which is then downloaded again | `{"journalSquare>thirtyThirdStreet>8008": 23}` |

`ServiceCalendar`:

| Field | Type | Meaning | The importer writes |
|---|---|---|---|
| `weekdays` | array of 7 booleans, Monday first | the days of the week the service runs | weekday: `[true,true,true,true,true,false,false]`; Saturday: only index 5; Sunday: only index 6 |
| `start` | integer `yyyymmdd` | first day | `0` |
| `end` | integer `yyyymmdd` | last day | `99999999` |
| `added` | array of `yyyymmdd` | extra days it runs | `[]` |
| `removed` | array of `yyyymmdd` | days it does not run | `[]` |

`Departure`, an array of three integers `[minute, service, downstream]`, or of four, `[minute, service, downstream, line]`, when the train's line is known (2026-12-12):

| Position | Name | Meaning | Example |
|---|---|---|---|
| 0 | `minute` | minutes after midnight on the day the train **started**, as the schedule prints it. Can be 1440 or more for a stop after midnight | `360` is 6:00 AM; `1445` is 12:05 AM the next day |
| 1 | `service` | index into `services` | `0` weekday |
| 2 | `downstream` | bit mask of the stations the train reaches **after** this stop ([station bits](time-and-days.md#stations)) | `8008` = Grove Street 8 + Newport 64 + Christopher Street 256 + 9th 512 + 14th 1024 + 23rd 2048 + 33rd 4096 |

The fourth number, `line`, is the service the train runs as, read from the header of the table PATH's page lists it in ([Data sources](data-sources.md#the-line-of-a-table)). The numbers are fixed; a new one is only ever added at the end:

| `line` | Service | Code in issues | Colours |
|---|---|---|---|
| `0` | Newark – World Trade Center | `NWK-WTC` | red `#EF3941` |
| `1` | Journal Square – 33rd Street | `JSQ-33` | yellow `#FDB827` |
| `2` | Journal Square – 33rd Street by way of Hoboken, the combined service of nights, weekends and holidays | `JSQ-33` | yellow and blue |
| `3` | Hoboken – 33rd Street | `HOB-33` | blue `#0082C6` |
| `4` | Hoboken – World Trade Center | `HOB-WTC` | green `#009E58` |

Reading and writing (`Departure`, `ScheduleLine` in `Shared/ScheduleData.swift`):

- **Writing:** three numbers when the line is not known, four when it is. Never a placeholder.
- **Reading:** an array of three numbers has no line. A fourth number that is not in the table above (a later build's) is no line too, and is not an error. A reader that knows nothing of lines reads the first three numbers and ignores the rest, which is what every build before 2026-12-12 does with a newer file.
- **No version number was added to the file** (decided 2026-12-12): the field is optional and both directions read, so nothing has to be thrown away or downloaded again. What an existing install sees is in [Migrations of stored data](#migrations-of-stored-data).

Test: `ScheduleLineTests.aDepartureIsThreeNumbersOrFourWithItsLine` (`[[5,0,3],[6,1,2,4]]` is a departure with no line and one of Hoboken – World Trade Center; `[7,0,1,99]` reads with no line), `theStoredNumbersAndTheCodesAreFixed`.

Travel keys (`ScheduleData.travelKey`): `<from id>><to id>><downstream>` for the ride on one exact routing, and `<from id>><to id>` for the ride in general. A lookup tries the exact key, then the general one. The value is the median of every train on the page with that key, across the three day types.

Example, cut down to one train (the 6:00 AM weekday direct train from Journal Square to 33rd Street):

```json
{
  "importedAt": 817214400,
  "feedVersion": "Effective November 16, 2026",
  "services": [
    {"weekdays": [true,true,true,true,true,false,false], "start": 0, "end": 99999999, "added": [], "removed": []},
    {"weekdays": [false,false,false,false,false,true,false], "start": 0, "end": 99999999, "added": [], "removed": []},
    {"weekdays": [false,false,false,false,false,false,true], "start": 0, "end": 99999999, "added": [], "removed": []}
  ],
  "departures": {
    "journalSquare": [[360, 0, 8008]],
    "groveStreet": [[364, 0, 8000]],
    "twentyThirdStreet": [[380, 0, 4096]]
  },
  "travel": {
    "journalSquare>thirtyThirdStreet>8008": 23,
    "journalSquare>thirtyThirdStreet": 23,
    "groveStreet>thirtyThirdStreet>8000": 19
  }
}
```

How the file is queried (upcoming trains, arrival times, where a train ends) is in [Time and days](time-and-days.md#from-the-schedule-to-upcoming-trains). Tests: `ScheduleTests.scheduleSurvivesSavingAndLoading`, `SharedStoreTests.theTimetableTheWidgetReadsIsTheOneTheAppSaved`.

### `feed.json`

`FeedSnapshot` (`Shared/SharedFeed.swift`). Written by every new look, failures included; when it is used again is in [Data sources](data-sources.md#one-look-at-both-feeds).

| Field | Type | Meaning | Example |
|---|---|---|---|
| `fetchedAt` | moment | when the look was made | `817214400` |
| `askedLive` | boolean | whether the live feed was asked this time | `true` |
| `arrivals` | array of `RealtimeArrival`, optional | the live arrivals; **absent** when the live feed could not be reached or read, **empty** when it answered with nothing usable | |
| `alerts` | bytes (base64), optional | the issue feed's answer exactly as it came; absent when it could not be reached | `"W10="` |
| `liveAt` | moment, optional | the last time the live feed answered, carried over looks that failed | `817214400` |

`RealtimeArrival`: `station` (station id), `headSign` (string), `arrival` (moment).

```json
{
  "fetchedAt": 817214400,
  "askedLive": true,
  "arrivals": [{"station": "journalSquare", "headSign": "33rd Street", "arrival": 817214520}],
  "alerts": "W10=",
  "liveAt": 817214400
}
```

The arrivals are kept as moments, not as counts, so a look read two minutes later is still right.

### `issues.json` and `issues-active.json`

`IssueLog`: `{"issues": [Issue, …]}`. `issues.json` is the whole log. `issues-active.json` has the same shape and holds only the open issues; it is rewritten with every save, and is all a widget reads when it did not make the look (`IssueLog.loadActive`; when the small file is missing the whole log is read).

`Issue`:

| Field | Type | Meaning | Example |
|---|---|---|---|
| `id` | string | PATH's incident id, or for a delay the app measured itself `live-<from id>-<to id>-<Unix seconds when first seen>` | `"100"`, `"live-journalSquare-thirtyThirdStreet-1795521600"` |
| `kind` | string, `IssueKind` | `delay`, `suspension`, `plannedWork`, `elevator`, `other` | `"suspension"` |
| `title` | string | see [Data sources](data-sources.md#from-the-feed-to-the-issue-log) | `"Signal Problem"` |
| `updates` | array of `IssueUpdate`, oldest first | each message PATH sent | |
| `startedAt` | moment | the first message's time | |
| `endedAt` | moment, optional | absent while the issue is open | |
| `affectedLines` | array of strings | line codes the latest update reports as delayed or suspended; empty once ended | `["JSQ-33", "HOB-33"]` |
| `detected` | boolean | the app measured this from live trains; it is not PATH's | `false` |

`IssueUpdate`:

| Field | Type | Meaning | Example |
|---|---|---|---|
| `id` | integer | PATH's `messageid`; for the app's own updates, the time in milliseconds since 1970 | `2` |
| `date` | moment | when it was sent | |
| `subject` | string | PATH's heading | `"PATHAlert Update: Signal Problems"` |
| `message` | string | PATH's text, as sent | `"04:19 PM: JSQ-33, HOB-33 suspended. Maintenance dispatched."` |

```json
{"issues": [
  {"id": "100", "kind": "suspension", "title": "Signal Problem",
   "updates": [
     {"id": 1, "date": 816988320, "subject": "PATHAlert: Signal Problem",
      "message": "04:12 PM: JSQ-33, HOB-33 delayed. Dispatch has reported signal problem at 33 St."},
     {"id": 3, "date": 816995580, "subject": "PATHAlert Final Update: Signal Problems",
      "message": "06:13 PM: JSQ-33, HOB-33 resuming normal service."}],
   "startedAt": 816988320, "endedAt": 816995580, "affectedLines": [], "detected": false}
]}
```

Rules that live with the file:

| Rule | Value | Code | Test |
|---|---|---|---|
| Ended issues are dropped | when `now − endedAt` is more than **90 days** (`IssueLog.retention`); applied at every merge | `IssueLog.prune` | `StoredLogTests.theArchiveKeepsNinetyDays`, `IssueTests.oldArchivedIssuesAreDropped` |
| A delay the app measured itself ends by itself | when nothing has measured it for more than **40 minutes** (`IssueLog.detectedLifetime`): `endedAt` = its last update's time. Applied every time the log is loaded and at every merge | `IssueLog.expireDetected` | `StoredLogTests.aMeasuredDelayNobodyConfirmsEndsByItself` |
| A measured delay keeps two readings | its first and its latest; a newer reading replaces the latest | `IssueLog.noteDetectedDelays` | `StoredLogTests.aMeasuredDelayIsOneIssueWithItsLatestReading` |
| A measured delay is closed by a look | only by a look at its own station and line that no longer finds it late | same | `StoredLogTests.aMeasuredDelayIsOnlyClosedByALookAtItsLine` |
| Open issues are listed | newest start first; ended ones most recently ended first | `IssueLog.active`, `archived` | `IssueTests.openIssuesAreSortedNewestFirstAndClassified` |
| Every change | is one locked read-change-write | `IssueLog.update` | |

A measured delay's update reads: subject `Running late`, message `Live arrivals from <station> to <station> are about <n> min behind the schedule.`, and its title `<short name> to <short name> running late`. When a delay counts as one to record is in [Rules: issues](rules-issues.md#delays-the-app-measures-itself).

### `daytypes.json`

`DayTypeLog`: `{"days": {"<yyyymmdd>": DayObservation, …}}`. What it is for and how it is scored is in [Time and days](time-and-days.md#learning-a-days-schedule-from-live-trains).

`DayObservation`:

| Field | Type | Meaning | Example |
|---|---|---|---|
| `ymd` | integer `yyyymmdd` | the day | `20261126` |
| `samples` | integer | how many live trains were scored | `60` |
| `errorSum` | array of 3 numbers | for weekday, Saturday, Sunday in that order: the summed gap in minutes between each live train and the nearest scheduled one | `[300, 300, 30]` |
| `looks` | integer, optional | how many separate looks the samples came from. Absent in a day written by an early build | `6` |
| `firstLook`, `lastLook` | moment, optional | when the first and the latest of those looks were | |
| `seen` | array of strings, optional | the trains already counted today, each `<station id>\|<head sign>\|<clock minute ÷ 10, rounded down>`, sorted. Kept only for the day being recorded | `["journalSquare\|33rd Street\|43"]` |

```json
{"days": {
  "20261126": {"ymd": 20261126, "samples": 60, "errorSum": [300, 300, 30],
               "looks": 6, "firstLook": 817387620, "lastLook": 817405620,
               "seen": ["hoboken|33rd Street|43", "journalSquare|33rd Street|43"]}
}}
```

Rules that live with the file:

- **A damaged file never stops the app.** A day whose `errorSum` is not three finite numbers, or whose `samples` is negative, reads as that day with nothing recorded. A day that cannot be read at all is left out and the others still load. A file that is not the log reads as an empty log (`StoredLogTests.aDamagedDayTypeFileNeverStopsTheApp`).
- **Two calendar years are kept.** After each recording, days before January 1 of (this year − 2) are dropped: enough to carry every holiday forward.
- **`seen` is only kept for today.** Recording a new day removes it from every other day (`StoredLogTests.theSameTrainSeenAgainCountsOnce`).
- Every recording is one locked read-change-write (`DayTypeLog.learn`).

### `livegaps.json`

`LiveGapLog`: an object from `<from id>><to id>` to what is remembered of the gap (`LiveGap.Sighting`): `since`, when it was first seen, and `seen`, the last look that saw it. Example: `{"journalSquare>thirtyThirdStreet": {"since": 817214400, "seen": 817216800}}`. Until 2026-12-05 the value was the first sighting alone, a bare number; one of those is still read, as a gap last seen when it was first seen. An entry is removed as soon as the line has a live train again. Only the caller that made the look writes the file. The rule it serves is in [Data](data.md#signal-2-the-live-feed-has-nothing-for-a-line-that-should-be-running).

### The schedule archive, `timetables/`

`TimetableArchive` (`PathGlance/Data/TimetableArchive.swift`). Every distinct schedule ever downloaded is kept, so the history can be read in Settings and an older schedule is still on the device if PATH's page ever becomes unreadable. **Nothing prunes it**: there is no limit on its size or age, and an entry is added only when the train times themselves change. Not verified: how large one schedule file is on a device.

`timetables/index.json` is an array of `Entry`:

| Field | Type | Meaning | Example |
|---|---|---|---|
| `id` | string of 16 hex digits | the schedule's fingerprint | `"3fa91c0e5b7d2a44"` |
| `label` | string | PATH's label, or `Schedule` when the page had none | `"Effective November 16, 2026"` |
| `firstSeen` | moment | the first download that gave this schedule | |
| `lastSeen` | moment | the latest download that gave it | |
| `departureCount` | integer | every departure in it, over all stations and the three day types | |

`timetables/<id>.json` is that schedule, in the shape of `schedule.json`.

**The fingerprint** (`TimetableArchive.fingerprint`): take the `departures` object only; drop the fourth number (the line) from every departure, so each is `[minute, service, downstream]`; sort each station's list by minute, service, downstream; write it as JSON with the keys sorted and no spaces; take the SHA-256 of those bytes and keep the first 8 bytes as 16 lower-case hex digits. The same train times give the same fingerprint whatever order they were read in, and `importedAt`, the label, the ride times and the trains' lines are not part of it: the schedule a build before 2026-12-12 filed without lines and the same schedule downloaded again with them are one entry (`ScheduleLineTests.theLineDoesNotMakeTheSameScheduleANewOne`). The archive's file is the first one filed, so an entry first filed by an older build keeps a file with no lines. Not verified: that another platform's JSON writer produces the same bytes. A port that does not share files with the iOS app only needs a stable fingerprint of its own.

**Filing a download** (`TimetableArchive.record`):

1. Work out the fingerprint.
2. If an entry has it: move its `lastSeen` forward to this download's time. Nothing else changes.
3. If none has: add an entry (`firstSeen` = `lastSeen` = this download's time) and write the schedule's file.
4. Write the index.

Listing shows the newest `lastSeen` first.

| Case | Result | Test |
|---|---|---|
| The same schedule downloaded on two days | one entry, first seen on the first day and last seen on the second | `SharedStoreTests.theArchiveKeepsEachDistinctTimetableOnce` |
| One train fewer | a second entry, listed first | same |
| Downloading the same page twice through the app | one new entry | `SeamTests.downloadingTheScheduleSavesItOnceAndAFailureKeepsTheOld` |

## Migrations of stored data

Each is something an earlier build left that the current build takes over. A new port starts with none of them; they are written down so the stored shapes above are not mistaken for the whole story.

| What an earlier build left | What happens now | When | Code | Test |
|---|---|---|---|---|
| The same schedule filed several times in the archive (builds before 1.0 (3) read the page in no fixed order, so one schedule got several fingerprints) | Entries are gone through oldest first. Each schedule is fingerprinted again; entries with the same fingerprint become one, with the earliest `firstSeen` and the latest `lastSeen`; an entry under an old id is renamed and its file rewritten; spare files are deleted. An entry whose file is missing is left alone | each time Settings opens | `TimetableArchive.removeDuplicates` | `ScheduleArchiveTests.schedulesFiledTwiceByAnOlderBuildBecomeOne` |
| A `schedule.json` whose departures have three numbers and no line (every build before 2026-12-12) | It reads as it is, with no line on any train; the Trains tab colours those trains by the older rule ([The colours of a service](rules-trains.md#the-colours-of-a-service)) and the stops sheet reads issues against every line between the two stations. The next download writes the lines: since 2026-12-18 the app makes it at once, the first time it comes to the foreground with such a schedule, once a phone (`LineDownload`); until then nothing forced it. The loading screen does not show for it | on read, and at the foreground check | `Departure.init(from:)`, `LineDownload.claim` | `ScheduleLineTests.aDepartureIsThreeNumbersOrFourWithItsLine`, `aScheduleStoredWithoutLinesStillReadsAndKeepsTheOldColours` |
| A `schedule.json` with no `travel` | counts as needing a download, whatever its age | each foreground and background check | `AppModel.needsDownload` | |
| A day in `daytypes.json` with no `looks`, `firstLook`, `lastLook` | taken as it is: it counts as spread out over enough looks | on read | `DayObservation.isSpreadOut` | `StoredLogTests.aDamagedDayTypeFileNeverStopsTheApp` |
| A saved set of folded sections with no `settings-lines` | the default folded sections are added once, and `foldedNewSectionsOnce` is set | first launch of the build that added the section | `AppModel.init` | `AppModelTests.newSectionsStartFoldedOnceEvenForSomeoneWithASavedSet` |
| A `trainsLook` of `standard`, `compact` or `hourly` (Grouped, Compact and By hour, removed 2026-12-18) | read as `plain`, Default, like any word this build does not know; left stored until the rider chooses a look | on read | `TrainsLook.stored` | `TrainsLookTests.aRiderOnALookRemovedOn20261218GetsTheDefault` |
| `textSizeStep` (an absolute text size) | ignored; the app follows the device's size plus `textSizeOffset`. The key is removed by a restore | | `AppModel.init` | |
| `dismissedBanners` (an older shape) | ignored; removed by a restore | | | |
| The widgets' looks: `widgetThirdLine`, `widgetOnlyFirstLine`, `roundContent`, `customWidgetPreset`, `customRoundPreset`, presets that were retired | see [Presets and settings](presets-and-settings.md) | | `SharedStore.widgetStyle`, `roundLook`, `AppModel.loadPresets` | |

## What a test must put back

`StoredState` (`PathGlanceTests/StoredState.swift`) is the list of everything a test may change: the app's own keys (`StoredState.standardKeys`), the shared keys (`SharedStore.preferenceKeys` plus `autoStation` and `autoStationDate`), and the files `schedule.json`, `issues.json`, `daytypes.json` and the schedule archive. Tests that touch any of it run one at a time and restore what they found. See [UI tests](../process/ui-tests.md).

## Privacy

`Shared/PrivacyInfo.xcprivacy` declares no tracking and no collected data; the only declared system interface is preferences (reasons `CA92.1` and `1C8F.1`: the app's own settings and settings shared with its own widgets). The device's coordinates are used to pick a station and are never stored: only the station's id and the time it was found are.
