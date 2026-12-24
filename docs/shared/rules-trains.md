# Rules: trains

> **Code:** `Shared/Board.swift` (`BoardRules`, `BoardPlan`, `BoardPlan.Group`), `Shared/ScheduleData.swift` (`TrainTime`, `ScheduleData`), `Shared/Realtime.swift` (`RealtimeFeed.serves`), `Shared/Station.swift`, `Shared/LiveGap.swift` · app: `PathGlance/Data/TrainList.swift`, `TrainChoice.swift`, `TrainsLook.swift`, `PathFormat.swift`, `LocationService.swift`, `PathGlance/Features/Trains/TrainsBoard.swift`, `TrainColumns.swift`, `TrainListPlace.swift`, `TrainStops.swift`, `TrainRowContext.swift`, `DateJump.swift`, `PathGlance/DesignSystem/UI/Popover/StationChoice.swift`, `PathGlance/App/AppModel.swift` · tests: `PathGlanceTests/TrainListTests.swift`, `TrainLooksTests.swift`, `TrainsTabTests.swift`, `BoardTests.swift`, `CorrectnessTests.swift`, `TimeFormatTests.swift`, `PreviewAndMenuTests.swift`, `AppModelTests.swift`

The rules behind the [Trains tab](../app/trains.md), written without Swift so they can be rebuilt on another platform. Each rule gives its inputs, its output, its steps and its edge cases, then worked examples taken from the unit tests. The test or suite named beside an example is the conformance test for that rule.

## Summary

- A train list is 22 days of trains from one station to one destination: 7 days back, today, 14 days ahead.
- Today's upcoming trains are the schedule with PATH's live trains merged in. Each live train takes the place of the one scheduled train it is (the latest one from 10 minutes before it to 3 minutes after it).
- A live train is late from 2 minutes behind the schedule. A scheduled train has left 60 seconds after its time. A live train has never left.
- The list always shows the departure column and at least one arrival column.
- Every child of the list is one height, so where a row stands is arithmetic.
- All times are New York time, whatever zone the device is in.

## Conventions used on this page

| Term | Meaning |
|---|---|
| `now` | The moment the rule is evaluated. The Trains tab refreshes it every 60 seconds, on a change of station, on pull to refresh, and when a jump is made. |
| New York time | Every clock time, day boundary and `yyyymmdd` number is taken in the `America/New_York` zone (`PathTime.calendar`). |
| `ymd` | A day as the integer `yyyymmdd`, for example 20261124. |
| origin | The station the trains leave from. |
| target | The destination whose list is shown (one tab). |
| Fixture | The made-up schedule the unit tests use (`PathGlanceTests/Fixture.swift`): weekdays every 10 minutes, Saturdays every 20 starting 3 minutes later, Sundays every 30 starting 7 minutes later. Journal Square to 33rd runs direct from 6:00 AM to 10:50 PM (23 minutes) and via Hoboken overnight (32 minutes, every 20 minutes on weekdays). 2026-11-24 is a Tuesday, 2026-11-28 a Saturday, 2026-11-29 a Sunday. |

Where a schedule comes from, the feed's shape and how day types are learned are in [Data](data.md). This page starts from a loaded schedule, a list of live arrivals and a list of open issues.

## Shapes

### Station

