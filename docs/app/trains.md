# Trains

> **Where:** first tab · **Code:** `TrainsView` (`PathGlance/Features/Trains/TrainsView.swift`), `TrainListPage`, `TrainRows`, `TrainColumn` (`TrainListPage.swift`) · data: `TrainListCache` (`Data/TrainList.swift`), `Board` (`Shared/Board.swift`)

## Summary

- The station is the title, with the date under it in the brand colour. Under that, underline tabs for the destinations, each with its next train. Under that, the column names, then the trains, day after day.
- Scrolled on past the next train, the station title leaves and the date takes its place. Back at now or earlier, the title returns.
- The date is always on screen: it is the way to the calendar.
- Swiping sideways turns to the next destination at the same time of the same day.
- Live trains carry a dot: green on time, yellow when late.
- A train row opens its stops; press and hold a row for what else can be done.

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

## Row heights

Every child of the list (a train, a late train with its two lines, a day heading, a route note) is one fixed height that grows with the text size (`rowHeight`). This is not a look choice: the list is lazy, and unequal heights made it jump hours back on the first scroll. (decided 2026-11-27)
