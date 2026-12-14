# Decisions: Trains

Decisions about the Trains tab: its header, banners, train list and rows, the station list, and the schedule and live times as that tab shows them.

Newest first, one bullet per decision, worded as it was written on the day. A bullet marked **Replaced** links to the decision that took its place. The index of every decision is [`README.md`](README.md); the owning doc under [`app/`](../app/README.md) or [`shared/`](../shared/README.md) says how it works now and wins when the two disagree.

## 2026-12-14

- <a id="d-20261214-03"></a>**A date divider's words and its two lines are one colour in every look: the primary label colour, white in dark mode and black in light; today's stays in the brand colour.** The owner: "in every list look, the date divider's text and its horizontal lines are the same colour: white in dark mode (primary label colour, not grey; black in light). Today's date may stay blue." Until then the words were grey and the lines the separator colour. One view draws it for every look (`TrainSlotView.dayDivider`). → [Trains](../app/trains.md#train-rows)

## 2026-12-13

- <a id="d-20261213-03"></a>**Default is now the rows on the page, and the old Default is "Grouped": a card a day, the card ending where a new date starts, as in Timeline, Countdown, Compact and By hour.** The owner: "In TrainsView, can you make Plain the default look and rename the current plain to something else. Also if it's a new date (for current default [not the plain that will be the new default], Timeline, Countdown, Compact, and By Hour), end the section so it is obvious that it is a new date." `TrainsLook.plain` is named "Default" and is `defaultLook`; `TrainsLook.grouped` (stored word `standard`) is named "Grouped"; the menu lists the default first. A new date ends the card in every look with a card (`endsSectionAtNewDay`, `sectionEdges`): the day divider stands on the page between two cards at its usual height, so no row changes height. **My choices:** the name "Grouped" (iOS's own word for rows on cards) over "Card" (too close to Cards) or "Classic"; a rider's stored choice is kept rather than moved (an open question in the Trains doc). Replaces the names and the default of [2026-12-04](trains.md#d-20261204-13) in that part. → [Trains](../app/trains.md#looks)

- <a id="d-20261213-02"></a>**The Trains column names are in the primary label colour, white in dark and black in light, in every look.** The owner, answering 8a: "Readable enough in both custom and Apple's built in, but make the column's title white instead of gray to make it more readable." One view draws the names for every look (`TrainListPage.columnNames`); the "Hidden" line stays grey. → [Trains](../app/trains.md#column-names)

- <a id="d-20261213-01"></a>**Debug builds log every move of the train list made by code.** The owner saw the list go back to now again and again on its side, scrolling past today's last train (2026-12-13). A probe that scrolls the way a finger does (the scroll view's tracking, dragging and decelerating, and its delegate's whole sequence) did not reproduce it on its side either way, upright, in three looks. So nothing was changed by guess: `ListAimLog` (category `listAim`) logs each move with its reason and the offset, insets, room and row, and Back to now and a second tap on the Trains tab, in Debug builds only. → [Trains](../app/trains.md), [watchlist](../watchlist.md)

## 2026-12-12

- <a id="d-20261212-51"></a>**A list told to go where it already stands has arrived.** Found while taking pictures: told to go to the next train while standing at it, the list kept waiting for a scroll, and undid the next scroll that no finger made. Now, when only where the list is told to go has changed and it is there, it is done (`ListSettle.keepsLayout`). → [Trains](../app/trains.md#back-to-now)

- <a id="d-20261212-46"></a>**On a phone on its side the Trains banners leave with the station title.** The owner: "Let's add the same logic to hide/show the from station title on the banner, but only in landscape. This shouldnt be the default behavior for banners in FolledoUI (so this should be a parameter that has a default value of not showing/hiding banner like this). Make sure the header container's height updates properly and a phone on landscape and compact only". Built as `BannerHiding` on the banner stack, `.never` by default; Trains asks for `.withTitleOnACompactPhone`. The column names and the fade follow the banners' height; the lists' inset does not ([the banners' room](#d-20261212-40)). Answers, for the Trains header, [what to do with a tall header on a phone's side](shared.md#d-20261212-10). → [Trains](../app/trains.md#banners)

- <a id="d-20261212-40"></a>**The Trains header's room for banners is today's, whatever day the list is scrolled to.** The owner: "It happens every time the list for today ends. So right when showing the last train for today, it goes back to the now". Reproduced where a day's own banner ends (a holiday note; a today the app has learned runs another schedule): the banners follow the day scrolled to, the header's height followed the banners, the lists' inset followed the header, and the list's first row, which decides the day, followed the inset, so the day flipped back and forth; the app hung in the simulator, upright and on its side, in the look in use (the rule is the header's, the same for every look). Now the inset is the header at rest and what the banners do not use is given back to the column names and the fade only (`HeaderRoom`, `glassHeader(givesBack:)`). Scrolling from today into tomorrow with no day's banner was never seen to fail in the simulator; whether the owner's today carried a note was not seen. → [Trains](../app/trains.md#banners), [Components](../shared/components.md#header-fade)

- <a id="d-20261212-22"></a>**Replaced** by [system paging](shared.md#d-20261213-08) (2026-12-13). **A destination's page comes to rest with its edge at the room's edge, on its side too; the Issues tab's lines the same.** The owner: "make sure app still looks good on landscape mode and iPads". With the phone on its side, a tap on WTC left its list 14 points to the left of where the 33rd list stood, and the JSQ list's live dots showed at the right edge (the Issues tab's second line likewise). The pagers paged by a fixed step (`.paging`) that is not a page's width there; they now align each page to the room (`.viewAligned(limitBehavior: .always)`), one page a swipe as before. Upright nothing moves. The Widget tab's shapes have the same fault and the same fix waiting (not changed here). Seen in the simulator by tapping the tabs; a finger's swipe not tried. → [Components](../shared/components.md)

## 2026-12-11

- <a id="d-20261211-35"></a>**A From station that is not saved is let go when the Trains view truly goes away.** The owner's answers on Save: the pair shows only on Trains, and an unsaved pick is reverted when another main tab or a full-screen view has taken Trains' place; a sheet, an alert, a menu, another destination tab and the background keep it. Let go at the moment of leaving, so no other tab shows an unsaved station. Adds to [the pick waits for Save](#d-20261211-28), whose "on the other tabs the picked station still shows" it replaces. → [Trains](../app/trains.md#title-from-journal-square)

- <a id="d-20261211-32"></a>**One pager of lists for one station: a station change swaps it whole, at once, outside any animation.** The owner: "sometimes after changing from station in TrainsView, it pushes another TrainsView and the blurry header is not as see through anymore. This is a weird behavior, there should only be one TrainView." Cause: the pick ran inside the animation that slides Cancel and Save up (since 2026-12-11's draft), so the pager's pages were replaced in place, animated: the new lists slid in over the old with a second header fade over the first. "Sometimes" was a destination other than the first tab, or a station with other destinations, where it could also rest on the wrong list. → [Trains](../app/trains.md#destination-tabs)

- <a id="d-20261211-28"></a>**With location on, a station picked by hand shows at once and is stored on Save; Cancel and Save slide up above the tab bar.** The owner: "If location permission is not granted, then below does not matter and should behave as it does right now (essentially auto save the from location). If location access is granted, then I want a save button to animate slide up from tabbar if from station is manually changed (like how WidgetView's save button works)." `StationPick`, `AppModel.stationDraft`. **Readings recorded as guesses:** the pick is a draft the app shows everywhere while the widgets keep the stored station; with location on the `change-station` guide is not shown (Save is the confirmation); the pair is on the Trains tab only; after Save location does not take over again, which is what a manual pick always did. → [Trains](../app/trains.md#title-from-journal-square)

- <a id="d-20261211-16"></a>**A suspended line's tab reads "Suspended" in red, not a wait.** From the staged pictures: the tab still counted "2 min" in green over the red banner. `TrainsBoard.tabWait` takes the line's status, the same one the banner is made from. "No live trains" keeps the wait. → [Trains](../app/trains.md#destination-tabs)
- <a id="d-20261211-17"></a>**An issue's banner is renamed in one place, and the tab and the stops sheet show the same item.** PATH's own subject is the issue's title ("Service Suspended"); "Suspended" is `LineStatus.suspendedText`, put on the banner of the issue behind a line's status by `TrainBanners.status`. `TrainBanners.issues` applies it to the one list both places draw. The issue's sheet and Issues card keep PATH's title. → [Trains](../app/trains.md#banners)
- <a id="d-20261211-18"></a>**A banner's colour and symbol follow the issue's size before its kind.** A closed station was a grey megaphone because only the kind was read and its subject names none; a big issue is now red with the filled sign. A bug fix; nothing new is drawn for a closed stop in the stops sheet, which waits for the owner. → [Trains](../app/trains.md#banners)
- <a id="d-20261211-20"></a>**Replaced the same day by [the header is glass at rest too](shared.md#d-20261211-25).** **At rest the Trains header covers the earlier trains under it.** They stood as grey smudges beside the column names. See [the shared decision](shared.md#d-20261211-21). → [Trains](../app/trains.md#column-names)

*Ninth round, continued. Built, unit-tested, and seen in the simulator driven from inside the app. No UI test was run.*

- <a id="d-20261211-01"></a>**The train whose stops are showing is the first row of the list.** The list scrolls it right under the column names when its row is tapped and each time the sheet's arrows or a swipe turn to another train, because the top of the list is what shows above the sheet. Closing the sheet leaves the list where it is. The owner's wish; it replaces "the list scrolls only if the marked row is out of view when the sheet closes". → [Trains](../app/trains.md#the-marked-train), [Rules: trains](../shared/rules-trains.md#the-marked-train-leads-the-list-while-its-stops-show)
- <a id="d-20261211-02"></a>**One banner for one thing: a line PATH has suspended shows a single banner.** It is PATH's issue under the title "Suspended" (red, PATH's latest words and their time, the X); a tap opens that issue's own sheet, and putting it away is putting the issue's banner away. The explaining sheet remains for "No live trains" (the app's own reading), the old-schedule warning and the holiday note. No id shows twice among a destination's banners. The owner's wish. → [Trains](../app/trains.md#banners)
- <a id="d-20261211-03"></a>**A banner's fill is as high as its own words; the dots stand under it in room of their own, and the Trains header keeps that room under a single banner too.** Before, every banner was stretched to the tallest of its stack, which looked like padding that came with the dots. Keeping the room (12 points) means the column names and the list do not move between a destination with one banner and one with several. → [Trains](../app/trains.md#banners), [Components](../shared/components.md#banners)
- <a id="d-20261211-05"></a>**The list has two dividers of one design: `dayDivider` and `trainDivider`.** Where the date changes, the day's words stand between two lines, in every look, neutral and in the brand colour for today; it replaces the day's heading band. Where the route changes, the route note is named `trainDivider`, with primary words and its two lines in PATH's line colours. → [Trains](../app/trains.md#train-rows)
- <a id="d-20261211-06"></a>**PATH's own line colours draw the lines.** Red `#EF3941` for Newark – World Trade Center, green `#009E58` for Hoboken – World Trade Center, yellow `#FDB827` for Journal Square – 33rd Street, blue `#0082C6` for Hoboken – 33rd Street: the Timeline look's rail and rings, the `trainDivider`'s lines and the Issues tab's diagram. Journal Square – 33rd Street by way of Hoboken is drawn half and half, the line being looked at first. The app's accent does not change. The builder's choices: the rail is split lengthwise and a ring in two halves; live stays a filled green or yellow dot and a departed train a small grey one; on the Issues tab a stop with an issue is a filled disc in the kind's colour against the plain stops' rings. → [Tokens](../shared/tokens.md#paths-lines), [Rules: trains](../shared/rules-trains.md#the-colours-of-a-service), [Issues](../app/issues.md)

## 2026-12-10

*The owner's feedback of 2026-12-10, built on 2026-12-12. Not tried by touch.*

- <a id="d-20261210-08"></a>**In a train's stops, a favorite stop's time reads as the first and last stops' do**, not dimmed (`TrainStops.timeStandsOut`). → [Trains](../app/trains.md#the-stops-sheet)

## 2026-12-06

*Ninth round: the owner's feedback on the build of 2026-12-05. Built, unit-tested, and seen in the simulator driven from inside the app. No UI test was run.*

- <a id="d-20261206-03"></a>**"Back to now" is offered by how far the list stands from the next train, not by the clock.** It shows when the next train is out of view and the list on screen is six rows of the look in use from it, or three fifths of what can be seen of the list where that is less (the header, the banner, the column names and the tab bar do not count); it goes inside that distance. Before, it showed more than three hours from now, read when a scroll came to rest: several screens by day, and not at all for a list swiped in until its rows were next rebuilt. The owner's rule, with the reading that both conditions hold together and that it counts both ways. → [Trains](../app/trains.md#back-to-now), [Rules: trains](../shared/rules-trains.md#back-to-now)
- <a id="d-20261206-05"></a>**A list scrolled from code is carried a frame at a time, and never further than two screens.** It starts fast and slows to rest in 0.25 to 0.5 s; from further away it is put two screens short at once and scrolls the rest. Asking the scroll view to animate to a distance moved the list a little, left it standing and put it at the end over half a second later (measured in the simulator). → [Rules: trains](../shared/rules-trains.md#an-animated-move)

## 2026-12-05

*Eighth round: the lag the owner saw on 2026-12-04. Built, unit-tested, and seen in the simulator driven from inside the app. No UI test was run.*

- <a id="d-20261205-01"></a>**The train list is carried by distance, and only the trains near where it stands are drawn.** Every child of the list is one height, so its place is its number times that height: the list is told to go to that distance, and the stack is given the children on screen and about 600 points beyond, in blocks of 20, with plain room for the rest. A first drawing and a change of look cost the same wherever the list stands (about 55 ms a list in the simulator, where the present cost 320 and two weeks ahead 750). Where the list rests in every case is unchanged. → [Trains](../app/trains.md#what-a-change-of-look-costs), [Rules: trains](../shared/rules-trains.md#the-lists-place-by-distance)
- <a id="d-20261205-03"></a>**Each strip that is not an issue opens a sheet of its own**: "Suspended", "No live trains" and "Schedule may be out of date" are titled as the strip is and say in a paragraph why the strip is there and what makes it go; only the holiday note's sheet is titled "Holiday schedule". Before, all four opened the holiday note's. → [Trains](../app/trains.md#banners), [Rules: issues](../shared/rules-issues.md#what-a-tap-opens)
- <a id="d-20261205-02"></a>**A line's list that is not on screen is left alone until it is.** It takes a new look, and follows the list on screen to another time of day, when its tab is tapped or a swipe brings it in. Before, every opened list was laid out again at once on a change of look and each time the list on screen came to rest. → [Trains](../app/trains.md#what-a-change-of-look-costs), [Rules: trains](../shared/rules-trains.md#one-anchor-for-all-the-lists)

## 2026-12-04

*Seventh round: the owner's feedback of 2026-12-04. Built, unit-tested and seen in the simulator, dark and light.*

- <a id="d-20261204-26"></a>**The lag after a change of look is found and measured, and not yet fixed.** A list's lazy stack lays out every child above the one it stands at, each time it is laid out afresh: about 270 ms a list at the present and 600 ms two weeks ahead in the simulator, for every line's list that has been opened. Handing the stack only the children near where the list stands made it 10 to 25 ms, but the list then no longer went to its place when first drawn; the fix that remains changes how the list keeps its place and could not be tried by touch in this round, so the list was left as it was. `TrainLookCostTests` holds the cost to no worse. → [Trains](../app/trains.md#what-a-change-of-look-costs) **Replaced** by [The train list is carried by distance, and only the trains near where it stands are drawn](trains.md#d-20261205-01) (2026-12-05).
- <a id="d-20261204-11"></a>**The train whose stops were opened stays marked in the list**, with the brand color laid quietly behind its row. The mark follows the stops sheet's arrows from train to train. When the sheet closes, the list scrolls only if the marked row is not in view (under the header, its fade, the column names or the tab bar, or off screen); in view, nothing moves. → [Trains](../app/trains.md#the-marked-train) **Replaced** in part by [The train whose stops are showing is the first row of the list](trains.md#d-20261211-01) (2026-12-11): the mark stands; when the list moves does not.
- <a id="d-20261204-12"></a>**The mark stays until its list is left behind**: another train is tapped, another destination or station comes on screen, a day is picked in the calendar, or "Back to now" is used. Closing the sheet, scrolling, and the Trains tab tapped again leave it. It is not kept between launches. (The owner's suggestion, taken as given; the station was added to it.) → [Trains](../app/trains.md#the-marked-train)
- <a id="d-20261204-13"></a>**Replaced in part** (the names, which is the default, and one card for a whole list) by [2026-12-13](#d-20261213-03). **The list has seven looks, chosen from a round button at the header's top right**: Default (as it was), Plain (no card), Timeline, Countdown, Compact, By hour and Cards. Every look keeps everything the tab shows and does; the choice is remembered and Restore defaults returns to Default. The five new ones are the builder's designs, for the owner to try and thin out. → [Trains](../app/trains.md#looks)
- <a id="d-20261204-15"></a>**The train list's page hides its rows from accessibility while another tab shows.** Found while chasing a UI test: marking the whole tab hidden did not reach them. Not asked for; a fault, not a choice. → [Trains](../app/trains.md#accessibility)
- <a id="d-20261204-14"></a>**A look is one case and one row view, drawing the same slots.** What the list draws (`TrainList.slots`), each train's ride and route, the wait and the hour headings are worked out once with the list; a look only lays a row out. Every child of the list keeps one height within a look, as the lazy list needs. → [Trains](../app/trains.md#looks)

## 2026-12-03

*Fifth round, after the owner saw the fourth on their phone. Built and seen in the simulator, dark and light.*

- <a id="d-20261203-02"></a>**The Trains card scrolls with its rows**, under the header's fade; it no longer stands still while rows leave it. → [Trains](../app/trains.md#title-from-journal-square)
- <a id="d-20261203-03"></a>**Every time in a train row is semibold and in the primary color**, not only the first column. What marks a train that has left, a live train and a late one is unchanged. → [Trains](../app/trains.md#train-rows)
- <a id="d-20261203-08"></a>**The Trains date bar keeps sliding away as it does** (the owner confirmed). → [Trains](../app/trains.md#title-from-journal-square)

*Fourth round of feedback on the dev build. Built and seen in the simulator; not yet seen on the owner's phone.*

- <a id="d-20261203-15"></a>**About 8 points between a banner and the train list under it.** → [Trains](../app/trains.md#header-design-u7)

## 2026-11-29 (evening)

### Faults found by reading the code (third pass)

*Two reviews of the code (a lead engineer's and a tester's who tries to break things) listed faults. These are the ones that were bugs and not choices. All fixed with a test each; none seen on a real lock screen.*

- <a id="d-20261129-15"></a>A scheduled time is a time on the clock, not minutes after midnight, so the two days a year the clocks change are right. → [Trains](../app/trains.md#train-rows)
- <a id="d-20261129-16"></a>A live train takes the place of one scheduled train, the one it is, and no longer wipes every scheduled train up to four minutes after the last live one. A prediction more than 90 minutes out is not believed. → [Trains](../app/trains.md#train-rows)
- <a id="d-20261129-17"></a>A live message counts down from when PATH wrote it, and one written more than three minutes ago is left out. → [Trains](../app/trains.md#train-rows)
- <a id="d-20261129-26"></a>A location fix has to be good enough to name a station: recent, within 1 km of accuracy, and within 30 km of PATH. Otherwise the last station stays. → [Trains](../app/trains.md#title-from-journal-square)
- <a id="d-20261129-27"></a>A day's schedule is only changed from live trains seen in at least three looks over half an hour, each train counted once. The app learns it too, not only a widget. Last year's holiday is carried forward only if it ran something unusual, and never a weekday schedule onto a weekend. → [Trains](../app/trains.md#banners)
- <a id="d-20261129-30"></a>The Trains tab says so when the schedule is over three days old or the last check failed. The background check reads issues first and leaves a schedule under 20 hours old alone. → [Trains](../app/trains.md#banners)
- <a id="d-20261129-31"></a>The schedule page is refused when a line is missing in one direction, or a train appears to take over three hours. → [Trains](../app/trains.md#train-rows)
- <a id="d-20261129-33"></a>A train list resting at the present stays there when live times change its rows. Before, the next train could land above the top of the list, and the station title would give way to the date as if the list had been scrolled. → [Trains](../app/trains.md#title-from-journal-square)

### Settings, schedules and wording (same feedback, second pass)

- <a id="d-20261129-43"></a>"Favorite stops" in a train's menu opens the station list, where the stars are. The older sheet of check rows is removed. → [Trains](../app/trains.md)
- <a id="d-20261129-47"></a>The calendar has "Stay on <day>" beside "Back to now": the system calendar does not report a tap on the day it already shows. The floating button on Trains also reads "Back to now". → [Trains](../app/trains.md)
- <a id="d-20261129-48"></a>The route divider in the train list reads "From here: to 33rd via Hob", not the bare route name. → [Trains](../app/trains.md)

## 2026-11-29

- <a id="d-20261129-78"></a>A closed banner comes back the same day when PATH posts something new about that issue, unless the new update only says it is over (`BannerRules`). Built. → [Trains](../app/trains.md#banners)
- <a id="d-20261129-81"></a>Confirmed by the owner: the quieter green or yellow of a tab's wait when the tab is not selected is fine as it is. → [Trains](../app/trains.md)

## 2026-11-27

- <a id="d-20261127-02"></a>Every child of the train list is one fixed height, late trains included. A shorter heading or taller late row made the lazy list misjudge the rows above and jump hours back on the first scroll. → [Trains](../app/trains.md)
- <a id="d-20261127-03"></a>The train list always shows at least two columns: your station and one more. A tap that would hide the last other column is refused with a shake and an error tap. Built. → [Trains](../app/trains.md)
- <a id="d-20261127-04"></a>The station list is one popover, the same from the Trains title, the station button and Settings. Each station has a star that makes it a favorite stop without closing the list. Favorite stops leave the Widget tab. Built. → [Trains](../app/trains.md), [UI](../shared/ui.md)

## 2026-11-26

- <a id="d-20261126-05"></a>Trains tab shows banners (design IN) for issues at your station or on the line on screen, plus the holiday note: one at a time, swipe for the next, dots, an X that hides one until tomorrow, tap for details. Also at the top of the stops sheet. Built. → [Trains](../app/trains.md#banners)
- <a id="d-20261126-07"></a>The live dot sits in the row's left margin so times line up. Built. → [Trains](../app/trains.md)
- <a id="d-20261126-08"></a>A tab's wait keeps its green or yellow when the tab is not selected, only quieter; tab names are bigger and bold, the line under them smaller and not bold, everywhere the tabs are used. Built. → [Trains](../app/trains.md), [UI](../shared/ui.md)
- <a id="d-20261126-09"></a>Tapping a column's name hides that stop's column; hidden names wait above and a tap brings one back. Built. → [Trains](../app/trains.md)

## 2026-11-25

- <a id="d-20261125-01"></a>Trains header is U7: the date is the title's subtitle and takes its place when scrolled; underline tabs with the next train stacked under each. Built. → [Trains](../app/trains.md)
- <a id="d-20261125-06"></a>IN (issue strip on the Trains tab) is liked. **Drawing only**, not yet agreed to build. → [`ideas.md`](../ideas.md) **Replaced** by [The Trains tab shows banners for issues and the holiday note](trains.md#d-20261126-05) (2026-11-26).
