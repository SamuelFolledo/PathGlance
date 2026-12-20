# TODOs

Open work, in one list. No tickets, no board.

## Format

```
## Area

- [ ] What it is, in one line (YYYY-MM-DD)
	- What was built or decided, one line per point (YYYY-MM-DD)
	- [ ] A smaller TODO when it is too big for one checkbox (YYYY-MM-DD)
```

- `[ ]` open, `[x]` done. A parent is checked only when everything under it is.
- Every line ends with the date it was added. When something is done or decided later, add a new dated bullet; do not rewrite old ones.
- Indent with tabs, one per level.
- A decision goes in the doc that owns it ([`app/`](app/README.md), [`shared/`](shared/README.md)) and gets a line in [`decisions/`](decisions/README.md); this file only says what is left.
- **Progress** is this file: ticked lines are what is done, with the date under each. An idea nobody has agreed to goes in [`ideas.md`](ideas.md) until it becomes a TODO.

## Design, waiting on a choice

- [x] Pick the Trains header from round six, U1 to U8, on the design page, then build it (2026-11-23)
	- U7 chosen and built: the date is the title's subtitle and takes its place when scrolled; see [`app/trains.md`](app/trains.md) (2026-11-25)
	- Rules already set: underline tabs; the next train stays stacked under each line name, scrolled or not; "From \<station\>" shows at rest at every text size, leaves on scrolling down and returns at the top or an earlier time; the date is always on screen (2026-11-23)
- [x] Pick the app icon (two-arrow set A1 to A24, PathGlance set G1 to G12), draw it at 1024 px, add it to the app and site (2026-11-23)
	- G5 chosen and added; the widget extension has no icon of its own (2026-11-26)