13 stations, in this fixed order (the order is the bit position in a train's `downstream` mask: bit = 1 shifted left by the index). The raw value is what is stored and what appears in ids.

| Index | Raw value | `name` | `shortName` | `lineLabel` | `badge` | Feed code | Latitude | Longitude |
|---|---|---|---|---|---|---|---|---|
| 0 | `newark` | Newark | Newark | NWK | NWK | NWK | 40.7345 | -74.1638 |
| 1 | `harrison` | Harrison | Harrison | HAR | HAR | HAR | 40.7393 | -74.1558 |
| 2 | `journalSquare` | Journal Square | J Sq | JSQ | JSQ | JSQ | 40.7332 | -74.0628 |
| 3 | `groveStreet` | Grove Street | Grove | GRV | GRV | GRV | 40.7196 | -74.0431 |
| 4 | `exchangePlace` | Exchange Place | Exch Pl | EXP | EXP | EXP | 40.7163 | -74.0329 |
| 5 | `worldTradeCenter` | World Trade Center | WTC | WTC | WTC | WTC | 40.7116 | -74.0113 |
| 6 | `newport` | Newport | Newport | NEW | NPT | NEW | 40.7268 | -74.0338 |
| 7 | `hoboken` | Hoboken | Hoboken | HOB | HOB | HOB | 40.7359 | -74.0292 |
| 8 | `christopherStreet` | Christopher Street | Chris St | CHR | CHR | CHR | 40.7330 | -74.0071 |
| 9 | `ninthStreet` | 9th Street | 9th | 9th | 9 | 09S | 40.7343 | -73.9990 |
| 10 | `fourteenthStreet` | 14th Street | 14th | 14th | 14 | 14S | 40.7374 | -73.9969 |
| 11 | `twentyThirdStreet` | 23rd Street | 23rd | 23rd | 23 | 23S | 40.7429 | -73.9929 |
| 12 | `thirtyThirdStreet` | 33rd Street | 33rd | 33rd | 33 | 33S | 40.7491 | -73.9883 |

On the Trains tab: `name` is the title ("From Journal Square") and the stops sheet's rows; `shortName` is a column's name and a route's name; `lineLabel` is a destination tab's name; `badge` is the station button beside the tab bar.

### TrainTime (one train at one station)

| Field | Type | Meaning |
|---|---|---|
| `time` | instant | When the train leaves the origin. For a live train, PATH's prediction. |
| `downstream` | bit mask | The stations the train reaches after the origin. |
| `isLive` | boolean | The time is PATH's prediction, not the schedule's. Default false. |
| `scheduled` | instant or none | For a live train, the schedule time it is taken to be running in place of. None when no scheduled train fits. |
| `line` | one of the five stored lines, or none | The service the train runs as, copied from the stored departure ([Storage](storage.md#schedulejson)). None for a schedule stored before 2026-12-12 and for a table the importer did not know. A live train has the line of the scheduled train it borrows its stops from, or none. |

Derived values:

| Name | Rule |
|---|---|
| `delayMinutes` | 0 unless `isLive` and `scheduled` is set; otherwise `max(0, floor((time − scheduled) / 60 s))`. |
| `isLate` | `delayMinutes >= 2` (`TrainTime.lateAfter`). |
| `lateBy` | `delayMinutes × 60` seconds when `isLate`, otherwise 0. |
| `hasLeft(now)` | `not isLive` and `time <= now − 60 s`. A live train has not left until the feed stops listing it. |
| `serves(station)` | The station's bit is in `downstream`. |
| `delayText(minutes)` | `"+3m"` under an hour; from an hour `"+1h2m"` (hours, then the remaining minutes, no padding). |
| `liveLabel` | `"Live, running late"` when late, otherwise `"Live"` (what the live dot says to a screen reader). |

Examples (`BoardPlanTests.aLiveTrainKnowsTheTimetableTimeItReplaces`, `aTrainOnTimeIsNotLate`, `delaysAreWrittenShort`; `TrainStopsTests.aScheduledTrainHasLeftAMinuteAfterItsTimeAndALiveOneNever`, `aTrainIsLateByItsDelayOnceThatIsWorthSaying`):

| Case | Result |
|---|---|
| Saturday, live 7:30, scheduled trains at 7:23 and 7:43 | `scheduled` 7:23, `delayMinutes` 7, late |
| Tuesday, live 7:11, scheduled 7:10 | `delayMinutes` 1, not late |
| Live, 1 minute behind | `lateBy` 0 |
| Live, 2 minutes behind | `lateBy` 120 |
| Scheduled 7:00, now 7:00:59 | has not left |
| Scheduled 7:00, now 7:01:00 | has left |
| Live 7:00, now 7:30 | has not left |
| `delayText(3)`, `delayText(62)` | `"+3m"`, `"+1h2m"` |

### TrainList

| Field | Type | Meaning |
|---|---|---|
| `columns` | list of Station | The arrival columns: favorite stops on the way in travel order, then the target. See [Columns](#columns). |
| `days` | list of Day | 22 days, oldest first. |
| `delay`, `delayMinutes` | level, integer | How late the next live train runs (see [Line delay](#line-delay)), raised by any open issue on the line with nothing muted. No view of the Trains tab reads these today. |
| `version` | unique token | Changes on every build, so the view can skip redrawing an unchanged list. |
| `now` | instant | The moment the list was built for. Waits in rows count from it. |

**Day**

| Field | Type | Meaning |
|---|---|---|
| `id` | integer | `ymd` of the day. |
| `date` | instant | Midnight at the start of the day, New York time. |
| `title` | text | See [Day title](#day-title). |
| `isToday` | boolean | |
| `note` | text or none | The holiday or learned-schedule note for the day (wording in [Data](data.md#day-types-and-holidays); it becomes a banner, see [Rules: issues](rules-issues.md#banners-on-the-trains-tab)). |
| `rows` | list of Row | In time order. |
| `headerID` | number | `date` as seconds since 1970, minus 1. The id of the day's heading in the list. |

**Row**

| Field | Type | Meaning |
|---|---|---|
| `id` | number | For a train: its `time` as seconds since 1970. For a `trainDivider`: the time of the train it introduces, minus 0.5. |
| `kind` | train or route change | A train carries its `TrainTime` and `cells`: one arrival instant per column, none where the train does not call. A route change carries the new route's name. |
| `isPast` | boolean | `not isLive` and `time <= now − 60 s`. |
| `ride` | integer or none | Minutes from the origin to the target by the schedule. |
| `route` | text | Where the train ends: `"33rd"`, `"J Sq via Hob"`. See [Route name](#stops-of-a-train). |

**Slot** (what is drawn; see [Slots](#slots))

| Kind | Carries |
|---|---|
| `day` | title, isToday |
| `noTrains` | nothing |
| `hour` | title (`"9 AM"`), number of trains |
| `route` | the route's name |
| `train` | the `TrainTime`, `cells`, `ride`, `route`; plus `isPast` on the slot |

### Enums

| Enum | Cases |
|---|---|
| `DelayLevel` | `none`, `minor`, `major` (ordered; the higher wins when two are combined). |
| `LineStatus` | `suspended` (text `"Suspended"`), `noLive` (text `"No live trains"`). |
| `WaitTone` | `none` (no train), `onTime`, `late`. |
| `TrainsLook` | `plain`, `timeline`, `countdown`, `cards` (`standard`, `compact` and `hourly` until 2026-12-18). See [Looks](#the-looks). |
| `TrainChoice.Event` | `opened(train, origin, target)`, `stepped(train)`, `closed`, `destination(target or none)`, `station(origin)`, `wentToDate`, `backToNow`. |
| `TrainRowAction` | `hideColumn(station)`, `unfavorite(station)`, `showHiddenColumns`, `togglePeriod`, `editFavorites`, `report(train)`. |
| `RailMark` | `live(isLate)`, `past`, `upcoming`. |
| `TrainStops.Notice` | `late(text)`, `left`. |
| `StationChoice.Nearest` | `follow`, `ask`, `openSettings`, `none`. |

## Station choice

### Which station is in use

`AppModel.station(nearest:)`. The first of these that is set:

1. **The visited station**: set when a widget's line is tapped while the widget stands at another station than the app would pick. Not stored. Cleared when a station is chosen, when Restore defaults runs, and when the Trains tab is tapped while it is already showing.
2. **The chosen station** (`manualStation`): picked in the station list. Stored and shared with the widgets.
3. **The nearest station**: the last one a good location fix named (stored, so it survives a launch).
4. **Journal Square**.

Choosing a station sets the chosen station and clears the visit. Choosing "the nearest" clears both. A widget tap from `origin` to `target` sets the visit only when `origin` differs from (chosen, else nearest, else Journal Square); it also selects the target's tab, brings Trains forward and jumps the lists to now.

Example (`AppModelTests.theStartingStationIsTheWidgetsThenTheChosenThenTheNearest`): nothing set and no fix gives Journal Square; a fix at Hoboken gives Hoboken; choosing Newport gives Newport; a widget tap from Harrison gives Harrison and leaves the chosen station at Newport; a widget tap from Newport is not a visit; choosing "nearest" during a visit ends the visit and gives Hoboken.

### The nearest station and a good enough fix

`Station.near`, `Station.nearest`, `LocationService`.

Inputs: a fix with latitude, longitude, horizontal accuracy in metres (negative means unknown) and a timestamp.

Steps:

1. Ignore the fix when it is older than 5 minutes (`oldestFix` 300 s), when its accuracy is negative, or when its accuracy is over 1,000 m (`roughestFix`). The last station found stays.
2. Find the nearest station by this flat-earth distance to each station (no geodesic library is needed):
	- `dLat = (lat − stationLat) × 111,320`
	- `dLon = (lon − stationLon) × 111,320 × cos(stationLat in radians)`
	- `distance = sqrt(dLat² + dLon²)` metres
	- On a tie the earlier station in the table wins (strictly-less comparison, starting from Journal Square as the default).
3. When that station is more than 30,000 m away (`furthestAway`), the phone is not near PATH: no station is taken, the last one stays, and a "far from PATH" flag is set (Settings says so).
4. Otherwise that station becomes the nearest, the flag is cleared, the station is stored, and the widgets are told to reload if it changed.

A second path on iOS: entering a 200 m circle around a station (a geofence, with "Always" permission) names that station directly, with no accuracy test. The requested accuracy is "hundred metres".

Examples (`FixQualityTests.aFixMustBeGoodEnoughToNameAStation`, `StoredState.FixTests.aRoughOldOrFarFixKeepsTheLastStation`):

| Fix | Result |
|---|---|
| At Journal Square, accuracy 50 m | Journal Square |
| At Journal Square, accuracy −1 | none |
| At Journal Square, accuracy 5,000 m | none |
| Los Angeles (34.05, −118.24), accuracy 50 | none, far from PATH |
| (40.90, −74.70), accuracy 50 | none (over 30 km) |
| Bayonne (40.669, −74.114), accuracy 50 | a station |
| At Hoboken, accuracy 4,000, last station Grove Street | stays Grove Street |
| At Hoboken, 20 minutes old | stays Grove Street |

### The station list's "Nearest to you" section

`StationChoice.nearest`, `listTitle`. Depends on the platform's location permission:

| Permission | Section | Heading over the stations |
|---|---|---|
| Allowed (always or while in use) | A radio row with the nearest station's name (or `"Nearest station"` when none is known yet), detail `"Follows you"`, on when no station is chosen and none is visited | `"Always from"` |
| Not asked yet | An action row `"Use my location"` that asks | `"From"` |
| Refused | An action row `"Turn on location in Settings"` that opens the system's settings | `"From"` |
| Restricted | No section | `"From"` |

Test: `StationChoiceTests.theNearestSectionDependsOnLocationAccess`, `theStationFollowsThePhoneOnlyWithNothingPickedOrVisited`.

Choosing a station (or the nearest) asks first with the `change-station` guide (`StationChoice.guide`):

| Part | Text |
|---|---|
| Title | `"Start from <name>?"` where name is the station's `name`, or `"the nearest station"` |
| Point 1 | `"The Trains tab and the lock screen widgets will show trains from <name>."` |
| Point 2, nearest chosen | `"The station follows your location from now on."` |
| Point 2, station chosen | `"It stays on this station until you choose another."` |
| Confirm button | `"Change"` |

Test: `StationChoiceTests.changingTheStationSaysHowLongItStays`.

### Favorite stops

An ordered list of stations, in the order they were starred. Stored and shared with the widgets.

- **Toggle** (`toggleFavorite`): a station in the list is removed, and it is also taken out of the hidden columns; one not in the list is appended.
- **Clear** asks first with the `clear-favorites` guide: title `"Clear all favorite stops?"`, points `"The train list goes back to two columns: your station and the destination."` and `"You can pick favorites again at any time, with the star beside a station."`, confirm `"Clear"` (destructive). On yes, the favorites and the hidden columns are both emptied.
- **Hidden columns** (`hiddenColumns`): a set of stations whose column is hidden for now. Stored on the device only. It applies to every list: a station hidden as one list's destination column is hidden wherever it would be a column.
- **Column stops** (`columnStops`): the favorites that are not hidden, in order. This is what a list is built from.
- The star in the station list: symbol `star.fill` and label `"Remove <name> from favorite stops"` when it is a favorite, `star` and `"Add <name> to favorite stops"` when not.

Example (`AppModelTests.aFavoriteStopGetsAColumnUntilItIsHiddenOrDropped`): star Grove Street then Newport: column stops are Grove Street, Newport. Hide Grove Street: column stops are Newport, favorites still both. Unstar Grove Street: favorites Newport, hidden columns empty. Star it again: column stops Newport, Grove Street.

## Lines and their order

### Destinations from a station

`BoardRules.targets`: the destinations a station always offers, in this order.

| From | Destinations |
|---|---|
| Journal Square | 33rd Street, World Trade Center |
| Grove Street, Newport, Christopher Street, 9th Street, 14th Street, 23rd Street | 33rd Street, Journal Square |
| 33rd Street | Journal Square, Hoboken |
| World Trade Center | Newark |
| Hoboken | 33rd Street, World Trade Center |
| Exchange Place | World Trade Center, Journal Square |
| Newark, Harrison | World Trade Center |

Test: `BoardRulesTests.stationRulesMatchTheTable`.

### The destination tabs

`BoardRules.destinations(from:hidden:order:schedule:)`.

Inputs: the station, the set of hidden destinations ("Lines preferred" in Settings), the preferred order (a list of the five terminals), the schedule.

The five **terminals**, in the standard order: 33rd Street, World Trade Center, Journal Square, Hoboken, Newark.

Steps:

1. Start with the station's destinations from the table above, without the hidden ones. **If that leaves nothing, keep them all**: a station whose only line is hidden still shows it.
2. Add each terminal, in the standard order, that is not already listed, is not hidden, and is a station where some train from this station **ends its run** according to the schedule (`ScheduleData.terminals(from:)`: for each distinct stop pattern leaving the station, the stop with the longest ride). A stop trains only pass through is not added: Hoboken is not a tab at Journal Square.
3. Sort by the preferred order. A stored order is first completed: anything that is not a terminal is dropped, duplicates are dropped, and missing terminals are added at the end in the standard order. When the completed order equals the standard order, nothing is sorted and the result of steps 1 and 2 stands.

Which tab shows (`TrainsBoard.selected`): the destination last chosen (by a tab tap, a swipe, or a widget tap) when it is still offered, otherwise the first.

Examples (`BoardRulesTests.destinationTabsListEveryReachableLineEnd`, `hiddenDestinationsLeaveTheWidget`; `TrainsBoardTests.theListShowingIsTheOneChosenWhileItIsOffered`), on the Fixture:

| Case | Tabs |
|---|---|
| Journal Square, nothing hidden | 33rd, WTC, Newark |
| Journal Square, WTC hidden | 33rd, Newark |
| 33rd Street, nothing hidden | Journal Square, Hoboken |
| Newark, WTC hidden (its only rule) | WTC |
| Chosen WTC, offered 33rd and WTC | WTC shows |
| Chosen Hoboken, offered 33rd and WTC | 33rd shows |

### Which trains belong to a destination

- **A scheduled train** belongs to the list for `target` when the target's bit is in its `downstream` mask: it calls there at any point after the origin, not only when it ends there. A train to 33rd via Hoboken is in the Hoboken list at Journal Square's neighbours and in the 33rd list.
- **A live train** carries only a head sign (free text). `RealtimeFeed.serves(headSign, from: origin, to: target)` decides:
	1. Lowercase the sign. Its terminal is the first match of: contains `"world trade"` or `"wtc"`: World Trade Center; contains `"33"`: 33rd Street; contains `"journal"`: Journal Square; contains `"newark"`: Newark; contains `"hoboken"`: Hoboken. No match: the train serves nothing.
	2. `viaHoboken` is whether the sign contains `"via hob"`.
	3. The four lines, as ordered stop lists: Newark, Harrison, Journal Square, Grove Street, Exchange Place, World Trade Center · Journal Square, Grove Street, Newport, Christopher Street, 9th, 14th, 23rd, 33rd · Hoboken, Christopher Street, 9th, 14th, 23rd, 33rd · Hoboken, Newport, Exchange Place, World Trade Center. The via-Hoboken line: Journal Square, Grove Street, Newport, Hoboken, Christopher Street, 9th, 14th, 23rd, 33rd.
	4. "Reaches on a line": taking the line forwards or backwards so that it ends at the terminal, both origin and target are on it and the target comes after the origin.
	5. If `viaHoboken`: the answer is "reaches on the via-Hoboken line".
	6. Otherwise take the lines that contain the origin and start or end at the terminal. If there are any, the answer is whether the train reaches on one of them. If there are none (the feed sometimes drops "via Hoboken" at stations in between), the answer is "reaches on the via-Hoboken line".

Examples (`HeadSignTests.headSignsSayWhereATrainStops`):

| Sign | From | To | Serves |
|---|---|---|---|
| World Trade Center | Journal Square | World Trade Center | yes |
| World Trade Center | Journal Square | 33rd Street | no |
| 33rd Street | Journal Square | 33rd Street | yes |
| 33rd Street | Journal Square | Hoboken | no |
| 33rd Street via Hoboken | Journal Square | Hoboken | yes |
| 33rd Street via Hoboken | Journal Square | 33rd Street | yes |
| Journal Square via Hoboken | 33rd Street | Hoboken | yes |
| Journal Square | 33rd Street | Hoboken | no |
| Hoboken | 33rd Street | Hoboken | yes |
| Hoboken | World Trade Center | Newport | yes |
| Newark | World Trade Center | Journal Square | yes |
| Newark | Journal Square | World Trade Center | no |
| Mystery Express | Journal Square | World Trade Center | no |

Also `RealtimeFeedTests.aSignThatDroppedViaHobokenStillMatchesOvernight`.

## Building the train list

`TrainList.Builder`, `TrainList.build`.

### Inputs

| Input | Meaning |
|---|---|
| schedule | The loaded schedule. |
| origin, target | Station and destination. |
| favorites | The column stops (favorites not hidden), in the user's order. |
| arrivals | Live arrivals from the last look at PATH's feed: station, head sign, predicted instant. How a prediction is dated from the moment PATH wrote the message is in [the countdown](#the-countdown-from-when-path-wrote-a-live-message). |
| issues | The open issues. |
| dayTypes | What has been learned about which schedule each day runs. |
| now | The moment to build for. |

### Steps

1. **Day types.** For each of the 22 days, merge what `dayTypes` says about days around it into the schedule's per-day overrides (the first answer for a day wins). From here on "the schedule's trains on a day" already reflects holidays.
2. **Columns.** Work out `columns` ([below](#columns)).
3. **The live plan for today** ([below](#merging-live-trains)): the upcoming trains from `origin` to `target`, schedule and live merged.
4. **Each day**, from 7 days before today to 14 days after (`AppModel.daysBack` 7, `daysAhead` 14), by calendar days in New York time, not multiples of 24 hours:
	1. The day's trains are the scheduled departures from origin that call at target whose departure instant falls on that New York calendar day. A trip the schedule prints after midnight belongs to the next calendar day. Two trains at the same instant are one.
	2. **Today only:** keep the scheduled trains with `time <= now − 60 s` (they have left), and replace everything after with the live plan's trains that fall on today's date.
	3. Walk the trains in order. Each train's stop pattern gives: whether it runs via Hoboken, its route name, and its ride in minutes to every later stop ([Stops of a train](#stops-of-a-train)).
	4. When a train's via-Hoboken flag differs from the train before it **on the same day**, insert a route-change row before it with the new train's route name (id = the train's time − 0.5). The first train of a day never gets one.
	5. The train's `cells`: for each column, `time + ride to that stop`; none when the train does not call there, and none for a favorite the train only reaches at or after the target (`ride to stop >= ride to target`).
	6. The row: id = the train's time, `isPast = not isLive and time <= now − 60 s`, `ride` = minutes to the target, `route` = the route name.
	7. The day's `title` is the [day title](#day-title); `note` is the day's resolution note, if any.
5. Every day but today depends only on (origin, target, columns, the schedule's import date, the day overrides, today's `ymd`), so those days may be cached under that key and only today rebuilt each minute (`TrainListCache`, at most 24 keys, least recently used dropped). A port may skip the cache; the result is the same.

### Examples

`TrainListTests`, on the Fixture, now = Tuesday 2026-11-24 7:01 AM, Journal Square to 33rd Street:

| Test | What it pins |
|---|---|
| `coversAWeekBackAndTwoWeeksAhead` | 22 days; first id 20261117, last 20261208; day 7 is today |
| `cellsHoldEachStopsArrivalTime` | Favorites Newport and Christopher Street: the 7:10 train's cells are 7:18, 7:26, 7:33 |
| `arrivalTimesChangeWhenTheTrainGoesViaHoboken` | Favorite Christopher Street: the 10:50 PM direct train has cells 11:06 PM, 11:13 PM; the 11:00 PM train via Hoboken has 11:25 PM, 11:32 PM |
| `aStopTheTrainSkipsShowsNoTime` | Favorite 9th Street: the 11:00 PM weekday train passes 9th, so its first cell is none and its last is 11:32 PM |
| `aDividerMarksWhereTheRoutingChanges` | Today's route-change rows read `"33rd"` (at the first direct train) and `"33rd via Hob"` (at 11 PM). From 33rd Street to Hoboken they read `"Hoboken"`, `"J Sq via Hob"` |
| `todaySplitsIntoPastAndUpcomingWithLiveTimes` | With a live train at 7:12: past rows exist today, the first upcoming row is 7:12 and live, the next is 7:20; every train of yesterday is past; no row of tomorrow is past |
| `rowsAreInTimeOrderWithUniqueIDs` | Day heading ids and row ids together are strictly increasing |
| `aLearnedHolidayChangesThatDaysTrainsAndFlagsIt` | With last year's Thanksgiving learned as Sunday: 2026-11-26 runs 7:07, 7:37, 8:07 and its note is `"Thanksgiving: using 2025's schedule (Sunday) until live trains are seen"`; 2026-11-25 has no note |
| `theCacheGivesTheSameListAndKeepsOtherDays` | A cached build equals an uncached one; a minute later with a live train only today differs |

### Columns

`TrainList.columns(schedule:origin:target:favorites:)`.

1. Take every distinct stop pattern of trains leaving `origin` that calls at `target`.
2. A favorite stop (other than the origin and the target) gets a column when, on at least one of those patterns, the train calls there and the ride to it is **shorter** than the ride to the target. Its sort key is the shortest such ride.
3. The columns are those favorites sorted by that key (travel order), then the target, always last.

Examples (`TrainListTests.withNoFavoritesTheOnlyColumnIsTheDestination`, `favoritesOnTheWayBecomeColumnsInTravelOrder`), favorites 33rd, Christopher Street, Newport, Journal Square, Exchange Place:

| List | Columns |
|---|---|
| Journal Square to 33rd, no favorites | 33rd |
| 33rd to Journal Square | Christopher Street, Newport, Journal Square |
| Hoboken to World Trade Center | Newport, Exchange Place, World Trade Center |
| Journal Square to Newport, favorite Christopher Street | Newport (the favorite is beyond the destination) |

### Day title

`TrainList.dayTitle(date, now)`: the day's name `"Sun, Nov 22"` (abbreviated weekday, abbreviated month, day of month, US English, New York time), with a prefix by how many calendar days it is from today: `"Today · "` for 0, `"Tomorrow · "` for +1, `"Yesterday · "` for −1, nothing otherwise. The separator is a middle dot with a space each side.

Test: `TrainListTests.headerDateFollowsTheDayAtTheTop`. Related formats in `PathFormatTests.aDayNearTodayIsNamedForIt` (`PathFormat.relativeDay`: `"Today"`, `"Tomorrow"`, `"Yesterday"` or `"Thu, Nov 26"`), counted on New York's calendar and not in hours (`aDayIsCountedOnPathsClockNotInHours`: at 11:30 PM, 12:01 AM is `"Tomorrow"`).

## Merging live trains

`BoardPlan.init`, `BoardPlan.apply(realtime:now:)`. The same code feeds the widgets, the tab waits and the train list.

### Constants

| Name | Value | Meaning |
|---|---|---|
| `grace` | 60 s | A train stays listed as upcoming for this long after its time. |
| `furthestPrediction` | 90 min | A prediction further out is not believed. |
| `latestMatch` | 10 min | A live train stands in for a scheduled train at most this long **before** it. |
| `earliestMatch` | 3 min | ... and at most this long **after** it (trains rarely run more than 3 minutes early). |
| Routing borrow | 15 min | A live train borrows the stop pattern, and the line, of the nearest scheduled train when that is within this. |
| Long-gap cap on `scheduled` | 30 min | A live train 30 minutes or more after the scheduled train it would stand for gets no `scheduled` time. |
| `smallDelay`, `bigDelay` | 10, 30 min | The line's delay level: under 10 none, 10 to 29 minor, 30 or more major. |
| `lateAfter` | 2 min | A train is marked late from this. |
| Feed message age | 3 min | A live message written longer ago is left out (below). |

### The plan before live trains

For each target:

- `timetable`: the scheduled departure instants from 30 minutes before `now` onward (kept to measure delays against).
- `trains`: of those, the ones with `time > now − 60 s`, at most the plan's limit (600 for a train list, 1 for a tab's wait, 60 by default for a widget).

### Applying the live arrivals

Input: every arrival from the look, the plan, `now`.

1. Keep the arrivals at this station with `arrival > now − 30 s` and `arrival <= now + 90 min`.
2. For each target, take the arrivals whose head sign serves it. With none, this target's trains are left exactly as the schedule has them and the remaining steps are skipped.
3. Turn each into a live `TrainTime`:
	- `time` = the predicted instant, `isLive` = true.
	- `downstream` = the bits of every target in this plan that the sign serves, plus the whole `downstream` of the scheduled train (among `trains`) nearest in time, when that train is within 15 minutes. This is how a live train gets a stop list: the feed has none.
	- `line` = that same scheduled train's `line`, when it is within the 15 minutes; otherwise none (2026-12-12). A guess: where two lines leave for the same end within minutes of each other, the nearest scheduled train may be the other line's ([watchlist](../watchlist.md)). Test: `ScheduleLineTests.aLiveTrainTakesTheLineOfTheScheduledTrainNearestIt`.
	- `scheduled` = the latest `timetable` instant at or before `time + 3 min`, kept only when `time − it < 30 min`; otherwise none.
4. Sort the live trains by time. Drop any that is less than 1 second after the one kept before it (two signs can predict the same second).
5. **Line delay** (see [below](#line-delay)).
6. **Nothing leaves before the first live train:** drop every scheduled train with `time <= firstLive − 1 s`.
7. **Each live train takes one scheduled train's place:** for each live train in time order, among the scheduled trains still kept, find those with `time` in `[live − 10 min, live + 3 min]` (both ends included) and remove the **latest** of them. If there is none, nothing is removed.
8. The target's trains are the live trains and the scheduled trains that remain, sorted by time.

### Line delay

Using the **first** live train of the target: take the latest `timetable` instant at or before `firstLive + 3 min`. `minutes = floor((firstLive − it) / 60 s)`. When `minutes >= 10`, the line's `delayMinutes` is that and its `delay` is minor (10 to 29) or major (30 or more). There is no 30-minute cap here: a long gap is a big delay. This drives the widgets' warning sign and the delays the app records itself ([Rules: issues](rules-issues.md#delays-the-app-measures-itself)); in a train row, lateness is per train (`isLate`).

Known limit: on a line with a train every N minutes, a train nearly N minutes late looks like the next one on time.

### Examples

`LiveMergeTests` (now = Tuesday 7:58 AM), `BoardPlanTests`, `SeverityTests`:

| Test | Setup | Result |
|---|---|---|
| `aSecondServiceIsNotHiddenByTheGapBetweenTwoLiveTrains` | Exchange Place to WTC; schedule 8:00, 8:06, 8:10, 8:20, 8:26, 8:30; live at 8:10 and 8:26 | 8:10 live, 8:20 scheduled, 8:26 live, 8:30, 8:40. (8:00 and 8:06 go: before the first live train. 8:10 and 8:26 are replaced. 8:20 stays.) |
| `aLateTrainTakesThePlaceOfTheOneItIs` | Journal Square to 33rd, schedule every 10 minutes; live at 8:04 | 8:04, 8:10, 8:20 |
| same | live at 8:14 | 8:14, 8:20 (8:00 and 8:10 are before the first live train) |
| `aPredictionADayOutIsNotBelieved` | One live train 24 hours out | The schedule is untouched, the first train is not live |
| `twoPredictionsForTheSameSecondAreOneTrain` | Signs "World Trade Center" and "WTC" both at 8:00 | One train at 8:00; no two rows share a time |
| `BoardPlanTests.liveTimesReplaceTheFirstScheduledOnes` | Tuesday 7:01, live 33rd at 7:12 | 7:12 live, then 7:20, 7:30, 7:40, 7:50; no delay |
| `BoardPlanTests.liveArrivalsElsewhereAreIgnored` | The same train reported at Newport | Journal Square's list is unchanged |
| `BoardPlanTests.aLiveTrainTakesTheRoutingOfItsScheduledTwin` | Tuesday 11:05 PM, live 33rd at 11:21 PM | It arrives at 33rd 32 minutes later (the via-Hoboken pattern of the 11:20 PM train), not 23 |
| `BoardPlanTests.theSignFollowsHowLateTheTrainIs` | Saturday 7:15, scheduled 7:23, live 4, 9, 10, 16 minutes after it | none, none, minor, minor |
| `BoardPlanTests.aTrainNearlyAHeadwayLateLooksLikeTheNextOne` | Saturday, scheduled 7:23 and 7:43, live at 7:42 | no delay (the known limit) |
| `BoardPlanTests.aLongGapIsABigDelay` | Sunday 7:35, Hoboken to WTC, live at 8:45 | major, 30 minutes or more |
| `SeverityTests.tenMinutesIsSmallAndThirtyIsBig` | minutes 0, 9, 10, 29, 30, 75 | none, none, minor, minor, major, major |
| `RealtimeFeedTests.aBoardIgnoresLiveTrainsItCannotPlace` | A sign that serves no target | ignored |

### The countdown from when PATH wrote a live message

`RealtimeFeed.parse`. Each message in the feed has a head sign, `secondsToArrival` (a number, or a number in a string) and `lastUpdated` (an ISO 8601 stamp with any number of fractional digits, for example `2026-11-24T07:00:00.000-05:00`).

1. `written` = `now` by default.
2. When the stamp can be read and is not more than 60 seconds in the future: if it is more than 3 minutes before `now`, skip the message (the train it counted down to has gone); otherwise `written = min(stamp, now)`.
3. A stamp more than 60 seconds in the future, or none, or one that cannot be read: count from `now`.
4. `arrival = written + max(secondsToArrival, 0)`.

A station code the app does not know, and a message with no sign or no seconds, are skipped; the rest still count.

Examples (`LiveFeedAgeTests`, now = 7:00:00):

| Message | Arrival |
|---|---|
| 120 s, written 30 s ago | 7:01:30 |
| 120 s, written 10 minutes ago | left out (the feed still counts as having answered) |
| 120 s, written 10 minutes in the future | 7:02:00 |
| 120 s, no stamp | 7:02:00 |
| Stamp `2026-11-24T07:00:00.123456-05:00` | reads as 7:00:00 |

Also `RealtimeFeedTests.aTrainAlreadyDueArrivesNowNotInThePast` (negative seconds count as zero).

## Marks on a train

| Mark | Rule | Drawn as (see [Trains](../app/trains.md#train-rows)) |
|---|---|---|
| Live | `isLive` | A dot: green on time, yellow when late |
| Late | `isLate` (live and 2 minutes or more behind `scheduled`) | The schedule's time struck through beside or above the live time in yellow |
| Left | Row `isPast`: not live and `time <= now − 60 s` | The row at 45% |
| Scheduled on a line that is not running | The line's status is set (below) and the train is not live | The row at 45% |

`TrainRowWords.isDimmed(isPast, dimsScheduled, isLive)` = `isPast or (dimsScheduled and not isLive)`. Test: `TrainRowWordsTests.aRowIsGreyedWhenGoneOrScheduledOnALineThatIsNotRunning`.

**The struck-through time** for any stop of a late train (`TrainStops.scheduled(time, lateBy)`): `time − lateBy` when `lateBy > 0`, otherwise none. Every later stop of a late train is moved by the same amount, because a live train's stop times are its live departure plus the schedule's ride. Test: `TrainStopsTests.theScheduleTimeIsStruckOnlyForALateTrain` (7:12 with 180 s gives 7:09), `TrainRowWordsTests.aLateTrainsScheduleTimeIsItsOwnLessTheDelay`.

### A line's status on the Trains tab

`TrainsBoard.status(of:origin:arrivals:issues:quiet:now:)`. Inputs: the target showing, the live arrivals, the open unmuted issues relevant to this station and target, the set of "quiet" targets, `now`.

1. No target: no status.
2. `hasLive` = some arrival at the origin with `arrival > now − 30 s` whose head sign serves the target.
3. `suspended` = some issue of kind suspension whose `affectedLines` include a line containing both origin and target.
4. `suspended and not hasLive`: **suspended**.
5. Otherwise, the target is in `quiet`: **noLive**. Otherwise none.

The quiet set is the "no live trains" inference ([Rules: issues](rules-issues.md#no-live-trains-inferred); the full write-up is in [Data](data.md#two-signals-that-a-line-is-not-running)). On the Trains tab it is worked out only from a look that the live feed answered and that lists at least one train (`TrainsBoard.saysQuiet`), with the scheduled departures being the next 6 from `now`; a first sighting is written down only when this app made the look itself (`isFresh`).

Examples (`TrainsBoardTests.aLineIsSuspendedOnlyWhileNoLiveTrainSaysOtherwise`), origin Journal Square, a suspension on JSQ-33:

| Case | Status |
|---|---|
| Target 33rd, no live trains | suspended |
| Target WTC | none |
| A delay (not a suspension) on JSQ-33 | none |
| A live 33rd train in 4 minutes | none |
| A live 33rd train due 29 s ago | none |
| A live 33rd train due 31 s ago | suspended |
| A live 33rd train at Newport | suspended |
| A live WTC train | suspended |
| No issue, 33rd in the quiet set | noLive |
| Suspension, 33rd quiet, no live train | suspended |
| Suspension, 33rd quiet, a live train | noLive |

## Waits

### On a destination tab

`TrainsBoard.nextTrains`, `tabWait`; `TrainList.waitText`.

The next train to each destination is the first train of a plan built with limit 1 and the live arrivals applied: the first train with `time > now − 60 s`, live where the feed has it. Today's learned day type is applied to the schedule first.

| Seconds until the train | Text | Tone |
|---|---|---|
| no train | `"No trains"` | none (grey) |
| under 60 (including a train up to 60 s gone) | `"Now"` | on time (green), or late (yellow) when the train `isLate` |
| 60 to 3,599 | `"<floor(seconds/60)> min"` | same |
| 3,600 or more | the clock time with AM or PM, `"9:15 AM"` | same |

Examples (`TrainListTests.waitOnATabIsNowThenMinutesThenTheClock`, `TrainsBoardTests.aTabReadsTheWaitAndItsTone`, `theNextTrainOfEachLineIsLiveWhereTheFeedHasIt`, `aDayLearnedToRunAnotherScheduleChangesTheNextTrain`): 40 s gives `"Now"`; 4 min 30 s gives `"4 min"`; 59 min gives `"59 min"`; 9:15 from 7:01 gives `"9:15 AM"`; a live train 4 minutes behind and 8 minutes away gives `"8 min"`, late; a live train 1 minute behind is on time.

### In a row

`TrainList.waitChip(until:now:)`, counted from the list's `now`. Used by the Countdown and Cards looks. A past row has none.

| Seconds until the train | Text |
|---|---|
| under −60 | none |
| −60 up to 59 | `"Now"` |
| 60 to 3,599 | `"in <floor(seconds/60)> min"` |
| 3,600 or more | none (the clock time says it) |

Test: `TrainsLookTests.theWaitIsSaidForAnHourAndNotForATrainThatHasLeft`. The chip is green, or yellow when the train is late.

### Other small formats

| Function | Rule | Examples |
|---|---|---|
| `CompactTimes.clock` | 12-hour, no leading zero on the hour, two-digit minutes, New York time | `"7:05"`, `"12:00"` |
| `CompactTimes.clockWithPeriod` | The same plus a space and `AM` (hour under 12) or `PM` | `"7:05 AM"` |
| `AppModel.clock` | `clockWithPeriod` when "AM and PM" is on (the default), otherwise `clock` | |
| `TrainList.rideText(minutes)` | none for missing or 0; under 60 `"23 min"`; otherwise `"<h> hr <m> min"` | 23: `"23 min"`; 75: `"1 hr 15 min"` |
| `TrainList.rideMinutes(from, to)` | none when there is no arrival or it is not after the departure; otherwise the minutes, rounded to nearest | |
| `TrainList.trainCount(n)` | `"1 train"`, otherwise `"<n> trains"` | 0: `"0 trains"` |
| `TrainList.sampleTime` | `"10:00 PM"` or `"10:00"`: no time is wider; it sizes the columns | |

Tests: `TrainsLookTests.everyTrainCarriesItsRideAndWhereItEnds`; `ColumnFitTests.noTimeIsWiderThanTheSample`; `CompactTimesTests.clocksUseTwelveHourNewYorkTime`.

## Stops of a train

`ScheduleData.stops(of:from:)`, `terminal`, `runsViaHoboken`, `routeName`, `rideTable`.

The schedule holds typical ride minutes keyed by origin, stop and optionally the stop pattern. `rideMinutes(origin, stop, downstream)` is the figure for exactly this pattern, else the general figure for the pair, else none.

- **Stops:** every station in the train's `downstream` other than the origin that has a ride figure, each with `time + ride`, sorted by that time.
- **Terminal:** the last of them.
- **Runs via Hoboken:** the origin is not Hoboken, the train calls at Hoboken, and its terminal is not Hoboken.
- **Route name:** the terminal's `shortName`, plus `" via Hob"` when it runs via Hoboken; empty when the train has no stops with a ride figure.
- **Ride to the target** (`Row.ride`): the ride figure to the target for this pattern.

For a live train the stops are worked out the same way from its live `time` and its borrowed `downstream`, so every stop moves with the delay.

### The stops sheet

| Piece | Rule |
|---|---|
| Title (`TrainStops.title`) | `"<relativeDay of the train's time> · <origin shortName> to <target shortName>"`, for example `"Today · J Sq to 33rd"` |
| Stepping (`TrainStepper`) | The sheet is given every train of the list (all 22 days) in order. "Earlier" is the train one place before the current one, "later" one place after; each is unavailable at the list's end, and both when the current train is not in the list. A swipe that comes to rest on another train's page shows that train; resting on the same page, or on a page that is no train, changes nothing. A page is known by the train's `time`. |
| Notice (`TrainStops.notice`) | Late: `"Running <delayText> late. Later stops are moved by the same amount."` Otherwise, when it has left: `"This train has left."` Otherwise none. Late comes first. |
| Menu on a stop | `"Favorite <name>"` (symbol `star`) or `"Unfavorite <name>"` (`star.slash`); `"Hide AM and PM"` or `"Show AM and PM"` |

Tests: `TrainStopsTests` (all eight). Example: a train 7 minutes late reads `"Running +7m late. Later stops are moved by the same amount."`

## Slots

`TrainList.slots()`: everything the list draws, top to bottom. Every look draws the same slots. (Until 2026-12-18 the By hour look also had an `hour` heading over each hour's trains, `slots(byHour:)`.)

For each day:

1. A `dayDivider` slot (the day's title and whether it is today), id = the day's `headerID`.
2. When the day has no rows: a `noTrains` slot, id = `headerID + 0.5`, and nothing else.
3. Otherwise, for each row in order:
	- The row's own slot: `trainDivider` or `train`, with the row's id and the row's `lines` ([The colours of a service](#the-colours-of-a-service)).

Ids are strictly increasing through the whole list, and every slot has its own.

`hasSlot(id)`: true for a row's id, a day's heading id and an empty day's note id. `hasRow(id)`: true only for a row's id.

Tests: `TrainsLookTests.slotsAreTheDaysHeadingsNotesAndTrainsInOrder` (slot count = for each day, 1 + max(rows, 1); a `trainDivider` is followed by its train at id + 0.5), `aDayWithNoTrainsSaysSoInASlot`, `everyLookDrawsEveryTrainOfTheList`.

## The columns that fit

`ColumnFit`. Inputs: the list's `columns`, whether the target's column is hidden (`hidesTarget`: the target is in the hidden-columns set), the page width, the look's `margin`, `leading` and `trailing`, and `columnWidth` (76 points, scaled with the text size).

1. `visible` = `columns`, without the last one (the target) when `hidesTarget`.
2. `fit = max(1, floor((width − 2 × margin − leading − trailing) / columnWidth) − 1)`. The "− 1" is the departure column. There is always room for one arrival column, however narrow.
3. `skipped = max(0, count(visible) − fit)`.
4. `shown` = `visible` without its first `skipped` columns. Leading favorites give way; the last column stays.
5. A row's cells, and the column names, are cut the same way (`ColumnFit.shown`).

### The at-least-two-columns rule

The departure column cannot be hidden, and one arrival column must remain. `canHide` = `count(visible) > 1` (`AppModel.canHideColumn`). A tap on a column's name, or "Hide" in a row's menu, that would break this is refused (a shake and an error tap; see [Trains](../app/trains.md#column-names)). From the menu the same test is made on the whole list: `count(columns) − (1 if hidesTarget) > 1`.

Related:

- `TrainList.hiddenColumns(...)`: the columns this list **would** show (built from all favorites, not only the unhidden ones) that are in the hidden set, in column order. These are listed in the "Hidden" line.
- `TrainList.menuColumns(columns, target)`: the columns a row's menu offers to hide or unfavorite: every column but the target's.

Examples (`ColumnFitTests`), columns Grove, Newport, Christopher Street, 33rd, column width 76:

| Case | Result |
|---|---|
| Width 402, Default look: (402 − 32 − 32) / 76 = 4.4, fit 3 | skipped 1; shown Newport, Christopher Street, 33rd |
| Width 1000 | skipped 0 |
| Width 120, or 0 | shown 33rd |
| No columns | shown empty, skipped 0 |
| Width 402, column width 110 / 160 | 2 shown / 1 shown |
| Width 368 (16 × 4 + 76 × 4), Default / Timeline | 3 shown / 2 shown (Timeline's leading is 34) |
| Width 344 (4 × 2 + 16 × 2 + 76 × 4), Plain | 3 shown |
| Target hidden, width 402 | visible and shown Grove, Newport, Christopher Street; skipped 0 |
| One column / two columns with the target hidden | cannot hide |
| Cells `[1, none, 3, 4]`, skipped 1 / target hidden and skipped 1 | `[none, 3, 4]` / `[none, 3]` |
| Favorites Grove, Newport, Harrison to 33rd; hidden set {Harrison} | no hidden columns to list (Harrison is not on the way) |
| Hidden set {33rd, Grove} | Grove, 33rd (column order) |

## Where the list rests

### Finding a row

| Function | Rule |
|---|---|
| `rowID(for: time)` | The id of the first row, of any day and any kind, with `id >= time` (seconds since 1970). When there is none, the last row of the last day. None only for a list with no rows. |
| `day(containing: id)` | The last day whose `headerID <= id`; the first day when there is none or the id is none. |
| `time(of: id)` | The id as an instant. |
| `isAhead(top: id, now)` | False when the id is none. Otherwise `id > rowID(for: now + 90 s)`. The 90 seconds are slack because `now` is refreshed once a minute. |

Tests: `TrainListTests.findingTheRowForATime` (7:01 finds the 7:10 row; 2027-01-01 finds a row of 2026-12-08; a day's heading belongs to that day), `listIsAheadOnlyOncePastTheNextTrain` (not ahead at the next train, three rows earlier, or on an earlier day's heading; ahead six rows on).

### The header's state

`TrainList.header(top:now:)` gives, for the slot at the top of the list: the title of the day containing it, `isAhead`, that day's `ymd`, and that day's note. Before any list has reported, `TrainListHeader.resting(anchor, now)`: the day title of the anchor, not ahead, no note.

When `isAhead` is true the station title gives way to the date ([Trains](../app/trains.md#title-from-journal-square)).

Tests: `TrainListPlaceTests.theHeaderIsTheDayAtTheTopAndWhetherItWasScrolledPast`, `theHeaderBeforeAnyListStandsOnTheAnchorsDay`.

### One anchor for all the lists

`AppModel.listAnchor` is one instant shared by every destination's list, so turning to another destination stays on the same day and hour. It starts at the launch moment.

- When the list on screen stops scrolling, the anchor becomes the time of its top slot.
- When the anchor changes, every list **not** on screen has to move to `rowID(for: anchor)`, without animation. It does so when it comes on screen (its tab is tapped, or a sideways swipe brings it in), not before: a list that cannot be seen is not laid out again (`ListStandby.moved`, `cameOnScreen`; 2026-12-05). Until then it only remembers that it owes a move, however many times the anchor changed.
- A **jump** (`AppModel.jump(to:)`: the calendar, "Back to now", the Trains tab tapped again, a widget tap) sets the anchor and moves every list to it; the list on screen scrolls there ([An animated move](#an-animated-move)), the others take the position when they come on screen.
- "Move to a time" always means: put `rowID(for: time)` at the top of the list, under the pinned column names.

### Staying at the present when the rows change

`TrainList.move(from: old, to: built, top:, anchor:, now:)` is called after every rebuild (each minute, and whenever live arrivals, the open issues, the favorites or the schedule change). It returns the time to move to, or none to stay.

1. No old list (the first build): move to the anchor.
2. The old list was resting at the present (`old.rowID(for: now) == top`): when the new list's `rowID(for: now)` differs from `top`, move to `now`; otherwise stay.
3. Otherwise, when there is a top id and the new list no longer has that row: move to the instant the old id stood for, which lands on the row now standing where it was.
4. Otherwise stay.

Why: live times replace rows. The row a resting list stood on can vanish or a train can appear before it; without this the next train could end up above the top of the list and the header would say the list had been scrolled past it.

Tests: `TrainListPlaceTests.theFirstListGoesToWhereTheOthersStand`, `aListRestingAtThePresentFollowsThePresent` (a live train 3 minutes after the top row: move to now), `aListScrolledAwayStaysUnlessItsTopRowHasGone`; `RestingListTests.liveTimesCanTakeAwayTheRowTheListRestsOn` (at 7:58 the top row is the 8:00; with the 8:00 live at 8:04 that row is gone, the present is the 8:04 row, and the row after it would count as ahead).

### Back to now

`BackToTop` (`DesignSystem/UI/BackToTop/BackToTop.swift`), `ListFrame.backToTop(home:in:)`. (2026-12-06) Its answer shows "Now", the tab bar's trailing accessory (2026-12-13; until then a floating "Back to now" button); where an accessory stands is the [tab bar's rule](components.md#tab-bar-accessories).

The rule is general: a list has a **home** (the content it rests at) and a **room** (the scroll view's height less everything that lies over it).

| Input | Meaning | On the Trains tab |
|---|---|---|
| `distance` | how far the list has moved from home, in points: positive scrolled on past it, negative scrolled back before it | `window.top − place(top: home)`, where `home` is the child with `rowID(for: now)` |
| `room` | the scroll view's height less its top cover and its bottom cover | height − (header, banner, column names) − tab bar |
| `homeHeight` | the home's own height; 0 when home is the top of the content | one row |
| `itemHeight` | one item's height, or none for content without rows | one row of the look at the text size in use |

- `threshold` = `min(6 × itemHeight, 3/5 × room)`; without an item height, `3/5 × room`.
- `homeIsInView`: with `top = −distance`, true when `top < room − 0.5` and (`top + homeHeight > 0.5`, or for a home of no height `top > −0.5`).
- `isShown` = `room > 0` and not `homeIsInView` and `|distance| >= threshold − 0.5`.

Nothing is remembered between answers: the same place gives the same answer however the list came to it. The tab bar lies over the Trains lists without being an inset of their scroll views, so its height is handed to the list apart (`ListWindow.bottomCover`) and the larger of it and the bottom inset is taken.

Examples (`BackToTopTests`): rows of 44 in a room of 500: threshold 264; not shown at 263, shown at 263.5 and on; scrolled back, not shown at −499, shown at −499.5 (the home has left the room). Rows of 72: threshold 300 (three fifths of 500, under six rows). A plain scroll view 874 high with 234 covered: room 640, shown from 384 on; with a 300-point keyboard up, from 204. Every look at two text sizes, both ways: `inEveryLookAndTextSizeItComesAtItsOwnDistanceBothWays`. Five rows on is hidden in Default and Timeline and shown in Cards: `aChangeOfLookWhileScrolledAsksAgainWithTheNewRows`. A jump of a day or more: `aJumpToAnotherDayCountsLikeAScroll`. On the hosted list itself: `TrainLookCostTests.theWayBackIsOfferedAtItsDistanceAndTakenAwayInsideIt`.

### An animated move

`ScrollRun`, `ScrollRunner` (`DesignSystem/UI/BackToTop/ScrollRun.swift`); `ListFrame.runUp`, `rows(scrollingFrom:toTop:)`.

- The list is put at a place each frame: `place(elapsed) = from + (to − from) × (1 − (1 − elapsed/duration)³)`, and exactly `to` once `elapsed >= duration`.
- `duration` = 0.25 s + 0.25 s × `min(1, distance / (2 × room))`.
- Further than two screens (`ListFrame.longestRun`) from where it stands, the run starts two screens short of the end, on the side the list comes from, and the list is put there at once. Everything between the start of the run and its end is drawn for the whole of the way.
- A finger on the list ends the run where it is.

Tests: `ScrollRunTests` (duration 0.375 s for one room of two; seven eighths of the way at half the time; the runner's last place is the end), `ListPlaceTests.aLongAnimatedMoveStartsTwoScreensShortOnTheSideItComesFrom`, `everythingBetweenIsDrawnForAShortMoveAndOnlyTheEndsOfALongOne`, `TrainLookCostTests.aLongAnimatedMoveArrivesAndNeverDrawsTheListByTheThousand`.

## The list's place, by distance

`ListFrame`, `ListAim`, `ListMove`, `ListPlace`, `ListSettle`, `ListStandby` (`Data/TrainListFrame.swift`); `ListWindow.top`, `keepingTop`. (2026-12-05)

A list has about 2,260 slots. Drawing them all, or asking a lazy list to stand at one by its id, cost a third of a second and more each time ([Trains](../app/trains.md#what-a-change-of-look-costs)). So only the slots near where the list stands are drawn, and the list is put in its place by arithmetic. A port needs the same arithmetic wherever its list is not virtualised for it, and the same rules for where the list rests in any case.

**The frame.** `count` slots, each `rowHeight` high: the look's height times the text size's scale, rounded (`TrainsLook.rowHeight(scale:)`). A day's heading, an hour's heading, a `trainDivider` and a train are each one slot of that height; the 8-point gap between cards is inside it.

| Asked | Answer |
|---|---|
| The list's height | `count × rowHeight` |
| Where slot `i` begins | `i × rowHeight` |
| The slot at distance `y` | `floor(y / rowHeight)`, held to `0 … count − 1` |
| The list's free top (`ListWindow.top`) | `offset + topInset`: how far down the list the line right under the header and the column names lies |
| The slot that leads the list | the slot at `top + 0.5` (half a point for pixel rounding) |
| The part of it scrolled past | `top − i × rowHeight`, held to `0 … rowHeight` |
| Where the free top goes for slot `i` to lead, `part` of it scrolled past | `i × rowHeight + part`, but never more than `height − (window height − topInset − bottomInset)`: near its end the list stops where it has no more to show. Before the window's height is known, nothing is held back |

**What is drawn.** With the window at `offset` and `height` (1,000 points until the scroll view has said its own): the slots from the one at `offset` to the one at `offset + height`, widened by a margin of `ceil(50 / rowHeight)` slots at each end, then out to whole blocks of 4 (`ListFrame.rows(around:)`, `step`, `marginHeight`; 600 and 20 until 2026-12-15). The list is handed to the screen as pieces, top to bottom: room for the slots not drawn, then each block of 4 as a piece of its own, then room again (`ListFrame.pieces`). The pieces always add up to the list's height. A block is the same piece for as long as it is drawn (its id is its number, `i / 4`), so blocks that stay are not touched when others come and go.

**A block lays out all of its slots at once, never lazily** (decided 2026-12-15): each block is a plain stack of its 4 slots, not a lazy stack, and the margin is small, so few more slots are made than a lazy stack made. With each block a lazy stack of its own, a block leaving the top of what is drawn as the list scrolled on made the scroll view put the list back by the margin and one slot (15 slots of 44 points, 12 of 57), on its side only: the owner's jump past today's last trains (recorded 2026-12-15). A port whose list is not virtualised for it keeps the blocks plain, or keeps any lazy container whose children come and go away from the scroll view's own anchoring. Test: `TrainLookCostTests.steppingOnOnItsSideNeverFallsBackWhenABlockLeavesTheTop`.

Examples (`ListFrameTests`), 2,260 slots of 44 points: the slots drawn change between 49 and 101 times in 200 rows scrolled, never with every row (9 to 21 with blocks of 20); drawing 760 to 840 gives room of 33,440 points, blocks 190 to 209, room of 62,480 points; two far-apart runs give room above, between and below.

**What VoiceOver hears** (decided 2026-12-20, the owner: "VoiceOver should only say the currently visible trains, not including the items behind the header"). Of the slots drawn, only those with at least half their height in the room between the header (with the column names) and the tab bar are in the accessibility tree: slot `i` is heard when its middle, `(i + ½) × rowHeight`, lies between `top` and `offset + height − max(bottomInset, bottomCover)` (`ListFrame.heard(in:)`). Before the window's height is known every slot is heard. A list that is not the one on screen (another destination's, kept drawn beside it) is heard nowhere. Each block is told its own part (`ListFrame.heard(_:in:)`); a block wholly out of the room is told an empty part at its own start whichever side it lies on, so it is not drawn again for passing from one side to the other. The slots themselves are not drawn again: the hiding is laid over each one, and what is heard is read where a change of it draws the blocks again (in SwiftUI, the body, not only a `ForEach`'s closure). Example (`ListFrameTests.voiceOverHearsOnlyTheChildrenSeenBetweenTheHeaderAndTheTabBar`), slots of 44, a window 874 high with 208 over it and 34 under it, its free top at 45,000: slots 1,023 to 1,036 are heard (slot 1,022, from 44,968 to 45,012, has its middle under the column names); with a tab bar covering 90 at the bottom, 1,023 to 1,035.

**Putting the list somewhere** (`ListSettle.after`). What the list was last put in place for is remembered as `ListPlace`: the list's version, the look, the row height and the last move asked for. When that changes:

| What changed | What the list does |
|---|---|
| Never drawn before | goes to the move's slot, or the slot that led it; never animated |
| A move was asked for (`ListMove`, whatever else changed) | goes to the move's slot, animated if the move says so |
| The look or the row height (text size), or the list was still on its way | is put again at the slot that led it, at that slot's top |
| Only the rows (live times arrived) | when the slot that led it is now another number, it is put back at that slot with the same part scrolled past, so nothing is seen to move; otherwise nothing |
| Nothing | nothing |

A slot is found by its id by halving (`TrainList.index(of:in:)`; the ids are in order). An id the list no longer draws, such as an hour's heading in a look without them, gives the first slot after it; past the end, the last.

**Until it is there** (`ListAim.step`). The scroll view is asked to go, and what it then says about where it stands is compared with what was asked (to one point). There: the list is its own again. Not there and being carried by its own animation: what it passes is drawn. Not there and still: asked again, four times at most. Not there and moved by anything else (a finger, an accessibility scroll): the move is given up. While a move is pending, the slot that leads the list is **not** read from where it stands: a look change reports the old offset against the new heights first, and reading it would name the wrong train.

**An animated move draws both ends**: the slots where the list stands and the slots where it is going, with room between.

**A banner that comes or goes** changes what lies over the list (`topInset`). At rest, the same train stays right under the column names: if the free top moved, it is put back (`ListWindow.keepingTop`).

**The scroll view counting the header as its inset is not the header moving** (decided 2026-12-24). A list's first reports leave the header's room out of both its top inset and its height: on a 956-point phone with one banner, inset 0 and height 649.33, where the header's 306.67 points are already kept clear on screen. At some later layout, usually the first touch, the scroll view counts them in: inset 306.67, height 956, the offset 306.67 less, the free top the same. Nothing moved on screen. Until 2026-12-24 that read as the header growing, and the list was put back where the old report said, which cancelled the drag the finger had just begun (the first drag after launch lost its rows; seen as a flaky "Seven rows on it is offered" in `testBackToNowComesSixRowsOnAndGoesInsideThat`). Now the list is put back only when the room between the insets changed too (`ListWindow.rowRoom`): a header that grows takes room from the rows; one that is only counted differently does not. Logged in the simulator (the `listAim` category): at the first touch, `seen offset 44088.0->43781.67 height 649.33->956.0 inset 0.0/102.0->306.67/102.0`, then the drag carried on. Test: `TrainListFrameTests.theScrollViewCountingTheHeaderAsItsInsetIsNotTheHeaderGrowing`.

**A list off screen waits** (`ListStandby`). It keeps the look it was last drawn in and takes the tab's look when it comes on screen; a list never drawn takes the look there is. It follows a move of the anchor when it comes on screen, once.

## The date jump

`DateJump`.

- **Range:** from midnight 7 calendar days before today to the last second of the day 14 days after today (midnight 15 days on, minus 1 s). Counted in calendar days, so a week with a clock change is still a week.
- **Landing** (`landing(picked, now, moment)`): a pick on today's date lands on `moment` (the current instant, so the next train); any other day lands on its midnight (its first train).
- **Stay button:** `"Stay on <Mon D>"`, for example `"Stay on Dec 4"`. It closes the calendar without moving (the system calendar does not report a tap on the day it already shows).
- The calendar opens on the day of the anchor. A pick closes it, clears the marked train and jumps. The calendar's "Back to now" jumps to the current instant.

Tests: `DateJumpTests` (range from 2026-11-17 00:00 to the last second of 2026-12-08 when now is 2026-11-24; from 2026-10-27 00:00 when now is 2026-11-03 across the clock change; picks at 00:00 and 23:59 today land on the moment; a pick at 3:30 PM on another day lands on its midnight).

## The marked train

`TrainChoice`, `TrainList.lead`.

### Which train is marked

A mark is (origin, target, id). The id is the train's **key**: its `scheduled` time when it has one, otherwise its own `time`, in seconds since 1970. A live train's own time moves with every look at the feed; its scheduled time does not.

`TrainChoice.after(event, current)`:

| Event | New mark |
|---|---|
| `opened(train, origin, target)` (a row was tapped) | (origin, target, key of train) |
| `stepped(train)` (the sheet's arrows or a swipe) | The current mark with its id set to the train's key; none when nothing was marked |
| `closed` (the sheet closed) | unchanged |
| `destination(target)` (the tab on screen changed) | unchanged when it is the mark's target, otherwise none |
| `station(origin)` | unchanged when it is the mark's origin, otherwise none |
| `wentToDate`, `backToNow` | none |

A mark is drawn only in the list with the same origin and target, on the train whose key equals the id. It is not stored between launches. Tapping the Trains tab again and plain scrolling do not send an event, so they leave it.

Tests: `TrainChoiceTests` (all six). Example: a live train due at 7:05:35 and, a minute later, 7:06:35, both with scheduled time 7:05, have the same key, so the mark survives the new prediction.

### The marked train leads the list while its stops show

`TrainList.lead(chosen)`: the id of the slot of the train whose key is the mark's id; none when there is no mark or the train is not in this list. A live train is found by its key (its scheduled time) and leads by its own row's id (its live time).

It runs on the list on screen each time the stops sheet opens on a train (`opened`) or turns to another (`stepped`); the list then moves so that slot is the first under the column names ([An animated move](#an-animated-move)). Closing the sheet moves nothing. (2026-12-11; until then the list moved only on closing, and only when the marked row was out of view: `ListWindow.shows` and `reveal`, now removed.)

Tests: `TrainListPlaceTests.theMarkedTrainsOwnRowIsTheOneThatLeadsTheList`.

## The colours of a service

`PathLine`, `PathService` (`Data/PathLine.swift`), `ScheduleLine` (`Shared/ScheduleData.swift`). (2026-12-11; a train's own line since 2026-12-12)

The four lines and their colours are in [Tokens](tokens.md#paths-lines): Newark – World Trade Center red `#EF3941`, Hoboken – World Trade Center green `#009E58`, Journal Square – 33rd Street yellow `#FDB827`, Hoboken – 33rd Street blue `#0082C6`. A **service** is one line, or the combined service of nights, weekends and holidays, Journal Square – 33rd Street by way of Hoboken.

`PathService.lines(viewed)`: a plain line gives `[that line]`. The combined service gives `[JSQ-33, HOB-33]`, or `[HOB-33, JSQ-33]` when `viewed` is `HOB-33`: the line being looked at comes first.

A train's service is found in two steps (`PathService.lines(origin, target, terminal, viaHoboken, line)`):

1. **The train's own line, when the schedule has it.** Every departure imported since 2026-12-12 carries the line of the table it was read from ([Data sources](data-sources.md#the-line-of-a-table), [Storage](storage.md#schedulejson)), and `TrainTime.line` brings it to the row. Stored `0` is Newark – World Trade Center, `1` Journal Square – 33rd Street, `2` the combined service, `3` Hoboken – 33rd Street, `4` Hoboken – World Trade Center (`PathService.init(ScheduleLine)`). Nothing else is looked at: not the stops, not where it ends.
2. **Otherwise the older rule, read from the stops** (`PathService.of(origin, terminal, viaHoboken)`): for a schedule stored before 2026-12-12 and not downloaded since, a table the importer did not know, and a live train with no scheduled train within 15 minutes.
	1. `origin == terminal`, or no `terminal` (no stop times): none.
	2. `viaHoboken` (the train calls at Hoboken and carries on, `runsViaHoboken`): the combined service.
	3. Otherwise the lines that have both stops, Journal Square – 33rd Street counted without Hoboken, taken in the order NWK-WTC, JSQ-33, HOB-WTC, HOB-33: the first of them that ends at `terminal`, else the first of them.
	4. None has both, and Journal Square – 33rd Street with Hoboken has: the combined service (Hoboken to Journal Square).
	5. Otherwise none.

On the Trains tab `viewed` is `HOB-33` when the rider is at Hoboken or looking at trains to it, `JSQ-33` otherwise. Each train row and each `trainDivider` carries the result as `lines`; a divider has those of the train after it. The work is done once for each pair of stop pattern and line in a day's list, not once for each train.

With the line stored:

| From, to | The train's stored line | Colours |
|---|---|---|
| Exchange Place to World Trade Center | Newark – World Trade Center / Hoboken – World Trade Center | red / green |
| Christopher Street to 33rd Street | Journal Square – 33rd Street / Hoboken – 33rd Street / combined | yellow / blue / yellow, blue |
| Hoboken to 33rd Street | Hoboken – 33rd Street / combined | blue / blue, yellow |
| Journal Square to 33rd Street | Journal Square – 33rd Street / combined | yellow / yellow, blue |

Without it (the older rule):

| From | Train ends at | Via Hoboken | Colours |
|---|---|---|---|
| Journal Square | 33rd Street | no | yellow |
| Journal Square | 33rd Street | yes | yellow, blue |
| 33rd Street, list to Hoboken | Journal Square | yes | blue, yellow |
| Hoboken | Journal Square | – | blue, yellow |
| Grove Street | Journal Square / Newark | no | yellow / red |
| Newport | World Trade Center | no | green |
| Exchange Place | World Trade Center | no | red (it may be a green train: the stops cannot tell) |
| Christopher Street | 33rd Street | no | yellow (it may be a blue train, or at night the combined service's) |
| Hoboken | 33rd Street | no | blue (at night it is the combined service's train) |

The last three rows are wrong for some trains, and that is why the line is stored. An install that updates keeps them until its next schedule download, which since 2026-12-18 the app makes at once, the first time it comes to the foreground, once a phone ([When the schedule is downloaded](data-sources.md#when-the-schedule-is-downloaded); `LineDownload`).

**Where else the line is used.** The stops sheet marks a stop "Suspended" when the train's line is suspended (`TrainStops.rows`, `IssueMatcher.lines(from:to:of:)`): the train's own line when it is stored and runs between the two stations (the combined service counts as `JSQ-33`), otherwise every line that runs between them, as before. So with `JSQ-33` suspended, a Hoboken – 33rd Street train from Christopher Street has no mark on its stops and a Journal Square train has one on each. The banner, the tab's "Suspended" and the widgets' signs ask about the trip, not one train (`IssueEffect.answer(from:to:)`), and are unchanged. The widgets draw no line colour.

Tests: `ScheduleLineTests` (`aRecordedLineIsItsService`, `theRecordedLineDecidesTheColourAndTheStopsDoWithoutIt`, `theTrainsTabDrawsEachTrainInItsOwnLinesColours`, `aScheduleStoredWithoutLinesStillReadsAndKeepsTheOldColours`, `anIssueIsReadAgainstTheTrainsOwnLineWhenItIsKnown`, `aSuspendedLineDoesNotMarkTheStopsOfAnotherLinesTrain`); `PathLineTests` (`aTrainsServiceIsReadFromWhereItIsBoardedAndWhereItEnds`, `aPlainLineIsOneColourAndTheCombinedServiceTwoWithTheLineLookedAtFirst`, `onTheTrainsTabTheLineLookedAtComesFirst`, `aTrainDividerCarriesBothColoursWhereTrainsStartRunningViaHobokenAndOneWhereTheyStop`, `everyDayBeginsWithADayDividerInEveryLook`).

## The looks

`TrainsLook`. The choice is stored under the key `trainsLook` as the raw value; an unknown or missing value is the default look, `plain` (`TrainsLook.defaultLook`). Restore defaults returns to `plain`. **Renamed 2026-12-13** (the owner: "make Plain the default look and rename the current plain to something else"): `plain` is now named "Default" and is the default. **Four kept on 2026-12-18** (the owner): Default, Timeline, Countdown (a "maybe", still under consideration) and Cards. Grouped (`standard`), Compact (`compact`) and By hour (`hourly`) were removed; a stored `standard`, `compact` or `hourly` is a value this build does not know, so it reads as `plain`. In the menu the default comes first.

| Raw value | Name | Detail in the menu | Row height | On one card | Page margin | Leading | Late times on one line | Dividers |
|---|---|---|---|---|---|---|---|---|
| `plain` | Default | no card | 44 | no | 4 | 16 | no | yes |
| `timeline` | Timeline | rail and dots | 44 | yes | 16 | 34 | no | yes |
| `countdown` | Countdown | big times | 60 | yes | 16 | 16 | no | yes |
| `cards` | Cards | one per train | 72 | no | 16 | 16 | yes | no |

`trailing` is 16 in every look. **Row height** is before the text size scales it: `rowHeight(scale) = round(rowHeight × scale / 100)`, where `scale` is 100 at the default text size and grows with it (on iOS, the body style's scaling). Every child of the list (train, day heading, route note, "no trains" note) has this one height.

**A new date ends the card** in every look with a card (Timeline, Countdown; `endsSectionAtNewDay`; decided 2026-12-13, the owner: "if it's a new date … end the section so it is obvious that it is a new date"): the child just before a `dayDivider` carries the card's rounded bottom corners and no hairline under it, the `dayDivider` stands on the page's colour between two cards, and the child just after it carries the next card's rounded top corners (`TrainsLook.sectionEdges(isDayHeading:)`). **No row changes height**: the day's heading keeps its one height, and the gap between the cards is that row. The default (no card) keeps its divider; Cards are a card each already. Example (`TrainsLookTests.aNewDateEndsTheCardInEveryLookWithACardAndTheDefaultKeepsItsDivider`): headings at 0 and 3 of six children: a card ends at 2 and starts at 1 and 4.

Examples (`TrainListPlaceTests.aRowGrowsWithTheTextAndIsAWholeNumberOfPoints`): Default at 100: 44; at 135: 59 (59.4 rounds down); Countdown at 100: 60; at 115: 69; Cards at 200: 144.

### What each slot shows, by look

Every look shows, for a train: the departure time under the origin's column name, then one cell per shown column (the arrival time, or an em dash `—` where the train does not call), the last cell against the right edge; the live dot; the late marking; the dimming; the mark. What differs:

| Look | A train's row | Extra |
|---|---|---|
| Default (`plain`) | One line of times, body size semibold. A late time has the schedule's time struck through above it (smaller, grey) and the live time under it in yellow. Live dot in the left margin, centred in the 16-point leading. | No card behind the rows; the marked row is a rounded shape (radius 10); |
| Timeline | As Default, 34 points in from the edge, on a card a day. | A vertical rail 17 points from the row's leading edge, behind every train row and `trainDivider` (not behind a `dayDivider` or an empty day's note), in the colours of the slot's `lines`. Each slot's rail is two halves, from its top to its middle and from its middle to its bottom (`TimelineRail.rails`): a half is drawn only where the slot next to it on that side is a train or a `trainDivider`, so a day's rail starts at its first train's dot and stops at its last; a `trainDivider`'s upper half is in the colours of the slot before it, so the service before a note runs down to the note's line (2026-12-14; tests: `TimelineRailTests`). Widths: one colour 3 points wide, or two strips side by side, 4 points in all, for the combined service (grey when the service is not known). A train's dot on the rail (`TrainRowWords.railMark`): live: filled green or yellow, 12 points (this is the live dot; none in the margin); left: grey, 8 points; to come: a 13-point ring in the line's colour, its left half in the first colour and its right half in the second for the combined service. Live wins over left. |
| Countdown | Departure at title-2 size, bold, yellow when late. Under it, one small line: when late, the schedule's time struck through; then the wait chip when there is one; with no wait and not late, `"To <route>"` (a single space when the route has no name). Under each arrival: when late, the schedule's arrival struck through; otherwise the ride from the departure to that arrival (`"23 min"`, a single space when there is none). | |
| Cards | A card per train (radius 16, 8 points between cards). First line: the times on one line at body size: a late time has the struck schedule time **before** the live one, running over into the room beside the column. Second line: the detail at the left and the wait chip at the right. | Detail (`TrainRowContext.cardDetail`): the parts that apply, joined by `" · "`: `"To <route>"` when the route has a name; `"<rideText> ride"` when there is a ride over 0; `"<delayText> late"` when late. The marked card has the brand colour at 20% and a 1.5-point outline at 70%. |

Tests: `TrainsLookTests.fourLooksWithTheirNamesDefaultFirst`, `aRiderOnALookRemovedOn20261218GetsTheDefault`, `theDefaultDropsTheCardThatTimelineAndCountdownKeep`, `aNewDateEndsTheCardInEveryLookWithACardAndTheDefaultKeepsItsDivider`, `StoredState` "The chosen look, stored" (`theLookIsRememberedAndRestoreDefaultsReturnsToDefault`, `aLookThisBuildDoesNotKnowIsTheDefault`); `TrainRowWordsTests.theCardsSecondLineJoinsWhatThereIsToSay` (`"To 33rd · 23 min ride"`; `"To 33rd via Hob · 23 min ride · +3m late"`; ride 0 and late: `"+3m late"`; ride 75: `"1 hr 15 min ride"`), `underTheLargeDepartureIsTheRouteUnlessThereIsAWaitOrADelay`, `underAnArrivalIsTheRideThere`, `theRailsDotSaysLiveGoneOrToCome`, `aColumnsNameAndPlaceComeFromTheContext`.

### Words every look shares

| What | Text | Source |
|---|---|---|
| `trainDivider` | `"From here: to <route>"`; spoken `"From here, trains run to <route>"` | `TrainRowWords.routeNote` |
| Empty day | `"No trains to <target name> on this day."` | `TrainRows` |
| A row, spoken | `"Departs <clock with period>"` (or `"Departed ..."` for a past row); then `", live"` or `", live, <n> minutes late"`; then for each column the train calls at, `", <station name> <clock with period>"`. All of the list's columns are read, including ones that do not fit on screen. | `TrainRowWords.spoken` |
| Report a wrong time | Subject `"<app name>: wrong time, <origin name> to <target name>"`. Details: `"Train: <Tue, Nov 24, 2026> <7:10 AM> from <origin name> to <target name>"` plus `" (live time)"` for a live train; `"Schedule: <the schedule's version text, or unknown>"`. The email body starts `"What was wrong:"`. | `TrainRowWords.report` |

Tests: `TrainRowWordsTests.voiceOverReadsTheDepartureThenEachStopItCallsAt` (`"Departs 7:10 AM, 33rd Street 7:33 AM"`; `"Departs 7:13 AM, live, 3 minutes late, Newport 7:21 AM"`), `theRouteNoteReadsAndSpeaks`, `aReportSaysWhichTrainAndWhichSchedule`.

## Not verified

- **Not verified:** the exact pixel position at which a list comes to rest relative to the 14-point fade. The code asks the scroll view to put a slot's top at the top of its inset area (under the header and the pinned column names); the first row at rest therefore begins inside the fade, which `ListWindow` counts as not in view. This was read from code, not measured on a device.
- **Not verified:** whether two issues of equal relevance keep their relative order in the banner list on every platform (see [Rules: issues](rules-issues.md#banners-on-the-trains-tab)); this page's rules do not depend on it.
- The thresholds above (2, 3, 10, 15, 30, 90 minutes; 60 and 30 seconds) are the code's. None has been checked with PATH; the 3 minutes either side comes from the note on PATH's schedule page that trains may leave up to three minutes earlier or later.
