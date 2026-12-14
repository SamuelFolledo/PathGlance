# Trains

> **Where:** first tab · **Code:** `TrainsView` (`PathGlance/Features/Trains/TrainsView.swift`), `TrainListPage`, `TrainColumn`, `TrainTimeText` (`TrainListPage.swift`), `TrainRows` (`TrainRows.swift`), `TrainSlotView` and `TrainBlock` (`TrainSlotView.swift`), `ListFrame` (`Data/TrainListFrame.swift`), the looks' rows (`TrainLookRows.swift`) · data: `TrainList`, `TrainListCache` (`Data/TrainList.swift`), `TrainsLook` (`Data/TrainsLook.swift`), `TrainChoice`, `ListWindow` (`Data/TrainChoice.swift`), `Board` (`Shared/Board.swift`) · what the tab decides, away from its views: `TrainsBoard`, `TrainBanners`, `ColumnFit` (`TrainColumns.swift`), `TrainListPlace.swift`, `TrainStops.swift`, `TrainRowContext.swift`, `DateJump.swift` · **Rules:** [Rules: trains](../shared/rules-trains.md) has every rule on this page as a specification with worked examples; [Rules: issues](../shared/rules-issues.md) has the banners'

## Summary

- The station is the title, with the date under it in the brand colour. Under that, underline tabs for the destinations, each with its next train. Under that, the column names, then the trains, day after day.
- Scrolled on past the next train, the station title leaves and the date takes its place. Back at now or earlier, the title returns.
- The date is always on screen: it is the way to the calendar.
- Swiping sideways turns to the next destination at the same time of the same day.
- Live trains carry a dot: green on time, yellow when late.
- A train row opens its stops; press and hold a row for what else can be done.
- The train whose stops were opened last stays marked in the list. (2026-12-04)
- A round button at the top right chooses one of seven looks for the list. Every look shows and does the same. (2026-12-04)
- This page says what is on the screen and what each touch does. The arithmetic behind it (which trains, which is live or late, which columns fit, where the list rests) is in [Rules: trains](../shared/rules-trains.md), and is not repeated here.

## Top to bottom

