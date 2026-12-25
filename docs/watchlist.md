# Watchlist: key decisions, and guesses to verify

> **What this is:** the short list to keep in mind. Part 1 is the decisions that shape the app, one line each. Part 2 is everything the app **assumes or guesses** that a unit test cannot prove, with how to check it in real life. Part 3 is bugs that were fixed but never seen fixed on a phone.
> **Started 2026-12-11**, from the docs and the code as they stood that day. The full reasoning is always in the linked doc; this page only points.

## How to use this

- **To confirm something**, change `- [ ]` to `- [x]`, fill in **Confirmed:** with the date and what you saw, and put a screenshot's path after **Screenshot:** when you have one (anywhere under `marketing/screens/` or `docs/visuals/`; optional but preferred).
- **If it turned out wrong**, leave the box open, write what happened after **Confirmed:** ("wrong 2026-12-20: fired at Grove Street with trains running"), and add a line to [`todos.md`](todos.md).
- **To add one**: any time the app decides something from thin evidence (PATH's free text, a threshold, a size nobody measured), or a fix ships that only a real phone, a real outage or a real holiday can prove. Use the same six fields.
- **A decision changes?** Update the owning doc and `decisions/` as always, then this page's line.
- Each entry: **Assumes** (what the app takes to be true) · **Shows** (where a rider meets it) · **Could be wrong** (how) · **Check** (what to do in real life) · **Screenshot:** · **Confirmed:**.

---

## 1. Key decisions

### Trains

- 2026-12-11 · One banner for one thing: a line PATH has suspended shows a single banner titled "Suspended" that opens that issue. → [decision](decisions/trains.md#d-20261211-02)
- 2026-12-11 · PATH's own line colours draw the lines; a new day and a change of route are two dividers of one design. → [colours](decisions/trains.md#d-20261211-06), [dividers](decisions/trains.md#d-20261211-05)
- 2026-12-11 · The train whose stops are showing is the first row of the list. → [decision](decisions/trains.md#d-20261211-01)
- 2026-12-06 · "Back to now" is offered by distance from the next train, not by the clock. → [decision](decisions/trains.md#d-20261206-03)
- 2026-12-05 · The train list is carried by distance and only the trains near where it stands are drawn. → [decision](decisions/trains.md#d-20261205-01)
- 2026-12-18 · The list keeps four looks (Default, Timeline, Countdown, Cards); a rider on a removed one gets Default. → [decision](decisions/trains.md#d-20261218-01)
- 2026-12-04 · The list had seven looks; a look is one case and one row view. → [decision](decisions/trains.md#d-20261204-13)
- Today's trains are the schedule with PATH's live trains merged in; each live train stands for one scheduled train. → [Train rules](shared/rules-trains.md#merging-live-trains)

### Issues

- 2026-12-11 · An issue's detail sheet is one sheet, shared by the Trains and Issues tabs. → [decision](decisions/shared.md#d-20261211-04)
- PATH's alerts are free text: where an issue applies and how big it is are read from its wording. → [Issue rules](shared/rules-issues.md), [Issues](app/issues.md#where-an-issue-goes-issueboard)
- A banner closed with its X stays away for the day unless PATH posts something new that is not "it is over". → [Trains](app/trains.md#banners)

### Widgets

- 2026-12-11 · Every edit shows in its preset's preview at once; the widget changes only on Save. → [decision](decisions/widget.md#d-20261211-07)
- 2026-12-11 · Each preset keeps its own unsaved changes; Cancel and Save act only on the preset being viewed; a relaunch drops drafts. → [decision](decisions/widget.md#d-20261211-08)
- 2026-12-11 · A lock screen widget's room is Apple's slot less a margin measured on the phone, or the slot's share. → [decision](decisions/widget.md#d-20261211-15)
- 2026-12-04 · The Rectangle is drawn and fitted in the room the lock screen gives it; a train is dropped before text is cut. → [decision](decisions/widget.md#d-20261204-25)
- 2026-12-03 · Every preset of a shape shows the same settings with the same ranges; a setting keeps what you chose and a note says why less shows. → [Widget](app/widget.md#look-settings)
- 2026-12-02 · One warning sign in two weights; nothing when all is well. → [Widget](app/widget.md#the-warning-sign)
- A widget is read late: two hours of exact entries, two more of clock times marked "Schedule", then "Open PathGlance to refresh". → [Widget](app/widget.md#read-late)

### Data

- Two signals that a line is not running: PATH's word ("Suspended") and the app's guess ("No live trains"). → [Data](shared/data.md#two-signals-that-a-line-is-not-running)
- Which schedule a day runs is learned from live trains and kept; a major holiday with nothing learned shows the Sunday schedule. → [Time and days](shared/time-and-days.md)
- 2026-12-11 · The app opens the way it was left. → [decision](decisions/shared.md#d-20261211-10)
- One look at PATH's feeds is shared by the three widgets and the app, and kept two minutes. → [Widget](app/widget.md#one-look-at-path-shared)

### Shared UI

- 2026-12-13 · Glass headers take Apple's scroll edge effect or the custom fade, one switch; FolledoUI defaults to Apple's, PathGlance ships the custom fade until the owner has compared. → [decision](decisions/shared.md#d-20261213-11)
- 2026-12-11 · The header fade is a long gradient with one vertical padding under it, its glass at tint 0.2 to 0.5; clear behind the tab bar. → [decision](decisions/shared.md#d-20261211-30)
- 2026-12-11 · The header's blur is 0.35 and a slider in Settings (0.15 to 0.70). **Confirmed by the owner on the phone, 2026-12-12:** 0.35 is the preferred glass; the slider works, persists and restores to 0.35. → [decision](decisions/shared.md#d-20261211-41)
- 2026-12-12 · The tab bar and the station button are the system's glass with nothing behind it. → [decision](decisions/shared.md#d-20261212-01)
- 2026-12-11 · The Widget tab's strip keeps the long ramp; rows show through its dots. → [decision](decisions/shared.md#d-20261211-38)
- 2026-12-06 · The UI moves into FolledoUI, a private package shared with UsualSpots. → [decision](decisions/shared.md#d-20261206-01)
- A file either draws or decides; logic files hold 85% coverage. → [Testing](process/testing.md)

### Release and business

- **PATH has not been asked yet.** The email asking the Port Authority about using its schedules, live times and alerts is drafted and waits for the owner to send it; App Store Connect's Content Rights answer waits on the reply. → [Asking the Port Authority](process/port-authority-email.md)
- **"Waiting to hear from PATH."** is the loading screen's headline, on every launch. → [Loading](app/loading.md)
- **No PATH logo in the app or its marketing.** The app uses the logo's blue as its brand colour and nothing else of PATH's marks; it says it is not affiliated (Settings, About). *No dated decision entry was found for "no logo": recorded here first, to be confirmed by the owner.* → [UI](shared/ui.md), [Settings](app/settings.md)
- **The App Store release waits for FolledoUI**; a TestFlight build may go out before. → root [`CLAUDE.md`](../CLAUDE.md)
- Tips are shown in debug and TestFlight copies only; the App Store copy leaves them to the website. → [Widget and Settings](app/widget.md#settings-sheet)
- No release and no TestFlight upload without the owner's go-ahead. → [Releases](process/releases.md)

---

## 2. Guesses and assumptions to verify

### A line that is not running

- [ ] **"No live trains" (the orange banner, the outline warning sign).**
	- **Assumes:** when PATH's live feed lists no train for a line for **four minutes** (`LiveGap.confirmAfter`) while the schedule says two or more are due in the next twenty, and the feed lists a later train for another destination at the same station, the line is not running. It is the app's guess, not PATH's word.
	- **Shows:** an orange "No live trains" banner over that line's list on Trains, greyed scheduled rows, the outline warning sign on the widgets.
	- **Could be wrong:** a false alarm at a mid-line station where the feed lists one train per destination; or never firing in a real outage because PATH lists phantom trains. Every threshold (20 min window, 5 min tolerance, 4 min to confirm, forgotten after 40) is untested: it has never been watched during a real outage, and fired for no station on one normal weekday.
	- **Check:** during a real suspension or late-night gap, open Trains on that line and time how long the banner takes; on a normal rush hour, visit each tab at a mid-line station (Grove Street, Christopher Street) and see that it never shows.
	- **Screenshot:**
	- **Confirmed:**
- [ ] **"Suspended" needs both PATH's words and an empty feed.**
	- **Assumes:** a line is suspended only when an open, unmuted PATH alert's latest update says it is suspended (the whole line, or since 2026-12-11 a stretch the trip runs along: `IssueEffect`) **and** the live feed has no train for it; one live train outweighs the alert.
	- **Shows:** one red "Suspended" banner on Trains and the same banner in a train's stops, the tab reading "Suspended" in red in place of a wait (2026-12-11); "33rd Suspended" on the Rectangle, the filled sign with "Suspended" in the circle, "JSQ → 33rd Suspended" inline.
	- **Could be wrong:** PATH suspends part of a line in words the stretch reading does not know ("east of Grove St"), so the whole line or nothing says Suspended; PATH's alert names the line in words `IssueMatcher` does not know; the feed keeps listing a stuck train.
	- **Check:** at the next real suspension compare PATH's alert text, the feed and all three places. Staged pictures: `/tmp/pathglance-shots/v11/G-*` (2026-12-11, not kept in the repo).
	- **Screenshot:**
	- **Confirmed:**
- [ ] **Which trains skip a closed stop is unknown.**
	- **Assumes:** every train skips it. When PATH says a station is closed or trains are bypassing it, the app marks the issue big (a red banner with the filled sign, a red disc at the stop on Issues) and, since the owner's picks of 2026-12-11, tags that stop "Closed" in a train's stops with its time struck through and the later stops' times marked "Scheduled"; a closed destination's tab reads "Closed". The list's rows and columns still carry the closed stop's times, unmarked.
	- **Shows:** the stops sheet's tags, the tab's word, the Issues tab's "Closed" tag; the widgets keep the lines' times with the filled sign.
	- **Could be wrong:** some trains do stop there, or a rider reads a column's time for a train that will not.
	- **Check:** at a real closure, see what PATH's feed lists for the closed station and whether the app's rows and tags mislead. Seen in staged pictures only.
	- **Screenshot:**
	- **Confirmed:**
- [ ] **Your own station closed: every line keeps its times.**
	- **Assumes:** the owner's rule (2026-12-03): the filled sign stands by "From" and the lines still show, so the rider sees what else to take.
	- **Shows:** all three widgets (times kept, the filled sign by "From"); on the Trains tab every destination's tab reads "Closed" and every row is greyed, live trains too (the owner, 2026-12-11).
	- **Could be wrong:** on the widgets it reads as "trains are running from here".
	- **Check:** look at the staged pictures (`G-closed-*`) and at a real closure.
	- **Screenshot:**
	- **Confirmed:**

### Reading PATH's words

- [ ] **What an issue does and to whom** (`IssueEffect`, 2026-12-11).
	- **Assumes:** (1) a line PATH suspends is suspended along all of it, for Hoboken to 33rd too when the line is JSQ-33; (2) a named line with named stops is about those stops only, so "JSQ-33 delayed, signal problem at Grove St" is nothing from Hoboken towards 33rd; (3) "between X and Y" on a named line is not about another line through the same stops; (4) a direction ("33 St-bound") leaves nobody out, and a text that names only a direction marks nothing; (5) an issue at Hoboken is on the way from Journal Square to 33rd every day, though those trains call there only at nights and weekends; (6) "station closed" and "bypassing" both mean no train stops there, at the stops the latest update names.
	- **Shows:** banners, the tabs' "Closed" and "Suspended", greyed rows, the tags on a train's stops and on the Issues tab, the widgets' signs.
	- **Also assumes (2026-12-11, later):** (7) a closure whose text names a calendar day holds only during the window `ClosureDates` reads from it (2026-12-12): the year is taken from the posting, a day with no hours is the whole New York day, and a date it cannot read closes nothing, so a real closure worded in a way it does not know ("this weekend") shows as a notice only. Hyphenated dates (`12-05-2026`, "12-01, 11:00pm to 12-02, 1:00am") are read since 2026-12-12; before that a closure dated that way counted as undated and would have shown Closed at once. **Check:** when PATH next posts a dated closure, compare the day and hours the app shows Closed with PATH's words; (8) "via X", "(trains to …)", and whatever follows "cross honoring", "NJT", "HBLR", "alternate travel" or "please use" in a sentence names no place; (9) a suspended stretch stops only trips that run over two of its stops in a row; (10) a suspension is one only while PATH's latest update says so.
	- **Could be wrong:** each of the ten. All 100 stored incidents are read in a test and their readings kept (`RealAlertReadings`); four kinds of reading there look doubtful and are listed in [Rules: issues](shared/rules-issues.md#every-stored-alert-read). The archive holds one suspension and no closure: those wordings rest on one real alert and the staged scenes.
	- **Check:** on the next real closure or suspension, compare each surface with PATH's words; read the archive's alerts for wordings the table does not have.
- [ ] **Times after a closed stop are the schedule's** and say "Scheduled"; a live train's are shown as before. PATH's feed has no train number, so no earlier arrival is shown.
	- **Check:** during a real bypass, compare a live train's later stops with what the sheet shows.

- [ ] **The phrases that mean "over"** (`IssueWording.saysOver`, used by `BannerRules`).
	- **Assumes:** an update containing one of "final update", "resolved", "has/have resumed", "service resumed", "resumed normal", "resuming normal", "normal service", "operating normally", "on or close to schedule", "back in service", "has/have (been) cleared", "all clear", "has ended", "is over" only says the issue ended, unless it also says "residual", "expect delays", "still delayed" or "remain(s) suspended".
	- **Shows:** a banner you closed stays closed when PATH's news is only "it is over"; an issue that began big is small again.
	- **Could be wrong:** PATH words an ending another way (the banner comes back for nothing), or uses one of these inside a sentence about an issue that goes on.
	- **Check:** read a week of PATH's real alerts in the Issues archive against the list.
	- **Screenshot:**
	- **Confirmed:**
- [ ] **The words that make an issue big** (`IssueWording.bigWords`: suspended, no service, not running, bypassing, single-tracking, station closed).
	- **Assumes:** these, as whole words in the latest update, mean trains are not running as scheduled.
	- **Shows:** the filled warning sign; red against orange or yellow.
	- **Could be wrong:** "elevator is not running" style sentences, or a big disruption worded without any of them.
	- **Check:** the same week of real alerts; note any that got the wrong weight.
	- **Screenshot:**
	- **Confirmed:**
- [ ] **An issue down the line marks that line** (2026-12-11).
	- **Assumes:** the stations between yours and the destination in the app's line table are the ones your train calls at. Journal Square → 33rd counts Hoboken, where only the night service calls; an alert that names a line code and no stop marks the whole line; one that names a line with stops, none of them on your stretch, marks nothing for you (the owner, 2026-12-11: [decision](decisions/issues.md#d-20261211-37)).
	- **Shows:** the banner on that destination's tab, the sign on that widget row.
	- **Could be wrong:** a daytime issue at Hoboken marks Journal Square's 33rd row; the nightly 14 St single-tracking advisory puts a sign on every 33rd row every night.
	- **Check:** the next overnight advisory, from Journal Square and from Hoboken: the sign is on the 33rd row and not on "From".
	- **Screenshot:** before the fix: [owner-phone-2026-12-11](visuals/owner-phone-2026-12-11/README.md)
	- **Confirmed:**
- [ ] **Station or line, from free text** (`IssueMatcher.place`). *Found wrong 2026-12-10 on the owner's phone and fixed 2026-12-11: a station named as a direction ("JSQ-bound track") was read as a place ([pictures](visuals/owner-phone-2026-12-11/README.md)). Still open for other wordings.*
	- **Assumes:** a line code or two terminals names a line; a station's name names the station; an alert that names nothing is about all of PATH; one that names only other lines or stations is not shown on your widget.
	- **Shows:** which tab and stop an issue sits at; whether your widget carries a sign.
	- **Could be wrong:** PATH abbreviates a station a new way; an alert about your line names only a far station.
	- **Check:** each real alert for a month: is it where you would expect on Issues, and did the widget react?
	- **Screenshot:**
	- **Confirmed:**

### Live trains and the schedule

- [ ] **Which scheduled train a live train stands for.**
	- **Assumes:** a live train is the latest scheduled train from 10 minutes before it to 3 minutes after it; it is late from 2 minutes behind; with a gap of 30 minutes or more it shows no scheduled time; a scheduled train has left 60 seconds after its time.
	- **Shows:** the green dot rows on Trains, "late" marks, the first times on the widgets.
	- **Could be wrong:** at short headways two live trains claim the same scheduled one, or an early train is shown as the one before it, very late.
	- **Check:** at rush hour, compare three consecutive live rows with the station's own board.
	- **Screenshot:**
	- **Confirmed:**
- [ ] **A delay worked out by the app** (10 to 29 minutes small, 30 or more big).
	- **Assumes:** the first live train measured against the latest scheduled train it could be says how late the line is.
	- **Shows:** the yellow "J Sq to 33rd running late" banner and issue the app raises itself (from a widget's look only), the warning sign's weight.
	- **Could be wrong:** a normal late-night gap reads as a delay; a real delay with trains bunched reads as none.
	- **Check:** late at night on a normal day, see that no delay shows; during a PATH-announced delay, compare minutes.
	- **Screenshot:**
	- **Confirmed:**
- [ ] **Holiday schedules learned from live trains.**
	- **Assumes:** the schedule the day's live trains sit closest to is the one PATH is running, and the same holiday next year runs the same; a major US holiday with nothing learned runs the **Sunday** schedule; a holiday falling on a weekend is not moved to Monday or Friday.
	- **Shows:** the day's note on Trains ("showing the Sunday schedule, as on most major holidays"), Learned day types in Settings, the outline sign on a guessed day.
	- **Could be wrong:** PATH runs Saturday or a special schedule; the observed day differs.
	- **Check:** on the next holiday (Christmas Day 2026, New Year's Day 2027) compare the app with PATH's posted holiday schedule, then open Settings › Learned day types the day after.
	- **Screenshot:**
	- **Confirmed:**
- [ ] **PATH's head signs and page layout stay as they are.**
	- **Assumes:** `RealtimeFeed.serves` knows every head sign; the schedule page keeps the keys the importer reads.
	- **Shows:** a new head sign looks like "No live trains" for that line everywhere all day; a changed page shows "PATH's schedule page has changed".
	- **Could be wrong:** PATH changes either without notice.
	- **Check:** after any PATH service change, look for a line with no live trains all day, and at Settings › Schedule › Last updated.
	- **Screenshot:**
	- **Confirmed:**
- [ ] **Staleness after a long sleep.**
	- **Assumes:** coming to the foreground reads the schedule and issues again and downloads when the schedule is a day old; a widget timeline older than two hours writes clock times and "Schedule", and past four hours "Open PathGlance to refresh"; a count drawn more than 45 minutes after the timeline was made is not trusted.
	- **Shows:** the Trains list and banners on the first seconds after opening the app from overnight; the lock screen in the morning.
	- **Could be wrong:** the list shows last night's trains for a moment, or a widget keeps a count that is hours old.
	- **Check:** leave the phone overnight without opening the app; look at the lock screen first, then open the app and watch the first three seconds.
	- **Screenshot:**
	- **Confirmed:**

### Line colours

- [x] **Each train's line is read from the header of PATH's schedule table** (built 2026-12-12; it replaces "Three cases the schedule cannot tell apart", which drew Exchange Place to World Trade Center red, Christopher Street to 33rd Street yellow and Hoboken to 33rd Street blue for every train).
	- **Assumes:** (1) PATH's page keeps one table per line and direction, and a table's first and last columns with or without a Hoboken column say its line; PATH's real header rows were not seen when this was built, only the stop patterns of a stored real schedule and a made-up test page; (2) a phone that updates keeps the three fixed colours until its next schedule download (since 2026-12-18 made at once, once a phone: the entry below); (3) the combined service by way of Hoboken counts as JSQ-33 when an issue is read against one train.
	- **Shows:** the Timeline look's rail and rings, the route dividers; the "Suspended" marks in a train's stops.
	- **Could be wrong:** if a header is not one of the five shapes the trains of that table get no line and the old fixed colour, silently on screen (the log says "A schedule table of no known line").
	- **Check:** in Settings, check for a new schedule; then on Trains with the Timeline look, Exchange Place to World Trade Center on a weekday should show red and green trains, and Christopher Street to 33rd Street yellow and blue ones; at night Hoboken to 33rd Street should show blue and yellow together. Compare three trains' colours with the trains themselves.
	- **Screenshot:**
	- **Confirmed:** The line colours approved (seen on the owner's phone 2026-12-18).
- [ ] **An updated phone downloads the schedule once for its lines** (2026-12-18, `LineDownload`): the first time the app comes to the foreground with a schedule that has no line on any train, it downloads the schedule at once and records that it asked (`linesDownloadAsked`).
	- **Assumes:** a schedule with no line on any departure was saved before lines were recorded; one request is enough, and a failed one is made up by the daily download.
	- **Shows:** the Trains tab's colours right after the update, instead of up to a day later.
	- **Could be wrong:** the download does not happen (the colours stay fixed until the next day), or happens at every launch (it would show as a schedule download each time the app opens).
	- **Check:** install the update over a build from before 2026-12-12 that has a schedule, open the app: within seconds Exchange Place to World Trade Center shows red and green trains on Timeline. Settings shows the schedule's download time as just now; reopen the app: the time stays.
	- **Screenshot:**
	- **Confirmed:**
- [ ] **A live train takes the line of the scheduled train nearest it** (2026-12-12).
	- **Assumes:** the scheduled train within 15 minutes of PATH's prediction is the same train. PATH's live feed gives where a train ends, which two lines can share.
	- **Shows:** the colour of a live row on the Trains tab.
	- **Could be wrong:** at Exchange Place or Christopher Street, where two lines leave for one end minutes apart, a late train can take the other line's colour.
	- **Check:** at Exchange Place on a weekday, compare the next two live trains' colours with the trains.
	- **Screenshot:**
	- **Confirmed:**
- [ ] **VoiceOver may reach "Now" while it is hidden** (seen 2026-12-18 in the UI tests, not on a phone). **Fixed 2026-12-20, not tried with VoiceOver on a phone:** hidden, "Now" is taken out of the view hierarchy once it has slid behind the bar (`TabBarStack.isPresent`, `TabBarRow.accessoryView`); in the UI tests' element tree it is no longer there (`testBackToNowComesSixRowsOnAndGoesInsideThat`). Until then it waited behind the bar, transparent, with `accessibilityHidden(true)`, and XCTest found it there and called it hittable.
	- **Could be wrong:** for the 0.25 s of its slide out it is still there; and drawn hidden once at launch, for its width.
	- **Check:** with VoiceOver on, at the next train on the Trains tab, swipe through the tab bar: "Now" should not be read. Scroll seven rows on: it is read; tap it: once the list is back, it is not.
	- **Screenshot:**
	- **Confirmed:**
- [ ] **VoiceOver reads only the trains that can be seen** (2026-12-20, the owner; `ListFrame.heard`, `TrainBlock.heard`). Rows drawn under the header and the column names, behind the tab bar or beyond the screen are hidden from VoiceOver; a row counts as seen with at least half of it in view. Seen in the UI tests' element tree (`onlyTheTrainsSeenAreInTheTree`), not with VoiceOver on a phone. **A guess:** half a row is where the owner wants the line drawn.
	- **Could be wrong:** VoiceOver's own scrolling (three-finger swipe) pages by the scroll view's height, which includes the header; a page may leave a row half under the header unread at the page's top. And a row that is mostly under the header but still partly seen is skipped.
	- **Check:** with VoiceOver on, on the Trains tab, swipe right through the rows from the column names: the first read is the top row in view, the last the row above the tab bar; scroll with three fingers and swipe again: nothing under the header is read.
	- **Screenshot:**
	- **Confirmed:**
- [ ] **PATH yellow on white.** `#FDB827` is 1.7 : 1 against a white card, under the 3 : 1 a thin line wants.
	- **Check:** the Timeline look in light mode, outdoors.
	- **Screenshot:**
	- **Confirmed:**

### The app icon

- [ ] **The dark and tinted icons read on a real Home Screen** (2026-12-18). Drawn for iOS 18 and later's appearances from G5's shapes; seen only as pictures (`docs/visuals/app-icon-2026-12-18/variants.png`).
	- **Assumes:** iOS fills a clear ground with its own dark gradient, and turns the tinted image's lightness into the tint, as the picture imitates.
	- **Shows:** the app's icon on the Home Screen, in Spotlight and in Settings, in Dark and Tinted.
	- **Could be wrong:** the graphite panel too close to iOS's dark ground; the tinted panel too strong or too faint against the eyes and arrow.
	- **Check:** Home Screen › Edit › Customize › Dark, then Tinted with two or three tints.
	- **Screenshot:**
	- **Confirmed:**

### Widgets on a real lock screen

- [ ] **The room on phones nobody has measured on a phone** (the previews use the simulator table since 2026-12-15, `LockScreenRoom.table`).
	- **2026-12-18, the owner:** low priority. The owner's 440-point phone is confirmed; the lock screen widgets on smaller phones are still unchecked on a real phone.
	- **Assumes:** each screen's slot and room as an iOS 27 simulator of that screen drew them (2026-12-15); a screen with no row the nearest smaller row's (393 × 852 → 390 × 844), and 428 × 926 the 430 row's (the owner's A-Q1b, 2026-12-15). Until 2026-12-15: Apple's slot less the 440 phone's margins (146 × 56 on 390 to 402-point phones).
	- **Shows:** how many trains a line names in the previews against the real widget.
	- **Could be wrong:** the preview names one train more or fewer than the lock screen.
	- **Check:** on any phone that is not 430 or 440 points wide, put Default and Packed on the lock screen and count trains against the preview.
	- **Screenshot:**
	- **Confirmed:**
	- **Simulator, 2026-12-15:** measured on nine screens of iOS 27.0 ([Lock screen metrics](shared/lock-screen-metrics.md)): 148 × 58 on 402, 146 × 58 on 390, 143 × 58 on 375 × 812, 141 × 56 on the SE, 153 × 57.5 on the Air, 154 × 60 on the iPhone 11, 158 × 60 on 430; **the previews use these since 2026-12-15** (C1a). Still to see on a real phone.
- [x] **The widget's own measurement reaches the app.**
	- **Assumes:** the widget's view can note the size iOS laid it out in (`SharedStore.noteRoom`), the app reads it, and a size from the widget gallery or another context is rejected (no larger than the slot, at least two thirds of it).
	- **Could be wrong:** nothing is written from a widget's layout pass, or the gallery's size is taken for the lock screen's.
	- **Check:** with a widget on the lock screen, open the Widget tab: nothing should change on the owner's phone (158 × 60 either way since 2026-12-14; 156 × 60 before). On another phone, compare as above.
	- **Screenshot:**
	- **Confirmed:** 2026-12-13, by the owner's report from the phone (440 points): the notes arrive. Round 60 × 60, believed; Rectangle 158 × 36, not believed, because it measured its content and not its room (fixed the same day: the next item).
- [x] **The Rectangle notes its whole room** (fixed 2026-12-13): it measured 158 × 36, the height of its two lines; the note is now a layer under the content that fills the room. Expected on the owner's phone: about 158 × 60, believed.
	- **Check:** with the Rectangle on the lock screen (lock and wake the phone once so iOS draws it), open Settings › Widget room (debug), tap "Copy these numbers" and send them.
	- **Screenshot:**
	- **Confirmed:** 2026-12-14, by the owner's numbers from Settings › Widget room (debug) on an iPhone 17 Pro Max (440 × 956): Rectangle 158 × 60 in its 172 × 76 slot, Round 60 × 60 in 76 × 76, both believed. The 14 × 16 and 16 × 16 iOS keeps are its own content margins (nothing of ours pads the note); the previews now use the slot less those margins on every phone with no measurement ([rules](shared/rules-widgets.md#the-room)).
- [ ] **The lock screen widgets' margins on any phone but the 440-point one** (2026-12-14; since 2026-12-15 the simulator table, `LockScreenRoom.table`): taken as the same 7 and 8 points measured there, and the 440 phone's slot as Apple's 430 row. A share of the slot would differ by under 2 points.
	- **Could be wrong:** a phone with a 72-point slot (iPhone 17, 17 Pro) gives its widgets other margins, or the 440 phone's slot is not 172 × 76.
	- **Check:** on an iPhone 17 or 17 Pro, put the Rectangle and the Round on the lock screen, lock and wake once, open Settings › Widget room (debug), tap "Copy these numbers" and send them.
	- **Screenshot:**
	- **Confirmed:**
	- **Simulator, 2026-12-15:** 6, 7 or 8 points on every side, by the slot (68, 72, 76); the 440 phone's slot is 174 × 76, not 172 × 76, so its margins are 8 all round ([Lock screen metrics](shared/lock-screen-metrics.md)). Still to see on an iPhone 17 or 17 Pro.
- [ ] **Inline's room** (since 2026-12-15 the phone's widest line, measured in the simulator, less today's date and 10.5, a sign 27.5: 296 on 440 with "Tue 15", 267.3 on 402; Apple's width for the screen and 281 on 440 from 2026-12-14; the screen's width less 28 points each side before; a 22.5-point font).
	- **Could be wrong:** the real line holds one train more or fewer; large text sizes.
	- **Check:** Inline's Three trains and Two lines presets on the lock screen against the preview.
	- **Screenshot:**
	- **Confirmed:**
	- **Simulator, 2026-12-15:** the font, gaps and sign are the same on nine screens and at every text size tried; the text's room is each phone's widest line less the date, 15 to about 35 points more than the previews offered; **the previews use it since 2026-12-15** (C1a). The widest line is taken at the low end of what was measured, so a preview may name a train fewer than the lock screen on a line within 5 points of the limit ([Lock screen metrics](shared/lock-screen-metrics.md)).
- [ ] **The simulator's lock screen stands for the phone's** (2026-12-15, [Lock screen metrics](shared/lock-screen-metrics.md)).
	- **Assumes:** an iOS 27.0 simulator lays out the lock screen as a phone of the same screen does; checked only on the 440-point phone (iOS 27.2.1), where rooms, font, gaps and sign agreed.
	- **Shows:** every number on that page for phones other than the owner's.
	- **Could be wrong:** a real phone of another size, or iOS 26, keeps other margins or another widest line.
	- **Check:** on any other phone, Settings › Widget room (debug) and a lock screen picture of the Inline line; compare with the page's row.
	- **Screenshot:**
	- **Confirmed:**
- [ ] **The Inline line's widest is the phone's, and the date comes out of it** (2026-12-15).
	- **Assumes:** the whole line (date, gap, sign, text) stops at one width per phone, so a shorter date leaves the text more room; seen with two dates ("Tue 15", "Di. 15.") on one phone, one more "i" with the shorter.
	- **Shows:** how many trains the Inline line holds on days with a wide date ("Wed 28") against a narrow one ("Fri 11").
	- **Could be wrong:** the room is the widget's own and the second date's extra "i" was rounding.
	- **Check:** the same preset on the lock screen on a "Wed 2x" and a "Fri 1x" day; count the trains.
	- **Screenshot:**
	- **Confirmed:**
- [ ] **The iPhone Air draws a scaled lock screen** (2026-12-15): its rooms are fractional (153 × 57.5, a 57.5 circle) and its widest Inline line is 10 points less than the narrower iPhone 11's.
	- **Could be wrong:** a simulator quirk of the Air only.
	- **Check:** Settings › Widget room (debug) on a real iPhone Air.
	- **Screenshot:**
	- **Confirmed:**
- [ ] **Never seen on a real lock screen:** (the Round and Inline widgets, and Inline's leading warning sign, were seen in the owner's pictures of 2026-12-10, `marketing/screens/2026-12-10`) three lines on the Rectangle, the Large size, the warning sign inside a line of text, a Rectangle counting minutes over an hour.
	- **Check:** add each once and look.
	- **Screenshot:**
	- **Confirmed:**
- [ ] **How often iOS really redraws.** The app asks every 30 minutes and gives two hours of entries; Apple grants some 40 to 70 rebuilds a day.
	- **Check:** leave a minutes preset on the lock screen for a day; note any count that stood still or went wrong.
	- **Screenshot:**
	- **Confirmed:**

- [ ] **A Rectangle line drawn 88% size to keep a train** (`BoardFit`, 2026-12-12). Before a train is dropped, the line is tried a little smaller. Seen in the simulator's previews only.
	- **Could be wrong:** iOS draws the lock screen's text differently, so the widget keeps or drops a different train than the preview; the smaller line looks out of place beside a full-size one.
	- **Check:** put Default and Next two on the lock screen with Live on and compare each line's trains and size with the Widget tab.
	- **Screenshot:**
	- **Confirmed:**
- [ ] **The Inline preview against the lock screen, in font, sign and gaps** (2026-12-14): measured from the owner's pictures of 2026-12-10 on the 440-point phone, the preview now draws 22.5-point regular, a 10.5-point gap after the date, the sign at the small scale with 4.5 points after it, and offers the text 281 points ([rules](shared/rules-widgets.md#the-room-for-a-preview)). Checked against the pictures in a simulator picture of the preview on a 440-point iPhone 17 Pro Max simulator; **not on a phone**, and **assumed** on every other screen.
	- **Could be wrong:** the lock screen of a smaller phone sets the line smaller or with other gaps; 440 gives more than 281, so the preview may still show a train fewer.
	- **Check:** on any phone other than the 440-point one, take a picture of the lock screen with the Inline widget showing a warning sign and of the Widget tab's Inline preview, and send both.
	- **Screenshot:**
	- **Confirmed:**
- [x] **The Inline preview's room is Apple's width** (replaced 2026-12-15 by the phone's widest line less the date, above: no longer assumed) (2026-12-13; on 440, 281 as seen since later on 2026-12-14; since 2026-12-14 the preview uses it: 257 at 440 and 430, 248 at 414, 234 at 402 and 393, 225 at 375; [rules](shared/rules-widgets.md#the-room-for-a-preview)). Apple lists no width for the 402- and 440-point phones (the nearest smaller listed screen's is used) and does not say whether the date is counted (read as not). **Could be wrong the other way now:** on 2026-11-29 the owner's 440-point lock screen showed three trains of "33rd → JSQ 11:01, 11:11, 11:20" where 257 offers two, so the preview may show a train fewer than the lock screen.
	- **Check:** on the 440-point phone set the Inline widget to Three trains; note how many trains the lock screen shows and how many the preview's "room for" says. Then a long two-line look. Say if they differ.
	- **Screenshot:**
	- **Confirmed:**

- [ ] **The Inline second line's own sign inside the text** ("33rd 9:20 · ⚠ WTC 9:25", 2026-12-12). An SF Symbol inside an inline widget's text: iOS may drop it or draw it as a box.
	- **Check:** with an issue on the second line only, put Inline Packed or Two lines on the lock screen.
	- **Screenshot:**
	- **Confirmed:**

### The app's own thresholds

- [ ] **"Now"** (until 2026-12-13 "Back to now"): offered when the home row is out of view and the list stands six rows, or three fifths of what can be seen, away (`BackToTop.items`, `share`).
	- **Could be wrong:** it shows too early on the 44-point looks or too late on Cards.
	- **Check:** scroll each of the four looks slowly both ways and note where it appears.
	- **Screenshot:**
	- **Confirmed:**
- [ ] **Which station is nearest**: a fix under five minutes old, within 1 km accuracy and 30 km of a station.
	- **Could be wrong:** with Precise Location off the station never follows you; underground the last station sticks.
	- **Check:** ride two stops with the app open, then with Precise Location off.
	- **Screenshot:**
	- **Confirmed:**
- [ ] **TestFlight told from the App Store by StoreKit** (`AppTransaction`: sandbox is TestFlight, production the App Store; no answer counts as the App Store).
	- **Shows:** "Support the app" in Settings on TestFlight and debug copies only.
	- **Could be wrong:** the tips show on an App Store copy (a review risk), or never on TestFlight.
	- **Check:** a TestFlight build: Settings shows Support the app a moment after launch. The first App Store build: it never does.
	- **Screenshot:**
	- **Confirmed:**

### Things only a finger or an old phone can show

- [ ] **The tabs' underline follows a sideways swipe** (built 2026-12-12).
	- **Assumes:** the pager reports its place on every frame of a finger's swipe and of the coast after it, and says "idle" in the same moment the selection changes, so the underline never jumps back.
	- **Shows:** the destination tabs on Trains, the line tabs on Issues, the shape tabs on Widget.
	- **Could be wrong:** the underline lags a fast flick, flickers back for a frame when the swipe lands, or does not move at all with a real finger (the simulator was driven from inside the app, not touched).
	- **Check:** on each tab drag slowly between two pages and hold half-way: the underline is half-way and the name changes as you cross the middle; let go both ways; flick fast; tap a tab (it should slide as before). With the phone on its side too.
	- **Screenshot:**
	- **Confirmed:**
- [ ] **The header fade on a phone**, on older phones and after a long time in the background.
	- **Assumes:** eight stacked part-blurs are cheap enough to scroll under at full frame rate; the blurs are set up again on returning from the background and on a change between light and dark; nothing coloured glows through.
	- **Could be wrong:** dropped frames on an older phone; the header fully blurred or not at all after hours in the background.
	- **Check:** scroll each tab fast; background the app for an hour, switch appearance in Control Centre, come back.
	- **Screenshot:**
	- **Confirmed:**
- [ ] **Touches while the keypad shows.** A tap elsewhere taps what is under it and puts the keypad away; a scroll scrolls; a swipe on the strip moves the strip; nothing is ignored for a moment afterwards.
	- **Assumes:** watching the window's touches without taking them (`TouchWatcher`) behaves on a phone as in unit tests. No real touch has ever been made in testing.
	- **Check:** type a count, then tap a tick, scroll, swipe the strip, each as the first touch.
	- **Screenshot:**
	- **Confirmed:**
- [x] **The from station waits for Save with location on** (2026-12-11).
	- **Assumes (my reading of the owner's words):** the pick is a draft the whole app shows while the widgets keep the stored station; no guide is shown with location on; the pair is on the Trains tab only; after Save the station stays put when you move, as a manual pick always did.
	- **Shows:** Cancel and Save above the tab bar on Trains after picking a station by hand.
	- **Could be wrong:** the owner wanted location to take over again later; the buttons are not tappable where they stand (no touch was made in testing); with a draft showing, the widgets and the app disagree until Save.
	- **Check:** with location on, pick Hoboken: the pair slides up, the lock screen still shows the old station; Save, and the widget follows; Cancel on another pick goes back. With location off: no pair, stored at once.
	- **Screenshot:**
	- **Confirmed:** 2026-12-11 and 12, by the owner on the phone: Save, Cancel and the leaving rule behave as expected. (Location never taking over after Save is the owner's choice. Not confirmed here: the widgets following only on Save, on a real lock screen.)
- [ ] **Preset drafts by touch.** Edit one preset, view another, come back, Save; Cancel on a preset only looked at.
	- **Assumes:** what the pictures driven from inside the app show (`/tmp/pathglance-shots/v11/A-*`) is what a finger gets.
	- **Check:** the owner's own scenario on the phone, on Round and Rectangle; run `testPresetDraftsStayWithTheirPresetUntilSaved`.
	- **Screenshot:**
	- **Confirmed:**
- [ ] **The app opens where it was left**, after a real relaunch (swipe the app away, open it).
	- **Check:** leave it on Issues › Hoboken and Widget › Inline; relaunch; run `testTheAppOpensWhereItWasLeft`.
	- **Screenshot:**
	- **Confirmed:**
- [ ] **A real drag, fling and pull to refresh on the train list.** The list is carried by distance and was only ever moved from code in testing.
	- **Check:** fling to another day and back; pull to refresh; swipe between lines mid-scroll.
	- **Screenshot:**
	- **Confirmed:**

---

## 3. Fixed, but never seen fixed on a device

- [ ] **VoiceOver's touch finds what the tab showing draws** (2026-12-24, `ContentView.page`). The other two tabs' headers lay in the accessibility tree at the same places, and a touch on the Widget shape tabs found the Issues line tabs. Each page is now a container, the one showing on top. **Still a guess:** the hidden tabs' contents are still in the tree (the simulator would not drop them), so VoiceOver's swipe from item to item may still reach them.
	- **Check:** turn VoiceOver on, open the Widget tab and touch "Rectangle" with one finger: VoiceOver says "Rectangle widget", not an Issues line. Then swipe right from the title through everything: say whether anything from Trains (the station, the date, "33rd Street") or Issues (a line, an issue, "Archived") is read.
	- **Screenshot:**
	- **Confirmed:**

- [ ] **Typing over the most, then another digit** (2026-12-24, `CountEntry.isFresh(after:wasFresh:)`). 9 in Number of trains to show reads 8; the next digit now takes that 8's place (2 reads 2) where it joined it (82, read 8). Unit- and UI-tested in the simulator only.
	- **Check:** open the field, delete, type 9 (it reads 8, the phone taps), then 2: it reads 2 and Cancel and Save show.
	- **Screenshot:**
	- **Confirmed:**

- [ ] **A delete right after opening a count's field erases the number** (2026-12-24, `DigitField`). Tapped on the left of the digit, the caret went in front of it and a delete did nothing. Now the caret starts after the number. UI-tested in the simulator only.
	- **Check:** on the Widget tab tap the very left edge of Number of trains to show's field, then delete: the field is empty. Tap again elsewhere and type 4: it reads 4.
	- **Screenshot:**
	- **Confirmed:**

- [ ] **The tab bar is gone for VoiceOver while a count is typed** (2026-12-24, `PinnedFooterBar`). It stayed there unseen, its buttons readable. Now its room is kept empty and the bar drawn again when the keypad goes. UI-tested in the simulator only.
	- **Check:** on the Widget tab tap a count's field; with the keypad up nothing moves above it and Cancel and Save ride on the keypad once the number differs. Put the keypad away: the tab bar is back where it was, with no jump. With VoiceOver on and the keypad up, no tab is read.
	- **Screenshot:**
	- **Confirmed:**

- [ ] **VoiceOver on the Trains tab no longer reads a Widget preset** (2026-12-24, `WidgetView`). The Widget tab's pinned strip kept a preset card in the accessibility tree while another tab showed. Seen gone in the UI test's tree only.
	- **Check:** turn VoiceOver on, open Trains and swipe through everything on screen: nothing names a widget preset ("Departure board", "Default"). Open the Widget tab: the chosen preset is read there.
	- **Screenshot:**
	- **Confirmed:**

- [ ] **The first drag on the Trains list after launch scrolls** (2026-12-24, `ListWindow.keepingTop`). It could snap back under the header and lose the drag: the scroll view began counting the header as its inset at the first touch, which read as a banner coming. Seen fixed in the simulator only (UI test three runs in a row, the `listAim` log).
	- **Check:** launch the app fresh on Trains, with a banner showing; the very first thing you do is drag the list up slowly by three or four rows. It follows the finger and stays there; it does not jump back to the next train. Then close a banner with its X while the list is at rest: the same train stays under the column names.
	- **Screenshot:**
	- **Confirmed:**

- [ ] **The Widget tab's strip and dots no longer drop when Cancel and Save come** (2026-12-24, `Carousel`). Seen in simulator frames, not on the phone: the page's bottom room reached the strip's scroll view and grew under the cards by about 72 points. `testDefaultLeadsEveryStripAndDotsChooseAPreset` holds the dots' place. At rest the strip is 5 to 6 points higher than before.
	- **Check:** Widget tab, Rectangle: change any option (or tap another preset's dot). Cancel and Save slide up; the cards, the dots and the first setting do not move. Do the same on Round and Inline.
	- **Screenshot:**
	- **Confirmed:**

- [ ] **Demo mode on the phone** (2026-12-18, `DemoMode`, `DemoFeed`). Seen only in the iPhone 17 Pro Max simulator: the fixed clock, the sample trains and issues, every scene of `scripts/shots.sh`, light and dark, upright and on its side. Not tried: a Debug build on the phone with the arguments in the scheme, and that a normal launch afterwards shows the phone's own station, schedule and issues again (nothing is stored, by the code and `DemoModelTests`).
	- **Check:** Xcode › Edit Scheme › Run › Arguments: `-demo YES -skipWelcome YES`; run on the phone: Trains says "Today · Wed, Dec 16" and 33rd in 4 min. Remove the arguments and run again: today's date, PATH's trains, your station.
	- **Screenshot:**
	- **Confirmed:**

- [ ] **The station button opens the station list again** (2026-12-14, `TabBarRow`). It turned blue and nothing opened, upright and on its side: the accessory was laid out twice (once hidden, for its width) and its popover was asked of both. Now it is drawn once. Seen in the simulator by opening the list from code (`AppModel.editFavorites`) in a window upright (402 × 874) and on its side (874 × 402): a popover was presented both times and pictured; a finger's tap and a turned phone not tried.
	- **Check:** Trains, upright and on its side: tap the round station button left of the tab bar. The station list opens above it; a tap on a station changes it; a second tap on the button closes the list.
	- **Screenshot:**
	- **Confirmed:**

- [ ] **The Timeline look scrolls without lag, and its rail starts and stops with each day** (2026-12-14, `RailColumn`, `TimelineRail`). The rail is one drawing per block of rows (20 then, 4 since 2026-12-15); measured in the simulator only (6.2 ms a step against 7.1 to 7.6 before). **A guess:** what the owner felt on the phone was the rail; the phone may lag for another reason the window probe does not see (the header's fade over the rows, ProMotion's shorter frame).
	- **Check:** Trains in Timeline: fling through a few days, up and down. No stutter. At the last train of a day no line runs below its dot, at the first none above; at "From here: to 33rd via Hob" and back to one line, the two-colour rail runs down to the note's line.
	- **Screenshot:**
	- **Confirmed:**

- [ ] **The headers look the same after the containers were given one `BlurView`** (2026-12-13: `HeaderContainerView`, `FooterContainerView`, `BlurView`). Nothing was meant to change on screen; the tab bar stays clear. **A guess:** a footer asked for Apple's blur over the tab pages draws the custom fade, since it lies in no scroll view's bar; nothing asks for it today. Seen in simulator pictures only.
	- **Check:** Settings › Header: switch Apple's and Custom and scroll each tab and a sheet; the headers look as yesterday, and nothing appears behind the tab bar.
	- **Screenshot:**
	- **Confirmed:**

- [ ] **The room under every page's content** (2026-12-13, `BottomRoom`, `FullScreenView`): the last card, option or train rests 12 above the tab bar, Cancel and Save, or a lifted "Now", and nothing jumps when Cancel and Save come and go. Measured in a probe; not on a phone. **A guess:** a hidden "Now" that would rise above the bar still keeps its room (on a 402-point phone upright before part D of this round), which leaves a larger gap on Issues and Widget there. In the probe's first pass after launch the room was read from the bar's place on screen, which was wrong there and later hung the app on a turn; since the room is worked out from sizes (same day) the first pass measures as the others (102, and 174 with Cancel and Save).
	- **Check:** scroll Issues, each Widget shape and the Trains list to their ends; the last thing stands a little above the tab bar. On the Widget tab change a setting so Cancel and Save show: the end moves up above them. Right after launch, the Issues header is softened.
	- **Screenshot:**
	- **Confirmed:**

- [ ] **"Now" beside the tab bar upright, at the edge on its side** (2026-12-13, `TabBarRowLayout.outerFollowsBar`, `alignsWithHeader`). Upright it should stand beside the pill, symmetric with the station button, and slide out from behind the bar; on its side at the right edge level with the header's look button, sliding from the edge. **A guess:** "landscape" read as a compact height is what the owner means on every phone. Seen in simulator pictures (`/tmp/pathglance-shots/v25/D-*`); never turned by hand.
	- **Check:** Trains upright: scroll away until "Now" shows; it comes out from behind the bar on the right. Turn the phone both ways: it stands at the right edge under the header's round button, and slides in from the edge. Tap it each time.
	- **Screenshot:**
	- **Confirmed:**

- [ ] **A new date ends the card** (2026-12-13) in Timeline and Countdown (Grouped, Compact and By hour too until they were removed on 2026-12-18); Default (no card) keeps its divider, and is the default look. Seen in simulator pictures (`/tmp/pathglance-shots/v25/G-*`), not on a phone.
	- **Check:** in each look scroll past midnight: the day's card ends with rounded corners, the date stands between two cards, the next day's card starts. Scroll fast through a few days: nothing jumps.
	- **Screenshot:**
	- **Confirmed:**

- [ ] **The Trains column names are white in dark, black in light** (2026-12-13), in every look. Not seen on a phone.
	- **Check:** read "J Sq", "33rd" over rows passing under them, with Apple's effect and with Custom.
	- **Screenshot:**
	- **Confirmed:**

- [ ] **Apple's header effect against the custom fade, on the phone** (the owner, 2026-12-13: "I still want to test again"). Settings, Header (named "Header blur" until 2026-12-13): "Apple's" or "Custom", applied at once. In the simulator under Apple's (`/tmp/pathglance-shots/v24/`): Trains and Widget blur under their headers, sheets too (their header now sits in the sheet's bar); **the Issues tab does not blur at all** (rows read through the title and line tabs); on a phone's side the Trains rows under the column names stay dimmed where the banners stood once they leave with the title. A sheet at half height still rises when pushed up. Pictures only, no finger. [FolledoUI handoff](shared/folledoui-handoff.md#why-headerfade-exists)
	- **Check:** with Apple's: scroll each Issues line (expect sharp rows under the tabs), each Widget shape's settings under the strip and dots, each Trains destination; on its side scroll Trains until the banners leave; open a train's stops, push up and pull down; Settings itself. Switch light and dark, turn the phone, then switch to Custom and compare. Say which reads better where.
	- **Screenshot:**
	- **Confirmed:**

- [x] **The header is a share of Apple's soft edge at every height** (the owner, 2026-12-13; measured again 2026-12-14; height by height 2026-12-15, [UI](shared/ui.md#glass-headers)). Apple's was measured in the simulator to blur about 1 point at the pinned edge and about 7 from a quarter of the way up, and to take 0.2 of the contrast at the edge and 0.73 from half way up, light and dark alike; Custom draws the slider's share of both at every height (75% by default, Settings › Header, 50% to 150%), and Apple's 42-point dimming tail under the edge at the same share. A value an earlier slider kept is forgotten at launch. **Guesses:** that Apple's profile on the Trains tab upright (pinned 212.7 points down) holds, as a share of the pinned height, for every header (the other tabs, sheets, landscape); that the dark material takes about 15% of the contrast where the blur is strong, as measured, on every phone; that the simulator's blur is the phone's; that 42 points of tail reads the same on a phone. **Measured:** 100% reads within about 10% of Apple's blur and dimming above the bar, and the shares scale as the slider says (table in UI). Until 2026-12-15 one blur at every height (1.8 points, 0.85 dimming), which read clearer than Apple's toward the top.
	- **Check:** on the phone, Custom at 100% beside Apple's (Settings › Header) on each tab and a sheet: the top as blurred and as dim as Apple's, the rows near the bar as clear; then 75%: three quarters at every height.
	- **Check:** scroll each tab and a sheet beside UsualSpots: say if the soft edge reads the same; look at rows passing behind the Trains column names and the preset strip.
	- **Screenshot:**
	- **Confirmed:** Custom as a share of Apple's and the slider in Settings › Header approved (seen on the owner's phone 2026-12-18).

- [ ] **Swipes on its side feel like upright** (the owner, 2026-12-13): the tab pagers page by the system's paging, the preset strips coast at a pager's pace, and between their ends the strips' neighbours show equally up to both screen edges ("Equal on screen"). Measured from code (paging on, pages at whole widths, the fast pace); never swiped by a finger.
	- **Check:** on its side both ways, swipe between Trains destinations, Issues lines and Widget shapes, and along each preset strip: each should snap as upright, not glide; the strips' peeks look the same at both edges.
	- **Screenshot:**
	- **Confirmed:**

- [ ] **Cancel and Save as words filling the footer** (the owner, 2026-12-13). Upright they share the page's width less the margins; on its side the pair is 560 wide, centred over the tab bar. Seen in pictures (`/tmp/pathglance-shots/v23/B-*`).
	- **Check:** pick a station by hand (location on) and edit a preset: the pair fills the width upright; on its side it is centred and does not reach the screen's edges; type a count: the same over the keypad. Say if 560 looks too wide or too narrow on its side.
	- **Screenshot:**
	- **Confirmed:**

- [ ] **"Now" as the tab bar's trailing accessory** (the owner, 2026-12-13). On a 402-point phone upright it stands 12 above the tab bar at the right margin (it is two points too wide for the bar's row), and 12 above Cancel and Save while they show; on a 440-point phone upright and on any phone on its side it stands level with the bar, at the page's right side (16 from the edge, or from the housing). It slides in from the right edge; it and the station button hide while a sheet is up. Seen in pictures (`/tmp/pathglance-shots/v23/A-*`), the tap made from code.
	- **Check:** on the phone (440 points) scroll the Trains list away: "Now" slides in level with the tab bar at the right; tap it. Pick a station by hand (location on) so Cancel and Save show, scroll away again: "Now" stays in the bar's row. Open a train's stops: both round buttons go; close: they come back. On its side both ways: "Now" at the right, clear of the housing.
	- **Screenshot:**
	- **Confirmed:**

- [ ] **A header with no blur for a moment** (seen 2026-12-13 in two simulator pictures, not reported). **Looked into 2026-12-13, not reproduced as a gap:** a probe counted the header's blur layers and took pictures 50, 150, 300, 600, 900, 1,500 and 3,000 ms after the first sheet of a launch and after a station change (`/tmp/pathglance-shots/v23/G-*`, `G-log.txt`). After the first sheet all eight layers had their blur at every moment. After a station change, at 50 ms the new pager had no layers yet, and nothing to blur either: its lists were still "Loading trains" on the page's plain background; from 150 ms on all eight were there and the rows under the header were blurred. A station change or a sheet does not make the blurs new (`BlurRebuild` answers only a change of appearance and a return to the front); a new pager makes new ones, held within its first frames. Nothing changed. Found on the way and fixed: "Now" stood beside the tab bar for those first moments, because the old list's "away" was kept while the new ones loaded.
	- **Check:** change station from the list, and open a train's stops right after launch: say if the header ever shows the rows sharp under it for more than a blink.
	- **Screenshot:**
	- **Confirmed:**
- [x] **A preset strip keeps its pick through a turn** (found 2026-12-13 by a probe, not reported): turned on its side and back, every strip handed its pick to its first or second preset (27 of 27 checks); now none. Not on a phone.
	- **Check:** pick a middle preset on each shape, turn the phone on its side, then upright: the same preset stays picked, with no Cancel and Save appearing.
	- **Screenshot:**
	- **Confirmed:** 2026-12-13, by the owner on the phone: the preset strips in landscape behave.
- [ ] **Preset strip peek (debug)**, a Settings card in debug builds (the owner's request, 2026-12-13). Seen in pictures (`/tmp/pathglance-shots/v22/F-*`); the choice is the owner's.
	- **Check:** on its side on the Widget tab at a middle preset, try each of the three in Settings and say which to keep.
	- **Screenshot:**
	- **Confirmed:**
- [x] **Content clear of the header's fade at rest** (the owner, 2026-12-13: the stop sheet's banner blurred at its top). The first content of every tab but Trains, and of every sheet and popup, now starts half a padding (7) under where the fade ends. Seen in pictures of every sheet and tab, dark and light (`/tmp/pathglance-shots/v22/E-half-*`; a whole padding for comparison, `E-full-*`); not on a phone.
	- **Check:** open a train's stops with a banner showing: its top edge should be sharp. Settings, an issue, the welcome note, the Issues and Widget tabs at rest: nothing at the top blurred. Say if the room under the headers now looks too large.
	- **Screenshot:**
	- **Confirmed:** 2026-12-13, by the owner on the phone: the stops sheet's banner is sharp with the new padding under the glass.
- [x] **A tab's Cancel and Save over the Settings sheet** (the owner, 2026-12-13). Now a page's footer lies under its sheets and popups and the tab bar over them (`ScreenLayers`). Seen in pictures (`/tmp/pathglance-shots/v22/B-*`): Settings over the Widget tab with a preset edited, upright and on its side; a train's stops and an issue over Trains with a station picked; the welcome note over that; the keypad with Cancel and Save over it. Not on a phone.
	- **Check:** edit a preset on the Widget tab so Cancel and Save show, open Settings: they should be hidden by the sheet while the tab bar stays over it; close it: they are back. The same on Trains with a station picked by hand (location on) and a train's stops open. Type a count: Cancel and Save ride on the keypad.
	- **Screenshot:**
	- **Confirmed:** 2026-12-13, by the owner on the phone: the footer is under sheets and the tab bar over them.
- [x] **The header blur slider lagged under the finger, and could not reach its right end** (owner's reports, 2026-12-12). The knob and the percentage follow the finger and the headers change on release; the slider now runs on its twelve stops, so 15% and 70% are both reachable; "Reset to default" under it sets 35%. Unit-tested; the slider was never dragged by a finger, and whether a tap on the track reports a begin and an end of editing on the phone was not seen (either way the value is applied).
	- **Check:** Settings, Header blur: drag the knob to the right end (70%) and the left end (15%); it should keep up with the finger and the percentage change as it moves; the headers change when you let go. Tap Reset to default: 35%, and the row greys.
	- **Screenshot:**
	- **Confirmed:** 2026-12-13, by the owner on the phone: the slider reaches both ends (15% and 70%) and Reset to default is under it.
- [x] **Text size changes as the knob moves again** (the owner, 2026-12-13: it caused no lag; from 2026-12-12 to then it changed on release). Header blur still changes on release. Unit-tested; never dragged by a finger.
	- **Check:** Settings, Text size: drag across the stops; the app's text should change at each stop under the finger and the slider stay under it. Header blur: the headers change only when you let go.
	- **Screenshot:**
	- **Confirmed:** 2026-12-13, by the owner on the phone: Text size is live.
- [x] **A turn keeps the page that is underlined** (the owner, 2026-12-13: Inline underlined, Rectangle showing, after dragging on its side and turning upright). Reproduced and fixed in a probe on every page of Trains, Issues and Widget, turning at rest, after a drag let go and in the middle of a drag (`/tmp/pathglance-shots/v22/C-log.txt`: 18 of 45 wrong before, none after); the preset strips have the same rule, seen only in pictures.
	- **Check:** on the Widget tab pick Inline, turn the phone on its side, drag the page a little and let go, turn it upright: Inline is both underlined and showing. Do it again turning while your finger still holds the page. The same on Round, on Issues' lines and on Trains' destinations, and with a preset strip moved to its middle.
	- **Screenshot:**
	- **Confirmed:** 2026-12-13, by the owner on the phone: the pager keeps its selection after a turn.
- [x] **The Trains list thrown back to now where today ends** (owner's reports, 2026-12-12: on its side "keeps showing the same schedule", then "right when showing the last train for today, it goes back to the now"). Reproduced in the simulator where a day's own banner ends (driven from inside the app to Dec 25 and scrolled into Dec 26): the app hung, upright and on its side, because the banners followed the day, the lists' inset followed the banners and the day followed the inset. Fixed the same day: the inset is the header at rest (`HeaderRoom`). Seen fixed in the simulator (pictures `/tmp/pathglance-shots/v21/A2-*`, the inset 228 on its side and 290 upright at every step). **A guess that this is what the phone met**: it needs today to carry a note of its own (the app learned today runs another schedule), which was not seen; scrolling from today into tomorrow with no such banner never failed in the simulator, by moves told to the scroll view, never by a finger.
	- **2026-12-13, the owner: still there on its side**, with no day's own banner involved. **Not reproduced** by a finger's own sequence either: a probe gave the list's scroll view a finger (it said it was tracking, dragging and decelerating, and its delegate heard begin dragging, 12-point steps, end dragging with a velocity and a target, deceleration steps and end decelerating), 240-point drags with 360-point flings, 2,400-point flings, drags let go with no fling and short flicks, on its side both ways and upright, in Default, Timeline and Cards, from now past today's last train well into tomorrow: the list never went back (`/tmp/pathglance-shots/v22/A-*`, `A2-*`). The scroll phases it saw were the real ones (interacting, decelerating, idle). Measured on its side: the room the list has between the header (235) and the tab bar is **85 points**, less than two rows, and Back to now and the tab bar lie over most of the list. **Debug builds now log every move of the list made by code** (category `listAim`, below), and every Back to now and second tap on the Trains tab.
	- **2026-12-14, the owner's log from the phone** (on its side, iPhone 17 Pro Max, rows 57 high, 2,981 children): three times, scrolling on by finger (`phase interacting`), the offset fell back exactly 684 points, 12 rows (56,487.67 → 55,803.67; 56,488.0 → 55,804.0; 56,491.33 → 55,807.33), with no move of ours (`aimed=false`, no `settle`, `go`, `again` or `keepTop`), the height (440) and the content (169,917) unchanged, the top inset 172.67 after. **Read from the numbers:** each fall came right after the offset passed 56,487 (991 rows of 57), where the drawn children change (the block of rows 960 to 979 leaves the top, `ListFrame.rows(around:)`), and 2 to 6 points after the child leading the list became 994 (tomorrow, the header's day changing at 56,485.33). The two cannot be told apart from these lines. **Not reproduced** in the simulator: a probe turned the app's scene on its side (874 × 402), drew the whole Trains tab at the large and the largest text size (rows 44 and 58, the same 2,981 children), told the scroll view a finger began dragging (the list logged `phase interacting`) and moved it 2 points at a time for 1,800 points from 11 PM past today's last train into tomorrow: no fall, at any block or at the day. So nothing was changed by guess. **The log now says more** (Debug only): each change of the children drawn (`drawn 960..<1020->980..<1020 at offset …`), each change of the header's day (`header day 20261214->20261215`), and for every jump the insets and the content's height before and after, the children drawn and whether a finger was moving. The next log tells which comes first.
	- **2026-12-15, found and fixed in the simulator.** The owner's screen recording (on its side, Timeline) shows the list falling back in one frame from 3:18 AM tomorrow to 10:06 PM today, 15 rows, twice at the same place; the header's day had changed five rows before. Reproduced in the simulator (iPhone 17 Pro Max on its side, a probe moving the list's scroll view 6 points a frame): six falls of 660 points (15 rows of 44), each right after the block at the top of what is drawn left (`drawn 1080..<1140->1100..<1140`), never at the day. **The cause:** each block of 20 rows was a lazy stack of its own, and the scroll view kept the list's place by one that had gone. **Fixed:** the blocks are plain stacks of 4 rows, with 50 points drawn beyond each end (`TrainBlock`, `ListFrame`); no fall in any look, on its side or upright, in the probe; checked again by a probe of the whole app on 2026-12-16 (12 falls of 660 points with the lazy blocks put back, none with the fix); the unit test `TrainLookCostTests.steppingOnOnItsSideNeverFallsBackWhenABlockLeavesTheTop` does not reproduce the fall alone ([Trains](app/trains.md#the-fall-on-its-side-past-todays-last-trains)). **Not seen on a phone, nor with a finger.** Also check that a fast fling never shows empty rows at the edges (the margin is 50 points now, 600 before) and that scrolling does not lag.
	- **How to read the log:** connect the phone to the Mac, open Console.app, pick the phone, press Start, and type `listAim` in the search field (or `subsystem:com.samuelfolledo.PathGlance category:listAim`). Reproduce the jump, then copy the lines from just before it. Each says why the list moved (`page move (rebuilt)`, `settle go/stay/shift`, `go`, `again`, `keepTop`, `Back to now tapped`, `tab Trains tapped again`), with the offset, the insets, the room, the row and the row the list was on.
	- **Check:** on its side on Trains, scroll from now past today's last train into tomorrow, both ways the phone can lie, then upright; the list should keep going and "Back to now" bring it back. Say whether a banner came or went as the day changed, and where your thumb was (on the list, or near Back to now or the tab bar).
	- **Screenshot:**
	- **Confirmed:** Scrolling past midnight on its side, in the Trains and Widget tabs, approved (seen on the owner's phone 2026-12-18).
- [x] **On its side the Trains banners leave with the station title** (the owner's request, built 2026-12-12). Seen in simulator pictures at rest and scrolled, and upright unchanged; the move itself and a finger's scroll never seen.
	- **Check:** on its side on Trains with a banner showing, scroll the list on: as "From …" gives way to the date the banner goes and the column names rise, with no jump of the rows; scroll back or tap Back to now and it returns. Upright the banner should stay however far you scroll.
	- **Screenshot:**
	- **Confirmed:** 2026-12-13, by the owner on the phone: the banner leaves with the title in landscape.
- [ ] **Banners have a solid fill** (the owner's request, built 2026-12-12). Seen in simulator pictures only, dark and light.
	- **Check:** on Trains with a banner showing, scroll the list: rows blur above and below the banner and never show through it; open a train's stops: the banner in the sheet is solid too; the Widget tab's legend the same. In light and dark the banner's colour should look as it did.
	- **Screenshot:**
	- **Confirmed:**
- [x] **The header getting more solid** (owner's reports, 2026-12-12: the more one swipes; after turning the phone and changing stations; "sometimes when switching from light mode to dark mode"). **Reproduced 2026-12-12** with changes between light and dark: every blur layer of a fade at the system's whole blur until the next change. The system also changes appearance by itself each time the app leaves the screen (the app switcher's pictures), which is how swipes and turns could seem to do it. Fixed the same day: a fade's blurs are made new after any change of appearance and on return to the front, never set up again in place ([Components](shared/components.md#a-blur-is-never-held-twice-it-is-made-new-2026-12-12)). Measured fixed in the simulator over 60 changes mixed with turns, station changes, swipes, the blur setting and sheets; not seen on a phone.
	- **Check:** on Trains with rows under the header, switch the phone between light and dark ten times from Control Centre, leave the app and come back ten times, turn it and change station; the header should look as it did at the start each time. Say if it ever shows no blur at all for more than a blink.
	- **Screenshot:**
	- **Confirmed:** 2026-12-13, by the owner on the phone: the header no longer goes solid after changes between light and dark.
- [ ] **On its side, a second or third destination's list standing to the left, with the next page showing at the right** (seen in pictures, 2026-12-12; also the Issues tab's lines). The Trains and Issues pagers now align each page to the room instead of paging by a fixed step; seen fixed in the simulator after tab taps, never by a finger's swipe. The Widget tab's shapes are not changed yet and still drift.
	- **Check:** turn the phone on its side; on Trains tap WTC, then JSQ, then swipe back and forth; the list's left edge should stay under the header's, and nothing of the next list at the right. The same on the Issues tab's lines. Also upright: a swipe should still turn exactly one page and feel as before.
	- **Screenshot:**
	- **Confirmed:**
- [ ] **On its side, the welcome note's points cut to one line each, and the loading screen's credit cut off at the bottom** (seen in pictures, 2026-12-12). A popup now scrolls when the screen is too short for it; the loading screen's words are their text styles' own size under 568 points of height, and the launch screen's too. Seen fixed in the simulator; the launch screen sideways never seen.
	- **Check:** with the phone on its side, open the app after deleting it (the launch screen, then the loading screen: the credit whole at the bottom), then the welcome note (every point whole; scroll to Got it).
	- **Screenshot:**
	- **Confirmed:**
- [x] **With the phone on its side, content keeps a margin inside the housing and a margin from the other edge; cards no longer run to the edges** (the owner's request, built 2026-12-12; it replaces that morning's cards to the screen's edges). Seen in pictures both ways round, each tab, dark and light, upright unchanged. **A guess the app makes:** which side the housing is at is taken from the way the interface is turned ("landscape right": the device's top at the left), as the system documents it; the simulator's pictures do not show the housing, so it was never seen to be the right side.
	- **Check:** turn the phone on its side with the island at the left: cards, rows and the banner should begin a little right of the island and run to 16 points from the right edge; turn it the other way: the mirror image. If the wide margin is on the side away from the island, the mapping is the wrong way round. Turn straight from one side to the other: the sides should change places smoothly. Upright nothing should have changed.
	- **Screenshot:**
	- **Confirmed:** 2026-12-13, by the owner on the phone: the landscape margins.
- [ ] **One top padding in every orientation** (the owner, 2026-12-13; it replaces the fifth rule of 2026-12-12). The header's first row now starts 12 under the top safe edge upright (it was 8) and 12 under the screen's top on its side (it was 14): the round button's glass about 16 under the island upright and 5.5 under the top on its side. Pictures `/tmp/pathglance-shots/v23/C-after-*` (12) and `C-eight-*` (8, which left the glass 1.5 from the top on its side).
	- **Check:** upright and on its side, look at the room over "From …", "Issues" and "Widget" and their round buttons: say if 12 should be more or less (one number, `Theme.Spacing.top`).
	- **Screenshot:**
	- **Confirmed:**
- [x] **On its side the preset strips rest clear of the island, with the same peek at both sides** (the owner's request, built 2026-12-12). Seen in pictures at the first, a middle and the last preset of each shape, both ways round, and where it rests after a tap was measured; **never swiped by a finger**, so where a swipe comes to rest (the rule's rests, by a custom scroll target) was not seen. The strip is drawn under the island's side, so more of the neighbour shows there than at the other side though the peeks inside the usable area are equal.
	- **Check:** on its side on the Widget tab, swipe each strip: it should stop with the first preset whole beside the island, the last whole at the other end, and between them the same sliver at both ends of the usable area; a preset that comes whole should stop looking faded. Round on a 402-point phone fits whole: nothing should scroll. Say whether the larger piece showing beside the island looks wrong.
	- **Screenshot:**
	- **Confirmed:** 2026-12-13, by the owner on the phone: the strips in landscape, apart from the page and underline coming apart after a turn (fixed 2026-12-13, see below).
- [x] **A sheet's header is glass** (the owner's request, built 2026-12-12). Seen in pictures, dark and light: Settings, a train's stops, an issue. The room a half-height sheet can scroll is what it was (measured), but **no sheet was dragged by a finger**: the three earlier attempts failed on exactly that.
	- **Check:** open a train's stops (half height): push up on the stops, the sheet should rise, not the stops scroll under the header; pull down, it should lower and close. Open Settings, scroll: the cards should pass under "Settings" softened, the title readable. The same in an issue's sheet and the welcome note.
	- **Screenshot:**
	- **Confirmed:** 2026-12-13, by the owner on the phone: the glass sheet headers.
- [x] **A second Trains list sliding in after a station change, with a heavier header** (owner's report, 2026-12-11). Fixed by one pager per station and no animation around the change; seen fixed in a probe that counts the fades on screen, never by a finger on the menu.
	- **Check:** on Trains, tap WTC or NWK, then pick another From station in the menu, several times, also Cancel.
	- **Screenshot:**
	- **Confirmed:** 2026-12-11, by the owner on the phone: the duplicated Trains view is gone.
- [x] **Back to now level with Cancel and Save, then jumping sideways as it rose** (owner's reports, 2026-12-11). Now it rises by its overlap with the footer, 12 points clear, only where the two meet; on its side the phone shows them side by side. Seen in pictures, one of them caught mid-rise; the motion itself never seen.
	- **Check:** pick another From station with location on, scroll the list three hours on.
	- **Screenshot:**
	- **Confirmed:** 2026-12-12, by the owner on the phone: it moves straight up and stays level with the pair in landscape.
- [ ] **Taps and swipes ignored for about a second after the keypad goes** (owner's report, 2026-12-04). Fixed by not redrawing what has not changed; measured in the simulator only (about 200 ms as the keypad closes). Since 2026-12-11 a typed count redraws the preview as it is typed, which is new work on that path.
	- **Check:** type a count, tap elsewhere, tap again at once.
	- **Screenshot:**
	- **Confirmed:**
- [ ] **The Inline widget "does not apply" a change** (owner's report on build 2, 2026-11-30). Every edit is sent on Save; what was seen is taken to be the line having no room. Never checked on the lock screen.
	- **Check:** change Inline's trains from 1 to 2 with the station hidden, Save, look at the lock screen.
	- **Screenshot:**
	- **Confirmed:**
- [ ] **The Large preset's text running past its card** (2026-12-02). Not reproduced; every look measures inside its slot.
	- **Check:** Large on the lock screen and in the strip.
	- **Screenshot:**
	- **Confirmed:**
- [ ] **A row jumping when a swipe hands the choice to another preset card** (2026-12-03). Seen gone in a simulator recording only.
	- **Check:** swipe the Rectangle strip one card at a time and watch the first settings row.
	- **Screenshot:**
	- **Confirmed:**
- [ ] **The same schedule filed again at every download** (builds 1 and 2). Entries holding the same trains are folded when Settings opens.
	- **Check:** Settings › Schedule after a week: one entry per real schedule.
	- **Screenshot:**
	- **Confirmed:**
- [x] **The Timeline look's rail glowing up the header as a blurred yellow column**: *no longer a bug. The owner chose the lighter glass on 2026-12-11 and accepts colour showing through.* (fixed 2026-12-11 with the new fade, then taken back). Seen gone in simulator pictures only (`/tmp/pathglance-shots/v11/C-dark-trains-timeline-at-rest.png` against `v10/C-dark-timeline-dividers-tonight.png`).
	- **Check:** Timeline look, dark mode, on the phone.
	- **Screenshot:**
	- **Confirmed:**
- [ ] **"No live trains" lasting as long as its gap** (2026-12-05): a gap every look keeps seeing is never forgotten. Unit tests only.
	- **Check:** during a long real gap, the banner stays until trains come back.
	- **Screenshot:**
	- **Confirmed:**
