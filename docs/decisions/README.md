# Decisions

Every decision made about PathGlance, one file per screen, with this page as the index.

- **One file per screen.** [Trains](trains.md), [Issues](issues.md), [Widget](widget.md), [Settings](settings.md), [Shared](shared.md) (anything that reaches more than one screen) and [Release](release.md).
- **Every decision is dated**, recorded as one bullet in its screen's file and listed as one row here, in the same change that rewrites the owning doc.
- **The owning doc wins.** The doc under [`app/`](../app/README.md) or [`shared/`](../shared/README.md) says how it works now and why; these files only say what was decided and when. When they disagree, the owning doc is right.
- **Status** is `built`, `decided, not built` (this includes a choice made from a drawing, marked **drawing only**, and anything proposed and awaiting the owner), or `replaced`, with a link to the decision that took its place.

## Trains

65 decisions, in [`trains.md`](trains.md).

| Date | Decision | Status |
|---|---|---|
| 2026-12-24 | [The first drag on the Trains list always scrolls: the scroll view counting the header as its inset is not the header growing](trains.md#d-20261224-01) | built; unit-tested, UI test passed 3 of 3, not tried on a phone |
| 2026-12-20 | [VoiceOver reads only the trains that can be seen, not the rows under the header, behind the tab bar or beyond the screen](trains.md#d-20261220-01) | built; unit-tested, seen in the UI tests' element tree, VoiceOver not tried on a phone |
| 2026-12-20 | ["Now", hidden, is taken out of the view hierarchy once it has slid behind the tab bar](trains.md#d-20261220-02) | built; unit-tested, seen in the UI tests' element tree, VoiceOver not tried on a phone |
| 2026-12-20 | [Countdown stays among the train list's looks](trains.md#d-20261220-03) | decided; nothing to build |
| 2026-12-18 | [The Trains list keeps four looks (Default, Timeline, Countdown, Cards); Grouped, Compact and By hour are removed and a rider on one gets Default](trains.md#d-20261218-01) | built; unit-tested, not seen on a phone |
| 2026-12-15 | [A block of the train list lays out its rows in a plain stack: no more fall on its side past today's last trains](trains.md#d-20261215-01) | built; unit-tested, seen in simulator pictures, not on a phone |
| 2026-12-14 | [Debug builds also log the children drawn and the header's day, to find the 12-row fall on its side](trains.md#d-20261214-02) | built; read in the simulator's log, not on a phone |
| 2026-12-14 | [The Timeline look's rail starts at a day's first train, stops at its last, and keeps a service's colours down to a route note's line; it is drawn once a block](trains.md#d-20261214-01) | built; unit-tested, measured and seen in pictures, not on a phone |
| 2026-12-14 | [A date divider's words and lines are one colour, the primary label colour; today's stays the brand colour](trains.md#d-20261214-03) | built; seen in pictures, not on a phone |
| 2026-12-13 | [Default is the rows on the page; the old Default is Grouped, a card a day; a new date ends the card in every look with one](trains.md#d-20261213-03) | built; Grouped replaced by [2026-12-18](trains.md#d-20261218-01) |
| 2026-12-13 | [The Trains column names are in the primary label colour in every look](trains.md#d-20261213-02) | built; seen in pictures, not on a phone |
| 2026-12-13 | [Debug builds log every move of the train list made by code](trains.md#d-20261213-01) | built; read in the simulator's log, not on a phone |
| 2026-12-12 | [A list told to go where it already stands has arrived](trains.md#d-20261212-51) | built; unit-tested, seen in a probe |
| 2026-12-12 | [On a phone on its side the Trains banners leave with the station title](trains.md#d-20261212-46) | built; seen in pictures, not on a phone |
| 2026-12-12 | [The Trains header's room for banners is today's, whatever day the list is scrolled to](trains.md#d-20261212-40) | built; seen fixed in the simulator, not on a phone |
| 2026-12-12 | [A destination's page, and an Issues line's, comes to rest with its edge at the room's edge on its side too](trains.md#d-20261212-22) | replaced by [2026-12-13](shared.md#d-20261213-08) |
| 2026-12-11 | [A From station that is not saved is let go when the Trains view truly goes away](trains.md#d-20261211-35) | built; unit-tested, not tried by touch |
| 2026-12-11 | [One pager of lists for one station: a station change swaps it whole, at once](trains.md#d-20261211-32) | built; seen in a probe, not on a phone |
| 2026-12-11 | [With location on, a station picked by hand is stored on Save](trains.md#d-20261211-28) | built; not tried by touch |
| 2026-12-11 | [A suspended line's tab reads "Suspended" in red, not a wait](trains.md#d-20261211-16) | built |
| 2026-12-11 | [An issue's banner is renamed in one place; the tab and the stops sheet show the same item](trains.md#d-20261211-17) | built |
| 2026-12-11 | [A banner's colour and symbol follow the issue's size before its kind](trains.md#d-20261211-18) | built |
| 2026-12-11 | [At rest the Trains header covers the earlier trains under it](trains.md#d-20261211-20) | replaced by [2026-12-11](shared.md#d-20261211-25) |
| 2026-12-11 | [The list has two dividers of one design: `dayDivider` and `trainDivider`](trains.md#d-20261211-05) | built |
| 2026-12-11 | [PATH's own line colours draw the lines](trains.md#d-20261211-06) | built |
| 2026-12-11 | [One banner for one thing: a line PATH has suspended shows a single banner](trains.md#d-20261211-02) | built |
| 2026-12-11 | [A banner's fill is as high as its own words; the dots stand under it in room of their own](trains.md#d-20261211-03) | built |
| 2026-12-11 | [The train whose stops are showing is the first row of the list](trains.md#d-20261211-01) | built |
| 2026-12-10 | [A favorite stop's time reads as the ends' do](trains.md#d-20261210-08) | built; not tried by touch, tests not run |
| 2026-12-06 | ["Back to now" is offered by how far the list stands from the next train, not by the clock](trains.md#d-20261206-03) | built |
| 2026-12-06 | [A list scrolled from code is carried a frame at a time, and never further than two screens](trains.md#d-20261206-05) | built |
| 2026-12-05 | [The train list is carried by distance, and only the trains near where it stands are drawn](trains.md#d-20261205-01) | built |
| 2026-12-05 | [A line's list that is not on screen is left alone until it is](trains.md#d-20261205-02) | built |
| 2026-12-05 | [Each strip that is not an issue opens a sheet of its own](trains.md#d-20261205-03) | built |
| 2026-12-04 | [The lag after a change of look is found and measured, and not yet fixed](trains.md#d-20261204-26) | replaced by [2026-12-05](trains.md#d-20261205-01) |
| 2026-12-04 | [The train whose stops were opened stays marked; the list moves only if it is out of view](trains.md#d-20261204-11) | replaced in part by [2026-12-11](trains.md#d-20261211-01) |
| 2026-12-04 | [The mark stays until its list is left behind](trains.md#d-20261204-12) | built |
| 2026-12-04 | [The list has seven looks, chosen from a button at the header's top right](trains.md#d-20261204-13) | built; the names and the default replaced in part by [2026-12-13](trains.md#d-20261213-03) |
| 2026-12-04 | [A look is one case and one row view, drawing the same slots](trains.md#d-20261204-14) | built |
| 2026-12-04 | [The train list's page hides its rows from accessibility while another tab shows](trains.md#d-20261204-15) | built |
| 2026-12-03 | [The Trains card scrolls with its rows under the header's fade](trains.md#d-20261203-02) | built |
| 2026-12-03 | [Every time in a train row is semibold and in the primary color](trains.md#d-20261203-03) | built |
| 2026-12-03 | [The Trains date bar keeps sliding away as it does](trains.md#d-20261203-08) | built |
| 2026-12-03 | [About 8 points between a banner and the train list](trains.md#d-20261203-15) | built |
| 2026-11-29 (evening) | [A scheduled time is a time on the clock, so clock-change days are right](trains.md#d-20261129-15) | built |
| 2026-11-29 (evening) | [A live train takes the place of the one scheduled train it is](trains.md#d-20261129-16) | built |
| 2026-11-29 (evening) | [A live message counts down from when PATH wrote it](trains.md#d-20261129-17) | built |
| 2026-11-29 (evening) | [A location fix has to be good enough to name a station](trains.md#d-20261129-26) | built |
| 2026-11-29 (evening) | [A day's schedule is only changed from live trains seen in three looks](trains.md#d-20261129-27) | built |
| 2026-11-29 (evening) | [The Trains tab says when the schedule is old or the last check failed](trains.md#d-20261129-30) | built |
| 2026-11-29 (evening) | [The schedule page is refused when a line is missing or a ride is too long](trains.md#d-20261129-31) | built |
| 2026-11-29 (evening) | [A train list resting at the present stays there when live times change](trains.md#d-20261129-33) | built |
| 2026-11-29 (evening) | ["Favorite stops" in a train's menu opens the station list](trains.md#d-20261129-43) | built |
| 2026-11-29 (evening) | [The calendar has "Stay on (day)" beside "Back to now"](trains.md#d-20261129-47) | built |
| 2026-11-29 (evening) | [The route divider reads "From here: to 33rd via Hob"](trains.md#d-20261129-48) | built |
| 2026-11-29 | [A closed banner comes back when PATH posts something new](trains.md#d-20261129-78) | built |
| 2026-11-29 | [Confirmed: the quieter wait color on an unselected tab is fine](trains.md#d-20261129-81) | built |
| 2026-11-27 | [Every child of the train list is one fixed height](trains.md#d-20261127-02) | built |
| 2026-11-27 | [The train list always shows at least two columns](trains.md#d-20261127-03) | built |
| 2026-11-27 | [The station list is one popover, with a star for favorite stops](trains.md#d-20261127-04) | built |
| 2026-11-26 | [The Trains tab shows banners for issues and the holiday note](trains.md#d-20261126-05) | built |
| 2026-11-26 | [The live dot sits in the row's left margin](trains.md#d-20261126-07) | built |
| 2026-11-26 | [A tab's wait keeps its color when unselected, only quieter](trains.md#d-20261126-08) | built |
| 2026-11-26 | [Tapping a column's name hides that stop's column](trains.md#d-20261126-09) | built |
| 2026-11-25 | [Trains header is U7: date as subtitle, underline tabs with the next train](trains.md#d-20261125-01) | built |
| 2026-11-25 | [IN, the issue strip on the Trains tab, is liked (drawing only)](trains.md#d-20261125-06) | replaced by [The Trains tab shows banners for issues and the holiday note](trains.md#d-20261126-05) (2026-11-26) |

## Issues

21 decisions, in [`issues.md`](issues.md).

| Date | Decision | Status |
|---|---|---|
| 2026-12-12 | [A closure with a date is planned before its day and Closed during it](issues.md#d-20261212-03) | built; unit-tested, one real wording |
| 2026-12-11 | [The model reads stretches, and a suspended stretch suspends only the trips along it](issues.md#d-20261211-42) | built; unit-tested on PATH's stored alerts |
| 2026-12-11 | [The owner's picks: "Closed" and "Suspended", live rows greyed at a closed station, "Scheduled" after a closed stop](issues.md#d-20261211-43) | built; seen in a staged picture |
| 2026-12-11 | [One model says what an issue does and to whom; every surface asks it](issues.md#d-20261211-36) | built; seen in staged pictures, never on a real closure |
| 2026-12-11 | [A named line marks a rider only when one of its stops is on their way, or it names no stop](issues.md#d-20261211-37) | built; six edge cases are guesses |
| 2026-12-11 | [An open suspension's kind tag reads "Suspended" in the issue's sheet; the title stays PATH's](issues.md#d-20261211-26) | built |
| 2026-12-11 | [Muting Notices never silences a big one](issues.md#d-20261211-27) | built |
| 2026-12-11 | [A station followed by "bound" is a direction, never where an issue is](issues.md#d-20261211-23) | built |
| 2026-12-11 | [An issue at a station down a line marks that line, not the station you leave from](issues.md#d-20261211-24) | built; the off-stretch part settled by [2026-12-11](issues.md#d-20261211-37) |
| 2026-12-03 | [An issue update's date stands above its time](issues.md#d-20261203-14) | built |
| 2026-11-29 (evening) | [A delay the app measured itself ends after 40 minutes unmeasured](issues.md#d-20261129-22) | built |
| 2026-11-29 (evening) | [The issue and day-type logs change under a file lock; the archive keeps 90 days](issues.md#d-20261129-23) | built |
| 2026-11-29 (evening) | [Issue kinds are read by whole words](issues.md#d-20261129-24) | built |
| 2026-11-29 (evening) | [One unreadable alert no longer loses the whole feed](issues.md#d-20261129-25) | built |
| 2026-11-29 (evening) | [An issue opened from the Issues tab can be tagged "Your line"](issues.md#d-20261129-49) | built |
| 2026-11-29 | [The Issues tab has a second view, a plain list](issues.md#d-20261129-79) | built |
| 2026-11-29 | [Confirmed: an issue naming two stops is written out at both](issues.md#d-20261129-82) | built |
| 2026-11-27 | [The Issues tab is a tab per line with the line as its stops](issues.md#d-20261127-01) | built |
| 2026-11-27 | [The issue sheet is brought to the DA drawing](issues.md#d-20261127-11) | built |
| 2026-11-26 | [An issue opens as design DA: tags, a time rail, mute at the bottom](issues.md#d-20261126-06) | built |
| 2026-11-25 | [Issues detail sheet is DA, the timeline (drawing only)](issues.md#d-20261125-05) | replaced by [An issue opens as design DA: tags, a time rail, mute at the bottom](issues.md#d-20261126-06) (2026-11-26) |

## Widget

148 decisions, in [`widget.md`](widget.md).

| Date | Decision | Status |
|---|---|---|
| 2026-12-24 | [The pinned preset strip is hidden from VoiceOver while another tab shows](widget.md#d-20261224-02) | built; seen in the UI test's tree, VoiceOver not tried on a phone |
| 2026-12-24 | [The preset strip takes no content margin above or below its cards: the dots stay put when Cancel and Save come](widget.md#d-20261224-01) | built; UI-tested, seen in simulator frames, not on a phone |
| 2026-12-15 | [A screen from 428 points wide takes the 430 row of the lock screen table, not the nearest smaller](widget.md#d-20261215-03) | built; unit-tested, no 428-point screen measured |
| 2026-12-15 | [The Inline room keeps the low end of what was measured to fit](widget.md#d-20261215-04) | decided; no change |
| 2026-12-15 | [The previews size the lock screen widgets from a table of the phones measured; the Inline text gets the widest line less today's date](widget.md#d-20261215-01) | built; unit-tested per phone, seen in simulator pictures, not on a phone but the owner's |
| 2026-12-15 | [Simulators are the source of the lock screen's sizes, not Xcode's widget previews](widget.md#d-20261215-02) | decided |
| 2026-12-14 | [The lock screen widgets' margins come from a table of phones measured (one so far); points, not a share; no simulator measured](widget.md#d-20261214-05) | replaced by [the simulator table](widget.md#d-20261215-01) (2026-12-15) |
| 2026-12-14 | [The Inline preview draws the line as the owner's lock screen does: 22.5-point regular, 10.5 after the date, a small sign 4.5 before the text, 281 of room on 440](widget.md#d-20261214-04) | built; the 281 replaced by [the widest line less the date](widget.md#d-20261215-01) (2026-12-15); the font, gaps and sign stand |
| 2026-12-14 | [With nothing measured on a phone, a lock screen widget's room is its slot less the system's margins measured on the owner's phone: 158 × 60 and a 60 circle on 440 points](widget.md#d-20261214-03) | replaced in form by [a table of phones measured](widget.md#d-20261214-05), in its numbers by [the simulator table](widget.md#d-20261215-01) (2026-12-15) |
| 2026-12-14 | [The sample previews count their trains from the present minute and read through the same rows and faces as the live ones](widget.md#d-20261214-02) | built; unit-tested, seen in pictures, not on a phone |
| 2026-12-14 | [The Inline preview offers its text Apple's inline width for the screen, the nearest smaller listed screen's where Apple lists none](widget.md#d-20261214-01) | replaced by [the widest line less the date](widget.md#d-20261215-01) (2026-12-15) |
| 2026-12-13 | [The Inline preview's room stays the estimate; Apple's documented widths are recorded beside it](widget.md#d-20261213-03) | replaced by [2026-12-14](widget.md#d-20261214-01) |
| 2026-12-13 | [A lock screen widget notes its whole room; the debug card copies its numbers in one tap](widget.md#d-20261213-02) | built; not seen on a lock screen |
| 2026-12-13 | [A preset strip changes its pick only after a finger's swipe](widget.md#d-20261213-01) | built; unit-tested, reproduced and fixed in a probe |
| 2026-12-12 | [The Widget tab's shapes come to rest at the screen's edge, on its side too](widget.md#d-20261212-30) | replaced by [2026-12-13](shared.md#d-20261213-08) |
| 2026-12-12 | [On an iPad the Live switch stands clear of the window's controls](widget.md#d-20261212-31) | built; seen in the simulator |
| 2026-12-11 | [The Round widget's warning sign leads the top row, and stands alone only when nothing is there](widget.md#d-20261211-19) | built |
| 2026-12-11 | [A debug-only card in Settings shows the room each widget last measured](widget.md#d-20261211-22) | built; not seen on screen |
| 2026-12-11 | [A lock screen widget's room is Apple's slot less a margin measured on the phone, or the slot's share](widget.md#d-20261211-15) | built; the slot's share replaced by [2026-12-14](widget.md#d-20261214-03); the measurement seen on the owner's phone 2026-12-14 |
| 2026-12-11 | [Every edit shows in its preset's preview at once; the widget changes only on Save](widget.md#d-20261211-07) | built |
| 2026-12-11 | [Each preset keeps its own unsaved changes, and Cancel and Save act only on the preset being viewed](widget.md#d-20261211-08) | built; Cancel going back to the preset in use confirmed by the owner 2026-12-11 |
| 2026-12-11 | [A preset with unsaved changes that is not being viewed has a dashed accent outline and reads "· Unsaved"](widget.md#d-20261211-09) | built; the mark's form confirmed by the owner 2026-12-11 |
| 2026-12-10 | [Rows under an option that is off are disabled; an option keeps them usable](widget.md#d-20261210-01) | built; not tried by touch, tests not run |
| 2026-12-10 | [Inline Packed names both lines; two-line looks put lines before trains](widget.md#d-20261210-02) | built; not tried by touch, tests not run |
| 2026-12-10 | [Inline: the warning sign in front of the line it belongs to](widget.md#d-20261210-03) | built; not tried by touch, tests not run |
| 2026-12-10 | [A preview line no longer opens its trains](widget.md#d-20261210-04) | built; not tried by touch, tests not run |
| 2026-12-10 | [Presets Default first, then A to Z; none alike; five added](widget.md#d-20261210-05) | built; not tried by touch, tests not run |
| 2026-12-10 | [The Rectangle tries a line 88% size before dropping a train](widget.md#d-20261210-06) | built; not tried by touch, tests not run |
| 2026-12-10 | [Compact text drops the hour only for the same hour of the same day](widget.md#d-20261210-07) | built; not tried by touch, tests not run |
| 2026-12-04 | [A count has a saved number and a pending one, and the preview waits for Save](widget.md#d-20261204-30) | replaced by [2026-12-11](widget.md#d-20261211-07) |
| 2026-12-04 | [The Widget tab has one Cancel and one Save](widget.md#d-20261204-31) | replaced by [2026-12-11](widget.md#d-20261211-08) |
| 2026-12-04 | [Nothing that scrolls is readable across a strip's dots or names](widget.md#d-20261204-27) | replaced by [2026-12-11](shared.md#d-20261211-38) |
| 2026-12-04 | [A count row's name keeps one line](widget.md#d-20261204-28) | built |
| 2026-12-04 | [The Rectangle is drawn and fitted in the room the lock screen gives it, 156 × 60 points](widget.md#d-20261204-25) | built; the fixed 8-point margin replaced by [2026-12-11](widget.md#d-20261211-15) |
| 2026-12-04 | [Round's "Minutes" and Inline's "Clock times" are removed; whoever was on one moves to Default with their edits](widget.md#d-20261204-24) | built |
| 2026-12-04 | [A count's field has a thin border and the stepper's height; the trains row has no note; the most is a plain number](widget.md#d-20261204-18) | built |
| 2026-12-04 | [Cancel and Save show only once the typed number differs from the row's](widget.md#d-20261204-19) | built; in part replaced by [A count has a saved number and a pending one](widget.md#d-20261204-30) (2026-12-04) |
| 2026-12-04 | [A touch anywhere else while a count is typed keeps the number and does its own job](widget.md#d-20261204-20) | built; in part replaced by [A count has a saved number and a pending one](widget.md#d-20261204-30) (2026-12-04) |
| 2026-12-04 | [Zero is never a count: it is refused as it is typed](widget.md#d-20261204-21) | built |
| 2026-12-04 | [The keypad going away redraws nothing that has not changed](widget.md#d-20261204-22) | built |
| 2026-12-04 | [Round and Inline have a "Default" preset, first; Minutes and Clock times stay](widget.md#d-20261204-06) | built; "stay" replaced by [Minutes and Clock times are removed](widget.md#d-20261204-24) |
| 2026-12-04 | [The Inline strip is taller and its chosen line is outlined](widget.md#d-20261204-07) | built |
| 2026-12-04 | [A tap on a dot under a strip chooses that preset](widget.md#d-20261204-08) | built |
| 2026-12-04 | [A count can be typed, as copies can in the Print sheet](widget.md#d-20261204-09) | built |
| 2026-12-04 | [A touch anywhere else while a count is typed is Cancel, not Save](widget.md#d-20261204-10) | replaced by [A touch anywhere else keeps the number and does its own job](widget.md#d-20261204-20) |
| 2026-12-04 | [Words slide on the Rectangle and Inline previews](widget.md#d-20261204-01) | built |
| 2026-12-04 | [Inline has no Font section](widget.md#d-20261204-02) | built |
| 2026-12-04 | [The Round preview draws the circle at its real size, 60 points in a 76-point slot](widget.md#d-20261204-03) | built; the fixed 8-point margin replaced by [2026-12-11](widget.md#d-20261211-15) |
| 2026-12-04 | [A station said to be closed gets the filled sign; every line keeps its times](widget.md#d-20261204-04) | built, on the widgets; on the Trains tab the tab reads "Closed" and the rows are greyed since [2026-12-11](issues.md#d-20261211-43) |
| 2026-12-03 | [Every preset of a shape shows the same settings with the same ranges](widget.md#d-20261203-23) | built |
| 2026-12-03 | [Number of lines to show: 1 to 3 on Rectangle, 1 to 2 on Round and Inline, on every preset](widget.md#d-20261203-24) | built |
| 2026-12-03 | [A Round look is plain settings with no kind of face](widget.md#d-20261203-25) | built |
| 2026-12-03 | [Free rows are filled where a station has fewer lines than asked for](widget.md#d-20261203-26) | built |
| 2026-12-03 | [A stepper row is laid out as the system's Settings does it](widget.md#d-20261203-06) | built |
| 2026-12-03 | [Choosing a preset moves nothing under or in it](widget.md#d-20261203-07) | built |
| 2026-12-03 | [The preset strip is the lock screen in small, widgets at real size](widget.md#d-20261203-09) | built |
| 2026-12-03 | [Tapping chooses a preset; swiping only scrolls](widget.md#d-20261203-10) | built |
| 2026-12-03 | [Round cards are only the circle; Inline is plain centered text](widget.md#d-20261203-11) | built |
| 2026-12-03 | [Nothing is drawn behind a preview; the navy card is gone](widget.md#d-20261203-12) | built |
| 2026-12-03 | [Equal room at both sides of the preset strip](widget.md#d-20261203-13) | built |
| 2026-12-03 | [Round text is one size with or without the background](widget.md#d-20261203-17) | built |
| 2026-12-03 | ["Show the station from" is on every Round preset](widget.md#d-20261203-18) | built |
| 2026-12-03 | [Words in a line still fade on the Rectangle and Inline previews](widget.md#d-20261203-22) | replaced by [Words slide](widget.md#d-20261204-01) |
| 2026-12-02 | [The presets' names are final](widget.md#d-20261202-names) | decided; written here 2026-12-18 |
| 2026-12-02 | [A "Live" switch chooses live or sample previews, and starts off](widget.md#d-20261202-01) | built |
| 2026-12-02 | ["Now" hides nothing; the previews' clock moves on](widget.md#d-20261202-02) | built |
| 2026-12-02 | [Font style section: "Bold stations" and "Bold times" on Rectangle and Round](widget.md#d-20261202-04) | built |
| 2026-12-02 | [The Inline preview's room comes from the phone's screen, not 320 points](widget.md#d-20261202-05) | built |
| 2026-12-02 | [Nothing is drawn past a widget's frame in the previews](widget.md#d-20261202-06) | built |
| 2026-12-02 | [Eight more presets under working names, with three new options](widget.md#d-20261202-07) | replaced in part by ["Number of lines to show" leads Line Format and replaces three ticks](widget.md#d-20261202-31) (2026-12-02) and [Round loses Badge and There by; Inline's "Both lines" is "Two lines"](widget.md#d-20261202-33) (2026-12-02) |
| 2026-12-02 | [Both signals that a line is not running stay as built](widget.md#d-20261202-08) | built |
| 2026-12-02 | [Live stays off by default and the choice is remembered](widget.md#d-20261202-09) | built |
| 2026-12-02 | [The Live switch is the word over the switch, one control](widget.md#d-20261202-10) | built |
| 2026-12-02 | [The legend lost four entries; the marks are still drawn](widget.md#d-20261202-11) | built |
| 2026-12-02 | [One animation for every change in a preview (`PreviewMotion`)](widget.md#d-20261202-12) | built |
| 2026-12-02 | [An alert triangle on Round and Inline for other issues and guessed holidays](widget.md#d-20261202-14) | replaced by [One warning sign in two weights replaces "33rd?" and "33rd!"](widget.md#d-20261202-16) (2026-12-02) |
| 2026-12-02 | [One warning sign in two weights replaces "33rd?" and "33rd!"](widget.md#d-20261202-16) | built |
| 2026-12-02 | [Small sign is 10 to 29 minutes late; big is 30 or more](widget.md#d-20261202-17) | built |
| 2026-12-02 | ["No live trains" shows the outline sign, and "~" is gone everywhere](widget.md#d-20261202-19) | built |
| 2026-12-02 | [Where the warning sign goes on the Rectangle](widget.md#d-20261202-20) | built |
| 2026-12-02 | [Round: the sign sits on top; a suspended line shows its name and "Suspended"](widget.md#d-20261202-22) | built; where the sign sits replaced by [2026-12-11](widget.md#d-20261211-19) |
| 2026-12-02 | [Inline: the sign leads the line; "Show the issue mark" is "Show a warning sign"](widget.md#d-20261202-23) | replaced in part by [2026-12-10](widget.md#d-20261210-03) |
| 2026-12-02 | [The legend gained the two warning signs; each entry explains itself when held](widget.md#d-20261202-24) | built |
| 2026-12-02 | [The Rectangle's top row: "From J Sq" left, time and refresh right](widget.md#d-20261202-25) | built |
| 2026-12-02 | [The sections come in one order on every shape](widget.md#d-20261202-26) | built |
| 2026-12-02 | [Ordering rule: shared sections and rows first, in the same order](widget.md#d-20261202-27) | built |
| 2026-12-02 | ["Trains toward" is gone as a section; its rows are in Line Format](widget.md#d-20261202-28) | built |
| 2026-12-02 | [Rows renamed to start with a verb, such as "Show a background"](widget.md#d-20261202-29) | built |
| 2026-12-02 | ["Number of trains to show" leads Train Format on every shape](widget.md#d-20261202-30) | built |
| 2026-12-02 | ["Number of lines to show" leads Line Format and replaces three ticks](widget.md#d-20261202-31) | built |
| 2026-12-02 | ["Fill the room with more trains" under the lines stepper, on by default](widget.md#d-20261202-32) | built |
| 2026-12-02 | [Round loses Badge and There by; Inline's "Both lines" is "Two lines"](widget.md#d-20261202-33) | built |
| 2026-11-30 | [The legend has no "Bold names" entry; "?" and "!" are separate entries](widget.md#d-20261130-01) | replaced in part by [One warning sign in two weights replaces "33rd?" and "33rd!"](widget.md#d-20261202-16) (2026-12-02) |
| 2026-11-30 | [Widget tab sections are named "Time Format" and "Line Format"](widget.md#d-20261130-02) | replaced in part by [The sections come in one order on every shape](widget.md#d-20261202-26) (2026-12-02) |
| 2026-11-30 | [Like options come first and are named alike under clock times and minutes left](widget.md#d-20261130-03) | built |
| 2026-11-30 | [Units keep both styles, "hr min" and "h m"](widget.md#d-20261130-04) | built |
| 2026-11-30 | [The unit is written once for each kind of wait, on the first](widget.md#d-20261130-05) | built |
| 2026-11-30 | [Arrival time and duration belong to the first train, joined by an arrow](widget.md#d-20261130-06) | built |
| 2026-11-30 | ["Compact text" is the one switch for fitting more](widget.md#d-20261130-07) | built |
| 2026-11-30 | [Round keeps "4 min" for a single wait; two waits read "4m, 14"](widget.md#d-20261130-08) | built |
| 2026-11-30 | [Presets are "Large" and "Schedule" again; the largest size is "Extra large"](widget.md#d-20261130-09) | built |
| 2026-11-30 | [The Inline preview is drawn as a real lock screen draws it](widget.md#d-20261130-12) | replaced in part by [The Inline preview's room comes from the phone's screen, not 320 points](widget.md#d-20261202-05) (2026-12-02) |
| 2026-11-29 (evening) | [Inline changes do apply; the trains row says how many fit](widget.md#d-20261129-01) | built |
| 2026-11-29 (evening) | [AM and PM follow the last time on the line](widget.md#d-20261129-02) | built |
| 2026-11-29 (evening) | [A wait always says what it counts; Round shows its unit on every preset](widget.md#d-20261129-03) | built |
| 2026-11-29 (evening) | [Units are a tick, "Show units", with two radio rows under it](widget.md#d-20261129-04) | built |
| 2026-11-29 (evening) | ["Show ride time to the last stop", off by default, on all three shapes](widget.md#d-20261129-05) | built |
| 2026-11-29 (evening) | [A wait is never written as a clock time, with no exception](widget.md#d-20261129-06) | built |
| 2026-11-29 (evening) | [Radios and ticks never share a section; rows start with a verb](widget.md#d-20261129-07) | built |
| 2026-11-29 (evening) | [Each shape owns its settings; Round has a Size for the first time](widget.md#d-20261129-08) | built |
| 2026-11-29 (evening) | ["Line" is "Trains toward", with "Follow Lines preferred" first](widget.md#d-20261129-09) | replaced by ["Trains toward" is gone as a section; its rows are in Line Format](widget.md#d-20261202-28) (2026-12-02) |
| 2026-11-29 (evening) | ["Show up to N trains" is one row on every shape](widget.md#d-20261129-10) | replaced by ["Number of trains to show" leads Train Format on every shape](widget.md#d-20261202-30) (2026-12-02) |
| 2026-11-29 (evening) | [A preview shows a change as it happens, in red and green](widget.md#d-20261129-13) | built |
| 2026-11-29 (evening) | [The legend shows every mark at once in one banner, no pages](widget.md#d-20261129-14) | built |
| 2026-11-29 (evening) | [The widgets and the app share one look at PATH's feeds (`SharedFeed`)](widget.md#d-20261129-18) | built |
| 2026-11-29 (evening) | [A widget timeline stays true when read late](widget.md#d-20261129-19) | built |
| 2026-11-29 (evening) | [When live times cannot be read: "schedule" on the Rectangle, "~" on Round and Inline](widget.md#d-20261129-20) | replaced in part by ["No live trains" shows the outline sign, and "~" is gone everywhere](widget.md#d-20261202-19) (2026-12-02) |
| 2026-11-29 (evening) | ["Skip the next train" skips the next one still to leave](widget.md#d-20261129-21) | built |
| 2026-11-29 (evening) | [A holiday whose schedule is a guess shows the warning triangle on the Rectangle](widget.md#d-20261129-28) | built |
| 2026-11-29 (evening) | [Round and Inline say "Open app" before the app has a schedule](widget.md#d-20261129-29) | built |
| 2026-11-29 (evening) | [The home screen (medium) size is no longer offered](widget.md#d-20261129-34) | built |
| 2026-11-29 (evening) | [The Save bar reads Save and Cancel; one Save sends all three widgets](widget.md#d-20261129-40) | built; "one Save sends all three" replaced by [2026-12-11](widget.md#d-20261211-08) |
| 2026-11-29 (evening) | [Trains toward waits for Save like every other change](widget.md#d-20261129-41) | built |
| 2026-11-29 (evening) | [Sizes are Compact, Regular and Large; presets renamed Easy read and Print](widget.md#d-20261129-46) | replaced by [Presets are "Large" and "Schedule" again; the largest size is "Extra large"](widget.md#d-20261130-09) (2026-11-30) |
| 2026-11-29 | [AM and PM with an arrival time: each side of noon gets its own](widget.md#d-20261129-54) | built |
| 2026-11-29 | [Round: a single wait reads "4 min", with an option to turn "min" off](widget.md#d-20261129-56) | built |
| 2026-11-29 | [A face never mixes a wait with a clock time; Round "Wait and time" removed](widget.md#d-20261129-57) | replaced in part by [A wait is never written as a clock time, with no exception](widget.md#d-20261129-06) (2026-11-29) |
| 2026-11-29 | [Rectangle "Roomy" is removed; Extra large stays as a size](widget.md#d-20261129-58) | built |
| 2026-11-29 | [The One line widget never shows a train symbol](widget.md#d-20261129-59) | built |
| 2026-11-29 | [Big number shrinks to the circle's width](widget.md#d-20261129-60) | built |
| 2026-11-29 | [The preset row pairings across the three shapes are confirmed](widget.md#d-20261129-61) | built |
| 2026-11-29 | [Dependent options appear under their radio row; nothing is greyed out](widget.md#d-20261129-64) | built |
| 2026-11-29 | [The one-line widget is named Inline](widget.md#d-20261129-65) | built |
| 2026-11-29 | ["From station" is a toggle on all three shapes, on by default](widget.md#d-20261129-67) | built |
| 2026-11-29 | [A third lock screen widget, One line, with its own tab](widget.md#d-20261129-68) | built |
| 2026-11-29 | [Round "Countdown ring" removed; Arrival, Big number, Wait and time added](widget.md#d-20261129-69) | replaced in part by [A face never mixes a wait with a clock time; Round "Wait and time" removed](widget.md#d-20261129-57) (2026-11-29) |
| 2026-11-29 | [Rectangle presets Three lines and Roomy added, with Extra large and a third line](widget.md#d-20261129-70) | replaced in part by [Rectangle "Roomy" is removed; Extra large stays as a size](widget.md#d-20261129-58) (2026-11-29) |
| 2026-11-29 | [Any station as "To" on the One line widget is an idea, low priority](widget.md#d-20261129-71) | decided, not built |
| 2026-11-29 | ["Minutes instead of clock times" is a Show option on both widgets](widget.md#d-20261129-77) | built |
| 2026-11-29 | [Confirmed: AM and PM once per line](widget.md#d-20261129-80) | built |
| 2026-11-27 | [The Widget tab's "Both widgets" group is gone](widget.md#d-20261127-07) | built |
| 2026-11-27 | [No Custom preset: an edit stays with the preset, which reads "Edited"](widget.md#d-20261127-12) | built |
| 2026-11-27 | [Widget tab sections: "Time format" and a new "Show" section](widget.md#d-20261127-13) | replaced by [The sections come in one order on every shape](widget.md#d-20261202-26) (2026-12-02) |
| 2026-11-27 | [A grey legend under the preview, one mark per page](widget.md#d-20261127-15) | replaced by [The legend shows every mark at once in one banner, no pages](widget.md#d-20261129-14) (2026-11-29) |
| 2026-11-26 | [Two lock screen widgets, Rectangle and Round; Round has five presets](widget.md#d-20261126-01) | replaced in part by [Round "Countdown ring" removed; Arrival, Big number, Wait and time added](widget.md#d-20261129-69) (2026-11-29) |
| 2026-11-26 | [The preview is a carousel of presets with underline tabs for the shape](widget.md#d-20261126-02) | replaced by [The preset strip is the lock screen in small, widgets at real size](widget.md#d-20261203-09) (2026-12-03) |
| 2026-11-26 | [Each shape remembers one custom look](widget.md#d-20261126-03) | replaced by [No Custom preset: an edit stays with the preset, which reads "Edited"](widget.md#d-20261127-12) (2026-11-27) |
| 2026-11-26 | [Defaults awaiting the owner: shared settings last, and the round presets' fonts](widget.md#d-20261126-04) | replaced in part by [The Widget tab's "Both widgets" group is gone](widget.md#d-20261127-07) (2026-11-27) |
| 2026-11-26 | [Station names heavier than times is confirmed for every widget](widget.md#d-20261126-12) | built |
| 2026-11-25 | [Station names are bold and times medium on the widget](widget.md#d-20261125-03) | built |
| 2026-11-23 | [Eleven built-in widget presets](widget.md#d-20261123-09) | built |

## Settings

25 decisions, in [`settings.md`](settings.md).

| Date | Decision | Status |
|---|---|---|
| 2026-12-14 | [The Header blur slider and its Reset leave Settings; the Header card keeps Apple's / Custom](settings.md#d-20261214-02) | the slider's removal replaced by [the slider back](settings.md#d-20261215-01) (2026-12-15) |
| 2026-12-15 | [The Header blur slider sets a share of Apple's: 50% to 150% by 5%, 100% the marked middle stop, 75% the default; stored under a new key](settings.md#d-20261215-02) | built; unit-tested, seen in a simulator picture, installed on the phone, not seen there |
| 2026-12-15 | [The stepped Header blur slider is back: 0.05 to 0.35 in thirteen stops, Apple's look the marked middle stop, 0.15 the default, Reset](settings.md#d-20261215-01) | its scale replaced by [a share of Apple's](settings.md#d-20261215-02) (2026-12-15);  built; unit-tested, seen in simulator pictures, not on a phone |
| 2026-12-14 | [The Header card stays visible to everyone, and PathGlance's default stays Custom](settings.md#d-20261214-01) | built; seen in simulator pictures, not on a phone |
| 2026-12-13 | [The Settings card "Header blur" is named "Header"](settings.md#d-20261213-03) | built; unit-tested |
| 2026-12-13 | [A debug-only Settings card compares three ways to show a preset strip's peeks](settings.md#d-20261213-02) | replaced by [2026-12-13](shared.md#d-20261213-09) |
| 2026-12-13 | [Text size changes as the knob moves; a slider applies as it moves by default](settings.md#d-20261213-01) | built; unit-tested, not dragged by a finger |
| 2026-12-12 | ["Header blur", both ends of its slider, and a reset under it](settings.md#d-20261212-42) | the name replaced by ["Header", 2026-12-13](settings.md#d-20261213-03), the slider removed [2026-12-14](settings.md#d-20261214-02); unit-tested, seen in a picture, never dragged by a finger |
| 2026-12-12 | [Text size has the same stepped slider, and its text changes when the finger lifts](settings.md#d-20261212-43) | replaced in part by [2026-12-13](settings.md#d-20261213-01) |
| 2026-12-12 | [The header blur slider follows the finger and applies when it lifts](settings.md#d-20261212-11) | replaced by [the slider's removal](settings.md#d-20261214-02) (2026-12-14) |
| 2026-12-03 | [Where a copy came from is asked of StoreKit, not the receipt's name](settings.md#d-20261203-05) | built |
| 2026-11-30 | ["Support the app" shows in debug and TestFlight copies, not the App Store copy](settings.md#d-20261130-11) | replaced in part by [Where a copy came from is asked of StoreKit, not the receipt's name](settings.md#d-20261203-05) (2026-12-03) |
| 2026-11-30 | ["Support the app" only outside the App Store copy is confirmed](settings.md#d-20261130-18) | built |
| 2026-11-29 (evening) | [A schedule is listed once in Settings, under "Earlier schedules"](settings.md#d-20261129-36) | built |
| 2026-11-29 (evening) | [Debug builds only: a stored schedule opens to show what it holds](settings.md#d-20261129-37) | built |
| 2026-11-29 (evening) | [A learned day opens to show how its schedule differs](settings.md#d-20261129-38) | built |
| 2026-11-29 (evening) | [Muting a kind from Settings asks first, with a guide](settings.md#d-20261129-42) | built |
| 2026-11-29 (evening) | [Restore defaults: the first box reads "Keep favorite stops, line order and hidden lines"](settings.md#d-20261129-45) | built |
| 2026-11-29 | [Text size zero is exactly the phone's text size](settings.md#d-20261129-75) | built |
| 2026-11-29 | [Restore defaults: the favorite stops box also keeps the line order](settings.md#d-20261129-76) | built |
| 2026-11-27 | [Settings sheet reworked: Preferences, Lines preferred, no text-only rows](settings.md#d-20261127-05) | built |
| 2026-11-27 | ["Lines preferred" moved to Settings and its rows can be dragged](settings.md#d-20261127-06) | built |
| 2026-11-27 | [Text size follows the phone; the slider adds or takes steps](settings.md#d-20261127-08) | built |
| 2026-11-27 | [Restore defaults asks what to keep, with three boxes](settings.md#d-20261127-09) | built |
| 2026-11-27 | ["Learned day types" is hidden until used; Schedule's rows simplified](settings.md#d-20261127-10) | built |
| 2026-11-27 | ["Standard" text size still draws one step above the phone's](settings.md#d-20261127-17) | replaced by [Text size zero is exactly the phone's text size](settings.md#d-20261129-75) (2026-11-29) |

## Shared

121 decisions, in [`shared.md`](shared.md).

| Date | Decision | Status |
|---|---|---|
| 2026-12-24 | [After a count is corrected to the most, the next digit takes its place](shared.md#d-20261224-05) | built; unit- and UI-tested, not seen on a phone |
| 2026-12-24 | [A count's field opens with the caret after the number](shared.md#d-20261224-04) | built; UI-tested, not seen on a phone |
| 2026-12-24 | [While a count is typed the tab bar is taken out, its room kept empty](shared.md#d-20261224-03) | built; UI-tested, not seen on a phone |
| 2026-12-24 | [Each tab's page is an accessibility container, the one showing on top](shared.md#d-20261224-02) | built; UI-tested; the hidden tabs are still in the tree; VoiceOver not tried on a phone |
| 2026-12-24 | [A sideways strip nested in a page takes no content margin from the page; a pager does](shared.md#d-20261224-01) | built; pictured before and after in the simulator (no change), not on a phone |
| 2026-12-18 | [PathGlance's move onto FolledoUI: separate sessions, P0 now, P1 after UsualSpots' M14, pictures without asking, pieces moved unchanged, PathGlance proves Skip](shared.md#d-20261218-04) | decided; P0 under way |
| 2026-12-18 | [The app icon has dark and tinted images of its own](shared.md#d-20261218-03) | built; seen in pictures, not on a phone; the owner may revisit |
| 2026-12-18 | [An updated phone downloads the schedule once for its lines](shared.md#d-20261218-02) | built; unit-tested, not seen on a phone |
| 2026-12-15 | [The custom fade copies Apple's dimming tail: a light dimming 42 points under the pinned edge, no blur](shared.md#d-20261215-01) | built; unit-tested, measured in simulator pictures, light and dark, not on a phone |
| 2026-12-15 | [The custom fade draws a share of Apple's soft edge at every height, blur and dimming; 75% by default, FolledoUI's too; Apple's untouched](shared.md#d-20261215-04) | built; unit-tested, measured at 75, 90, 100 and 110% in simulator pictures, light and dark; not on a phone |
| 2026-12-15 | [Custom's default softness is 0.15, 25% less blurry than Apple's at every height; FolledoUI's default too](shared.md#d-20261215-02) | replaced by [a share of Apple's at every height](shared.md#d-20261215-04) (2026-12-15);  built in PathGlance's theme; unit-tested, measured in simulator pictures; FolledoUI not built |
| 2026-12-15 | [FolledoUI offers the softness slider as an optional built-in settings row](shared.md#d-20261215-03) | decided, not built |
| 2026-12-14 | [The custom fade is drawn to Apple's soft edge as measured: the same blur and dimming at every height above the bar](shared.md#d-20261214-04) | built; its end under the edge replaced by [Apple's dimming tail](shared.md#d-20261215-01) (2026-12-15) |
| 2026-12-14 | [Custom's softness is 20%, a theme value; FolledoUI's default is 20%](shared.md#d-20261214-03) | replaced by [0.15](shared.md#d-20261215-02) and [the slider back](settings.md#d-20261215-01) (2026-12-15) |
| 2026-12-14 | [Custom's softness is a theme value, half as soft as Apple's effect by default; FolledoUI has no softness slider](shared.md#d-20261214-02) | the default replaced by [20%](shared.md#d-20261214-03); FolledoUI not built |
| 2026-12-14 | [A tab bar accessory is drawn once, so the station button opens its list again](shared.md#d-20261214-01) | built; seen in simulator pictures, not on a phone |
| 2026-12-13 | [The owner's picks: Now may rise on narrow phones, the footer's cap on a phone's side is 560, the top padding is 12](shared.md#d-20261213-15) | decided by the owner; already built |
| 2026-12-13 | [Upright on a phone an outer accessory follows the bar; on its side it stands at the edge, level with the header's buttons; lifted ones slide by the edge](shared.md#d-20261213-14) | built; unit-tested, seen in pictures, not on a phone |
| 2026-12-13 | [Every page's content ends the top padding above whatever is highest at the bottom; every tab is a FullScreenView](shared.md#d-20261213-13) | built; unit-tested, measured in a probe and seen in pictures, not on a phone |
| 2026-12-13 | [The header and footer containers draw one BlurView; FolledoUI defaults both to Apple's effect with the custom fade as a parameter](shared.md#d-20261213-12) | built; unit-tested, the header seen unchanged in pictures, not on a phone |
| 2026-12-13 | [Every glass header takes Apple's scroll edge effect or the custom fade, one switch; FolledoUI defaults to Apple's, PathGlance keeps the custom fade, Settings switches](shared.md#d-20261213-11) | built; unit-tested, probed in pictures, not on a phone |
| 2026-12-13 | [The header fade matches Apple's soft scroll edge effect, and that look is the middle of the Header blur slider](shared.md#d-20261213-10) | the default replaced by [2026-12-14](shared.md#d-20261214-02), the shape by [Apple's measured](shared.md#d-20261214-04) |
| 2026-12-13 | [The preset strips rest with equal peeks up to both screen edges and coast at a pager's pace; the debug card is gone](shared.md#d-20261213-09) | built; unit-tested, pace measured in a probe, not swiped by a finger |
| 2026-12-13 | [The tab pagers page by the system's own paging, upright and on their side](shared.md#d-20261213-08) | built; pages measured in a probe, not swiped by a finger |
| 2026-12-13 | [One top padding, the same in every orientation; the paddings near the top are shares of it](shared.md#d-20261213-07) | built; unit-tested, seen in pictures, not on a phone |
| 2026-12-13 | [Cancel and Save are words only and fill the footer's width; the footer's width is one rule](shared.md#d-20261213-06) | built; unit-tested, seen in pictures, not on a phone |
| 2026-12-13 | [The tab bar has a leading and a trailing accessory, each inner or outer; "Back to now" is "Now", the outer trailing one](shared.md#d-20261213-05) | built; where an outer one stands replaced in part by [2026-12-13](shared.md#d-20261213-14); unit-tested, seen in pictures, not on a phone |
| 2026-12-13 | [The FolledoUI handoff records every bug seen in a piece the package will own](shared.md#d-20261213-04) | written |
| 2026-12-13 | [Content at rest starts half a padding clear of the header's fade, on tabs and in sheets](shared.md#d-20261213-03) | built; replaced in part by [Apple's dimming tail](shared.md#d-20261215-01) (2026-12-15) |
| 2026-12-13 | [A pager or a strip turned or resized keeps its selection](shared.md#d-20261213-02) | built; unit-tested, reproduced and fixed in a probe, not on a phone |
| 2026-12-13 | [A page's footer lies under its sheets, and the tab bar over them](shared.md#d-20261213-01) | built; seen in pictures, not on a phone |
| 2026-12-12 | [Every pinned header over scrolling content is glass, a sheet's and a popup's too](shared.md#d-20261212-50) | built; seen in pictures, a sheet not dragged by a finger |
| 2026-12-12 | [A strip that scrolls sideways rests inside the usable area beside the housing, with equal peeks; its cards keep their size](shared.md#d-20261212-49) | built; pictures and measured rests, never swiped |
| 2026-12-12 | [On its side a header's top padding is a fifth of the upright one](shared.md#d-20261212-48) | replaced by [2026-12-13](shared.md#d-20261213-07) |
| 2026-12-12 | [A page's content begins a margin inside the sensor housing and ends a margin from the other edge; cards stay inside](shared.md#d-20261212-47) | built; pictures both ways round, not on a phone |
| 2026-12-12 | [A header blur is never held twice: after a change of appearance it is made new](shared.md#d-20261212-41) | built; measured fixed in the simulator, not seen on a phone |
| 2026-12-12 | [The underline of a row of tabs follows the swipe, and the name changes at half-way](shared.md#d-20261212-13) | built; unit-tested and seen held part-way, not verified by touch |
| 2026-12-12 | [A fade at the bottom of the screen takes the header's blur by default](shared.md#d-20261212-12) | built; nothing draws that fade today |
| 2026-12-12 | [A tall pinned part is released in compact height (an iPhone on its side) and stays pinned in regular height](shared.md#d-20261212-10) | built for the Widget tab's strip; the Trains header asked of the owner |
| 2026-12-12 | [A page is as wide as the screen on its side too; words and controls keep inside the side insets](shared.md#d-20261212-09) | the full-width page and fade built; cards to the edges and both insets replaced by [2026-12-12](shared.md#d-20261212-47) |
| 2026-12-12 | [A banner's fill is solid](shared.md#d-20261212-08) | built; seen in pictures, not on a phone |
| 2026-12-12 | [A popup is as tall as what it holds, and scrolls on a screen too short for that](shared.md#d-20261212-20) | built; seen in the simulator on its side, not on a phone |
| 2026-12-12 | [The loading screen's words are their text styles' own size on a phone on its side](shared.md#d-20261212-21) | built; unit-tested, seen in the simulator, the launch screen not seen sideways |
| 2026-12-12 | [Each train's line is recorded when the schedule is imported, as an optional fourth number; no forced download](shared.md#d-20261212-07) | built; unit-tested, not seen on a phone, PATH's real headers not seen |
| 2026-12-12 | [A header blur is set up once, not at every swipe; the one full-width fade is not built](shared.md#d-20261212-06) | the once built; its second setting-up replaced by [2026-12-12](shared.md#d-20261212-41); the rework asked of the owner |
| 2026-12-12 | ["Edited" and "Unsaved" stay two states; "Unsaved" shows when a card has both](shared.md#d-20261212-04) | decided; as built |
| 2026-12-12 | [The docs are checked against the code by a script](shared.md#d-20261212-05) | built |
| 2026-12-12 | [The tab bar and the station button are the system's glass with nothing behind it](shared.md#d-20261212-01) | built; seen in pictures |
| 2026-12-12 | [Recorded: the footer's two capsules stay, the blur slider keeps its card, the wider crops stay in history](shared.md#d-20261212-02) | decided |
| 2026-12-11 | [Back to top rises by its real overlap with the footer, and only its height animates](shared.md#d-20261211-40) | replaced by [2026-12-13](shared.md#d-20261213-05) |
| 2026-12-11 | [The header's blur is 0.35 by default and a slider in Settings, stored and restored](shared.md#d-20261211-41) | the 0.35 and the range replaced by [2026-12-13](shared.md#d-20261213-10); the slider stays |
| 2026-12-11 | [What the owner settled on 2026-12-11, with nothing to build](shared.md#d-20261211-39) | decided |
| 2026-12-11 | [The Widget tab's preset strip has the standard long ramp](shared.md#d-20261211-38) | decided: the owner keeps it, knowing rows show through the dots |
| 2026-12-11 | [Back to top always stands above a pinned footer](shared.md#d-20261211-33) | its rule replaced by [2026-12-11](shared.md#d-20261211-40) |
| 2026-12-11 | [A debug choice between two header blurs, 0.5 and 0.35](shared.md#d-20261211-34) | closed by [2026-12-11](shared.md#d-20261211-41): 0.35, and a slider |
| 2026-12-11 | [The header's glass is as light as it was approved: blur 0.5, tint 0.2 to 0.5](shared.md#d-20261211-30) | replaced by [2026-12-11](shared.md#d-20261211-41), then [2026-12-13](shared.md#d-20261213-10) |
| 2026-12-11 | [Clear behind the tab bar and the pinned footer; the fade there is an opt-in](shared.md#d-20261211-31) | built |
| 2026-12-11 | [One pinned footer for every tab, in the design system](shared.md#d-20261211-29) | built; FolledoUI design open (iOS-65) |
| 2026-12-11 | [The header is glass at rest and while moving, on every tab; no solid cover](shared.md#d-20261211-25) | built |
| 2026-12-11 | [Standing still, a header covers what is under it; moving, it shows through](shared.md#d-20261211-21) | replaced by [2026-12-11](shared.md#d-20261211-25) |
| 2026-12-11 | [The header fade is a long gradient: top two thirds fully on, a ramp over the bottom third](shared.md#d-20261211-11) | replaced by [Apple's look, 2026-12-13](shared.md#d-20261213-10) |
| 2026-12-11 | [One vertical padding, 14, between a header and the first content on every tab](shared.md#d-20261211-12) | built |
| 2026-12-11 | [The same fade stands behind the tab bar, upside down](shared.md#d-20261211-13) | replaced by [2026-12-11](shared.md#d-20261211-31) |
| 2026-12-11 | [The Widget tab's strip keeps its whole ramp in the 14 points under the dots](shared.md#d-20261211-14) | replaced by [2026-12-11](shared.md#d-20261211-38) |
| 2026-12-11 | [The app opens the way it was left](shared.md#d-20261211-10) | built |
| 2026-12-11 | [An issue's detail sheet is one sheet, shared by the Trains and Issues tabs](shared.md#d-20261211-04) | built |
| 2026-12-09 | [The loading train runs off the right edge, and only its last car waits there](shared.md#d-20261209-01) | built |
| 2026-12-08 | [The loading screen's credit moves to the very bottom, as splash screens put it](shared.md#d-20261208-07) | built |
| 2026-12-08 | [The loading screen says "Developed by Samuel Folledo" under the name, and its words are 75% larger](shared.md#d-20261208-06) | built |
| 2026-12-08 | [iOS's launch screen is the loading screen without its moving train](shared.md#d-20261208-05) | built |
| 2026-12-08 | [The loading screen also shows when the schedule on the phone is not usable](shared.md#d-20261208-04) | built |
| 2026-12-08 | [The loading screen's train makes one trip that follows the loading, on the accent colour](shared.md#d-20261208-03) | built |
| 2026-12-08 | [A fresh install shows a blue loading screen until its first schedule download ends](shared.md#d-20261208-01) | built |
| 2026-12-08 | [The loading screen and its train are design-system pieces that take everything as parameters](shared.md#d-20261208-02) | built |
| 2026-12-06 | [PathGlance's UI moves into FolledoUI, a private Swift package shared with UsualSpots](shared.md#d-20261206-01) | decided, not built |
| 2026-12-06 | [No screen writes toolbar code or its own close button](shared.md#d-20261206-02) | decided, not built |
| 2026-12-06 | [The button that takes a list back to where it begins is a shared piece with one rule](shared.md#d-20261206-04) | built |
| 2026-12-05 | ["No live trains" stays for as long as the gap does](shared.md#d-20261205-04) | built |
| 2026-12-04 | [The docs say enough to build the app again on Android or the web](shared.md#d-20261204-29) | built |
| 2026-12-04 | [The Trains and Issues tabs' top-right buttons carry one symbol, and the Widget tab's is a gear](shared.md#d-20261204-23) | built |
| 2026-12-04 | [A file either draws or decides, and what decides has unit tests](shared.md#d-20261204-16) | built |
| 2026-12-04 | [The floor is 85% line coverage for every logic file, checked by `scripts/coverage.py`](shared.md#d-20261204-17) | built |
| 2026-12-04 | [The decisions log is one file per screen with an index](shared.md#d-20261204-05) | built |
| 2026-12-03 | [The header's fade is our own layer, not the system's scroll edge effect](shared.md#d-20261203-01) | built |
| 2026-12-03 | [An animation lasts 0.25 to 0.5 s by how much changes](shared.md#d-20261203-04) | built |
| 2026-12-03 | [The header helper is one self-contained file, `ScrollEdgeHeader.swift`](shared.md#d-20261203-16) | built; that file no longer exists under that name: it is `UI/Header/HeaderFade.swift`, with its numbers in `HeaderFadeStyle.swift` since [2026-12-11](shared.md#d-20261211-11) |
| 2026-12-03 | [One see-through header per tab, using the system's scroll edge effect](shared.md#d-20261203-19) | replaced by [The header's fade is our own layer, not the system's scroll edge effect](shared.md#d-20261203-01) (2026-12-03) |
| 2026-12-03 | [The Trains header keeps its height when the station gives way to the date](shared.md#d-20261203-20) | built |
| 2026-12-03 | [Motion is quick, about 0.25 s, and none under Reduce Motion](shared.md#d-20261203-21) | replaced by [An animation lasts 0.25 to 0.5 s by how much changes](shared.md#d-20261203-04) (2026-12-03) |
| 2026-12-03 | [The hold-to-explain popover has one width; holding a legend entry explains that entry](shared.md#d-20261203-23) | built |
| 2026-12-02 | [Headers let the content show through; sheets' headers stay solid](shared.md#d-20261202-03) | replaced by [One see-through header per tab, using the system's scroll edge effect](shared.md#d-20261203-19) (2026-12-03) |
| 2026-12-02 | [Sheets' headers and the Trains tab's header stay solid after a second attempt](shared.md#d-20261202-13) | replaced: for sheets by [2026-12-12](shared.md#d-20261212-50); in part by [One see-through header per tab, using the system's scroll edge effect](shared.md#d-20261203-19) (2026-12-03) |
| 2026-12-02 | [A PATH issue is big when its latest words say suspended and the like](shared.md#d-20261202-18) | built |
| 2026-12-02 | [Station or line issue is read from PATH's wording](shared.md#d-20261202-21) | built; extended on 2026-12-11 by [directions](issues.md#d-20261211-23), [a station down the line](issues.md#d-20261211-24) and [one model](issues.md#d-20261211-36) |
| 2026-12-02 | [Major US holidays run the weekend schedule and show no sign](shared.md#d-20261202-34) | built |
| 2026-11-30 | [The welcome note is followed by a location step](shared.md#d-20261130-10) | built |
| 2026-11-30 | [A suspended line reads "Suspended" on the widget and the Trains tab](shared.md#d-20261130-15) | built |
| 2026-11-30 | ["No live trains" is inferred when the feed is silent about a line](shared.md#d-20261130-16) | replaced in part by ["No live trains" shows the outline sign, and "~" is gone everywhere](widget.md#d-20261202-19) (2026-12-02) |
| 2026-11-30 | [Why there are two signals and two wordings for a line not running](shared.md#d-20261130-17) | built |
| 2026-11-29 (evening) | [Pressing and holding a tick or radio row opens its explanation](shared.md#d-20261129-11) | built |
| 2026-11-29 (evening) | [A hold explanation can carry a picture: added text green, removed red](shared.md#d-20261129-12) | built |
| 2026-11-29 (evening) | [One word, "schedule", not "timetable"; "issues", not "alerts"](shared.md#d-20261129-35) | built |
| 2026-11-29 (evening) | [The drag handle is at the end of a row](shared.md#d-20261129-39) | built |
| 2026-11-29 (evening) | [The welcome note no longer says "(yet)"](shared.md#d-20261129-44) | built |
| 2026-11-29 (evening) | [All network goes through `Net.fetch` and location through `LocationManaging`](shared.md#d-20261129-52) | built |
| 2026-11-29 (evening) | [Left for the owner: donation rows, data source, first-launch location, suspended line](shared.md#d-20261129-53) | answered since, but for one: the donation rows by [2026-11-30](settings.md#d-20261130-18), the location question by [2026-11-30](shared.md#d-20261130-10), a suspended line by [2026-11-30](shared.md#d-20261130-15); the data source still waits for the Port Authority's answer |
| 2026-11-29 | [Closing a sheet closes only that sheet](shared.md#d-20261129-74) | built |
| 2026-11-27 | [Turning "From station" off is explained first by a guide](shared.md#d-20261127-14) | built |
| 2026-11-27 | [Fixed: Settings can be opened again after a guide shown inside it](shared.md#d-20261127-16) | built |
| 2026-11-26 | [The app icon is G5](shared.md#d-20261126-10) | built; "no dark or tinted variant" replaced by [2026-12-18](shared.md#d-20261218-03) |
| 2026-11-26 | [Everything is named PathGlance: project, targets, bundle IDs, repo](shared.md#d-20261126-11) | built |
| 2026-11-26 | [Checks in a list stay round; a lone box stays a rounded square](shared.md#d-20261126-13) | built |
| 2026-11-25 | [The station button brings the Trains tab forward first](shared.md#d-20261125-02) | built |
| 2026-11-25 | [The welcome note's points are a numbered list](shared.md#d-20261125-04) | built |
| 2026-11-23 | [The app is named PathGlance](shared.md#d-20261123-01) | built |
| 2026-11-23 | [Three tabs, the app's own tab bar, Settings as a sheet](shared.md#d-20261123-02) | built |
| 2026-11-23 | [The welcome note is the first thing a new user sees](shared.md#d-20261123-03) | built |
| 2026-11-23 | [Popup buttons fill the width](shared.md#d-20261123-04) | built |
| 2026-11-23 | [Check boxes are rounded squares; checks in a list stay round](shared.md#d-20261123-05) | built |
| 2026-11-23 | [The brand colour is PATH's logo blue](shared.md#d-20261123-06) | built |
| 2026-11-23 | [Press-and-hold popovers replace footer text; whole rows are the button](shared.md#d-20261123-07) | built |
| 2026-11-23 | [The welcome note says "the next train or two"](shared.md#d-20261123-08) | built |
| 2026-11-23 | [Docs live in `docs/`, modelled on usualspots without tickets](shared.md#d-20261123-10) | built |

## Release

16 decisions, in [`release.md`](release.md).

| Date | Decision | Status |
|---|---|---|
| 2026-12-20 | [Demo mode's "Go to date" scene stands at today at 8:14 AM, so the picker's two marks agree](release.md#d-20261220-01) | built; unit-tested, seen in a simulator picture |
| 2026-12-18 | [A Debug build's demo mode: a fixed clock, an offline sample feed, arguments for each screen; `scripts/shots.sh` pictures them](release.md#d-20261218-01) | built; unit-tested, seen in simulator pictures, not on a phone |
| 2026-12-18 | [Pictures may be taken and compared without asking (FolledoUI's O10)](release.md#d-20261218-02) | decided |
| 2026-12-09 | [`samuelfolledo.com/apps/pathglance/` is the portfolio site's app page; this repo uploads only the files under it](release.md#d-20261209-02) | built |
| 2026-12-02 | [The lock screen pictures are from the owner's second photo](release.md#d-20261202-15) | built |
| 2026-11-30 | [No terms of service page; Apple's standard licence covers the app](release.md#d-20261130-13) | built |
| 2026-11-30 | [An App Store listing is drafted](release.md#d-20261130-14) | built |
| 2026-11-29 (evening) | [The release script stops on uncommitted changes and runs the unit tests first](release.md#d-20261129-32) | built |
| 2026-11-29 (evening) | [The landing page shows the build with the version](release.md#d-20261129-50) | built |
| 2026-11-29 (evening) | [The site and privacy page say what the app does today](release.md#d-20261129-51) | built |
| 2026-11-29 | [Tests that change stored state run one at a time (`StoredState`)](release.md#d-20261129-55) | built |
| 2026-11-29 | [The site folder is `pathglance`, no dash](release.md#d-20261129-62) | built |
| 2026-11-29 | [In-page links on the landing page stop below the sticky header](release.md#d-20261129-63) | built |
| 2026-11-29 | [First TestFlight build, 1.0 (1), uploaded; the landing page is live](release.md#d-20261129-66) | built |
| 2026-11-29 | [Who changes what on samuelfolledo.com](release.md#d-20261129-72) | replaced by [2026-12-09](release.md#d-20261209-02) |
| 2026-11-29 | [The landing page is restyled to the site's theme](release.md#d-20261129-73) | built |