| # | Piece | What it is | Section |
|---|---|---|---|
| 1 | Station title | "From Journal Square" with a down chevron; opens the station list | [Title](#title-from-journal-square) |
| 2 | Look button | Round button at the top right; opens the menu of looks | [Look button](#look-button) |
| 3 | Date | "Today · Wed, Nov 25" with a right chevron; opens the calendar | [Date](#date) |
| 4 | Destination tabs | One per destination, the wait for its next train under each | [Destination tabs](#destination-tabs) |
| 5 | Banners | One banner at a time, with dots | [Banners](#banners) |
| 6 | "Hidden" line | Only while a column is hidden | [Column names](#column-names) |
| 7 | Column names | Pinned over the list | [Column names](#column-names) |
| 8 | The list | A page per destination, turned sideways; 22 days of trains, scrolled up and down | [Train rows](#train-rows) |
| 9 | Now | The tab bar's trailing accessory, at the page's right side, only when far from the present | [Now](#back-to-now) |
| 10 | Tab bar | The station button and the three tabs, shared by every tab | [UI](../shared/ui.md) |

Pieces 1 to 5 are the header and 6 to 7 the pinned bar: both lie over the list, which scrolls up under them ([Glass headers](../shared/ui.md#glass-headers)). Over the tab: the stops sheet, an issue's sheet, the note sheet, the calendar popup, the station list and the look menu (popovers).

## States

| State | When | What shows |
|---|---|---|
| No schedule, downloading | First launch, or the schedule file is missing, while the download runs | The station title, then centred: a spinner labelled "Downloading the schedule" and a disabled "Download schedule" button |
| No schedule | No schedule and no download running | The station title, then "No schedule yet." in grey and a prominent "Download schedule" button. If the last download failed, its error text in red footnote type between the two |
| Loading a list | A schedule is there but this destination's list has not been built yet | A spinner labelled "Loading trains" filling the page. The header and tabs are already there; the date shows the day of the anchor (`TrainListHeader.resting`) |
| Normal | | Everything in the table above |
| A day with no trains | The day has no train to this destination | Under the day's heading, one row: "No trains to \<destination name\> on this day." |
| No next train | The schedule has no train to a destination in what is left of today or in tomorrow | That tab's wait reads "No trains" in grey |
| End of service, last train of the night | | Nothing special: the list simply runs on into the next day's heading and trains. Overnight trains after midnight are listed under the next calendar day |
| Old schedule | The schedule was last checked over 3 days ago | A banner "Schedule may be out of date": "Last checked Nov 26. PATH may have changed it since." |
| Failed check | The latest schedule download failed and a schedule is on the phone | The same banner: "The latest check failed. Showing the schedule from Nov 26." The list is unchanged |
| Live feed did not answer | | No dots, no late marks: the list is the schedule alone. Nothing says so on this tab |
| Line suspended, or no live trains | See [A suspended or quiet line](#a-suspended-or-quiet-line) | One banner first among the banners; scheduled rows at 45% |
| Scrolled on | The top of the list is past the next train | The station title leaves; the date takes its size |
| Far from now | The next train is out of view and the list stands six rows or three fifths of the visible list from it | "Now" slides in from the right edge, level with the tab bar or above it |

The words of the empty states are in `TrainsView.emptyState` and `TrainListPage`; the banners' in `TrainBanners` and `AppModel.scheduleWarning`.

## Refreshing

- **Every 60 seconds** while the app is open, and at once when the station changes, the tab takes a fresh `now` and one shared look at PATH's two feeds (`SharedFeed.look`, at most 20 seconds old for the app). The waits on the tabs, the lists and the line's status follow.
- **Pull down on a list** does the same and also reads the issue feed (`AppModel.refreshIssues`). The system's own pull-to-refresh spinner shows while it runs.
- A list is rebuilt when its station, destination, favorite columns, schedule, the minute, the live arrivals (their count or the first one's time) or the open issues change (`TrainListPage.BuildKey`).
- **Tapping the Trains tab while it is showing** closes any sheet and the calendar, ends a visit to another station, and jumps the lists to now.

## Header (design U7)

Chosen from round six on the design page. (decided 2026-11-25)

### Title: "From Journal Square"

**With location on, a station picked by hand waits for Save** (the owner, 2026-12-11; `StationPick`, `AppModel.stationDraft`, `chooseStation(_:hasLocation:)`, `saveStation`, `cancelStation`).

- **Without location access nothing changed:** a pick is explained the first time (the `change-station` guide) and stored at once; the widgets follow.
- **With location access** (While Using or Always) a pick from the station menu shows in the app at once, with no guide: the title, the station button, the lists, the Issues tab's "You" and the Widget tab's live previews all read the picked station. The **stored** station, which is what the lock screen widgets read, stays as it was, and **Cancel and Save slide up above the tab bar** on the Trains tab ([the pinned footer](../shared/components.md#pinned-footer); `cancelStation`, `saveStation`), exactly as the Widget tab's do.
	- **Save** stores the pick and the widgets reload. From then on it is a manual station as it always was: **location does not take over again** when the rider moves; the station stays until another is picked or "Nearest to you" is chosen in the menu (which, with location on, is itself a pick that waits for Save).
	- **Cancel** drops the pick: back to the stored station, or the nearest when none is stored.
	- Picking the stored station again leaves nothing to save. A pick that is not saved lives while the app lives: a relaunch and Restore defaults drop it.
	- **The pair shows on the Trains tab only, and a pick that is not saved is let go when the Trains view truly goes away** (the owner, 2026-12-11; `StationPick.Event`, `StationPick.leaves`, `AppModel.stationLeft`): back on Trains the pair is hidden and the last saved From station shows. The rule is a table, fed by explicit events and never by a view appearing:

		| What happens while a pick waits | The pick |
		|---|---|
		| Another main tab comes forward (Issues, Widget) | let go |
		| Another view takes the whole screen | let go (no such view exists today besides the first-load screen; whoever adds one calls `stationLeft(.fullScreenCover)`) |
		| The app is closed and opened again | let go (it was never stored) |
		| A sheet over Trains (a train's stops, an issue, Settings) | kept |
		| An alert or a guide | kept |
		| A menu, the station menu itself included | kept |
		| Another destination tab (33rd, WTC, NWK) | kept |
		| The app goes to the background and returns | kept |
		| A second tap on the Trains tab (the list goes back to now) | kept |

	  The pick is let go at the moment Trains is left, not when it returns, so the other tabs never show a station that is not saved. Whatever becomes of a pick, the app shows the last saved station without it (`StationPick.shown`).
- Seen in the simulator driven from inside the app (`/tmp/pathglance-shots/v13/E-*`); not by touch. The letting go rests on unit tests (`StationPickTests`, `StationDraftModelTests`).

Centered, at every text size, on two lines if it needs them: "From \<station name\>" in bold title-3 type with a small down chevron. VoiceOver: "From Journal Square. Change station" (`StationChoice.buttonLabel`). Tap it for the station list (`StationMenu`), the same list the station button beside the tab bar and Settings open. Each station has a star at its end: tap it to make that station a favorite stop, with its own column of arrival times. The star does not choose the station and does not close the list; "Clear favorite stops" at the bottom appears once there is one. (star decided 2026-11-27) Without location access, choosing a station is explained first by the `change-station` guide ([guides](welcome-and-guides.md)) (decided 2026-11-23); with it, the pick shows at once and waits for Save, with no guide (above, 2026-12-11).

- **The station list, top to bottom** (`StationMenu`, a popover):
	1. "Nearest to you", which depends on location permission: the nearest station as a radio row with "Follows you" beside it; or "Use my location"; or "Turn on location in Settings"; or nothing ([Rules: trains](../shared/rules-trains.md#the-station-lists-nearest-to-you-section)).
	2. "Always from" (with location) or "From" (without): all 13 stations as radio rows in the app's station order, the one in use marked, each with a star at its end.
	3. "Clear favorite stops" in red, only when there is a favorite; it closes the list and asks first.
	- Tapping a station (or the nearest row) closes the list. Without location access it raises the `change-station` guide and the station changes on "Change"; with location access the station shows at once as a pick that waits for Save (`StationMenu`, `AppModel.chooseStation(_:hasLocation:)`).
	- Tapping a star toggles that favorite; the list stays open and the station does not change. VoiceOver: "Add Newport to favorite stops" / "Remove Newport from favorite stops".
- **Which station is in use:** one a widget tap sent the app to, else the chosen one, else the nearest, else Journal Square ([Rules: trains](../shared/rules-trains.md#which-station-is-in-use)).
- **Which station is "nearest"** (`LocationService`, `Station.near`): a location fix only names a station when it is under five minutes old, accurate to within 1 km (with Precise Location off the phone reports several km, which cannot tell one Manhattan station from the next), and within 30 km of a station. Otherwise the last station found stays. Far from PATH, Settings says "You are far from PATH. Showing …". The widgets apply the same test to their own fix. (2026-11-30)
- **Leaves on scroll:** once the row at the top of the list is later than the next train, the title goes and the date is drawn at the title's size in its place (`TrainList.isAhead`, `TrainListHeader`). (decided 2026-11-25)
- **Returns:** at the next train, at any earlier train or day, and after "Back to now". (decided 2026-11-25)
- **The header keeps its height** when the title leaves: the date grows to the title's size and sits centered in the room both had (`TrainsView.top`, 2026-12-03). Until then the header grew shorter and the list gained a line. It had to stop: the lists now run under the header, inset by its height, and a height that followed the scrolling fed the scrolling back. See [Glass headers](../shared/ui.md#glass-headers).
- **The trains scroll up under the whole header**, to the top of the screen, and show through its fade, blurred more the higher they go: the station, the date, the tabs, any banner and the column names lie over one fade ([Glass headers](../shared/ui.md#glass-headers)). The column names start 8 points under the last thing in the header (a banner, its dots, or the tabs). (2026-12-03)
- **The card scrolls with its rows** (the owner, 2026-12-03). Its grey and its rounded top are part of the list (`TrainRows`), so under the header the rows are still on their card. Until then the card stood still behind the rows, starting where the header ended, and rows that passed its top edge were left on the page's black. Each page is now the full width of the screen with its own 16-point margins, so the header's fade runs from edge to edge; while a page is turned, the margins of both show between the two cards.
- **A day's heading passing behind the station title** reads much like the date in the header ("Today · Thu, Dec 3", in the brand color). Under the system's effect it showed there as a faint copy of the date; our fade blurs it past reading at that height. `testHeadersLetContentShowThrough` puts one behind the column names and one behind the line tabs and keeps the pictures (`95a-`, `95b-`); it has not been photographed exactly behind the title. (2026-12-03)
- **Live times do not count as scrolling.** When live times arrive, the row the list rests on can be replaced or a train can appear before it. A list resting at the present is put back at the present, and one whose top row is gone takes the row that stands where it was (`TrainListPage`'s build task, `TrainList.hasRow`). Without this the title could vanish at launch, briefly or until the next minute. It showed up as two UI tests failing once the app began reading a look at the feeds already on the phone, which makes live times arrive at once. (fixed 2026-11-30)

### Look button

The round button at the header's top right, where the Widget and Issues tabs have theirs and at the same height (`TrainsView.lookButton`, `trainsLookButton`; the owner, 2026-12-04). It opens the menu of [looks](#looks). VoiceOver: label "Look of the list", value the look's name. Press and hold for its explanation: title "Look of the list", "Chooses how the trains are drawn: on a card or plain, on a timeline, with large times, in small rows, by the hour, or a card for each train." and "Every look shows the same trains and times and works the same way. Your choice is remembered." Its symbol is `HeaderSymbol.look` (`rectangle.grid.1x2`), two stacked panes, which the Issues tab's button shares since 2026-12-04: both change how their tab looks. The station title and the date keep clear of it by its width at both sides, so they stay centered; a long station name wraps sooner for it.

### Date

"Today · Wed, Nov 25" with a right chevron, in the brand colour on every day. It names the day at the top of the list and changes as the list scrolls ("Today · ", "Tomorrow · " or "Yesterday · " before the date for those three days, the bare date otherwise: `TrainList.dayTitle`). Bold subheadline type under the station; bold title-3 once it stands alone. One line, shrinking to 70% before it cuts. VoiceOver: "\<the date\>. Choose a date". Tap for the calendar. It is never hidden. (decided 2026-11-25)

- **Calendar:** a month calendar in a small centered card (`AppSheet` style `.popup`), titled "Go to date". It opens on the day being viewed, which is highlighted; today keeps its own mark. "Stay on \<day\>" beside it closes the calendar without moving, since the system calendar does not report a tap on the day it already shows (2026-11-30). "Stay on \<day\>" and "Back to now" stand side by side under the calendar and share its width. (decided 2026-11-23; side by side since "Stay on" was added)
- **Range:** a week back to two weeks ahead. (decided 2026-11-23)
- **A pick** closes the calendar and carries every list there: today lands on the next train, any other day on its first train. It also takes the mark off the [marked train](#the-marked-train). "Stay on Dec 4" names the day shown; "Back to now" (symbol `clock.arrow.circlepath`) is the prominent one. The arithmetic is in [Rules: trains](../shared/rules-trains.md#the-date-jump).

### Destination tabs

One tab per destination the station has trains to (`BoardRules` in `Shared/Board.swift`; the table and the steps are in [Rules: trains](../shared/rules-trains.md#lines-and-their-order)). A tab is named by the destination's short label ("33rd", "WTC", "JSQ", "HOB", "NWK"); VoiceOver says the full station name, with the wait as its value. A destination hidden under Settings > Lines preferred has no tab, and the order set there is the order of the tabs, so the line put first is the one the tab opens on. (decided 2026-11-23, order 2026-11-27)

- **Look:** plain text on a hairline, the selected tab underlined in the brand colour (`UnderlineTabs` in `DesignSystem/UI/Tabs`). Not a segmented control and not pills. (decided 2026-11-25)
- **Next train:** under each name, always stacked, scrolled or not: "Now", "4 min", or the clock time once it is an hour or more away; "No trains" in grey when there is none (`TrainsBoard.tabWait`, `TrainList.waitText`). It is green, or yellow when that train is running late (2 minutes or more behind the schedule), on every tab; an unselected tab keeps the hue, only quieter. It uses the live feed where there is one and is worked out again every minute. (decided 2026-11-25; colour kept on unselected tabs 2026-11-26)
- **A suspended line offers no wait** (decided 2026-12-11): its tab reads "Suspended" in the banner's red in place of a count to a train that is not coming (`TrainsBoard.tabWait(next:now:status:)`, the same `status` the banner over its list is made from). Until then the tab still read a green "2 min" over the red banner. "No live trains" is the app's guess and keeps the schedule's wait. The widgets already said the same: the Rectangle "33rd Suspended", the circle "33rd" over "Suspended" under the filled sign, the line above the clock "JSQ → 33rd Suspended" (seen in `/tmp/pathglance-shots/v12/G-suspended-7-*`).
- **One pager of lists for one station** (2026-12-11): the sideways pager under the tabs is told apart by the station alone (`TrainsBoard.pagerID`). At another station it is built anew, standing on the page its tabs underline, at once and with no transition, and the station change itself is not run inside an animation. Until then the old pager was kept and its pages were changed in place inside the animation that slid Cancel and Save up: the new station's lists slid in over the old ones like a second screen being pushed, with two header fades on top of each other, and when the destination stood on was not the first tab the pager could come to rest on a list other than the one underlined (seen in a probe: the tab said NWK, the list was WTC's).
- **Type:** the name is body size and bold, the wait under it is smaller and not bold. Set in `UnderlineTabs`, so every use of the tabs matches. (decided 2026-11-26)
- **Turning:** a tap on a tab slides to its page (`Theme.Motion.page`, 0.35 s) and the underline moves (`Theme.Motion.mark`, 0.25 s). A sideways swipe on the list turns one page; the underline follows the swipe as it happens and the tab's name is emphasised from half-way (2026-12-12, [Components](../shared/components.md#underline-tabs)), while the list counted as the one on screen changes once the swipe has come to rest. Each page comes to rest with its edge at the room's edge, by the system's own paging (`.paging`), with the phone on its side too: a page is exactly the scroll view's width (decided 2026-12-13; from 2026-12-12 pages were aligned by `.viewAligned`, which coasted slowly on its side). The new page stands at the same time of day as the one left ([one anchor for all the lists](../shared/rules-trains.md#one-anchor-for-all-the-lists)). When lines are reordered or hidden in Settings, the page follows the tab that is underlined.

### Banners

Under the tabs, above the column names: one banner per thing worth knowing before you read the times (`IssueBannerStack` in `DesignSystem/UI/Banner`, design IN). (decided 2026-11-26)

- **What shows, in this order** (`TrainBanners.items`): the line's status banner when the line is suspended or has no live trains; open issues whose kind is not muted and whose text names this station or a line from it to the destination on screen (`IssueMatcher` in `Shared/IssueMatch.swift`), the station's own first; the holiday-schedule note for the day on screen; the old-schedule warning. An issue whose text names neither stays on the Issues tab only. Every banner's id, symbol, colour and words are in [Rules: issues](../shared/rules-issues.md#banners-on-the-trains-tab).
- **Which tab an issue's banner is on** (`IssueMatcher.relevance`; 2026-12-11): an issue at **your station** shows on every tab; an issue that names a **line code** shows on the tabs that line runs to; an issue at **a station down the line** shows on the tab whose trains call there, and not on the others (from Journal Square, Newport's single-tracking is on the 33rd tab and not on World Trade Center's). A station named only as a direction ("JSQ-bound track") is not a place: until then PATH's Newport alert read as Journal Square's own and stood on every tab.
- **One banner for one thing** (`TrainBanners.status`, `items`; decided 2026-12-11). A line PATH has suspended is one banner, not two: PATH's issue under the title "Suspended", in red with the stop-sign symbol, PATH's latest words under it and their time, and the X. A tap opens that issue's own sheet; the X puts that issue's banner away, by the issue's rule (news brings it back). Until then the app's red "Suspended" banner and PATH's issue banner about the same suspension both showed. No id shows twice.
	- **One name for one issue, made in one place** (decided 2026-12-11; `TrainBanners.issues`). An issue's banner carries the issue's own title, which is PATH's subject line with "PATHAlert:" and "Update" taken off ("Service Suspended", "Signal Problem", "Station Closed"). The one exception is the banner of the issue behind a line's "Suspended": it is retitled with the status's word, `LineStatus.suspendedText`, by `TrainBanners.status(_:target:day:shown:suspension:)`. The tab and a train's stops sheet now take their banners from the same list, so both read "Suspended"; until then the stops sheet showed the issue's own "Service Suspended". The issue's sheet and its card on the Issues tab keep PATH's title: there it is PATH's alert being read, not the line's status.
	- **A banner's colour and symbol follow the issue's size before its kind** (decided 2026-12-11; `Issue.color`, `Issue.symbolName` in `IssueWords.swift`). A big issue (`Issue.severity`: trains suspended, not running, bypassing, a station closed) is red with the filled warning sign (a suspension keeps its own octagon); a small one keeps its kind's symbol and colour. Until then only the kind was read, and "Station Closed", whose subject names no kind, was a grey megaphone. The Issues tab's entries and the disc at a stop use the same two.
	- Two banners can still be about one thing where the app cannot know they are: PATH opens two alerts (two incident ids) for one event; "No live trains", which is the app's own reading, beside a PATH delay or other issue that is its cause; a delay the app measured itself beside PATH's delay alert for the same line; and a second PATH suspension of the same line beside the one the "Suspended" banner stands for.
- **One at a time:** each banner is the full width, with no peek of the next. Swipe sideways for the next or back; dots under them say how many there are. A banner's fill is as high as its own words, with dots or without: the dots stand under it, outside the fill, in room of their own (6 points and a dot), and that room is kept under a single banner too, so the column names and the list stand at the same height on a destination with one banner and on one with several. The stack is as high as its tallest banner; a shorter one leaves the rest empty. (fixed 2026-12-11: every banner used to be stretched to the tallest of its stack, which read as padding that came with the dots)
- **Each banner:** icon, title (two lines at most), PATH's latest words without the time PATH puts in front (two lines at most), when they came, and an X. The fill is the banner's colour at 14% with a border at 45%, corners of 14. VoiceOver reads the text as one button with the hint "Shows the details"; the X says "Hide until tomorrow"; the dots say "Notice 2 of 3".
- **X:** puts that banner away until tomorrow (`AppModel.dismissBanner`), here and in the stops sheet. Restore defaults brings them back.
- **News brings it back.** A closed issue's banner returns the same day when PATH posts another update about it, unless that update only says the issue is over ("final update", "resolved", "service has resumed", "on or close to schedule" and the like; "residual delays" still counts as news). The reading is `BannerRules.saysOver`, a list of phrases guessed from how PATH writes; it will need tuning against real alerts. A delay the app measured itself is re-measured every few minutes, which is not news: closed, it stays closed. (2026-11-29)
- **Tap:** an issue's banner opens the issue's sheet (see [Issues](issues.md#an-issues-sheet)). Each of the other banners opens a short sheet of its own (`TrainBanners.note`): the banner's words in bold, then what they mean in grey. (2026-12-05; until then all four opened the holiday note's sheet, titled "Holiday schedule".)

	| Banner | The sheet's title | In bold | Under it |
	|---|---|---|---|
	| Suspended, when no issue is known behind it (not expected: the status comes from an issue) | "Suspended" | the banner's second line: "PATH says trains to 33rd Street are not running. The times below are the schedule." | "PATH has posted an issue that says this line is suspended, and its live feed lists no train for it from your station. The schedule's times stay in the list, greyed, so you can see what would be running. This goes when PATH's issue ends or a live train for the line appears. PATH's own words are on the Issues tab." |
	| No live trains | "No live trains" | the banner's second line: "PATH's live feed shows no trains to 33rd Street right now. The times below are the schedule." | "This is the app's reading, not something PATH has said. The schedule has trains due soon, and for four minutes or more PATH's live feed has listed none for this line while it lists other trains at your station. The line may have stopped, or the feed may only be missing them. The schedule's times stay in the list, greyed. This goes as soon as the feed lists a train for the line." |
	| Old schedule | "Schedule may be out of date" | the warning: "Last checked Nov 26. PATH may have changed it since." | "PATH changes its schedule without notice, so the app checks for a new one by itself when it is opened. To check now, open Settings from the Widget tab and choose Update schedule now." |
	| Holiday note | "Holiday schedule" | the note: "Thanksgiving: Weekend schedule" | "PATH runs a different schedule on some holidays and does not always publish which. The app works it out from the live trains on the day and remembers it for next year." |

- **A closed station says "Closed" on the tab** (2026-12-11; `TrainsBoard.tabWait(next:now:status:closure:)`, `IssueEffect.Answer`): when PATH has closed the station you leave from, every destination's tab reads "Closed" in the banner's red and **every row is greyed, the live trains too** (the owner, 2026-12-11; `TrainsBoard.dimsTrains` answers `TrainDim.all`, where a suspended or quiet line greys the scheduled rows only); when it has closed a destination, that destination's tab reads "Closed" and its rows stay. A stop closed on the way changes neither: it shows in the train's stops. → [Rules: issues](../shared/rules-issues.md#what-an-issue-does-and-to-whom)
- **A train's stops sheet** carries the issue banners only: no status banner, no holiday note, no schedule warning (`TrainsView.issueBanners`).
- **The banners' room is today's, whatever day the list is scrolled to** (decided 2026-12-12; `HeaderRoom`, `TrainBanners.isRest`, `TrainsView.bannerSets`). The header reserves the height of the banners it has at rest, with the list at the next train: the issues, the status, the old-schedule warning and **today's** note. Scrolled to a day with a note of its own (or away from a today that has one), the banners showing change, but the lists' inset does not: the banners lie over the reserved room, and the column names and the fade are drawn higher or lower by the difference (`glassHeader(givesBack:)`). Until then the inset followed the banners, the list's first row followed the inset, and the day followed the first row: where a day's banner ended the list was thrown back and the app could hang, upright and on its side (the owner, 2026-12-12: "right when showing the last train for today, it goes back to the now"). Tests: `PageSidesTests.aPartThatFollowsTheScrollingGivesItsRoomBackToWhatIsDrawnAndNeverToTheInset`, `onlyADaysOwnNoteTellsItsBannersFromTheOnesAtRest`.
- **On a phone on its side the banners leave with the station title** (decided 2026-12-12, the owner: "add the same logic to hide/show the from station title on the banner, but only in landscape"; `BannerHiding.withTitleOnACompactPhone`, set by `TrainsView.bannerStack`). On a phone in compact height the banners show while "From Journal Square" shows and go when it gives way to the date (the list scrolled on past the next train, `TrainListHeader.isAhead`); they come back with it, in the same 0.35 s. Upright, on an iPad and in any regular height they stay as before. The header gives the banners' room back to what is drawn: the column names and the fade rise by the banners' height and come down again, while the list's inset, its rows and Back to now's threshold do not move (`HeaderRoom`, above). So with the banners gone, more of the list shows under the shorter header; nothing jumps. It is a parameter of the banner stack that is off unless asked ([Components](../shared/components.md#banners)). Test: `BannerPagingTests.bannersLeaveWithTheTitleOnlyWhereAskedOnAPhoneInCompactHeight`. Seen in pictures; not on a phone.
- **When a banner goes or comes**, the stack changes with `Theme.Motion.content` (0.35 s). After an X the next banner takes its place, or the one before when it was the last.
- **An old schedule says so.** After the issues and the holiday note comes "Schedule may be out of date" when the schedule on the phone was last checked more than three days ago, or the latest check failed (`AppModel.scheduleWarning`). Until 2026-11-30 a failed check was only said in Settings, so a schedule could go weeks out of date unnoticed. Its X puts it away for the day like any banner.
- **How a day's schedule is learned.** The holiday note comes from `DayTypeLog`, which scores live trains against the three schedules. Since 2026-11-30 the app records what it sees too (before, only a widget did, so a phone without one never learned a holiday); each train counts once however often it is seen; and a day is only decided from at least three looks spread over half an hour, so one disrupted moment cannot switch the day. Last year's answer for a holiday is carried forward only when that year ran something other than its ordinary schedule, and a weekday answer is never put on a Saturday or Sunday. A holiday with nothing to go on still shows the calendar's schedule with the note; whether it should default to a weekend schedule is an open question in [`todos.md`](../todos.md).

### Column names

Plain text above the list card, no pill and no panel (`TrainListPage`), pinned right under the header. The list rests on the next train with the earlier ones above it, under the header, so at rest the row above shows through the fade as grey smudges beside the names: the owner knows and keeps the glass (2026-12-11; a solid cover at rest was built and turned down the same day). When scrolled on, the rows pass under them, blurred by the header's fade, which ends 10.5 points below the names (three quarters of the 14 points the first row keeps under them). (decided 2026-11-25; the fade 2026-12-03) The holiday warning that sat above them is now a banner. (2026-11-26)

- **Tap a name** to hide that stop's column (`Theme.Motion.several`, 0.35 s). Hidden names wait in a "Hidden" line above (an eye-slash symbol, the word "Hidden", then each name struck through in a small capsule); tap one to bring its column back. A name is the stop's short name ("J Sq", "Newport", "33rd"), semibold footnote **in the primary label colour, white in dark and black in light, in every look** (decided 2026-12-13, the owner: "Readable enough in both custom and Apple's built in, but make the column's title white instead of gray to make it more readable"; grey, the secondary colour, until then). The "Hidden" line stays grey. VoiceOver: a column's name is the full station name with the hint "Hides this column", or "The last column next to your station always shows" when it cannot be hidden; a hidden name says "Show the Newport column". Your own station, the first column, cannot be hidden. The choice is remembered (`hiddenColumns`) and Restore defaults clears it. (decided 2026-11-26)
- **Two columns at least.** One column of times says when a train leaves and nothing about where it gets to. A tap that would hide the last column beside your station is refused: the name shakes (5 points side to side, three times, over `Theme.Motion.shake`, 0.4 s) and the phone gives its error tap (`AppModel.canHideColumn`, `Shake`). The same goes for "Hide" in a row's press-and-hold menu. (decided 2026-11-27)

- **Columns:** your station, each favorite stop on the way, then the destination. Each column is exactly as wide as the widest time it can hold, and the space left over is shared equally between the columns however many there are (`TrainColumn`). Leading columns that do not fit are left out, which is what happens at large text. (decided 2026-11-23) A column is 76 points at the default text size and grows with it; the arithmetic, with examples, is in [Rules: trains](../shared/rules-trains.md#the-columns-that-fit).

## A suspended or quiet line

Proposed 2026-11-30; the two signals were confirmed by the owner on 2026-12-02 ([Data](../shared/data.md#two-signals-that-a-line-is-not-running)). When the line on screen is suspended (an open, unmuted PATH suspension names it and no live train says otherwise) or has no live trains (inferred; see [Widget](widget.md#a-line-that-is-suspended-or-has-no-live-trains)), a banner sits first among the banners: "Suspended" in red, which is PATH's own issue under that title ([one banner for one thing](#banners)), or "No live trains" in orange, the app's own, saying the times below are the schedule (`TrainBanners.status`, `TrainsBoard.status(of:origin:arrivals:issues:quiet:now:)`). Scheduled rows are greyed like trains that have gone; live rows are not (`TrainListPage.dimsScheduled`). The banner can be closed for the day like any banner; closing it does not bring the rows back to full strength. Their words: "Suspended" with "PATH says trains to 33rd Street are not running. The times below are the schedule."; "No live trains" with "PATH's live feed shows no trains to 33rd Street right now. The times below are the schedule." The exact conditions are in [Rules: trains](../shared/rules-trains.md#a-lines-status-on-the-trains-tab).

## Train rows

One row per train (`TrainRows`), 22 days one after another. The list draws five kinds of row, all one height (`TrainList.slots`): a `dayDivider`, "No trains to \<destination\> on this day.", an hour's heading (By hour only), a `trainDivider` and a train. The two dividers are one design, a few words between two lines across the row (`LabelDivider`), in every look. (decided 2026-12-11)

- **`dayDivider`**: where the date changes, the day's words ("Tomorrow · Sat, Dec 12") in bold subheadline type between two hairlines. Words and lines are one colour, the primary label colour: white in dark mode, black in light; today's has words and lines in the brand colour (decided 2026-12-14; grey words on separator-coloured lines until then). It is the one thing that marks a new day (the grey band with the day's name at its left, and Plain's hairline under it, are gone). VoiceOver reads it as a heading.
- **`trainDivider`**: where the route changes, "From here: to 33rd via Hob" in semibold footnote type, in the primary colour, between two lines 2 points thick in [PATH's line colours](../shared/tokens.md#paths-lines). Where trains start running by way of Hoboken the two lines are the two colours of the combined service, the line being looked at on the left (yellow then blue from Journal Square; blue then yellow at Hoboken or looking at trains to it); where they go back to Journal Square – 33rd Street only, both lines are that line's yellow. The words are never in a line's colour: yellow does not read on white. VoiceOver: "From here, trains run to 33rd via Hob".

- **A train's row:** the departure time under your station's column name, then the arrival at each column's stop; an em dash where the train does not call. Whether times carry AM and PM follows the "Show AM and PM" choice (on by default).

- **Every time is set the same**: semibold, at body size, in the primary color, whichever column it is in (`TrainTimeText.font`; the owner, 2026-12-03). Until then only the first column was, and the arrival columns were grey and regular. The last column sits against the right edge.
- **What still marks a row:** a train that has left, or a scheduled train on a suspended or quiet line, is drawn at 45% (the whole row); a live train has its dot in the left margin, green on time and yellow when late; a late train has the schedule time struck through in grey with the live time under it in yellow. None of that changed on 2026-12-03.
- **Live:** the next train or two per line come from PATH's feed and carry a dot. The dot sits in the row's left margin, level with the middle of the row, so every time lines up with the rows that have none. (dot moved left 2026-11-26) When a train is late, the schedule time is struck through and the live time sits under it in yellow (`TrainTimeText`). See [data](../shared/data.md).
- **Which scheduled train a live one replaces** (`BoardPlan.apply(realtime:)`, since 2026-11-30). Each live train takes the place of one scheduled train: the latest one it could be, from ten minutes before it to three after. Scheduled trains before the first live one go too, since the feed says nothing leaves sooner. Every other scheduled train stays. Before, every scheduled train up to four minutes after the last live one was dropped, which hid real trains wherever two services reach the same stop (Exchange Place to World Trade Center: a live train 18 minutes out hid the ones at 7 and 12). A prediction more than 90 minutes out is ignored, two for the same second are one row, and a message PATH wrote more than three minutes ago is left out (`RealtimeFeed.parse` reads each message's own "lastUpdated").
- **Clock changes.** A scheduled time is the time on the clock in New York, so on the two days a year the clocks change every train is still where the schedule prints it (`PathTime.DayAnchor`). Counted as minutes from midnight, as before 2026-11-30, every train after 2 AM would have been an hour off on those days.
- **A schedule page that is not whole is refused** (`WebTimetableImporter`): besides the older checks, every line must run in both directions on each kind of day (Hoboken to World Trade Center on weekdays only), and no train may take over three hours, which is what a mistyped AM or PM looks like. The schedule already on the phone stays.
- **Tap:** marks the row and opens the train's stops in a sheet ([The stops sheet](#the-stops-sheet)).
- **Press and hold** opens the system's context menu (`TrainSlotView.menu`, `TrainRowAction`), top to bottom:

	| Item | Symbol | Shown | Does |
	|---|---|---|---|
	| Show every stop | `list.bullet` | always | The same as a tap |
	| *Section "Columns"* | | only when the list has a favorite's column | |
	| Hide \<stop name\> | `eye.slash` | one per favorite column | Hides that column, or refuses with the shake and error tap when it is the last beside your station |
	| Unfavorite \<stop name\> | `star.slash` (destructive) | one per favorite column | Removes the favorite and its column |
	| Show hidden columns | `eye` | only while a column is hidden | Shows them all |
	| Hide AM and PM / Show AM and PM | `clock` | always | Toggles it, for the list and the stops sheet |
	| Favorite stops | `star` | always | Brings Trains forward, closes any sheet and opens the station list from the station button, where each stop has its star (it opened a sheet of check rows until 2026-11-30) |
	| Report a wrong time | `envelope` | always | Opens an email to the developer about this train (subject and lines in [Rules: trains](../shared/rules-trains.md#words-every-look-shares)) |

- **VoiceOver** reads a row as one button: "Departs 7:10 AM, 33rd Street 7:33 AM", with ", live" or ", live, 3 minutes late" after the departure, every column's stop it calls at (hidden by width or not), "Departed" for one that has left, the hint "Shows every stop", and "selected" on the marked row (`TrainRowWords.spoken`). The live dot alone says "Live" or "Live, running late". A day's and an hour's heading are headings; a `trainDivider` says "From here, trains run to 33rd via Hob".

### Back to now

**"Now", the tab bar's trailing accessory** (decided 2026-12-13, the owner: "PathGlance's 'Back to now' (renamed to just 'Now') button should be an outer trailing accessory… on landscape it should be pinned at the edge of the phone and slide in and out based on when I scroll… vertically aligned with tabbar and have the same height"). The list says when it is offered (`AppModel.nowIsOffered`, from `isAway`) and hears the tap (`AppModel.requestNow`, `nowRequests`); the tab bar draws it ([Tab bar accessories](../shared/components.md#tab-bar-accessories)). It replaced the floating "Back to now" button the same day.

- **A list told to go where it already stands has arrived** (fixed 2026-12-12; `ListSettle.keepsLayout`). A second tap on the Trains tab, or Back to now, with the list already at the next train left it waiting for a scroll that never came; the next scroll no finger made (the screen reader's, a scroll from code) was then undone and the list put back at the next train. A finger's scroll was never affected: it ends any waiting. Found by a probe, not reported. Test: `whereTheListStandsStillHoldsWhenOnlyWhereItIsToldToGoHasChanged`.
`BackToTop` (`DesignSystem/UI/BackToTop/`); `ListFrame.backToTop` (`Data/TrainListFrame.swift`). The shared [back-to-top rule](../shared/components.md#back-to-top), with the next train as its home. (decided 2026-12-06)

- **When it shows:** the next train is no longer in what can be seen of the list **and** the list on screen stands at least six rows of the look in use from it, or three fifths of what can be seen where that is less. What can be seen is the screen less the header, the banner, the column names and the tab bar. It goes again as soon as the list is back inside that distance.
	- On an iPhone 17 Pro with one banner showing, what can be seen is 467 points: the button comes 264 points on in Default (six rows of 44), 180 in Compact (six of 30) and 280 in Cards (three fifths of 467, under four rows of 72).
	- Scrolled back into the past, the next train goes down the screen and is in view for as long as the room is high, so the button comes only once the list is a whole room back.
	- The rule is asked again with every point scrolled and after anything that moves the list or changes its rows: a jump to a date, another look, another text size, a banner coming or going, another destination's list coming on screen.
- **What it looks like:** "Now" in a glass capsule as high as the tab bar (54), at least as wide (56 on this text). **On a phone held upright it stands beside the tab bar, 8 from the pill, and slides out from behind it and back** (`Theme.Motion.row`, 0.25 s), symmetric with the station button at the other end (decided 2026-12-13; [Components](../shared/components.md#tab-bar-accessories)); on a 402-point phone it starts at 334 and ends 12 from the edge. **On its side it stands at the screen's right edge, level with the header's look button** (16 inside the screen's own inset), and slides in from the right edge and out again. Where the row has no room for it, it stands 12 above the bar, or 12 above Cancel and Save while they show, and comes and goes by the right edge. With Reduce Motion it fades. It hides while a sheet or popup is up. From 2026-12-13 morning to evening it stood at the page's right side, 16 from the screen's edge or the housing, and rose on a 402-point phone held upright. Until 2026-12-13: "Back to now" with the symbol `clock.arrow.trianglehead.counterclockwise.rotate.90`, 36 high, floating 12 over the tab bar and rising over Cancel and Save by their overlap.
- **VoiceOver:** "Now", with the hint "Takes the list back to the next train."; a press and hold explains it. Identifier `backToNow` (kept, so the UI tests find it).
- **A tap** takes the mark off the marked train and scrolls every list to the next train. The list on screen is carried there a frame at a time, fast at first and slowing to rest, in 0.25 to 0.5 s by how far it goes (`ScrollRun`). From more than two screens away it is first put two screens short, at once, and scrolls the rest, so a way back across days reads as one scroll and no empty room passes by. With Reduce Motion the list is simply put there.
- **Why it did not show before** (found 2026-12-06): the rule was a time, more than three hours from now, read from the place the lists were last left at. Three hours is 18 to 36 rows by day, several screens; it was only looked at when a scroll came to rest; and a list brought on screen by a sideways swipe did not report where it came to rest until its rows were next rebuilt, up to a minute later (its rows kept the "not on screen" they were first drawn with). The last was found by reading the code, not reproduced on the old build.

## The stops sheet

`StopsView`, `StopsPage` (`TrainsView.swift`); `TrainStepper`, `TrainStops` (`TrainStops.swift`). The app's own sheet ([Sheet](../shared/ui.md#sheet)): it rises to about half height, pulls up to full and down to close.

Top to bottom:

1. **Title:** "Today · J Sq to 33rd": the train's day ("Today", "Tomorrow", "Yesterday" or "Thu, Nov 26"), then the short names of where from and to.
2. **Issue banners** for this station and destination, as on the tab (issues only).
3. **The arrows row:** a round "Earlier train" button (`chevron.left`), the train's departure time large (bold title-2, with AM or PM always) with the live dot beside it when live and "To 33rd" or "To J Sq via Hob" under it in grey, then a round "Later train" button (`chevron.right`). An arrow is disabled at the end of the list. The time changes with a rolling-digits transition.
4. **A notice**, when there is one: for a late train a yellow panel with the hourglass symbol, "Running +7m late. Later stops are moved by the same amount."; for a train that has left, "This train has left." in grey.
5. **The stops:** your station first with the departure time, then every stop the train makes in order with its arrival there, a hairline under each. Your station and the destination are semibold with their times in the primary colour; the stops between are regular with grey times. A favorite stop has a small yellow star (VoiceOver: "Favorite") and its time in the primary colour, as the ends' are (`TrainStops.timeStandsOut`, decided 2026-12-10). For a late train every row shows the schedule's time struck through in dim yellow and the live time in semibold yellow.
6. "Stop times are not available for this train." when the schedule has no ride times for it.

A train that has left is drawn at 55%.

- **Stepping:** the arrows, or a sideways swipe that follows the finger, go to the train before or after in the whole list (it runs on across days). The sheet's title and time change in place (`Theme.Motion.content`, 0.35 s), and the mark in the list moves with them.
- **Press and hold a stop** (not your own station): "Favorite Newport" (`star`) or "Unfavorite Newport" (`star.slash`), and "Hide AM and PM" / "Show AM and PM" (`clock`).
- **While it is open, the train it shows is the first row of the list**, right under the column names, where it shows above the sheet; closing it leaves the list there and the mark on that train ([The marked train](#the-marked-train)).

### Stops an issue closes or suspends

`TrainStops.rows`, `TrainStops.Row`, `IssueEffect.status` (the owner, 2026-12-11: "it should say suspended and show the updated times"). A stop PATH has closed, or every stop of a suspended line, carries a red tag with the word ("Closed", "Suspended"; `stopStatus-<station>`) and its time is struck through in grey. The stops after a closed one show the schedule's time with a small grey "Scheduled" before it, unless the train is a live one (its times are then PATH's, moved by its delay as before). A time is never made up: PATH's feed has no train number to follow one train from stop to stop. VoiceOver: "Christopher Street, Closed, scheduled 7:25 PM".

## The marked train

`TrainChoice` (`Data/TrainChoice.swift`), `TrainList.lead`, `TrainListPage.leadChosen` (the owner, 2026-12-04 and 2026-12-11)

- **Tapping a train marks its row**: the brand color at 20% behind the whole row, edge to edge on the card (a rounded shape in Plain, the card itself with a thin outline in Cards). It is the look the tab bar and the station button give the thing picked, so it reads the same in light and dark. VoiceOver says the row is selected.
- **While the stops sheet is open, the train it shows is the first row of the list**, right under the column names: the sheet covers the lower half of the screen, and the top of the list is what still shows behind it. The list scrolls there when a row is tapped and each time the sheet's arrows or a swipe in it turn to another train ([an animated move](../shared/rules-trains.md#an-animated-move); put there at once with Reduce Motion). Near the end of the list, where that train cannot be put first, the list stops where it ends. (decided 2026-12-11)
- **When the sheet closes, the list stays where it is**, with the train it showed last marked and first. ["Back to now"](#back-to-now) then shows or not by its usual rule. Until 2026-12-11 the list did not move while the sheet was open and scrolled on closing only if the marked row was out of view.
- **The mark stays until its list is left behind** (`TrainChoice.after`): another train is tapped (the mark moves to it), another destination's tab or page comes on screen, the station changes, a day is picked in the calendar, or "Back to now" is used. Closing the sheet, scrolling, and tapping the Trains tab again leave it. It is not kept between launches.
- **A train is known by the time the schedule gives it** (`TrainChoice.key`), not by its live time, which moves with every look at PATH's feed: kept by that, a mark on a live train was lost a minute after it was made (seen in a UI test, 2026-12-04). A live train nothing in the schedule stands for goes by its own time, and can still lose its mark that way.
- `testTheChosenTrainLeadsTheListWhileItsStopsShow` walks it and keeps the pictures (`E1-` to `E3-`).

## Looks

`TrainsLook` (`Data/TrainsLook.swift`), `TrainRows`, `TrainsLook.row` (`TrainLookRows.swift`), `AppModel.trainsLook` (the owner, 2026-12-04)

The menu behind the [look button](#look-button) lists seven looks as radio rows, the default first; choosing one closes it. The choice is kept (`trainsLook` in the app's preferences) and Restore defaults returns to Default.

**Default is the rows on the page; the old Default is "Grouped"** (decided 2026-12-13, the owner: "In TrainsView, can you make Plain the default look and rename the current plain to something else"). The look named "Plain" until then is now "Default" and is what a new install, a rider who never chose a look, and Restore defaults show. The look named "Default" until then, rows on a grey card, is now **"Grouped"**: iOS's own word for rows on cards, and since the same day it is a card a day. Its stored word stays `standard`, so a rider who chose it keeps it ([question](#open-questions)).

| Look (`rawValue`) | What it is | Row height |
|---|---|---|
| **Default** (`plain`) | The rows straight on the page: no card, 4 points from the screen's edge, the marked row a rounded shape; a new date is the day's divider. "Plain" until 2026-12-13 | 44 |
| **Grouped** (`standard`) | The rows on grey cards, **a card a day**: the card ends where a new date starts, the day's divider stands on the page, and the next day's card starts under it. "Default", one card, until 2026-12-13 | 44 |
| **Timeline** (`timeline`) | A rail down the left in the colour of the train's line, with a dot for each train: a ring in the line's colour for one to come, a small grey dot for one that has left (its row and rail dimmed), and the live dot, filled green or yellow, sits on the rail. The combined service by way of Hoboken is drawn half and half: two strips side by side and a ring in two halves. Filled is live, a ring is the schedule, so the green line's ring and the live dot do not read alike. **A day's rail starts at its first train and stops at its last**: nothing above the first dot or below the last (decided 2026-12-14). **Where a "From here" note changes the service, the rail keeps the colours before it down to the note's line** and takes the new ones under it, so the half-and-half rail runs all the way to the note; between two trains with no note (Exchange Place, whose trains take turns between two lines) the colour changes where a row ends (decided 2026-12-14; `TimelineRail`). The rail and its dots are drawn once for each block of 20 rows (`RailColumn`), not row by row ([what scrolling costs](#what-a-change-of-look-costs)) | 44 |
| **Countdown** (`countdown`) | The departure large (title 2), with "in 4 min" under it for the next hour and where the train ends after that; under each arrival, how long the ride there takes | 60 |
| **Compact** (`compact`) | Smaller text in rows of 30 points: about half as many trains again on a screen | 30 |
| **By hour** (`hourly`) | A heading for each hour, "9 AM", with how many trains it has | 44 |
| **Cards** (`cards`) | A card for each train: its times, then "To 33rd · 23 min ride" and the minutes left at the right | 72 |

- **Every look keeps everything.** The header, the banners, the pinned column names and tapping one to hide a column, both times in every row and every favorite stop's column, the live dot, the struck-through schedule time of a late train, the greyed rows of trains that have left, the "From here" note, a day's heading, Back to now, a tap for the stops, the press-and-hold menu, the header's fade and the marked train are the same code in all seven. A look may add (a wait, a ride, an hour's count) and rearrange; it takes nothing away.
- **A look is one case of `TrainsLook` and one row view.** The list is drawn by one view, `TrainRows`, from `TrainList.slots`: a day's heading, an hour's, a `trainDivider` or a train. A look says how high a slot is, whether the rows lie on a card, how far the times stand from the edges (the pinned column names use the same numbers, so they stay over their columns), and which view draws a train (`TrainsLook.row`). Three views draw all seven: the line of times (`TrainTimesLine`: Default, Plain, Timeline, Compact, By hour), `CountdownTrainRow` and `CardTrainRow`.
- **What a row shows is worked out once, with the list**, off the main thread: each train's ride to the destination and where it ends (`TrainList.Row.ride`, `route`), the hour headings and their counts (`slots(byHour:)`), and the wait from the moment the list was built for (`TrainList.waitChip`, `now`). No look works anything out for itself.
- **One height for every child, within a look** (see [Row heights](#row-heights)). That is why an hour's heading is as high as a train, and a day's heading in Cards as high as a card.
- **A late train in a look with one line for its times** (Compact, Cards) has the schedule time struck through before the live one, side by side, running over into the room beside the column instead of widening it. Elsewhere it is over the live time, as before.
- **Changing look keeps the list where it is**: the scroll view is laid out afresh at the row it was on.
- **"Wait" is said for an hour.** "Now" under a minute, "in 4 min" up to 59; from an hour on, and for a train that has left, nothing: the clock time says it. It is a small capsule, green, or yellow for a late train (`WaitChip`).
- **A new date ends the card** in Grouped, Timeline, Countdown, Compact and By hour (decided 2026-12-13, the owner: "if it's a new date … end the section so it is obvious that it is a new date"): the last train of a day has the card's rounded bottom corners and no line under it, the day's divider stands on the page between two cards (Timeline's rail stops at the day's last dot and starts again at the next day's first, 2026-12-14), and the next day's card starts under it. **No row changes height** ([what a change of look costs](#what-a-change-of-look-costs)): the gap is the day divider's own row, at the look's one height. Default keeps its divider and Cards are a card each already (`TrainsLook.endsSectionAtNewDay`, `sectionEdges`; [Rules: trains](../shared/rules-trains.md#the-seven-looks)). Pictures of every look across midnight, dark and light: `/tmp/pathglance-shots/v25/G-*`; not on a phone.
- **The menu's rows** are radio rows with the look's name and a few words beside it: Default "no card", Grouped "a card a day", Timeline "rail and dots", Countdown "big times", Compact "more trains", By hour "hour headings", Cards "one per train".
- **What each look draws, slot by slot,** with its margins, fonts and the words of its second lines, is in [Rules: trains](../shared/rules-trains.md#the-seven-looks).
- `testEveryLookOfTheTrainList` goes through all seven, the default first, opens a train in each, and keeps a picture of each at rest, with a train marked and scrolled, in dark mode, and at rest and scrolled in light (`F1-` to `F7-`).

### What a change of look costs

The owner saw the app lag after a change of look (2026-12-04) and asked that it not lag, "even when switching segmented tab". It was found and measured that day and **fixed on 2026-12-05**.

- **Where the time went.** A list was one lazy stack of every train for 22 days, about 2,260 children, told to stand at a child by its id (`scrollPosition(id:)`). To stand there the stack laid out every child above it, each time the list was laid out afresh: a third of a second at the present, twice that two weeks ahead. A change of look laid every opened list out afresh, and so did every scroll that came to rest, for the other lines' lists, which follow the one on screen.
- **How the list is drawn now** (`TrainRows`, `ListFrame` in `Data/TrainListFrame.swift`). Only the children near where the list stands are in the stack: what is on screen and about 600 points beyond each end, in blocks of 20 (`TrainBlock`, each a lazy stack of its own), with plain room of the others' height above and below. The pieces are always exactly as high as the whole list, so nothing that is drawn or not changes where anything lies. The list is put at a child **by distance, not by id**: every child is one height ([Row heights](#row-heights)), so a child's place is its number times that height, and the scroll view is told to go to that distance (`ScrollPosition`, counted from under the header and the column names).
- **The list keeps its place** the same way in every case ([Rules: trains](../shared/rules-trains.md#the-lists-place-by-distance)): first drawn, another look, another text size, a move (a jump to a date, "Back to now", the marked train, following the list on screen), rows that came or went above it when live times arrived, and a banner that came or went over it. While it is being put somewhere, where it stands is not read until it is there.
- **Every move of the list made by code is logged in Debug builds** (`ListAimLog`, category `listAim`; added 2026-12-13 while the owner's report of the list going back to now on its side, past today's last train, could not be reproduced, even by a probe that scrolls the way a finger does). Each line says why the list moved (rebuilt rows, a settle, a move asked for, a retry, the header's inset, Back to now, a second tap on the tab) and where it stood: offset, insets, room, row height, the row leading it. Nothing is logged in a Release build. How to read it on the phone: [watchlist](../watchlist.md). On its side the list's own room between the header and the tab bar is 85 points on a 402-point phone (measured 2026-12-13). Since 2026-12-14 it also logs each change of the children drawn, each change of the header's day, and, for a jump, the insets and the content's height before and after: the owner's log of the list falling back 12 rows on its side could not tell the drawn blocks changing from the day changing ([watchlist](../watchlist.md)).
- **A list that is not on screen is not touched** (`ListStandby`). The other lines' lists take a new look, and follow the list on screen to another time of day, when they come on screen: their tab is tapped or a sideways swipe brings them in. Until 2026-12-05 each of them was laid out again at once on a change of look and each time the list on screen came to rest.
- **A row is drawn again only when what it shows has changed** (`TrainSlotView` and `TrainBlock` are equatable): the blocks drawn change as the list scrolls, and the ones that stay are left alone.
- **Measured** (in the simulator, a Debug build on an Apple silicon Mac; a phone is slower). One list's rows alone, in a window of their own, as `TrainLookCostTests` hosts them:

	| Where the list stands | A list's first drawing, before | now | A change of look, before | now |
	|---|---|---|---|---|
	| At its very top, a week ago | 38 to 47 ms | 45 ms | 33 to 62 ms | 34 to 66 ms |
	| At the present | 318 to 333 ms | 48 to 55 ms | 248 to 313 ms | 46 to 112 ms |
	| Two weeks ahead | 730 to 762 ms | 60 to 68 ms | 590 to 694 ms | 49 to 109 ms |

	The slowest changes are to By hour and Compact, which put the most rows on screen; the first drawing of a run took 114 ms once, before anything had been drawn at all.

	The whole Trains tab, driven from inside the app (the time the main thread is held by one change):

	| What | Before | Now |
	|---|---|---|
	| A change of look, one line's list opened | 359 to 396 ms | 116 to 174 ms |
	| A change of look, three lines' lists opened | 801 to 943 ms | 114 to 175 ms |
	| A change of look two weeks ahead, three lists opened | 1,379 to 1,466 ms | 129 to 168 ms |
	| A jump two weeks ahead | 584 ms | 133 ms |
	| "Back to now" from there (Compact) | 598 ms | 283 ms |
	| The other lists following a scroll that came to rest, three opened | not measured apart: two lists laid out afresh, by the first table 500 ms and more | 83 ms, the same as a change that draws nothing |
	| A turn to a line's tab already opened | 135 ms | 106 ms |
	| A step of 150 points while scrolling, on average | 10 ms | 10 to 11 ms |

- **What is left is not the list.** Any change of the app's model, one that draws nothing new, holds the main thread for 65 to 86 ms in this build: every screen that reads the model works itself out again, the two tabs that are not showing included. That is most of what a change of look and a turn to another line now cost. It was measured and left alone on 2026-12-05; see [todos](../todos.md#bugs-found-not-fixed).
- **Scrolling the Timeline look** (the owner, 2026-12-14: "the Timeline look lags again when scrolling"). Measured with the rows alone in a window, as `TrainLookCostTests` hosts them, 120 steps of 44 points (one row) each, the time the main thread is held by a step: Default 5.6 to 5.8 ms (median), Grouped 5.8 to 5.9, Timeline 6.8 to 7.6, and Timeline with its rail taken out 6.0 to 6.1. **The rail was the cause**: each train row drew it as a stack of six shape views (a rail of one or two rectangles, a ring of two trimmed and turned circles, a dot with a border), made again for every row that came on screen, about 1 to 1.5 ms more each step than any other look. It is now one drawing for each block of 20 rows (`RailColumn`, a `Canvas`), laid over the rows' leading margin: Timeline 6.2 ms a step (median, two runs), against 6.0 without a rail. Drawn first row by row as one `Canvas` each, it was no quicker (7.1 to 7.6 ms). Also, the card's edges where a new date starts were worked out over all of the list's children each time the blocks drawn changed (0.7 ms); they and the rail are now worked out once a list and a look (`SlotMemo.layout`, `SlotLayout`; 2.4 ms for the Timeline's 2,261 children, once). Not seen on a phone: whether the lag the owner felt is gone there is on the [watchlist](../watchlist.md). (2026-12-14)
- **What it is not.** Working out what the list draws (`TrainList.slots`) takes 0.7 ms, 3 ms by the hour, and is kept between drawings (`SlotMemo`); the lists themselves are built off the main thread (65 ms for all 22 days, and every day but today is kept).
- **Tried on the way, and why not:**
	- The near children in one lazy stack whose contents change as the list scrolls: the scroll view moved the list by a block's height each time children left the stack's top (880 points at a time). Blocks that never change inside are why it holds still.
	- The near children in a plain stack: every one is made at once, about 3 ms each, so a first drawing cost more than before at the top.
	- A scroll position handed to a freshly laid out list by a binding that answers something other than what it was last given: the scroll view and the binding corrected each other without end and the app hung.
- **Held** by `TrainLookCostTests`: a first drawing and a change of look cost the same at the present and two weeks ahead, and under about twice what was measured; in every look and at two text sizes a list first drawn stands exactly at its child; a move, a change of text size and rows going above leave it exactly there; sixty scroll steps each stay where they were put.

## Accessibility

- **The rows of a tab that is not showing are hidden from VoiceOver by the list's own page** (`TrainListPage`, 2026-12-04). All three tabs stay alive under the one showing (`ContentView.page`), which marks the others hidden; that did not reach the train rows, which stayed in the accessibility tree at their places on screen while the Widget or Issues tab showed. Seen in a UI test's element tree, where they are the likely reason a preset card under them counted as not hittable; the build before had the same.

- **What VoiceOver says** for the title, the date, the tabs, the look button, the column names, the banners and a row is given with each of those above. The identifiers UI tests use (`originMenu`, `dayBar`, `destinationPicker`, `trainsLookButton`, `trainsLook-<raw value>`, `column-<station>`, `showColumn-<station>`, `backToNow`, `stopsTime`, `earlierTrain`, `laterTrain`, `delayBanner`, `stayOnDay`, `calendarBackToNow`, `issueBanner`, `issueBannerDismiss`, `issueBannerDots`, `station-<station>`, `star-<station>`, `station-nearest`, `menuClearFavorites`) are not read out.
- **Text size:** every row's height, the column width and the fonts grow with the text size; columns that no longer fit give way from the left.
- **Reduce Motion:** none of the animations below run.

## Animations

| What moves | Token | Seconds |
|---|---|---|
| The station title leaving or returning (fade and slide from the top), the date growing | `Theme.Motion.several` | 0.35 |
| A tab's underline | `Theme.Motion.mark` | 0.25 |
| "Now" sliding in and out | `Theme.Motion.row` | 0.25 |
| The page turning after a tap on a tab | `Theme.Motion.page` | 0.35 |
| A column hidden or brought back | `Theme.Motion.several` | 0.35 |
| A column's name refusing | `Theme.Motion.shake` | 0.4 |
| The list carried to another time by a jump, or to the marked train | `ScrollRun` | 0.25 to 0.5 |
| A banner going or coming; the stops sheet stepping to another train | `Theme.Motion.content` | 0.35 |
| A sheet rising or closing | `Theme.Motion.sheet` | 0.3 |

The curves are in [UI: Motion](../shared/ui.md#motion). A list that moves because live times changed its rows, or because another destination's list was scrolled, moves without animation.

## Open questions

Raised 2026-12-11, with the builder's pick. The first two are decided; the third is open.

1. **The yellow on a light background.** Decided 2026-12-11: PATH's yellow `#FDB827` stays as it is in both modes, though it stands 1.7 : 1 against a white card ([Tokens](../shared/tokens.md#paths-lines)); nothing depends on the line alone.
2. **Trains the schedule could not give a line.** Decided 2026-12-11, built 2026-12-12: each train's line is recorded when the schedule is imported, and a train is drawn in its own line's colours ([Rules: trains](../shared/rules-trains.md#the-colours-of-a-service), decision `d-20261212-07`). A schedule stored before that keeps one fixed colour for Exchange Place to World Trade Center, Christopher Street to 33rd Street, and Hoboken to 33rd Street at night, until it is downloaded again. Not verified: PATH's real table headers against the five shapes the importer knows.
3. **The combined service on the Issues tab.** Today JSQ–33rd is drawn half and half only when an issue puts Hoboken on it.
	- Leave it so: nothing changes with the hour; the combined service's colours are rarely seen there. **The pick** for now.
	- Draw JSQ–33rd with Hoboken, half and half, whenever the schedule says its trains run by way of Hoboken now: true to what is running; the diagram changes with the time of day.
	- Give the combined service a strip of its own under the JSQ–33rd tab at night: clearest; one more strip, and issues would have to be sorted onto it.

4. **A rider who already chose the old Default** (raised 2026-12-13). Built: the stored choice is kept, so a rider who picked "Default" (`standard`) keeps it as Grouped (so does anyone who used Restore defaults before, which stored it), and only those who never chose a look, new installs and Restore defaults get the new Default.
	- Keep a stored choice (built, **the pick**): nothing a rider chose changes under them.
	- Move everyone on `standard` to the new Default once: everyone sees the new look; a deliberate choice of the old Default is lost.
	- Ask on first launch with a banner: nobody is surprised; one more thing to dismiss.
## Row heights

Every child of the list (a train, a late train with its two lines, a `dayDivider`, an hour heading, a `trainDivider`) is one fixed height that grows with the text size (`TrainsLook.rowHeight(scale:)`, from the look's `rowHeight`; the gap between two cards of the Cards look is inside it). This is not a look choice. It was decided on 2026-11-27 because the list was lazy and unequal heights made it jump hours back on the first scroll; since 2026-12-05 the list is put in its place by that height ([above](#what-a-change-of-look-costs)), so a child of another height would put every child under it in the wrong place. (decided 2026-11-27; relied on 2026-12-05)
