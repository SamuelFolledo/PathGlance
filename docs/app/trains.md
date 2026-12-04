# Trains

> **Where:** first tab · **Code:** `TrainsView` (`PathGlance/Features/Trains/TrainsView.swift`), `TrainListPage`, `TrainColumn`, `TrainTimeText` (`TrainListPage.swift`), `TrainRows` (`TrainRows.swift`), the looks' rows (`TrainLookRows.swift`) · data: `TrainList`, `TrainListCache` (`Data/TrainList.swift`), `TrainsLook` (`Data/TrainsLook.swift`), `TrainChoice`, `ListWindow` (`Data/TrainChoice.swift`), `Board` (`Shared/Board.swift`)

## Summary

- The station is the title, with the date under it in the brand colour. Under that, underline tabs for the destinations, each with its next train. Under that, the column names, then the trains, day after day.
- Scrolled on past the next train, the station title leaves and the date takes its place. Back at now or earlier, the title returns.
- The date is always on screen: it is the way to the calendar.
- Swiping sideways turns to the next destination at the same time of the same day.
- Live trains carry a dot: green on time, yellow when late.
- A train row opens its stops; press and hold a row for what else can be done.
- The train whose stops were opened last stays marked in the list. (2026-12-04)
- A round button at the top right chooses one of seven looks for the list. Every look shows and does the same. (2026-12-04)

## Header (design U7)

Chosen from round six on the design page. (decided 2026-11-25)

### Title: "From Journal Square"

Centered, at every text size, on two lines if it needs them. Tap it for the station list (`StationMenu`), the same list the station button beside the tab bar and Settings open. Each station has a star at its end: tap it to make that station a favorite stop, with its own column of arrival times. The star does not choose the station and does not close the list; "Clear favorite stops" at the bottom appears once there is one. (star decided 2026-11-27) Choosing a station is explained first by the `change-station` guide ([guides](welcome-and-guides.md)). (decided 2026-11-23)

