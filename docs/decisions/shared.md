# Decisions: Shared

Decisions that reach more than one screen: headers, motion, popovers, sheets, rows, colour, the data (live feed, schedule, holidays), naming, the docs, the welcome note and guides, and the app as a whole.

Newest first, one bullet per decision, worded as it was written on the day. A bullet marked **Replaced** links to the decision that took its place. The index of every decision is [`README.md`](README.md); the owning doc under [`app/`](../app/README.md) or [`shared/`](../shared/README.md) says how it works now and wins when the two disagree.

## 2026-12-11

- <a id="d-20261211-21"></a>**Standing still, a header covers what is under it; moving, it shows through.** From the round's pictures: at rest the Trains tab showed grey smudges of the row above beside its column names, and the Issues tab an orange glow from its rail under its tabs. While a page stands still with something scrolled up under the header, the page's colour stands solid behind the header and its bar; it fades out the moment the page moves. **My choice** among: a solid backing only behind the Trains column names (a block, and the smudge above it stays), hiding the rows themselves at rest (a mask over a very tall list, or an effect on every row), or this, which is one rule for every tab and touches no row. It narrows the 2026-12-02 rule that nothing pinned has a solid block behind it to "while the page moves". → [Components](../shared/components.md#standing-still-2026-12-11)

- <a id="d-20261211-11"></a>**The header fade is a long gradient: fully on over the top two thirds of the header's height, a ramp over the bottom third, gone three quarters of the vertical padding under the header.** The owner: "HeaderFade's transition from slightly blurry to very blurry is too small, I want it to be like a gradient", "The gradient should only be the bottom 1/3 of the total height header view [including the non safe area of the iphone screen]", "maybe 3/4 of the vertical padding is where the gradient blur starts". Eight stacked blurs in place of four, the most blur 0.7 in place of 0.5, tint 0.45 to 0.62. **My choices:** the blurs begin at even distances along the ramp, so a label pinned low in the header (the Trains column names) is not read through, after the first try left rows sharp behind them; and the stronger blur and tint, so the Timeline rail no longer glows up the header. `HeaderFadeStyle` is now a file of its own and `HeaderFade.swift` only draws. Changes the look approved on [2026-12-03](#d-20261203-01) at the owner's request. → [Components](../shared/components.md#header-fade), [UI](../shared/ui.md#glass-headers)
- <a id="d-20261211-12"></a>**One vertical padding, `Theme.Spacing.underHeader` (14), between a header, a pinned bar or the tab bar and the first content on every tab.** "We should have a global vertical padding that is used in all TabViews". Issues' first card moves up 6 points (it stood 20 under the tabs), the Widget tab's first card down 2 (12 under the dots). The Trains list has no first row to pad: it rests on the next train with earlier ones above. → [Components](../shared/components.md#header-fade)
- <a id="d-20261211-13"></a>**The same fade stands behind the tab bar, upside down.** "top 1/3 of the total height of the tabbar + vertical padding": fully on at the bottom of the screen, its ramp the top third of the bar's height plus the padding. Not drawn while the keypad's Cancel and Save are in the bar's place. Not seen on a phone. → [Components](../shared/components.md#behind-the-tab-bar)
- <a id="d-20261211-14"></a>**The Widget tab's strip keeps "nothing readable through the dots or names", with the whole ramp in the 14 points under the dots.** The standard ramp would run 90 points up across the names and cards. Fully on from the dots (4 under them before), gone at 14 (18 before). Replaces the numbers of [2026-12-04](widget.md#d-20261204-27); it is the one place the change is still a short band, which is asked of the owner. → [Widget](../app/widget.md#preview-and-presets)
- <a id="d-20261211-10"></a>**The app opens the way it was left.** One small store, `RememberedChoices`, under one key: the main tab, the Trains destination per station you leave from, the Issues line tab, the Widget shape tab, and whether Muted issues is open in Settings. The Trains look, list-or-stops, folded sections and the Live switch were kept already. Restore defaults clears it. Not remembered, on purpose: scroll places and the day shown, the preset viewed and unsaved changes, open sheets, rows opened in place in the archives. `-forgetChoices YES` is for UI tests. → [Storage](../shared/storage.md#what-is-remembered)
- <a id="d-20261211-04"></a>**An issue's detail sheet is one sheet, shared by the Trains and Issues tabs** (`AppPopup.issue`, hosted once over the tabs; `model.present`). It is the same view and state wherever it is opened, with its "Your station" or "Your line" tag worked out in one place. The shape is UsualSpots' (`AppPopup`, a single host, `present`), at PathGlance's size. → [Components](../shared/components.md#a-sheet-more-than-one-tab-opens), [Issues](../app/issues.md#an-issues-sheet)

## 2026-12-08

- <a id="d-20261209-01"></a>**The loading train runs off the right edge, and only its last car waits there** (the owner: "keep going to the right until it cant be seen anymore, and not stop on the right side unless theres a lot more things to fetch and load. Loading is finish when the last train car is not visible anymore"). In place of slowing to wait with the whole train at the edge (d-20261208's run), it keeps cruising until its nose meets the edge and slows from there towards the point where only its last car is left; loading is over when that car is gone. → [Loading screen](../app/loading.md#the-train)
- <a id="d-20261208-07"></a>**The loading screen's credit moves to the very bottom, as splash screens put it** (the owner asked what a byline is and for whatever common practice does). "Developed by" faded over "Samuel Folledo", centred under the track, as Instagram, WhatsApp and Messenger put "from Meta"; it replaces d-20261208-06's line under the name. → [Loading screen](../app/loading.md#summary)
- <a id="d-20261208-06"></a>**The loading screen says "Developed by Samuel Folledo" under the name, and its words are 75% larger** (the line under the name: **Replaced** by [d-20261208-07](#d-20261208-07)) (the owner: "under the PathGlance (pushed to the trailing side)", "increase all of the font size by 75% more"). The byline sits flush with the name's trailing end; every word and the tabs' symbols are 1.75 times their text style, the launch screen's too. → [Loading screen](../app/loading.md#the-screen-top-to-bottom)
- <a id="d-20261208-05"></a>**iOS's launch screen is the loading screen without its moving train** (the owner, after a long start showed only blue: "put everything in the loading screen except for the moving train"; it had been made the accent colour earlier that day, over white or black). A storyboard laid out in `LoadingScreen`'s numbers, so only the train appears when the app takes over; it shows on every start, so every start says "Waiting to hear from PATH." for a moment. → [Loading screen](../app/loading.md#ioss-launch-screen)
- <a id="d-20261208-04"></a>**The loading screen also shows when the schedule on the phone is not usable** (the owner: "First install and whenever there's no usable schedule"): none, one from an older build, or one not checked for more than three days. With an old schedule on the phone it waits 8 seconds at the most, then shows the old one with its warning while the download goes on. Only at start. → [Loading screen](../app/loading.md#summary)
- <a id="d-20261208-01"></a>**A fresh install shows a blue loading screen until its first schedule download ends** (the owner picked E of five drawings on the design page: picture 83's PATH blue and white, the name higher, "Waiting to hear from PATH." on one bold line over the independence line halfway between the name and the bottom, 79's tabs and 72's train lengthened to five cars at the bottom, on a track across the whole screen). It shows only while there is no schedule and the first try has not ended, and goes after a failure too; under it nothing is visible to VoiceOver. → [Loading screen](../app/loading.md)
- <a id="d-20261208-03"></a>**The loading screen's train makes one trip that follows the loading, on the accent colour** (the owner: quicker, "from left all the way to the right of the screen instead of just disappearing", 2.4 seconds, faster when loading is fast, slowing at the end when it is not; and the app's accent colour, not picture 83's #0082C6). It cruises at a whole trip in 2.4 s, slows to wait with its nose at the right edge while loading goes on, then speeds up to leave at twice cruise speed; the screen goes when it has left. → [Loading screen](../app/loading.md#the-train)
- <a id="d-20261208-02"></a>**The loading screen and its train are design-system pieces that take everything as parameters** (`LoadingScreen`, `TrainLoader`); the timing (`TrainRun`), the figure (`TrainFigure`) and the layout (`LoadingLayout`) are logic with unit tests. Not in UsualSpots, so new to FolledoUI. → [Components](../shared/components.md#loading-screen)

## 2026-12-06

- <a id="d-20261206-01"></a>**PathGlance's UI moves into FolledoUI, a private Swift package shared with UsualSpots** (decided 2026-12-05, named 2026-12-06). UsualSpots' design system is the base; PathGlance's pieces with nothing of the app in them go up first (HeaderFade, HoldSafeButton / HoldMark, the dependent row, the tag-flow math); PathGlance keeps its own look (solid sheet headers, PATH blue, 16-point margins) as a style and a theme. The App Store release waits for it. Until then the design system names nothing of the app, and a piece of UI is looked for in UsualSpots before it is built. → [CLAUDE.md](../../CLAUDE.md); the plan is in the usualspots repo, `docs/planning/plans/shared-ui-package.md`
- <a id="d-20261206-02"></a>**No screen writes toolbar code or its own close button.** FolledoUI's headers own every button in them through built-in actions (Close, Back, Done, Cancel, Share, Settings, Info, Edit, More, Add, Delete, the on/off pairs), each with its symbol, its words in every language, its VoiceOver label and its place written once. → [CLAUDE.md](../../CLAUDE.md)
- <a id="d-20261206-04"></a>**The button that takes a list back to where it begins is a shared piece with one rule** (`BackToTop`): offered when the list's home is out of view and the list stands six items, or three fifths of the visible room where that is less, from it; it slides in from the right edge, and fades with Reduce Motion. Any scroll view can adopt it; the Trains tab's "Back to now" is its first user. → [Components](../shared/components.md#back-to-top)

## 2026-12-05

- <a id="d-20261205-04"></a>**"No live trains" stays for as long as the gap does.** The 40 minutes after which a sighting is forgotten are counted from the last look that saw the gap, not from the first; before, a gap still there lost its strip at 40 minutes and got it back at 44. The file that keeps the sightings holds both moments, and still reads what was kept before. → [Rules: issues](../shared/rules-issues.md#no-live-trains-inferred), [Data](../shared/data.md#two-signals-that-a-line-is-not-running)

## 2026-12-04

- <a id="d-20261204-29"></a>**The docs say enough to build the app again on Android or the web** (the owner: "enough doc ... so that we can implement this easily on Android/web, especially when we get Path's approval"). Platform-neutral rules live where the layout wants them, as new pages under `shared/` (data sources, storage, time and days, train rules, issue rules, widget rules, presets and settings, tokens, components) and `app/settings.md`; each rule has a worked example that names its unit test. `port/` holds only what is particular to a port: the reading order, what is iOS-only and what stands in for it, a module split, and the tests to port first. A statement that could not be checked is marked "Not verified:". → [Porting](../port/README.md)
- <a id="d-20261204-23"></a>**The Trains and Issues tabs' top-right buttons carry one symbol, and the Widget tab's is a gear** (the owner, 2026-12-04). The first two both change how their tab looks (a menu of seven looks; stops or a list), so they share `HeaderSymbol.look`, `rectangle.grid.1x2`, two stacked panes: it is the one the Trains button already had, and it says "layout" without naming either tab's two views. The Issues button no longer shows the view a tap goes to; its label and explanation say it. The Widget tab's button opens Settings and is `gearshape` (three lines until now). → [UI](../shared/ui.md#rows), [Issues](../app/issues.md), [Widget](../app/widget.md#title-and-menu-button)
- <a id="d-20261204-16"></a>**A file either draws or decides, and what decides has unit tests** (the owner asked for 85% coverage of everything but views, and for no logic in views): a view file holds views only; anything that counts, picks, orders, words or measures is a plain type in a file of its own, beside its view (`DesignSystem/UI/<Component>/`, `Features/<Tab>/`), in `PathGlance/Data/` or in `Shared/`. The widget extension decides nothing: its timelines' rules are in `Shared/WidgetPlanner.swift`. `HeaderFade.swift` is the one file left mixed, because its look is approved and it was not to be touched. → [Where logic lives](../process/testing.md)
- <a id="d-20261204-17"></a>**The floor is 85% line coverage for every logic file, checked by `scripts/coverage.py`**: the script sorts each source file into logic or view by what it declares (a `View`, `ViewModifier`, `Layout`, `UIView`, `App`, `Widget` or an extension of `View` makes a view file), prints both tables and exits 1 when a logic file or the logic files together fall under the floor. View files and the widget extension's own file are printed and not judged. → [Where logic lives](../process/testing.md#coverage)

- <a id="d-20261204-05"></a>**The decisions log is one file per screen with an index** (the owner chose this, for AI context): `decisions/trains.md`, `issues.md`, `widget.md`, `settings.md`, `shared.md`, `release.md`, and `decisions/README.md` listing every decision in one line with its date and status. All 203 entries of the old `decisions.md` were moved word for word; that file is now a pointer. → [docs README](../README.md)

## 2026-12-03

*Fifth round, after the owner saw the fourth on their phone. Built and seen in the simulator, dark and light.*

- <a id="d-20261203-01"></a>**The header's fade is our own**, not the system's scroll edge effect (the owner: "we'll make our own"). One layer from the top of the screen to 14 points below the last pinned thing, blurred more the higher it goes, tinted with the page's color, tunable in one place (`HeaderFadeStyle`). The system's effect, its `safeAreaBar` and the hidden button that made it draw are gone. This replaces "the system's soft scroll edge effect over one bar" below. → [UI](../shared/ui.md#glass-headers)
- <a id="d-20261203-04"></a>**An animation lasts 0.25 to 0.5 s by how much changes**: one row or mark 0.25, several rows longer, a whole section 0.5. All in `Theme.Motion`; none under Reduce Motion. This replaces "about 0.25 s" below. → [UI](../shared/ui.md#motion)

*Fourth round of feedback on the dev build. Built and seen in the simulator; not yet seen on the owner's phone.*

- <a id="d-20261203-16"></a>**The header helper is one self-contained file**, `ScrollEdgeHeader.swift`, so it can become a package. The owner wants to agree the header's design on a wireframe before more is done to it: nothing further was changed. → [UI](../shared/ui.md#glass-headers)
- <a id="d-20261203-19"></a>**One see-through header per tab**, from the top of the screen to the lower edge of what the tab pins (the preset strip, the column names), on Widget, Trains and Issues: the system's soft scroll edge effect over one bar, as usualspots' Calendar does it. Sheets' headers stay solid. → [UI](../shared/ui.md#glass-headers) **Replaced** by [The header's fade is our own layer, not the system's scroll edge effect](shared.md#d-20261203-01) (2026-12-03).
- <a id="d-20261203-20"></a>**The Trains header keeps its height when the station gives way to the date.** That is what made the third attempt at this header hold: the two before fed the list's scrolling back into the header's height. → [UI](../shared/ui.md#glass-headers)
- <a id="d-20261203-21"></a>**Motion is quick, about 0.25 s, and none under Reduce Motion.** Rows in the settings slide in and out and the rows below make room; rows in a preview do the same (the station row, a second or third line, the Round's station); ticks and radio marks fill in. → [Widget](../app/widget.md#how-a-change-is-shown-in-the-preview), [UI](../shared/ui.md#rows) **Replaced** by [An animation lasts 0.25 to 0.5 s by how much changes](shared.md#d-20261203-04) (2026-12-03).
- <a id="d-20261203-23"></a>**The hold-to-explain popover has one width and more room above and below its text**: the first and last lines were being cut off. **Holding a legend entry opens that entry's explanation**; as built on 2026-12-02 it opened the legend's. → [UI](../shared/ui.md#popovers)

## 2026-12-02

*Third round of feedback on the dev build after TestFlight build 2. All built; none of it seen on a lock screen.*

- <a id="d-20261202-03"></a>**Headers let the content show through.** The Widget and Issues tabs' title and tabs lie over the pages on a blurred material, and the Trains tab's column names are a bar with the system's soft scroll edge effect. What scrolls goes up under each and can still be made out. Sheets' headers stay solid: as a bar they broke three sheets, and the change was taken back. → [UI](../shared/ui.md#glass-headers) **Replaced** by [One see-through header per tab, using the system's scroll edge effect](shared.md#d-20261203-19) (2026-12-03).

### Later the same day: the owner's answers, eight presets, the rest of the headers

- <a id="d-20261202-13"></a>**Sheets' headers and the Trains tab's station, date and tabs stay solid**, after a second attempt at each. Both were built and taken back, and why is now known: a sheet's drag only moves the card once its content is at its end, and content under the header changes where that end is; the Trains header changes height as the list scrolls, and a list inset by that height fed it back until a UI test hung. What scrolls under the Widget tab's preset name and dots is now blurred. → [UI](../shared/ui.md#glass-headers) **Replaced** in part by [One see-through header per tab, using the system's scroll edge effect](shared.md#d-20261203-19) (2026-12-03).

### That evening: one warning sign, the top row, the sections, the presets, holidays

*The owner's answers to the day's questions. All built and unit-tested; none of it seen on a lock screen.*

- <a id="d-20261202-18"></a>**A PATH issue is big when its latest words say** suspended or suspension, no service, not running, bypassing a station, or single-tracking; every other issue about the line or the station is small. The words are one list, `IssueWording.bigWords`. → [Data](../shared/data.md#issues)
- <a id="d-20261202-21"></a>**Station or line is read from PATH's wording**, the way the Issues tab already sorts issues (`IssueMatcher.place`): a line code that runs from your station to a line shown is a line issue, your station's name is a station issue, and one issue can be both. An issue that names no place is taken to be about all of PATH, your station included; one that only names other lines or stations is not shown on the widget. **The last two are my reading, not the owner's words.** → [Data](../shared/data.md#issues)
- <a id="d-20261202-34"></a>**Major US holidays run the weekend schedule and show no sign** when the app has learned nothing about the day: New Year's Day, Martin Luther King Jr. Day, Presidents' Day, Memorial Day, Juneteenth, Independence Day, Labor Day, Columbus Day, Veterans Day, Thanksgiving and Christmas Day. PATH publishes a Saturday and a Sunday schedule; the Sunday one is used (my choice of the two). Other unknown days are as before: the calendar's schedule, flagged. → [Data](../shared/data.md#day-types-and-holidays)

## 2026-11-30

*Second round of feedback on TestFlight build 2, after the owner saw the three widgets on a real lock screen. All built; none of it seen on a lock screen yet.*

- <a id="d-20261130-10"></a>The welcome note is followed by a location step on a phone that has never been asked: what location is for, then "Allow location" or "Not now". Allowed, the app starts from the nearest station; otherwise it stays on Journal Square. "Not now" is remembered and the app never asks by itself again. → [Welcome and guides](../app/welcome-and-guides.md)

### Proposed, awaiting the owner's confirmation

*The suspended line and "No live trains" were confirmed by the owner on 2026-12-02: see [Both signals stay as built](widget.md#d-20261202-08).*

- <a id="d-20261130-15"></a>**A suspended line.** With an open, unmuted PATH suspension that names the line, the widget writes "Suspended" in place of the line's times, and the Trains tab puts a "Suspended" strip over the line's list with scheduled rows greyed. A live train on that line outweighs the alert: its trains show as usual. → [Widget](../app/widget.md#look-settings), [Trains](../app/trains.md)
- <a id="d-20261130-16"></a>**"No live trains", inferred.** PATH's feed lists only destinations with a train coming, so a line that is not running is simply missing. When the feed answers for the station, lists another line's train later than this line's first scheduled one (plus five minutes), the schedule has two or more of this line's trains due within twenty minutes, and that has held for four minutes or more, the line's times are marked "~" (schedule only) on the widgets and the Trains tab shows a "No live trains" strip. Never inferred when the feed failed, is stale or is empty for the station. → [Shared data](../shared/data.md#two-signals-that-a-line-is-not-running) **Replaced** in part by ["No live trains" shows the outline sign, and "~" is gone everywhere](widget.md#d-20261202-19) (2026-12-02).
- <a id="d-20261130-17"></a>**Why two signals and two wordings.** PATH has no "suspended" field. The alert is PATH's own statement, so it says "Suspended"; the feed's silence is a guess with other possible causes, so it says "No live trains" and keeps the schedule, marked. The doc above lists what triggers each, what the real feed looked like on 2026-11-30, that neither has been seen firing on a real outage, and what to change if PATH changes its feeds. (Documentation asked for by the owner, 2026-12-02.)

## 2026-11-29 (evening)

*Feedback on TestFlight build 2. All built, none of it on a real lock screen yet.*

- <a id="d-20261129-11"></a>Pressing and holding a tick or radio row now opens its explanation. It never did on rows that are buttons: the hold waited for the button's tap to fail. Recognized alongside the tap now, as in usualspots, and the lift is not a tap. → [UI](../shared/ui.md#popovers)
- <a id="d-20261129-12"></a>A row's press-and-hold explanation can carry a picture of what the option does: added text green, removed text red and struck through. Every tick and radio on the Widget tab has one. → [UI](../shared/ui.md#popovers)

### Settings, schedules and wording (same feedback, second pass)

- <a id="d-20261129-35"></a>One word, **schedule**: the app, the widgets, the site and the docs no longer say "timetable". Likewise **issues**, not "alerts", wherever a rider reads. → [Glossary](../glossary.md)
- <a id="d-20261129-39"></a>The drag handle is at the end of a row, not the start. → [UI](../shared/ui.md)
- <a id="d-20261129-44"></a>The welcome note no longer says "(yet)" after "not made, endorsed or supported by PATH or the Port Authority". → [Guides](../app/welcome-and-guides.md)
- <a id="d-20261129-52"></a>Everything that reaches PATH's website goes through one function (`Net.fetch`), and Core Location through one protocol (`LocationManaging`), so tests stand in for both. What the widgets draw from moved into `Shared/` (`WidgetPlanner`). → [Data](../shared/data.md), [Running the tests](../process/ui-tests.md)
- <a id="d-20261129-53"></a>Not decided here, waiting for the owner: the donation rows, the data source, asking for location on first launch, and what a suspended line shows.

## 2026-11-29

- <a id="d-20261129-74"></a>Closing a sheet closes only that sheet. An archived issue's sheet now lies over the archive, and its X goes back to the list. Fixed. → [Issues](../app/issues.md#archived), [UI](../shared/ui.md)

## 2026-11-27

- <a id="d-20261127-14"></a>Turning "From station" off is explained first (`hide-widget-header` guide, can be silenced). Built. → [Welcome note and guides](../app/welcome-and-guides.md)
- <a id="d-20261127-16"></a>Fixed: Settings could not be opened again after a guide had been shown from inside it. → [UI](../shared/ui.md)

## 2026-11-26

- <a id="d-20261126-10"></a>The app icon is G5: eyes peeking over the silver, a blue arrow below. In the app and on the site. Dark and tinted variants are not drawn. → [The app](../app/README.md)
- <a id="d-20261126-11"></a>Everything is named PathGlance: the Xcode project, targets, folders, bundle IDs (`com.samuelfolledo.PathGlance`, `.Widget`), the App Group (`group.com.samuelfolledo.PathGlance`) and the GitHub repo. This replaces the 2026-11-23 note that the project kept its first name. → [The app](../app/README.md)
- <a id="d-20261126-13"></a>Checks in a list of choices stay round; the lone box in a popup or beside a section title stays a rounded square. Confirmed. → [UI](../shared/ui.md#check-marks)

## 2026-11-25

- <a id="d-20261125-02"></a>The station button, tapped from Issues or Widget, brings the Trains tab forward before opening the station list. Built. → [The app](../app/README.md)
- <a id="d-20261125-04"></a>Welcome note's points are a numbered list until the onboarding carousel replaces it. Built. → [Welcome note and guides](../app/welcome-and-guides.md)

## 2026-11-23

- <a id="d-20261123-01"></a>The app is named PathGlance. → [The app](../app/README.md)
- <a id="d-20261123-02"></a>Three tabs, the app's own tab bar, the station button beside it; Settings is a sheet from the Widget tab. → [The app](../app/README.md)
- <a id="d-20261123-03"></a>The welcome note is the first thing a new user sees, every launch until silenced. → [Welcome note and guides](../app/welcome-and-guides.md)
- <a id="d-20261123-04"></a>Popup buttons fill the width: one spans it, two split it. → [UI](../shared/ui.md)
- <a id="d-20261123-05"></a>Check boxes in a popup or beside a section title are rounded squares; checks in a list stay round. → [UI](../shared/ui.md#check-marks)
- <a id="d-20261123-06"></a>The brand colour is PATH's logo blue, used in place of system blue. → [UI](../shared/ui.md)
- <a id="d-20261123-07"></a>Press-and-hold popovers replace footer text; whole rows are the button; chevrons point right. → [UI](../shared/ui.md)
- <a id="d-20261123-08"></a>The welcome note says "the next train or two", because that is what the live feed covers. → [Data](../shared/data.md)
- <a id="d-20261123-10"></a>Docs live in `docs/`, modelled on usualspots without tickets. → [docs README](../README.md)