- [x] Dark and tinted variants of the app icon (2026-11-26)
	- Built on the owner's go-ahead: a dark and a tinted 1024 image in the icon set, drawn from G5's shapes ([Tokens](shared/tokens.md#app-icon), [picture](visuals/app-icon-2026-12-18/variants.png)). The owner may change their mind on the look (2026-12-18)
	- [ ] See both on the owner's Home Screen: Settings › Home Screen › Dark, then Tinted (2026-12-18)
- [ ] Decide on the Issues tab ideas IA to IF and the Widget tab ideas WA to WF (2026-11-23)
	- Issues round two drawn (IG to IN, detail sheets DA and DB). DA chosen as the detail sheet and IN liked for the Trains tab (2026-11-25); both built 2026-11-26. The list is IG tabs with IH-b content, built 2026-11-27
	- Widget tab: drawings asked for underline tabs switching the preview between half and full width, and for a small one-slot widget; not decided (2026-11-25)
	- Widget tab decided and built: Rectangle and Round shapes behind underline tabs, a preset carousel in place of the Presets row, a custom look per shape, five round presets (2026-11-26)
	- Waiting for answers: shared settings first or last; the round presets' fonts and pairings; approval of the eleven rectangle presets (2026-11-26)
	- "Shared settings first or last" no longer applies: lines and muted issues moved to Settings, favorite stops to the station list (2026-11-27)
	- Add the round widget to a real lock screen and check it reads well at its real size (2026-11-26)

## After the look is final

- [ ] Replace the welcome note with a proper onboarding: a carousel you swipe through, one page per point, each page with a screenshot or image, and a bigger title (2026-11-23)
	- Today it is a plain `Guide` with five points and one button; see [`app/welcome-and-guides.md`](app/welcome-and-guides.md) (2026-11-23)
	- Until then the points are a numbered list (2026-11-25)
	- Asked again as a swipeable carousel with screenshots or images on each page; still waits for the look to be final (2026-11-25)
- [ ] README and docs screenshots, from `TEST_RUNNER_SHOT_DIR`, once the build is approved (2026-11-23)
	- 2026-12-12: the owner will update the README screenshots when the demo is being built; until then it stays a to-do and nobody starts it.

## Demo videos and pictures

- [ ] Record the demos from the app in demo mode, as [Demo](process/demo.md) says: R1's app scenes, R3, R5's Issues scene, the stills (2026-12-18)
	- Demo mode built (`-demo YES`, `-fixedNow`, `-offlineFeed`, `-demoOpen`…), `scripts/shots.sh` pictures every screen, a baseline in `docs/visuals/demo-baseline-2026-12-18/` (2026-12-18)
	- [ ] R3 v2's "train list's looks" scene names Compact and By hour, which are being removed: film it again with Default, Timeline, Countdown and Cards (2026-12-18)
	- [ ] The owner's answers to MK1, MK3 to MK7 on the design page (MK7: sample issues in an ad) (2026-12-18)

## Widget

- [x] Idea, undecided: let the station or line label be bolder than the times (2026-11-23)
	- Decided and built: station names bold, times medium, in the widget, preview and every preset; see [`app/widget.md`](app/widget.md) (2026-11-25)

## Release

- [x] First TestFlight build with `./scripts/build_release.sh`: 1.0 (1) uploaded, landing page live at `/apps/pathglance/` (2026-11-29)
	- [x] App Store Connect Issuer ID in `~/.appstoreconnect/issuer_id` (2026-11-29)
	- [ ] App record, App Privacy "Data Not Collected", privacy URL (2026-11-23)
	- [ ] Internal testers, then the external group, beta review and the public link (`l` in the script) (2026-11-23)
	- [ ] Set TestFlight's "What to Test" through the API once the first upload works (2026-11-23)
- [ ] GitHub CI workflow that runs the tests (2026-11-23)

## Settings and Trains, feedback of 2026-11-27

- [x] Two columns at least in the train list; station list with stars; Settings reworked (Preferences, Lines preferred with drag to reorder, text size follows the phone, Restore defaults keeps what is ticked); issue sheet matched to DA (2026-11-27)
- [x] Ask the owner whether "Standard" text size should be exactly the phone's size; today it is one step above (2026-11-27)
	- Yes: zero is exactly the phone's size, built (2026-11-29)
- [ ] Check large accessibility sizes above accessibility1; the app stops there (2026-11-27)

## Widget tab, feedback of 2026-11-27

- [x] Edits stay with their preset and Custom is gone; Restore preset; "Time format" and "Show" sections with Skip the next train, AM and PM, Compress more and From station; the legend under the preview (2026-11-27)
- [ ] Owner to confirm three readings: AM and PM once per line, not after every time; "Compress more" as closer letters and no space after commas; hiding the station row leaves the freed height empty (2026-11-27)
	- AM and PM once per line confirmed. The owner asked what "hiding From station" refers to (it is the Show row that hides the widget's top row); that one and "Compress more" are still open (2026-11-29)
- [ ] Owner to pick from the suggested Show toggles in [`ideas.md`](ideas.md) (2026-11-27)
	- "Minutes instead of clock times" picked, for both shapes, and built. The rest were not picked (2026-11-29)
- [ ] Remind the owner to review the widget presets: the twelve Rectangle, six Round and five Inline ones, and their pairings and fonts (2026-11-29)
	- The counts above are old: the code has 17 Rectangle, 9 Round and 8 Inline presets (`WidgetPreset.builtIn`, `RoundPreset.builtIn`, `InlinePreset.builtIn`, counted 2026-12-18)
- [x] One-line (inline) lock screen widget: one From, one To, five presets (2026-11-29)
- [ ] See all three widgets on a real lock screen: what fits on Inline, Round with the station on top, Rectangle with three lines (2026-11-29)
- [x] Dependent options appear under "Clock times" or "Minutes left" instead of being greyed out; "One line" is named Inline (2026-11-29)
- [ ] Retake the landing page's screenshots: they are from 2026-11-22 and show the old tabs; the page is live with them (2026-11-29)
- [ ] Owner to confirm the site workflow in `docs/process/releases.md`, then hand `scripts/site_handoff.sh`'s command to the site repo (2026-11-29)
- [ ] See "Minutes instead of clock times" on a real lock screen: iOS may not redraw the rectangle every minute as asked (2026-11-29)
- [ ] See both widgets on a real lock screen with each new option on (2026-11-27)

## Feedback of 2026-11-29

- [x] Closing an archived issue's sheet closed the archive too; text size zero is the phone's size; the favorite stops box keeps line order; "Minutes instead of clock times" on both widgets; a closed banner returns on news; a list view on the Issues tab (2026-11-29)
- [ ] `BannerRules.endings` is a guess at PATH's wording for "it is over"; check it against real alerts as they come (2026-11-29)

## Feedback of 2026-11-30

- [x] Legend in a few words, "?" and "!" apart; Time Format and Line Format; units on the first of each kind; arrows on the first item; Compact text (2026-11-30)
- [x] A location step after the welcome note (2026-11-30)
- [x] "Support the app" hidden in the App Store copy (2026-11-30)
- [x] Confirmed on the owner's lock screen: iOS keeps a short date in front of the Inline widget and draws it in its own regular-weight font (2026-11-29)
- [x] Owner to confirm what a suspended line shows ("Suspended"), and the inferred "No live trains" with "~" times (2026-11-30)
	- Both confirmed; "~" is gone and "No live trains" shows the outline warning sign (2026-12-02)
- [ ] See a TestFlight copy show "Support the app" and an App Store copy hide it: the receipt check is only unit-tested (2026-11-30)
	- The check now asks StoreKit's `AppTransaction` instead of reading the receipt's name; still only the rule is unit-tested, and what `AppTransaction.shared` really answers in a TestFlight copy has not been seen (2026-12-03)
- [ ] How wide iOS lets the Inline line run: the preview now estimates it from the screen (`InlineRoom`, 28 points clear each side); the true limit, other phones and large text sizes are unchecked (2026-12-02)
- [ ] A lock screen screenshot with only the PATH widgets on it, for the store and the landing page (2026-11-30)
- [ ] App Store screenshots from a 6.9-inch simulator; today's are 6.3-inch shots enlarged 9% (2026-11-30)

## Feedback of 2026-12-02

- [x] "Live" switch in the Widget tab's header, off by default; previews draw sample trains until it is on (2026-12-02)
- [x] "Now" no longer hides the second train on the round widget; the previews' clock moves on (2026-12-02)
- [x] Headers let the content show through: Widget, Issues, Trains column names (2026-12-02)
- [ ] Sheets' headers are still solid. Tried three ways; each made a half-height sheet's content scroll under the header instead of raising the card. Teach `SheetScrollBridge` about the header first (2026-12-02)
- [x] Font style: Bold stations, Bold times, on Rectangle and Round (2026-12-02)
- [x] Inline preview's room from the phone's screen (2026-12-02)
- [x] Owner to settle "Show the circle" on Round: its default and its name (2026-12-02)
	- Named "Show a background", under Layout. Still on by default; the owner did not say otherwise (2026-12-02)
- [x] One warning sign in two weights in place of "?", "!" and "~"; its place on each shape; the legend's two entries and a hold-to-explain on every entry (2026-12-02)
- [x] The Rectangle's top row: "From J Sq" left, "9:16 AM ⟳" right (2026-12-02)
- [x] Sections in one order on every shape: Font, Font Style, Font Size, Time Format, Train Format, Line Format, Layout; rows renamed; "Trains toward" folded into Line Format (2026-12-02)
- [x] "Number of trains to show", "Number of lines to show" and "Fill the room with more trains"; older looks carried over (2026-12-02)
- [x] Round loses Badge and There by; Inline's Both lines is Two lines (2026-12-02)
- [ ] See the warning sign on a real lock screen: its size inside a line of text, the outline against a photo, and "Suspended" under the line's name in the circle (2026-12-02)
- [ ] Owner to say whether Round and Inline should show anything when PATH's live times cannot be read, now that "~" is gone; the Rectangle says "Schedule" (2026-12-02)
- [ ] Owner to confirm two readings of "an issue about the line or station": an issue that names no place shows at the station, and one that only names other lines or stations is not shown on the widget (2026-12-02)
- [x] The preset strip at lock screen size, one see-through header on all three tabs, rows that slide and marks that fill (2026-12-03)
- [x] Words sliding along a line in the Rectangle and Inline previews (AM, units, arrival): tried and taken back, they still fade. Needs each line drawn as words, not as the first candidate that fits (2026-12-03)
	- Built: each line is drawn as parts with stable identities over the widget's own text, which still decides what fits; see [Widget](app/widget.md#how-a-change-is-shown-in-the-preview) (2026-12-04)
- [ ] Settle how wide the Rectangle widget's text really is on the lock screen: the photo shows 155 points where the preview draws 172 (2026-12-03)
	- Settled from the lock screen crops: iOS keeps 8 points clear inside each widget's slot, so the Rectangle's room is 156 × 60 on the widest phones and the Round circle is 60. The Round preview now draws that (2026-12-04)
	- [x] The owner chose: the Rectangle's preview is drawn and its fit measured in the smaller room, 156 × 60 on the widest phones. Seven presets name one train fewer there, five on other phones; the table is in [Widget](app/widget.md#what-the-smaller-room-changed) (2026-12-04)
	- [x] Measured in iOS 27 simulators on 2026-12-15 and used by the previews since (`LockScreenRoom.table`: 148 × 58 on 402, 146 × 58 on 390, 141 × 56 on the SE); still to see on a phone of that size. Was: the room on phones under 430 points wide is assumed to be the slot less the system's margins measured on the owner's phone (146 × 56 in 160 × 72, 2026-12-14; 145 × 57 from 2026-12-11; 144 × 56 before), unless the widget has measured it there (`SharedStore.measuredRoom`); measure it from a lock screen photo of such a phone. Default shows two trains a line there where it showed three (2026-12-04)
	- [ ] That text taller than the room runs into the margin uncut on the lock screen, as the preview draws it, is assumed, not seen (2026-12-04)
- [ ] See the new strip and headers on the owner's phone, in light mode, and with Reduce Transparency on (2026-12-03)
	- Seen on the phone by the owner: the system's effect did not blur the Issues tabs and blurred too little behind the Widget tab's dots. Replaced by our own fade; light mode seen in the simulator (2026-12-03)
- [x] Our own header fade on all three tabs in place of the system's scroll edge effect; the Trains card scrolls with its rows; every time in a train row semibold; animation durations by how much changes (2026-12-03)
- [x] Owner to judge the header fade's numbers on the phone: judged 2026-12-11 and 12. Blur 0.35 by default and a slider in Settings (0.15 to 0.70), tint 0.2 to 0.5, the long ramp, clear behind the tab bar (`HeaderFadeStyle`, `HeaderBlur`)
- [ ] The fade lifts a black page's header a little (about #0b0b0b at the top) even at rest. Decide whether that is wanted; less blur or more tint both reduce it (2026-12-03)
- [ ] See the header fade after the app has been in the background for a while, and on an older phone while scrolling fast: four backdrop blurs are drawn per page (2026-12-03)
- [ ] The Large preset's text past its preview card: not reproduced; every look measures inside its widget. Ask the owner for a screenshot if it shows again (2026-12-02)
- [ ] See the glass headers with Reduce Transparency on, in light mode and at the largest text size (2026-12-02)
- [x] The Trains tab's station, date and line tabs are still solid. As a bar over the lists a UI test hung: the header changes height as the list scrolls and the lists were inset by that height. Needs a fixed-height bar, and the owner's word on rows leaving the card (2026-12-02)
	- The header keeps its height and lies over the lists; the owner's word on the card: it scrolls with its rows (2026-12-03)
- [x] An unknown-holiday or other-line warning on Round and Inline (2026-12-02)
- [ ] The widget that merges new alerts still reads the whole issue log: it has to, to keep an issue's history under one id. The log is capped at 90 days. Split it only if the widget is ever seen to run out of memory (carried over, 2026-11-30)


- [x] Eight more presets built from the owner's picks (2026-12-02)
- [x] Owner to pick names for the presets and for some settings rows; the names in the app are working names (2026-12-02)
	- Answered: the names were made final on 2026-12-02 on the design page (the owner, 2026-12-18)
- [x] Live switch stacked; legend down to five entries on the Rectangle; one fade for every preview change (2026-12-02)
- [ ] Watch each kind of preview change on the phone; only Compact text and a few others were stepped through frame by frame in the simulator (2026-12-02)
- [ ] TestFlight build 1.0 (1) was approved for the Public group on or before 2026-12-02, so the public link is live with it. App Privacy was published 2026-12-02. No new build and no site deploy until the owner says everything is addressed (2026-12-02)

## Feedback of 2026-12-03, evening

- [x] The same settings and ranges on every preset of a shape; Number of lines 1 to 3, 1 to 2 and 1 to 2; the station takes the row it needs and a note says why; a Round look is plain settings (2026-12-03)
- [x] Inline: the Font section removed (2026-12-04)
- [x] The Round preview draws the circle at its real size, 60 points in its 76-point slot (2026-12-04)
- [x] A unit test for every station and line issue case on Rectangle, Round and Inline; a station said to be closed gets the filled sign and every line keeps its times (2026-12-04)
- [x] The decisions log split into one file per screen with an index (2026-12-04)
- [ ] See the words slide on the owner's phone, and the Round strip beside the real lock screen (2026-12-04)
- [ ] With every line suspended and the station row hidden, the Rectangle has nowhere to put a sign about the station and shows none. Decide whether it should lead the first row anyway (2026-12-04)
- [ ] A line's last stop closed shows on the widget only when PATH's text names the line too; an issue naming only the far station is on the Issues tab alone. Decide whether the widget should work out which lines end there (2026-12-04)

## Feedback of 2026-12-04

- [x] Round and Inline: a "Default" preset first, as on the Rectangle; Minutes and Clock times stay as they were (2026-12-04)
	- [x] Default and Minutes (Round), Default and Clock times (Inline) drew the same: the owner had the older two removed. Whoever was on one is on Default with their saved edits, moved once at launch (2026-12-04)
- [x] Inline strip: taller, so it can be swiped, and the chosen line outlined (2026-12-04)
- [x] A tap on a dot under a preset strip goes to that preset and chooses it (2026-12-04)
- [x] The two "Number of … to show" rows: a field that can be typed into beside the stepper, digits only, Cancel and Save over the keypad, held to the row's range (2026-12-04)
	- [ ] Feel the warning tap on a phone when a typed number is changed; the simulator has no haptics (2026-12-04)
- [x] One symbol on the Trains and Issues tabs' top-right buttons, and a gear on the Widget tab's (2026-12-04)
- [x] The count rows after the owner tried them: a thin border and the stepper's height, no note under "Number of trains to show", a plain 8 at the most, Cancel and Save only once the number differs, zero refused as typed, and a touch anywhere else keeps the number and does its own job (2026-12-04)
	- [x] Taps and swipes ignored for about a second after the keypad went: the touch was swallowed, and the unchanged count was written back, which redrew every screen. Both removed; about 200 ms of an unanswering main thread in the simulator became 0 to 50 ms (2026-12-04)
	- [ ] **Not tried by touch.** No UI test was run in this round, and the simulator cannot be touched from the command line: that a tap, a scroll and a strip swipe each work on the first touch while the keypad closes was not seen, only reasoned and unit-tested (`OutsideTouchTests`). Owner to try on the phone; `testACountCanBeTypedAndIsHeldToItsRange` is rewritten for it and has not been run (2026-12-04)
	- [ ] In the one UI run made before the instruction to stop, Cancel and Save were found when the keypad opened. Driven from inside the app they are not there (pictures `A-…-2-keypad-no-bar`). Whether that run used a stale app, as [UI tests](process/ui-tests.md#known-traps) warns, is not known (2026-12-04)
	- [ ] Typing a digit that changes the count still holds the main thread about 100 to 200 ms in the simulator, as a press on the stepper always has: every preview of every preset is worked out again (2026-12-04)
- [x] Trains: the train whose stops were opened stays marked, the mark follows the sheet's arrows, and the list scrolls to it on closing only when it is out of view (2026-12-04)
- [x] Trains: a button at the top right with a menu of seven looks for the list (Default, Plain, Timeline, Countdown, Compact, By hour, Cards), remembered (2026-12-04)
	- [x] Owner to try the seven looks and say which to keep; each is one case of `TrainsLook` and one view to remove (2026-12-04)
		- Kept: Default, Timeline, Countdown (a "maybe" until the owner kept it on 2026-12-20) and Cards. Removed: Grouped, Compact and By hour, with the hour headings; a rider stored on one opens on Default ([Trains](app/trains.md#looks), [decision](decisions/trains.md#d-20261218-01)) (2026-12-18)
	- [x] Owner to say whether Countdown stays: **it stays** (the owner, 2026-12-20; [decision](decisions/trains.md#d-20261220-03)) (2026-12-18)
	- [ ] The looks have not been seen with a favorite stop's column, a late train or large text; `TrainTimesLine` is the same code as before in two of the four (2026-12-04)

- [x] The Trains tab's rows were in the accessibility tree while another tab showed, so VoiceOver and the UI tests could reach rows that are not on screen; the list's page now hides them itself (2026-12-04)
	- [ ] The same is not checked for the Issues and Widget tabs' content while another tab shows (2026-12-04)
- [ ] The owner's phone was not reachable from the Mac during this pass ("unavailable"): install and see all of the above on it (2026-12-04)

## Moving the UI into FolledoUI (the package shared with UsualSpots)

What has to be cut loose in this app before each piece can go up. Every place in the code that will change carries a searchable note: `// TODO: iOS-69 …` (PathGlance adopting FolledoUI) or `// TODO: iOS-65 …` (what FolledoUI's rules and boundary lint will ask); `grep -rn "TODO: iOS-6" PathGlance`. Nothing is restructured for it yet. The plan is in the usualspots repo (`docs/planning/plans/shared-ui-package.md`); see [`CLAUDE.md`](../CLAUDE.md). What this app built and decided, piece by piece, with its default numbers and the landscape and iPad rules, is in the [FolledoUI handoff](shared/folledoui-handoff.md) (2026-12-12).

- [ ] Follow the step-by-step plan for the move, [`process/folledoui-migration.md`](process/folledoui-migration.md): P0 (a fixed clock, an offline feed, a new *scripts/shots.sh*, the baseline pictures) starts once the owner allows pictures and comparisons without asking (FolledoUI's open item O10); P1–P8 follow FolledoUI's releases (2026-12-17)
	- Samuel's decisions of 2026-12-18 are in the working doc, [`process/folledoui-migration-session.md`](process/folledoui-migration-session.md): separate sessions; O10 allowed, so **P0 now**; **P1 only after UsualSpots' M14** (about 2027-01-14); pieces move unchanged, UI changes after; FolledoUI's session decides O1–O10 (copied into the working doc); a missing piece is asked of FolledoUI through Samuel; commits only when asked (2026-12-18)
	- [ ] P0: the "before" pictures, with the demo mode built for the demo recordings (2026-12-18)
		- Built: demo mode, `scripts/shots.sh`, 16 baseline pictures ([demo](process/demo.md)). Left: the masks file, the comparison script, the baseline twice with its noise, the tag `pg-pre-folledoui`, `StationMenu` and `StationChoice` to `Features/` (2026-12-18)
	- [ ] After P8: PathGlance on Android with Skip, the widgets in Kotlin with Jetpack Glance as home screen widgets (S1); notes for UsualSpots in the working doc (2026-12-18)

- [ ] The horizontal paging tab view: a sideways `ScrollView` that pages, a stack of pages, `ForEach` over the tabs, underline tabs kept in step with it, optional preloading (2026-12-11)
	- Three variants today: Trains (`TrainsView.pages`) is lazy, `LazyHStack` with `ForEach(destinations, id: \.self)` over `Station`, which is Hashable and not Identifiable; Issues (`IssuesView.body`) and Widget (`WidgetView.body`) are eager, `HStack` over Identifiable tabs (`IssueTab`, `WidgetShape`) with `.id(tab)` (2026-12-11)
	- The package pager asks only **Hashable** of its items, is **eager (`HStack`) by default** with a **lazy switch** for many or unknown page counts (Trains keeps lazy: each page is a list of about 2,260 rows), and owns keeping the tabs and the page in step (2026-12-11)
	- Depends here on: `UnderlineTabs`; `Theme.Motion.page`; each tab's own state for "the tab underlined" and "the page showing", which part only mid-swipe; on Trains `AppModel.browseTarget` (a widget tap chooses the line); on Widget the tabs sitting in a pinned strip apart from the pages (2026-12-11)
- [ ] The sheet, card and popup set: `AppSheet` with `SheetMetrics`, `PopoverMenu` and its rows, guides and alerts (`Guide`, `GuideView`, `WideButton`) (2026-12-11)
	- `AppSheet` depends on: the tab bar staying in view over a sheet (`ContentView`'s bottom bar), `SheetScrollBridge`, its solid header and half/full rests (PathGlance's look, to be theme values), and an English-only "Close" on its X (2026-12-11)
	- `PopoverMenu` depends on `Theme` only. `StationMenu` and `StationChoice` sit in `DesignSystem/` but name `Station`, `AppModel` and `LocationService`: they are app code and move to `Features/` first (2026-12-11)
	- `Guide`'s factories (`extension Guide`) name the app's settings and words: the view goes up, the factories stay (2026-12-11)
	- `AppPopup` (a sheet more than one tab opens) already has UsualSpots' shape; with FolledoUI it becomes a case list for the package's router and host (2026-12-11)
- [ ] The back-to-top rule and the tab bar accessories: `BackToTop`, `ScrollRun`, `ScrollRunner`, `TabBarRow`, `TabBarRowLayout`, `TabBarStack` (2026-12-11; the floating button became a tab bar accessory 2026-12-13)
	- Names nothing of the app. Depends on `Theme.Spacing` and `Theme.Motion` and the glass button style. The Trains tab's use (`ListFrame.backToTop`, `ListWindow.bottomCover`) stays in the app (2026-12-11)
- [ ] The header fade: `HeaderFade`, `HeaderFadeStyle`, `glassHeader`, `underGlassHeader` (2026-12-11)
	- Names nothing of the app; goes up first, numbers unchanged (the owner approved them on the phone). `ListWindow` no longer reads its reach (2026-12-11)
- [ ] The rest of the design system: `UnderlineTabs`, `Carousel` / `PageDots`, `CountRow` with its editing session (`CountEditSession`; its Cancel and Save are the pinned footer's), the banner stack (`IssueBanner`, `IssueBannerStack`: default strings "Hide until tomorrow" and "Notice" are app words), `Theme` (becomes PathGlance's theme over the package's defaults) (2026-12-11)

## After the FolledoUI migration

The owner's order of 2026-12-18: these wait until the app is on FolledoUI ([the plan](process/folledoui-migration.md)), then are taken in this order.

- [ ] **1. Re-check the round-30 open questions** (2026-12-18)
	- [ ] H1: Custom's default measures about 70% of Apple's, not the 75% it is set to ([UI](shared/ui.md#glass-headers)): calibrate it to read as 75%, leave it, or make 80% the default (2026-12-18)
	- [ ] H2: how Custom fits sheets and the headers on a phone's side: only the upright Trains header was measured (2026-12-18)
	- [ ] L1: whether 50 points drawn beyond the screen are enough for fast flings of the train list ([Trains](app/trains.md#the-fall-on-its-side-past-todays-last-trains)) (2026-12-18)
- [ ] **2. The two bugs the owner wants fixed after the migration** (2026-12-18)
	- [ ] A delay measured between Hoboken and 33rd Street shows as a banner on the Journal Square–33rd Street list ([Bugs found, not fixed](#bugs-found-not-fixed); [Issue rules](shared/rules-issues.md)) (2026-12-18)
	- [ ] VoiceOver says "1 minutes late" (`TrainRowWords.spoken`) ([Tests](#tests)) (2026-12-18)
- [ ] **3. Then the older open decisions for the owner**, where each is written (2026-12-18)
	- [ ] Round and Inline when PATH's live times cannot be read ([Feedback of 2026-12-02](#feedback-of-2026-12-02)) (2026-12-18)
	- [ ] What a suspended line shows ([From the code reviews of 2026-11-30](#from-the-code-reviews-of-2026-11-30)) (2026-12-18)
	- [ ] Every line suspended with the station row hidden: the Rectangle's sign ([Feedback of 2026-12-03, evening](#feedback-of-2026-12-03-evening)) (2026-12-18)
	- [ ] A line's last stop closed, on the widget ([Feedback of 2026-12-03, evening](#feedback-of-2026-12-03-evening)) (2026-12-18)
	- [ ] The fade's lift of a black header ([Feedback of 2026-12-02](#feedback-of-2026-12-02)) (2026-12-18)
	- [ ] A gap under the Trains column names ([Feedback of 2026-12-13](#feedback-of-2026-12-13-the-owners-questions-from-round-22)) (2026-12-18)
	- [ ] More room on the Trains tab on a phone's side ([Feedback of 2026-12-13](#feedback-of-2026-12-13-the-owners-questions-from-round-22)) (2026-12-18)
	- [ ] The combined service on the Issues tab ([Trains, open question 3](app/trains.md#open-questions)) (2026-12-18)
	- [ ] "Compress more" and the hidden station row ([Widget tab, feedback of 2026-11-27](#widget-tab-feedback-of-2026-11-27)) (2026-12-18)

## Feedback of 2026-12-05, built 2026-12-06 to 2026-12-11

- [x] "Back to now" by distance from the next train, as a shared back-to-top button; the train whose stops show first in the list; `dayDivider` and `trainDivider`; PATH's line colours; one banner for one thing; a banner's fill its own height; one shared issue sheet (2026-12-11)
	- [ ] The owner runs the UI tests that changed: `testTheChosenTrainLeadsTheListWhileItsStopsShow`, `testBackToNowComesSixRowsOnAndGoesInsideThat` (both new, never run), `testEveryLookWhereADayBegins`, `testDateJumpAndBackToNow`, `testEveryLookOfTheTrainList`, `testIssueBannersPageOpenAndDismiss`, `testTrainOpensItsStopsAndStepsToTheNext`, `testHeaderGivesWayToTheDateWhenScrolled`, and the Issues tab's tests that open an issue's sheet (`testClosingAnArchivedIssueGoesBackToTheArchive` among them) (2026-12-11)
	- [ ] Three open questions on the line colours: [Trains](app/trains.md#open-questions) (2026-12-11)

## Each train's line, recorded when the schedule is imported (built 2026-12-12; what is left)

Built: the importer writes each departure's line from its table's header, the Trains tab colours a train by it, a live train borrows it, and the stops sheet reads a suspension against it. How it works: [Train rules](shared/rules-trains.md#the-colours-of-a-service), [Data sources](shared/data-sources.md#the-line-of-a-table), [Storage](shared/storage.md#schedulejson); the [decision](decisions/shared.md#d-20261212-07). Left:

- [ ] **See PATH's real header rows.** No copy of PATH's page is in the repo and none was downloaded (the simulator's cache holds only the two feeds). Save the page's JSON once (`WebTimetableImporter.pageURL`), add it to the tests as a fixture, and assert that every table gets a line. Until then a header that is not one of the five shapes leaves its trains on the old fixed colour (2026-12-12)
- [x] **See it on a phone**: the steps are in the [watchlist](watchlist.md) under "Line colours" (2026-12-12)
	- Seen on the owner's phone and approved (2026-12-18)
- [x] **Owner's call: ask for one fresh download after updating?** Today an updated phone keeps the three fixed colours until its next download for the app's own reasons. A one-time download would bring the colours at once and costs one request on each phone (2026-12-12)
	- Decided 2026-12-18 by the owner: yes. Built: the first time the app comes to the foreground with a schedule that has no line on any train, it downloads the schedule once, and never again on that phone (`LineDownload`, [rule](shared/data-sources.md#when-the-schedule-is-downloaded), [decision](decisions/shared.md#d-20261218-02)). Unit-tested; not seen on a phone ([watchlist](watchlist.md)) (2026-12-18)
- [ ] **A live train's line from PATH's feed.** The live feed is said to give a colour for each arrival; the app does not read it and borrows the nearest scheduled train's line. Reading it needs a look at the real feed (2026-12-12)
- [ ] **The importer's log line for a table of no known line is not covered by a test** (the rule that gives no line is: `ScheduleLineTests.aTablesHeaderSaysItsLineInEitherDirection`); `Fixture` cannot build a page with an odd table yet (2026-12-12)
- [ ] `docs/app/trains.md` still lists the line as an open question under "Open questions"; it was another session's file on 2026-12-12 and was left (2026-12-12)

## The Trains header on a phone's side (asked of the owner 2026-12-12)

- [x] On its side the Trains header (date, tabs, banner, column names) covers 228 of the screen's 402 points, and the tab bar lies over two of the four rows left. The rule "a tall pinned part is released in compact height" is built for the Widget tab's strip only. For Trains, choose: (a) column names stay pinned, banners are released (they would have to scroll with the list, which is carried by distance with rows of one height: the banner becomes a first row of its own height, a rework of `ListFrame`); (b) banners are not shown in the header in compact height and the tab's wait word ("Suspended", the sign) carries it, with the banner one tap away on the Issues tab: small to build; (c) leave it pinned as now. Leaning (b) as a first step, (a) if the owner wants the banner kept on screen (2026-12-12) **Answered 2026-12-12 by the owner:** the banners leave with the station title on a phone on its side ([Trains](app/trains.md#banners)).
- [x] The owner's report that the list "keeps showing the same schedule" on its side, then that it "goes back to the now" where today ends: reproduced where a day's own banner ends and fixed (the header's room for banners no longer follows the day scrolled to); to confirm on the phone ([watchlist](watchlist.md)) (2026-12-12)

## One full-width header fade (asked 2026-12-12, not built)

- [ ] The owner asked for the header to draw one full-width fade. Each page draws its own today because the fade must lie under the page's pinned bar and over its rows. One fade owned by the header needs the bars owned by the header too: a page hands its bar up (as a tab hands up its pinned footer), the header draws fade, title, tabs and the front page's bar, and pages only reserve the room. Consequences to accept first: the Trains column names and the Widget tab's preset strip stop sliding with their page and change in place mid-swipe; every page reserves the front bar's height, so content shifts by the difference when the Widget shape changes. What it buys: one blur view a tab (nothing to re-hold on a swipe), full width with the phone on its side, one place for FolledoUI's header to own. Probe to keep: count the blur views and compare the header's pixels after twenty swipes (`/tmp/pathglance-shots/v19`, suites S and T of the probe).

## Feedback of 2026-12-13 (the owner's questions from round 22)

- [x] Trains on its side: the list going back to now past today's last train was not reproduced; read the `listAim` log from the phone when it happens ([watchlist](watchlist.md)) (2026-12-13)
	- Fixed 2026-12-15 (plain blocks, `TrainBlock`); scrolling past midnight on its side, in the Trains and Widget tabs, seen on the owner's phone and approved (2026-12-18)
- [ ] Trains: should the list's first row also start clear of the header's fade (a gap under the column names), or stay as it is? ([Components](shared/components.md#the-numbers)) (2026-12-13)
- [ ] Trains on its side: the list has 85 points between the header and the tab bar, and Back to now and the tab bar lie over it; whether the header should give more room there (2026-12-13)

## Feedback of 2026-12-13, evening (round 25)

- [x] (2026-12-14: Custom kept, the switch stays visible to everyone; [decision](decisions/settings.md#d-20261214-01)) TODO: test which approach to keep: the owner tries Apple's scroll edge effect against the custom fade (`HeaderFade`, drawn by `BlurView`) on the phone and chooses which PathGlance keeps (2026-12-13)
	- The switch is Settings › Header: "Apple's" or "Custom", applied at once; PathGlance ships Custom until then (`Theme.Header.effect`) (2026-12-13)
	- The known failure of Apple's is the Issues tab: its pages have no pinned controls, so the rows stay sharp under the title and line tabs ([FolledoUI handoff](shared/folledoui-handoff.md#why-headerfade-exists)); also watch the Trains banners leaving on a phone's side (2026-12-13)
	- FolledoUI's default is already decided, Apple's with `.custom` as a parameter; this choice is PathGlance's only (2026-12-13)

## Later, not now

- [ ] Landscape: the app looks bad on its side, and on the Widget tab the neighbouring tab's page peeks in at the edge, which must never show. Decide between fixing the layout and locking the app to portrait (2026-12-04)
	- 2026-12-12, a pass on its side and on an iPad (iPhone 17 Pro sideways, iPad Pro 13-inch upright, simulator): fixed the Trains and Issues pages standing left with the next page showing, the welcome note cut to one line a point, and the loading screen's credit cut off ([decisions](decisions/trains.md#d-20261212-22)). Still open:
	- [x] (2026-12-12, [d-20261212-30](decisions/widget.md#d-20261212-30)) The Widget tab's shapes page by a fixed step and drift on their side (the Round page 16 points left, the Inline card showing at its right): the same change as Trains, `.scrollTargetBehavior(.viewAligned(limitBehavior: .always))` in `WidgetView.body` (2026-12-12)
	- [x] (2026-12-12, [d-20261212-31](decisions/widget.md#d-20261212-31)) On an iPad (iPadOS 26 runs the app in a window of its own), the window's three controls sit over the Widget tab's Live switch at the top left; the Trains and Issues headers have nothing there. `WidgetView.titleRow` places the switch in the title row's leading overlay (2026-12-12)
	- [x] On its side the Trains header and a banner take about half the height, leaving three or four rows above the tab bar. Not changed: a question for the owner (2026-12-12) Answered 2026-12-12: the banners leave with the title there.
	- [ ] An iPad on its side was not seen: the simulator's interface stayed upright when turned from a UI test (2026-12-12)
- [ ] A tool or plugin that reviews UI screenshots for inconsistencies by itself (misaligned, clipped, off-colour). The owner hoped one exists; nice to have (2026-12-04)
- [x] A "Learned schedules" list: the owner chose not to add one (2026-12-04)
	- [ ] PATH to be asked by email how holiday schedules work (2026-12-04)

## From the code reviews of 2026-11-30

- [x] Owner to see and approve the schedule-only marks: "From J Sq: schedule" on the Rectangle, "~4" on Round, "in ~4 min" on Inline (2026-11-30)
	- The Rectangle says "Schedule" at the right of its top row; "~" is removed from Round and Inline (2026-12-02)
- [ ] Email PATH about what the app cannot learn from its pages (2026-12-02)
	- [ ] Ask PATH how holiday schedules work (weekend schedule or a special one) (2026-12-02)
- [x] Question for the owner: on a holiday the app has never seen run, it shows the calendar's schedule (a weekday one on a Friday Christmas) with a warning. PATH has often run a weekend schedule on major holidays. Should an unknown major holiday default to Saturday or Sunday instead? Needs PATH's past holiday notices to answer (2026-11-30)
	- Decided: eleven major US holidays run the weekend schedule with no warning sign; Sunday's is used. Other unknown days as before (2026-12-02)
- [ ] See on a real lock screen: a timeline read late (clock times after two hours, "Open PathGlance to refresh" after four), the warning sign in the circle at each font, and whether iOS grants a rebuild every 30 minutes (2026-11-30)
- [ ] The order issue kinds are read in (heading, then suspended, delayed, elevator, planned) is a judgement; check it against real PATH alerts, with `BannerRules`' phrases (2026-11-30)
- [x] A suspended line still lists its scheduled trains with only a "!"; what it should show is the owner's call (2026-11-30)
	- Decided and built 2026-12-11 to 12: the tab reads "Suspended" and offers no wait ([Trains](app/trains.md), [Widget](app/widget.md)); the item was left open by mistake (closed 2026-12-18)
- [ ] Not done from the reviews: Swift 6 strict concurrency (`LocationService` is not `@MainActor`), Dynamic Type above accessibility1, a stub feed and clock for the UI tests, CI, a remote "live times paused" switch, a User-Agent on requests (2026-11-30)
- [ ] `issues.json` is still read whole by the one widget that makes each look; splitting the archive into its own file would spare it (2026-11-30)

- [ ] `testSettingsShowAboutAndSupport` and `testLinesPreferredReordersTheTabsAndExplainsHiding` fail in a full UI run (a Settings row is not found after scrolling) and pass in a small one; cause not found, see `docs/process/ui-tests.md` (2026-11-30)

## Bugs found, not fixed

Found on 2026-12-04 while the rule pages were written against the code; documented as the code has them, none fixed:

- [x] A tap on the "Suspended", "No live trains" or "Schedule may be out of date" strip opens the sheet titled "Holiday schedule": `TrainBanners.opened` answers `.note` for every strip that is not an issue ([Train rules](shared/rules-trains.md)) (2026-12-04)
	- Fixed: each strip opens a sheet of its own, titled as the strip is, with a paragraph on why it is there (`TrainBanners.note`). Unit-tested; the sheets were not seen on screen (2026-12-05)
- [x] "No live trains" goes away after 40 minutes of a gap that is still there and comes back 4 minutes later: `LiveGap.confirm` starts over once the first sighting is older than `forgetAfter` ([Data](shared/data.md)) (2026-12-04)
	- Fixed: the 40 minutes are counted from the last look that saw the gap, so a gap that continues shows for as long as it does (`LiveGap.Sighting`, `LiveGap.confirm`). Unit-tested minute by minute through the 40 and 44 minute marks; never seen on a real outage, like the rest of the rule (2026-12-05)
- [ ] An archived issue's row shows PATH's message with its leading time, which every other place strips (`IssueRow` reads `latestMessage`) ([Issue rules](shared/rules-issues.md)) (2026-12-04)
	- Fine for now (owner, 2026-12-18)
- [ ] A delay the app measured between Hoboken and 33rd Street can show as a banner on the Journal Square to 33rd Street list: it is placed on both lines ([Issue rules](shared/rules-issues.md)) (2026-12-04)
	- To fix after the FolledoUI migration (the owner, 2026-12-18): [After the FolledoUI migration](#after-the-folledoui-migration) (2026-12-18)
- [x] Cancel and Save over the keypad faded in for 0.25 s with Reduce Motion on; fixed with the pinned footer, which checks it (2026-12-11). It was ([UI](shared/ui.md#motion)) (2026-12-04)
- [x] Comments in the code that the docs have overtaken: `LiveGap.swift` and `Board.swift` (`LineStatus`) say "awaiting the owner" (confirmed 2026-12-02); `InlineLook.showsMinutes` and `WidgetStyle.showsMinutes` give examples the code no longer writes; `PageDotMetrics.label` says "of 17" (2026-12-04)
	- Fixed: both now say the owner confirmed the two signals on 2026-12-02; the minutes examples are what the code writes, the unit on the first wait ("4 min, 14, 24", "in 4 min, 14"); "Preset 2 of 17, Packed" is true again (the Rectangle has 17 presets, the second is Packed), so it now says it is the Rectangle's strip, in `PageDotMetrics.label` and `PageDots.names`. Comments only; no other overtaken comment found on the way. Type names that still say "timetable" (`TimetableArchive`, `WebTimetableImporter`) were left: renaming them is code, not a comment (2026-12-18)

- [x] **A change of look takes about 270 ms for each line's list that has been opened, at the present, and 600 ms two weeks ahead** (simulator; a phone is slower): the lazy stack lays out every child above the one the list stands at. Found and measured, not fixed; see [Trains](app/trains.md#what-a-change-of-look-costs) (2026-12-04)
	- Fixed. The list is carried by distance and only the children near where it stands are drawn; a list off screen is left alone until it is on screen. A change of look with three lists opened holds the main thread 114 to 175 ms where it held it 801 to 943, and the list's own share is about 55 ms wherever it stands. Checked by unit tests and by driving the app from inside it in the simulator; **no UI test was run, and no finger has scrolled it** ([Tests](process/ui-tests.md)) (2026-12-05)
- [ ] **Any change of the app's model holds the main thread 65 to 86 ms** in a Debug build in the simulator, even one that draws nothing new: every screen that reads the model works itself out again, the two tabs that are not showing included. It is most of what a change of look (114 to 175 ms) and a turn to another line's tab (about 106 ms) now cost. Measured while the list was fixed, not looked into: which screens, and whether a tab that is not showing can sit still ([Trains](app/trains.md#what-a-change-of-look-costs)) (2026-12-05)
	- Not seen by the owner, left (2026-12-18)

- [x] Settings does not open again once a guide has been shown from inside it and closed (seen with Restore defaults > Cancel and with the hide-line guide, in UI tests; the same happens on the commit before these changes). Relaunching clears it. Not yet tried by hand (2026-11-27)
	- Found and fixed. The button worked; what broke was its accessibility frame, which became the whole screen, so a UI test (and VoiceOver's focus) aimed at the middle of the screen. A popup hid the screen under it from accessibility on top of a sheet that had already hidden its own. A popup now relies on being modal and hides nothing; `testSettingsOpensAgainAfterAGuide` covers it (2026-11-27)
- [ ] `testFavoriteStopAddsAColumn` failed once in a full run at about 5:20 AM ("originMenu" not found right after launch) and passed alone; `testHeaderGivesWayToTheDateWhenScrolled` failed in the run and alone at that hour. Both look like the early-morning scroll problem below; not chased (2026-11-27)
- [x] The train list jumped hours back on the first scroll in the early morning (2026-11-27)
	- Cause: the list is lazy and guesses the height of undrawn rows from the drawn ones. A day heading or a late train's two-line row among the few on screen changed the guess for the week of rows above; when it scrolled away the list was thrown back. Seen in logs as the top row going from 6:29 AM today to 3:54 PM yesterday. Every child is now one fixed height (`rowHigh`, `rowHeight` in `TrainListPage.swift`). `testHeaderGivesWayToTheDateWhenScrolled` failed on it about every other run before 6 AM and passes since

## Tests

- [x] Unit-test coverage of at least 85% of everything but views, and no logic in views (the owner, 2026-12-04)
	- A file either draws or decides: what the views decided was moved into plain types in files of their own, each with unit tests; see [Where logic lives](process/testing.md) (2026-12-04)
	- 811 unit tests (642 before). Logic files 97.5% of 6,583 lines (96.5% of 4,342 before); no logic file under 85%. `scripts/coverage.py` prints the tables and fails under the floor (2026-12-04)
	- Duplicates merged: `CountRowTests` (it tested copies of `CountEntry.stacked` and `widest` that the app no longer called) and the lines asserting "8 means as many as fit" and the two row titles a second and third time (2026-12-04)
- [ ] Still decided inside a view, small, left for a later pass (2026-12-04)
	- `TrainsView`'s and `IssuesView`'s pager: when the page follows the tab and the tab the page (five `onChange` and scroll-phase handlers)
	- `CountRow`'s begin, save and cancel: which of `isTyping`, `text` and `before` change. The rules they call are in `CountEntry`; the order of the changes is not tested
	- `Carousel`'s `choose` and the strip's small arithmetic in `WidgetView` (an outset plus 2, a pitch less 4)
	- `LookChange.move`: which of jump, fade and the red-then-green walk a change takes is decided inside the class, with its sleeps
	- `HeaderFade.swift`: `tintStops` and the mask's stops are private to its views. The file is not to be touched; its style is tested where it is
- [ ] The widget extension's own file has no test: `PathGlanceWidget.swift` is 0% of 326 lines. Its rules are in `Shared/` and tested; what is left is the calls to WidgetKit, the sample entry and three small views. A UI test cannot reach the lock screen (2026-12-04)
- [ ] VoiceOver reads a train one minute late as "1 minutes late" (`TrainRowWords.spoken`); it cannot be heard today, since a train is only called late from two minutes, but the rule and the words disagree if that changes. Not changed: wording is the owner's (2026-12-04)
	- To fix after the FolledoUI migration (the owner, 2026-12-18): [After the FolledoUI migration](#after-the-folledoui-migration) (2026-12-18)
- [ ] `PathFormat.dayTime` reads "Nov 21 at 4:12 PM" on iOS 26, where its comment and the docs said "Nov 21, 4:12 PM". The comment is corrected; if the comma was wanted, the format has to be written out (2026-12-04)
- [ ] `xcodebuild test` now and then does not exit after the unit tests have all passed (twice in about twenty runs on 2026-12-04, once before). Killed by hand; the result bundle is then not written, so coverage needs another run (2026-12-04)
- [ ] `testDateJumpAndBackToNow` has been flaky; it was rewritten on 2026-11-30 to pick a day and check the day bar. Watch whether it still fails (2026-11-23)
- [ ] Waiting for the owner (asked 2026-11-29): the donation rows in Settings, the data source, asking for location on first launch, what a suspended line shows
- [ ] Deploy the landing page: its copy was corrected on 2026-11-30 (schedule, three widgets, the Settings path, privacy additions) and is not live yet
- [ ] The system calendar does not report a tap on the day it already shows; "Stay on <day>" stands in. A calendar of our own would close on that tap (2026-11-30)
- [x] `testLegendAndShowOptions` depended on the Rectangle preset an earlier test left saved; it now launches with `-resetWidgetLooks YES` (2026-11-30)
- [ ] UI tests still need PATH's live site and the wall clock; a stub feed and clock through launch arguments would make them repeatable (2026-11-30)
- [ ] `testTrainOpensItsStopsAndStepsToTheNext` fails now and then on a row that is off screen ("No matches found" / "Failed to determine hittability"); it passes when run alone (2026-11-23)

## Last, after the session

- [ ] Rename the local folder `Desktop/StreamCodes/PathSchedule` to `PathGlance`, and move Claude's memory folder for the project with it (it is keyed to the folder's path) (2026-11-26)

## App, older open items

- Moved to [`ideas.md`](ideas.md): delay history log, red "skipped" dots, subtitles under sheet titles. None was ever agreed (2026-11-25)

## Header, round of 2026-12-15

- [x] C1: Custom copies Apple's dimming tail under the pinned edge (42 points, no blur), measured against Apple's in light and dark ([UI](shared/ui.md#apples-and-custom-side-by-side)) (2026-12-15)
- [x] C2: Custom's default softness 0.15, 25% less blurry than Apple's (2026-12-15)
- [x] C3: the stepped Header blur slider back in Settings › Header, Apple's look the marked middle stop, Reset to 0.15 ([Settings](app/settings.md#header)) (2026-12-15)
- [x] C4: the FolledoUI handoff says the package offers the slider as an optional settings row ([handoff](shared/folledoui-handoff.md#the-header-effect-apples-or-custom-and-customs-softness-decided-2026-12-14)) (2026-12-15)
- [x] C2 replaced the same day: Custom is a share of Apple's soft edge at every height, 75% by default; the slider 50% to 150% ([UI](shared/ui.md#glass-headers)) (2026-12-15)
- [x] See Custom at 100% and 75% beside Apple's on the phone, and the tail ([watchlist](watchlist.md)) (2026-12-15)
- [x] See the Header slider on the phone: the rebased build installed on SF Phone on 2026-12-15 ([Settings](app/settings.md#header)) (2026-12-15)
	- Both seen on the owner's phone and approved: Custom as a share of Apple's, and the slider (2026-12-18)

## Lock screen metrics (measured 2026-12-15)

- [x] C1: choose how the previews size the Inline text and the Rectangle and Round rooms from the measured phones. The owner chose C1a, a table per phone; built (`LockScreenRoom.table`), unit-tested per phone, seen in simulator pictures ([Lock screen metrics](shared/lock-screen-metrics.md#in-the-code-2026-12-15)) (2026-12-15)
- [x] ~~Let Xcode's tools in and compare a widget preview with these numbers~~: not wanted, the owner chose A1b, simulators are the source (2026-12-15)
- [ ] Measure a phone of 393 × 852 (iPhone 16, 15) and 428 × 926 (iPhone 14 Plus): they borrow the 390 row and, since the owner's A-Q1b, the 430 row (2026-12-15)