- **Which station is "nearest"** (`LocationService`, `Station.near`): a location fix only names a station when it is under five minutes old, accurate to within 1 km (with Precise Location off the phone reports several km, which cannot tell one Manhattan station from the next), and within 30 km of a station. Otherwise the last station found stays. Far from PATH, Settings says "You are far from PATH. Showing …". The widgets apply the same test to their own fix. (2026-11-30)
- **Leaves on scroll:** once the row at the top of the list is later than the next train, the title goes and the date is drawn at the title's size in its place (`TrainList.isAhead`, `TrainListHeader`). (decided 2026-11-25)
- **Returns:** at the next train, at any earlier train or day, and after "Back to now". (decided 2026-11-25)
- **The header keeps its height** when the title leaves: the date grows to the title's size and sits centered in the room both had (`TrainsView.top`, 2026-12-03). Until then the header grew shorter and the list gained a line. It had to stop: the lists now run under the header, inset by its height, and a height that followed the scrolling fed the scrolling back. See [Glass headers](../shared/ui.md#glass-headers).
- **The trains scroll up under the whole header**, to the top of the screen, and show through its fade, blurred more the higher they go: the station, the date, the tabs, any banner and the column names lie over one fade ([Glass headers](../shared/ui.md#glass-headers)). The column names start 8 points under the last thing in the header (a banner, its dots, or the tabs). (2026-12-03)
- **The card scrolls with its rows** (the owner, 2026-12-03). Its grey and its rounded top are part of the list (`TrainRows`), so under the header the rows are still on their card. Until then the card stood still behind the rows, starting where the header ended, and rows that passed its top edge were left on the page's black. Each page is now the full width of the screen with its own 16-point margins, so the header's fade runs from edge to edge; while a page is turned, the margins of both show between the two cards.
- **A day's heading passing behind the station title** reads much like the date in the header ("Today · Thu, Dec 3", in the brand color). Under the system's effect it showed there as a faint copy of the date; our fade blurs it past reading at that height. `testHeadersLetContentShowThrough` puts one behind the column names and one behind the line tabs and keeps the pictures (`95a-`, `95b-`); it has not been photographed exactly behind the title. (2026-12-03)
- **Live times do not count as scrolling.** When live times arrive, the row the list rests on can be replaced or a train can appear before it. A list resting at the present is put back at the present, and one whose top row is gone takes the row that stands where it was (`TrainListPage`'s build task, `TrainList.hasRow`). Without this the title could vanish at launch, briefly or until the next minute. It showed up as two UI tests failing once the app began reading a look at the feeds already on the phone, which makes live times arrive at once. (fixed 2026-11-30)

### Look button

The round button at the header's top right, where the Widget and Issues tabs have theirs and at the same height (`TrainsView.lookButton`, `trainsLookButton`; the owner, 2026-12-04). It opens the menu of [looks](#looks). Its symbol is `HeaderSymbol.look`, two stacked panes, which the Issues tab's button shares since 2026-12-04: both change how their tab looks. The station title and the date keep clear of it by its width at both sides, so they stay centered; a long station name wraps sooner for it.

### Date

"Today · Wed, Nov 25" with a right chevron, in the brand colour on every day. It names the day at the top of the list and changes as the list scrolls. Tap for the calendar. It is never hidden. (decided 2026-11-25)

- **Calendar:** a month calendar in a small centered card (`AppSheet` style `.popup`). It opens on the day being viewed, which is highlighted; today keeps its own mark. "Stay on \<day\>" beside it closes the calendar without moving, since the system calendar does not report a tap on the day it already shows (2026-11-30). "Back to now" is a full-width button. (decided 2026-11-23)
- **Range:** a week back to two weeks ahead. (decided 2026-11-23)

### Destination tabs

One tab per destination the station has trains to (`BoardRules` in `Shared/Board.swift`; the table is in the repo README). A destination hidden under Settings > Lines preferred has no tab, and the order set there is the order of the tabs, so the line put first is the one the tab opens on. (decided 2026-11-23, order 2026-11-27)

- **Look:** plain text on a hairline, the selected tab underlined in the brand colour (`UnderlineTabs` in `DesignSystem/UI/Tabs`). Not a segmented control and not pills. (decided 2026-11-25)
- **Next train:** under each name, always stacked, scrolled or not: "Now", "4 min", or the clock time once it is an hour or more away; "No trains" when there is none (`TrainList.waitText`). It is green, or yellow when that train is running late, on every tab; an unselected tab keeps the hue, only quieter. It uses the live feed where there is one and is worked out again every minute. (decided 2026-11-25; colour kept on unselected tabs 2026-11-26)
- **Type:** the name is body size and bold, the wait under it is smaller and not bold. Set in `UnderlineTabs`, so every use of the tabs matches. (decided 2026-11-26)

### Banners

Under the tabs, above the column names: one strip per thing worth knowing before you read the times (`IssueBannerStack` in `DesignSystem/UI/Banner`, design IN). (decided 2026-11-26)

- **What shows:** open issues whose kind is not muted and whose text names this station or a line from it to the destination on screen (`IssueMatcher` in `Data/IssueMatch.swift`), the station's own first; then the holiday-schedule note for the day on screen. An issue whose text names neither stays on the Issues tab only.
- **One at a time:** each banner is the full width, with no peek of the next. Swipe sideways for the next or back; dots under them say how many there are.
- **Each banner:** icon, title, PATH's latest words, when they came, and an X.
- **X:** puts that banner away until tomorrow (`AppModel.dismissBanner`), here and in the stops sheet. Restore defaults brings them back.
- **News brings it back.** A closed issue's banner returns the same day when PATH posts another update about it, unless that update only says the issue is over ("final update", "resolved", "service has resumed", "on or close to schedule" and the like; "residual delays" still counts as news). The reading is `BannerRules.saysOver`, a list of phrases guessed from how PATH writes; it will need tuning against real alerts. A delay the app measured itself is re-measured every few minutes, which is not news: closed, it stays closed. (2026-11-29)
- **Tap:** opens the issue's sheet (see [Issues](issues.md)); the holiday note opens a short explanation.
- The same banners, less the holiday note, sit at the top of a train's stops sheet.
- **An old schedule says so.** After the issues and the holiday note comes "Schedule may be out of date" when the schedule on the phone was last checked more than three days ago, or the latest check failed (`AppModel.scheduleWarning`). Until 2026-11-30 a failed check was only said in Settings, so a schedule could go weeks out of date unnoticed. Its X puts it away for the day like any banner.
- **How a day's schedule is learned.** The holiday note comes from `DayTypeLog`, which scores live trains against the three schedules. Since 2026-11-30 the app records what it sees too (before, only a widget did, so a phone without one never learned a holiday); each train counts once however often it is seen; and a day is only decided from at least three looks spread over half an hour, so one disrupted moment cannot switch the day. Last year's answer for a holiday is carried forward only when that year ran something other than its ordinary schedule, and a weekday answer is never put on a Saturday or Sunday. A holiday with nothing to go on still shows the calendar's schedule with the note; whether it should default to a weekend schedule is an open question in [`todos.md`](../todos.md).

### Column names

Plain text above the list card, no pill and no panel (`TrainListPage`), pinned right under the header. When scrolled on, the rows pass under them, blurred by the header's fade, which ends 14 points below the names. (decided 2026-11-25; the fade 2026-12-03) The holiday warning that sat above them is now a banner. (2026-11-26)

- **Tap a name** to hide that stop's column. Hidden names wait in a "Hidden" line above, struck through; tap one to bring its column back. Your own station, the first column, cannot be hidden. The choice is remembered (`hiddenColumns`) and Restore defaults clears it. (decided 2026-11-26)
- **Two columns at least.** One column of times says when a train leaves and nothing about where it gets to. A tap that would hide the last column beside your station is refused: the name shakes and the phone gives its error tap (`AppModel.canHideColumn`, `Shake`). The same goes for "Hide" in a row's press-and-hold menu. (decided 2026-11-27)

- **Columns:** your station, each favorite stop on the way, then the destination. Each column is exactly as wide as the widest time it can hold, and the space left over is shared equally between the columns however many there are (`TrainColumn`). Leading columns that do not fit are left out, which is what happens at large text. (decided 2026-11-23)

## A suspended or quiet line

Proposed 2026-11-30, awaiting the owner. When the line on screen is suspended (an open, unmuted PATH suspension names it and no live train says otherwise) or has no live trains (inferred; see [Widget](widget.md#a-line-that-is-suspended-or-has-no-live-trains)), a strip sits first among the banners: "Suspended" in red or "No live trains" in orange, each saying the times below are the schedule (`TrainsView.statusBanner`, `status(of:)`). Scheduled rows are greyed like trains that have gone; live rows are not (`TrainListPage.dimsScheduled`). The strip can be closed for the day like any banner.

## Train rows

One row per train (`TrainRows`), one section per day; the line where a day ends is in the brand colour for today.

- **Every time is set the same**: semibold, at body size, in the primary color, whichever column it is in (`TrainTimeText.font`; the owner, 2026-12-03). Until then only the first column was, and the arrival columns were grey and regular. The last column sits against the right edge.
- **What still marks a row:** a train that has left, or a scheduled train on a suspended or quiet line, is drawn at 45% (the whole row); a live train has its dot in the left margin, green on time and yellow when late; a late train has the schedule time struck through in grey with the live time under it in yellow. None of that changed on 2026-12-03.
- **Live:** the next train or two per line come from PATH's feed and carry a dot. The dot sits in the row's left margin, level with the middle of the row, so every time lines up with the rows that have none. (dot moved left 2026-11-26) When a train is late, the schedule time is struck through and the live time sits under it in yellow (`TrainTimeText`). See [data](../shared/data.md).
- **Which scheduled train a live one replaces** (`BoardPlan.apply(realtime:)`, since 2026-11-30). Each live train takes the place of one scheduled train: the latest one it could be, from ten minutes before it to three after. Scheduled trains before the first live one go too, since the feed says nothing leaves sooner. Every other scheduled train stays. Before, every scheduled train up to four minutes after the last live one was dropped, which hid real trains wherever two services reach the same stop (Exchange Place to World Trade Center: a live train 18 minutes out hid the ones at 7 and 12). A prediction more than 90 minutes out is ignored, two for the same second are one row, and a message PATH wrote more than three minutes ago is left out (`RealtimeFeed.parse` reads each message's own "lastUpdated").
- **Clock changes.** A scheduled time is the time on the clock in New York, so on the two days a year the clocks change every train is still where the schedule prints it (`PathTime.DayAnchor`). Counted as minutes from midnight, as before 2026-11-30, every train after 2 AM would have been an hour off on those days.
- **A schedule page that is not whole is refused** (`WebTimetableImporter`): besides the older checks, every line must run in both directions on each kind of day (Hoboken to World Trade Center on weekdays only), and no train may take over three hours, which is what a mistyped AM or PM looks like. The schedule already on the phone stays.
- **Tap:** opens the train's stops in a sheet. The arrows, or a sideways swipe, step to the train before or after.
- **Press and hold** (`TrainRowAction`): show every stop; hide a column; remove a favorite stop; show hidden columns; show or hide AM/PM; "Favorite stops", which opens the station list where each stop has its star (it opened a sheet of check rows until 2026-11-30); "Report a wrong time", an email about this train.
- **Back to now:** once scrolled well away from the present, a way back is offered.

## The marked train

`TrainChoice`, `ListWindow` (`Data/TrainChoice.swift`), `TrainListPage.revealChosen` (the owner, 2026-12-04)

- **Tapping a train marks its row**: the brand color at 20% behind the whole row, edge to edge on the card (a rounded shape in Plain, the card itself with a thin outline in Cards). It is the look the tab bar and the station button give the thing picked, so it reads the same in light and dark. VoiceOver says the row is selected.
- **The mark follows the stops sheet.** Its arrows, or a swipe in it, go to the train before or after, and the mark in the list moves with them. The list itself does not move while the sheet is open.
- **When the sheet closes, the marked row is the train it showed last.** The list scrolls only if that row is not in view: under the header, the header's fade (14 points under the column names), the column names or the tab bar, or off screen. It then comes to rest with two rows above it. **In view already, nothing moves at all.**
	- Whether it is in view is arithmetic, not a look at the screen: every child of the list is one height, so a row's place is its number times that height, against where the scroll view says it stands (`ListWindow.shows`, `reveal`; the list is lazy, so a row far away has no frame to ask for).
- **The mark stays until its list is left behind** (`TrainChoice.after`): another train is tapped (the mark moves to it), another destination's tab or page comes on screen, the station changes, a day is picked in the calendar, or "Back to now" is used. Closing the sheet, scrolling, and tapping the Trains tab again leave it. It is not kept between launches.
- **A train is known by the time the schedule gives it** (`TrainChoice.key`), not by its live time, which moves with every look at PATH's feed: kept by that, a mark on a live train was lost a minute after it was made (seen in a UI test, 2026-12-04). A live train nothing in the schedule stands for goes by its own time, and can still lose its mark that way.
- `testTheChosenTrainStaysMarkedAndComesIntoView` walks it and keeps the pictures (`E1-` to `E4-`).

## Looks

`TrainsLook` (`Data/TrainsLook.swift`), `TrainRows`, `TrainsLook.row` (`TrainLookRows.swift`), `AppModel.trainsLook` (the owner, 2026-12-04)

The menu behind the [look button](#look-button) lists seven looks as radio rows; choosing one closes it. The choice is kept (`trainsLook` in the app's preferences) and Restore defaults returns to Default.

| Look (`rawValue`) | What it is | Row height |
|---|---|---|
| **Default** (`standard`) | The list as it has always been: rows on one grey card | 44 |
| **Plain** (`plain`) | The same rows straight on the page: no card, 4 points from the screen's edge, the marked row a rounded shape | 44 |
| **Timeline** (`timeline`) | A rail down the left with a dot for each train: a brand ring for one to come, grey for one that has left, and the live dot, green or yellow, sits on the rail | 44 |
| **Countdown** (`countdown`) | The departure large (title 2), with "in 4 min" under it for the next hour and where the train ends after that; under each arrival, how long the ride there takes | 60 |
| **Compact** (`compact`) | Smaller text in rows of 30 points: about half as many trains again on a screen | 30 |
| **By hour** (`hourly`) | A heading for each hour, "9 AM", with how many trains it has | 44 |
| **Cards** (`cards`) | A card for each train: its times, then "To 33rd · 23 min ride" and the minutes left at the right | 72 |

- **Every look keeps everything.** The header, the banners, the pinned column names and tapping one to hide a column, both times in every row and every favorite stop's column, the live dot, the struck-through schedule time of a late train, the greyed rows of trains that have left, the "From here" note, a day's heading, Back to now, a tap for the stops, the press-and-hold menu, the header's fade and the marked train are the same code in all seven. A look may add (a wait, a ride, an hour's count) and rearrange; it takes nothing away.
- **A look is one case of `TrainsLook` and one row view.** The list is drawn by one view, `TrainRows`, from `TrainList.slots`: a day's heading, an hour's, a route note or a train. A look says how high a slot is, whether the rows lie on a card, how far the times stand from the edges (the pinned column names use the same numbers, so they stay over their columns), and which view draws a train (`TrainsLook.row`). Three views draw all seven: the line of times (`TrainTimesLine`: Default, Plain, Timeline, Compact, By hour), `CountdownTrainRow` and `CardTrainRow`.
- **What a row shows is worked out once, with the list**, off the main thread: each train's ride to the destination and where it ends (`TrainList.Row.ride`, `route`), the hour headings and their counts (`slots(byHour:)`), and the wait from the moment the list was built for (`TrainList.waitChip`, `now`). No look works anything out for itself.
- **One height for every child, within a look** (see [Row heights](#row-heights)). That is why an hour's heading is as high as a train, and a day's heading in Cards as high as a card.
- **A late train in a look with one line for its times** (Compact, Cards) has the schedule time struck through before the live one, side by side, running over into the room beside the column instead of widening it. Elsewhere it is over the live time, as before.
- **Changing look keeps the list where it is**: the scroll view is laid out afresh at the row it was on.
- **"Wait" is said for an hour.** "Now" under a minute, "in 4 min" up to 59; from an hour on, and for a train that has left, nothing: the clock time says it.
- `testEveryLookOfTheTrainList` goes through all seven, opens a train in each, and keeps a picture of each at rest, with a train marked and scrolled, in dark mode, and at rest and scrolled in light (`F1-` to `F7-`).

### What a change of look costs

The owner saw the app lag once after a change of look and could not make it happen again (2026-12-04). It was looked for and found; **it is not fixed yet.**

- **Where the time goes.** A list is a lazy stack of every train for 22 days, about 2,260 children, told to stand at a child by its id (`TrainRows`, `scrollPosition(id:)`). To stand there the stack lays out every child above it, and it does so each time the list is laid out afresh. A change of look lays every opened list out afresh (`.id(look)`: another look has rows of another height).
- **Measured** (2026-12-04, in the simulator, a Debug build on an Apple silicon Mac, from inside the app; a phone is slower):

	| Where the list stands | Children above | A list's first drawing | A change of look |
	|---|---|---|---|
	| At its very top, a week ago | 1 | 45 ms | 40 to 55 ms |
	| At the present | about 780 | 310 to 340 ms | 260 to 285 ms |
	| Two weeks ahead | about 2,140 | 730 to 750 ms | 600 to 630 ms |

	That is for one list. Each line whose tab has been opened has a list of its own, and a change of look pays for every one of them at once: with three lines opened, about 0.8 s at the present and near 2 s two weeks ahead. **This is the likeliest reason it lagged once and not again:** it takes having opened the other lines' tabs, or having scrolled well ahead, before the change.
- **Turning to another line's tab** pays the same once, the first time that line's list is drawn (310 to 340 ms at the present). After that a turn costs nothing: the list is there.
- **What it is not.** Working out what the list draws (`TrainList.slots`) takes 0.7 ms, 3 ms by the hour; the lists themselves are built off the main thread (65 ms for all 22 days, and every day but today is kept). No animation runs over the rows, and no row is drawn that is not on screen.
- **Tried, and taken back the same day:**
	- Giving each child one fixed view type: 15% quicker, not enough to keep.
	- Giving each child a fixed width and height: no quicker. The stack still makes every child above.
	- **Handing the stack only the children near where the list stands**, with plain room of their height above and below: a change of look fell to 10 to 25 ms wherever the list stood. But a list drawn that way no longer went to its child when first drawn: it stayed at its very top, on empty room. Making it work means carrying the list by distance and not by id, which is how the list keeps its place in every other case (live times arriving, the date jump, the marked train, the other lines following). That could not be tried by touch or by a UI test in this round, so it was not shipped. The trial's code is not kept in the repo; what it was is in [todos](../todos.md#bugs-found-not-fixed).
- **Held where it is** by `TrainLookCostTests`: the list's working-out stays far under a frame, and a first drawing and a change of look at the present stay under about twice what was measured.

## Accessibility

- **The rows of a tab that is not showing are hidden from VoiceOver by the list's own page** (`TrainListPage`, 2026-12-04). All three tabs stay alive under the one showing (`ContentView.page`), which marks the others hidden; that did not reach the train rows, which stayed in the accessibility tree at their places on screen while the Widget or Issues tab showed. Seen in a UI test's element tree, where they are the likely reason a preset card under them counted as not hittable; the build before had the same.

## Row heights

Every child of the list (a train, a late train with its two lines, a day heading, an hour heading, a route note) is one fixed height that grows with the text size (`TrainRows.rowHeight`, from the look's `rowHeight`). This is not a look choice: the list is lazy, and unequal heights made it jump hours back on the first scroll. (decided 2026-11-27)
