# Shared components

> **Code:** `PathGlance/App/ContentView.swift` (the shell, `AppTabBar`) · `PathGlance/DesignSystem/UI/`: `Tabs/UnderlineTabs.swift`, `Sheet/AppSheet.swift` and `SheetMetrics.swift`, `Header/HeaderFade.swift`, `Rows/Rows.swift`, `RowRules.swift`, `CountRow.swift`, `CountEntry.swift`, `Popover/PopoverMenu.swift`, `StationMenu.swift`, `StationChoice.swift`, `Alert/Guide.swift`, `GuideView.swift`, `Banner/IssueBanner.swift`, `IssueBannerItem.swift`, `Carousel/Carousel.swift`, `PageDotMetrics.swift`, `StripMetrics.swift`, `Tags/Tags.swift`, `TagFlowMath.swift`

## Summary

- One section per shared part, each with what it is for, what it is made of, its states, every way it is touched, what it says to a screen reader, how it moves, and the rules its unit tests pin.
- [UI](ui.md) is the overview and holds the reasons and the history; [Design tokens](tokens.md) holds the values (colours, text styles, spacing, motion). This doc does not repeat either: it says how the parts are put together.
- All sizes are points. "Brand" is the brand colour; `primary`, `secondary`, `tertiary` are the text levels; a "hairline" is the system's divider: see [tokens](tokens.md#colours).
- **Identifiers** in backticks such as `tab-trains` are the accessibility identifiers the UI tests find controls by. A port should keep them as test ids.
- Things only iOS has (Liquid Glass, system popovers, the stepper) are marked **iOS** with what the user sees, so a port can draw its own.

## The shell

The whole app is one screen (`ContentView`):

1. **Three pages, all alive at once**, laid over each other: Trains, Issues, Widget. Only the chosen one shows: the others are at opacity 0, take no touches, are hidden from the screen reader, and sit below it in the stacking order. Nothing is torn down on a change of tab, so each keeps its scroll position, its open sheet and its state. There is no animation between tabs.
2. **The bottom bar**, inset into the bottom safe area with no gap: the tab bar, or in its place the [count edit bar](#count-row-and-its-edit-bar). The pages are laid out above it; the keyboard pushes it up (the Trains and Issues pages ignore the keyboard themselves).
3. **One popup for guides** over everything a tab draws: whichever tab or sheet raised a [guide](#guides), it shows here.
4. The whole screen takes the app's brand tint and [the app's own text size](tokens.md#the-apps-own-text-size).

Changing tab while a count is being typed keeps the typed number, like a touch anywhere else.

The app opens on the tab it was left on, Trains at a fresh install and after Restore defaults (`RememberedChoices.startTab`, 2026-12-11; it always opened on Trains until then). A widget line tapped on the lock screen opens `pathglance://line?from=<station>&to=<station>` (the station's raw names, such as `journalSquare`), which brings Trains forward on that line (`AppLink`, `AppModel.open`). The launch arguments `-startTab issues` and `-startTab widget` (or `settings`) open on another tab, for tests and screenshots.

**Rules tested** (`AppModelTests.swift`): `tappingTheTabAlreadyShowingResetsIt`, `theStartTabArgumentOpensThatTab`.

## Tab bar and station button

**Purpose.** Chooses the tab; the round button at its left chooses the station to start from. It is the app's own bar, not the system's, so that the station button can sit beside it and sheets can run on underneath it while it stays in view and in reach.

**Anatomy.**

| Part | Size and look |
|---|---|
| The row | The pill centred on the screen, with the [accessories](#tab-bar-accessories): the station button 8 to its left (inner, leading) and "Now" at the page's right side (outer, trailing). 6 above, 2 below. Until 2026-12-13: station button, pill and an empty space 54 wide, which kept the pill centred. |
| The pill | 250 wide, 54 high, a capsule, 4 of padding inside. **iOS:** the system's regular Liquid Glass and **nothing behind it** (`View.barGlass(in:)`, `DesignSystem/UI/Tabs/BarGlass.swift`; not the interactive kind), so rows passing under the bar show through it, bent and blurred, as under UsualSpots' tab bar. The station button has the same glass in a circle. With Reduce Transparency on, the system's regular material stands behind the glass and the bar is a plain surface. Until 2026-12-12 the regular material was always behind the glass, which made the bar a flat grey fill. A port wants its platform's translucent floating-bar surface, and an opaque one when the system asks for less transparency. |
| A tab button | A third of the pill each. An icon (18-point symbol) over the name (`caption2`, medium), 2 apart. The names: "Trains" `tram.fill`, "Issues" `exclamationmark.triangle.fill`, "Widget" `rectangle.on.rectangle`. The name keeps one line and shrinks to 70% if it must. |
| The badge | On Issues only: the count of open issues that are not muted, white `caption2` bold on a red capsule (5 at the sides, 1 above and below), at the icon's top right corner moved 12 right and 6 up. Not drawn at zero. |
| The station button | A 54-point circle of the same glass, with the station's code in bold rounded letters: 17 points for a code of one or two characters, 14 for three. The codes: NWK, HAR, JSQ, GRV, EXP, WTC, NPT, HOB, CHR, 9, 14, 23, 33. |

The bar does not follow the app's text size: it is fixed at the default size so it keeps its height.

**States.**

| State | Look |
|---|---|
| A tab at rest | Icon and name in `primary`, nothing behind |
| The chosen tab | Icon and name in brand, a capsule of brand at 15% behind the whole button |
| The station button at rest | Code in `primary` |
| The station button with its list open | Code in brand, brand at 15% behind: the look of a chosen tab |
| While a count is typed | The whole bar is at opacity 0, takes no touches and is hidden from the screen reader, but keeps its room |

**Interactions.**

- **Tap another tab:** it shows at once.
- **Tap the tab already showing:** it resets (`AppModel.select`). A counter for that tab (`resetCount`) goes up by one, and the tab, watching it, closes whatever it has open and goes back to its start: Trains closes its sheet and its calendar, leaves a station a widget sent it to and carries its lists back to now; Issues closes an open issue and the archive and scrolls to its top; Widget closes Settings and scrolls to its top.
- **Tap the station button:** opens the [station menu](#station-menu) as a popover pointing at it; a second tap closes it. Tapped from Issues or Widget, Trains comes forward first and the menu opens over it, because choosing a station is about the trains. Closing the menu changes no tab.
- "Favorite stops" in a train's menu opens this same menu (the stars are in it).

**Accessibility.** A tab: label its name, or "Issues, 3 open" with a count; a button, selected when chosen; `tab-trains`, `tab-issues`, `tab-widget`. The station button: "From Journal Square. Change station", selected while its list is open; `stationButton`.

### Tab bar accessories

`TabBarRow`, `TabBarAccessory` (views), `TabBarRowLayout`, `TabBarStack` (rules) in `DesignSystem/UI/Tabs/`. (decided 2026-12-13, the owner: "This is essentially a rule for tabbar's leading and trailing accessory at the bottom of the screen… Both leading and trailing accessories can be placed in inner and outer"). UsualSpots has one such accessory, its checked-in spot button, placed beside its system tab bar by hand (`CheckedInSpotButtonViewModel.center(besideTabBar:)`, 8 from the bar, hidden while a sheet is up); the names here are new.

- **Two accessories at most**, a leading and a trailing one, each a `TabBarAccessory(placement, isHidden:, showsOverSheets:) { content }`. **The same height as the bar and level with it**; at least as wide as high.
- **Placement.** `.inner`: pinned to the bar, 8 from its side, sliding out from behind the bar and back. `.outer`: pinned to the screen's edge, sliding in from that edge and out to it.
- **An outer accessory follows the bar on a phone held upright** (decided 2026-12-13, the owner: "on a iphone portrait mode with compact width, to make outer accessory (both leading and trailing) to still be pinned to tabbar (and animate in and out from tabbar), but on landscape … pinned … to the screen's edge, that way it looks symmetric on iPhone on portrait mode … let's make this the default behavior"). With a compact width and a regular height it stands and slides as an inner one (`TabBarRowLayout.outerFollowsBar(horizontalCompact:verticalCompact:)`, `placement(_:)`); otherwise at the screen's edge. **"Landscape" is read from the height**: every iPhone on its side has a compact height, while its width class is regular on the Max and Plus phones and compact on the others, so the width class alone would keep "Now" beside the bar on a 402-point phone on its side. A narrow iPad window (compact width, regular height) follows the bar as a phone does.
- **At the screen's edge an outer accessory stands where the header's end buttons do** (decided 2026-12-13, the owner: "make the header's leading and trailing buttons horizontally align all the time by default if the buttons are pinned to the edge"): the margin (16) inside the screen's own inset, the same at both sides, as the header's row keeps both insets (`alignsWithHeader`, on by default; off, it keeps to the page's sides as it did from 2026-12-13 morning, [PageSides](#a-pages-sides-follow-the-sensor-housing-2026-12-12)).
- **Lifted above the bar or the footer, an accessory comes and goes by its edge of the screen** whatever it is pinned to; it keeps its place (over the bar's end for one that follows the bar, at the margin for one at the edge). Until 2026-12-13 a lifted inner one went down into the bar.
- **In the bar's row where it fits** (`TabBarRowLayout.spot`): with the pill centred, an inner one fits when it stays 4 inside the screen's own inset; an outer one when it stays 8 clear of the pill. Each is judged alone. **Where it does not fit it rises**: 12 above the bar, keeping its place sideways (an inner one over the pill's end).
- **The fit, worked out** (pill 250, station button 54, "Now" 54 to 56): 402 points upright, the pill runs 76 to 326, the station button stands at 14 and "Now" beside the pill at 334, ending 12 to 14 from the edge: **both fit, symmetric** (until 2026-12-13 "Now" stood at the margin, 332, two points short, and rose). 440 upright: "Now" at 353. 874 on its side (62 kept at each side): pill 312 to 562, station button at 250, "Now" at 742 whichever side the housing is at, level with the header's right button: **both fit**. Tests: `TabBarAccessoryTests`.
- **What stands over what, from the bottom up** (`TabBarStack.order`): the bar's row (the bar and every accessory that fits beside it, which stays there whether or not a footer shows); the page's [footer](#pinned-footer), 12 above the row; the accessories that did not fit, 12 above the footer, or above the row without one (`liftedBottom`: 64 over a 40-point footer).
- **Shown** while its owner has not hidden it (`isHidden`, a value the owner keeps: a list knows when it is scrolled away) and no sheet or popup is up, unless `showsOverSheets` (`TabBarStack.showsAccessory`). The tab bar itself stays over sheets ([Pinned footer](#pinned-footer)). Hidden, it takes no touches and **is not in the view hierarchy at all once it has slid out** (decided 2026-12-20, the owner: "The Now button should not be voice read if it's not visible"): it comes and goes as a transition with the same slide and fade, and is drawn hidden only until its width has been read once (`TabBarStack.isPresent`). Until then it stayed, transparent, with `accessibilityHidden`, and XCTest still found it behind the bar. Moving: `Theme.Motion.row` (`mark` with Reduce Motion, which only fades); rising over a footer and coming down `Theme.Motion.sheet`. While a count is typed the whole row is unseen with the bar.
- **An accessory is drawn once** (2026-12-14): its own width, which the row's rule needs, is read from the one copy on screen, never from a hidden copy laid out beside it. An accessory may carry a popover (the station button carries the station list): with a second copy laid out for its width, the popover was asked of both and never appeared, and the button only turned blue. A FolledoUI port keeps this: an accessory's content is laid out exactly once.
- **PathGlance's:** the station button, inner and leading; "Now", outer and trailing, [on the Trains tab](../app/trains.md#back-to-now). Both PathGlance and UsualSpots take the default of hiding under sheets; UsualSpots has no trailing accessory yet.

**Rules tested** (`PreviewAndMenuTests.swift`, suite "The station menu and the tab bar"): `onlyTheIssuesTabCountsAndSaysSo` (3 issues: Issues counts 3, the others 0; "Issues, 3 open", and "Issues" at 0), `theStationButtonBringsTrainsForwardOnlyWhenItsMenuOpensOverAnotherTab`, `aThreeLetterBadgeIsSetSmallerToKeepToItsCircle` ("33" is 17 points, "JSQ" 14; no code is longer than three).

## Tab title and round buttons

**`TabTitle`.** A tab's name, centered, `title3` bold, a heading for the screen reader. The row is at least 32 high, with 16 at the sides and 8 above. One round button may sit at its right edge, laid over the row so the title stays centered on the screen. Issues and Widget use it; Trains draws its station name in the same room so the three line up.

**`RoundButton`.** The small round button: the one at a tab's top right, the X on a sheet, the arrows between trains.

- A symbol at `subheadline` bold in a 32 × 32 frame. **iOS:** a Liquid Glass button with a circular border shape, which adds its own padding around the frame. **Not verified:** the drawn diameter (the system's, about 44). A port wants a round translucent button with a soft shadow.
- States: symbol in `primary`; in brand while what it opens is open (`isOn`); the system's dimmed look when disabled.
- It is a [`HoldSafeButton`](#explanations-on-a-press-and-hold), so one that explains itself on a hold does not also act.
- Label: what it does ("Close", "Settings", "Look of the list"), never the symbol's name.

The symbol at a tab's top right comes from `HeaderSymbol`: `rectangle.grid.1x2` for a button that changes how its tab looks (Trains, Issues), `gearshape` for the Widget tab's, which opens Settings. Tested in `DesignSystemRulesTests.swift`, `theTabsThatChangeTheirLookShareOneSymbolAndSettingsIsAGear`.

## Underline tabs

**Purpose.** Tabs inside a screen (`UnderlineTabs`): the lines on Trains, the lines on Issues, the three widget shapes. Plain text on a hairline, not a segmented control and not pills.

**Anatomy.** The tabs share the width equally. Each is a name (`body`, bold) and optionally a second line under it (`footnote`, monospaced digits), 1 apart, with 4 above and 8 below. A hairline runs under the whole row. Under the chosen tab, on the hairline, lies a bar of brand 3 high and as wide as the tab. Text keeps one line and shrinks to 70% if it must.

**States.** Chosen: name in `primary`, underline, second line at full strength. Not chosen: name in `secondary`, no underline, second line in its own colour at 60% saturation and 60% opacity (it keeps its hue: a green wait stays green, only quieter).

**Interactions.** A tap anywhere in a tab's rectangle chooses it; the screen turns its pager to that page (`Theme.Motion.page`). The pages can also be swiped, and the tabs follow **as the swipe happens** (below).

**Motion.** After a tap the underline slides from the old tab to the new one in 0.25 s (`mark`); a changing second line rolls its digits (a numeric text transition). Neither with Reduce Motion.

**Following a swipe** (decided 2026-12-12, the owner: the indicator should "be more responsive when doing our swipe to switch gesture, right now there is a pretty long delay before it switches to our actual tab"; until then the tabs changed only once the page had come to rest). `TabSlide`, `PagerProgress` (`Tabs/TabSlide.swift`), `pagerProgress(_:pages:)`:

- **The pager reports.** While a finger moves the pages, or they coast to rest after it, the pager says where it is in pages: its sideways offset over one page's width, held between 0 and the last page (`TabSlide.position`; 201 points of a 402-point page is 0.5). At rest, and while a page turns after a tap on a tab, it says nothing.
- **The underline** stands at `position × (row width ÷ tab count)`, one tab wide (`TabSlide.indicator`): half a page swiped is half a tab along. It is put there with no animation, so it is under the finger.
- **The name emphasised** (primary colour, second line at full strength) is the tab the pager is nearest, `floor(position + 0.5)` (`TabSlide.leading`): it changes the moment the swipe passes half-way, and back if the swipe is pulled back. The change of colour takes 0.25 s (`mark`).
- **The selection itself** (which list is "the one on screen", what is remembered, VoiceOver's "selected") still changes when the swipe comes to rest: changing it mid-swipe stops the page and it springs back. When it does, the underline is already there and nothing moves.
- **Only the tabs are drawn again** during a swipe: the progress is an observable object the underline and the names read, not state of the screen, so the lists are not laid out for it.
- The Trains pager is built anew at another station (`TrainsBoard.pagerID`); a pager that goes away mid-swipe leaves nothing in flight (`PagerProgress.reset`).
- **The selection is the one source of truth across a change of size** (decided 2026-12-13; `PagerTurn`, `pagerKeepsSelection(_:progress:)`, `PagerProgress.landed(page:selection:)`). The owner: "dragging the inline in landscape and going back to portrait mode switched the selected tab from inline to rectangle, but it was still showing the inline as selected and underlined but the preview was the rectangle. Fix this and make sure this wont be an issue at all." When the pager's width changes (the phone turned, a window resized) it is put back at the selected page at once, with no animation, and again 0.45 s later once the new size is laid out (`PagerTurn.settleDelay`); meanwhile nothing it reports moves the underline or chooses a page. A swipe held through the change is waited for and then ends back at the selection. All three pagers (Trains, Issues, Widget) and the preset strips (`Carousel`) do this. **Cause:** a pager's scroll view came out of a turn at its first page (offset 0) while the selection, and so the tabs, stayed where they were; the next swipe that came to rest then took the page showing as the new selection. Reproduced in a probe on the Widget and Issues tabs at every page but the first (`/tmp/pathglance-shots/v22/C-bad-*`), 18 of 45 checks wrong before and none after. Tests: `PagerTurnTests` (three).
- UsualSpots' pager moves its pages with the finger and changes its tabs when the swipe lands; a following indicator does not exist there (looked 2026-12-12).

Tests: `TabSlideTests` (six: proportion, the ends, no pages or width, half-way at 0.49 / 0.5 / 1.5, a pager speaks only while swiped, a pager not yet moved). Seen in pictures with the pager held part-way from inside the app (`/tmp/pathglance-shots/v20/D-*`: at 45% the underline is 45% of a tab along and the first name still leads; at 60% the second name leads). **Not verified by touch**: how it feels under a finger, and whether a fast flick ever shows the underline behind the page.

**Accessibility.** Each tab is a button whose label is its spoken name (the station's full name, "Rectangle widget"), whose value is the second line, and which is selected when chosen.

## Sheet

**Purpose.** `appSheet` is the app's one way of showing something over a screen. It has two styles (`AppSheetStyle`): a **sheet** that rises from the bottom edge, and a **popup**, a small card in the middle for one quick choice (a guide, a date). It is attached to one tab's screen and covers that screen only: the tab bar stays in view and in reach. Guides are attached to the whole screen, above the tabs.

### Anatomy

| Part | Sheet | Popup |
|---|---|---|
| Dim | Black at 35% over the whole screen, edge to edge. A tap on it closes. | The same |
| Card | At most 560 wide (`Theme.Size.readableWidth`, the same cap as [content width](#content-width)), centered; the two top corners rounded 28; `secondarySystemBackground`; a shadow of black at 25%, blur 24, 4 up | At most 420 wide with 24 clear at each side of the screen; centered both ways; as high as its content; all corners 28; shadow 8 down |
| Grabber | A capsule 36 × 5 in `secondary`, 8 from the top | None |
| Header | 6 under the grabber: the title (`headline`, a heading) and under it an optional subtitle (`footnote`, `secondary`), 2 apart, at the left; then an optional accessory and the X ([`RoundButton`](#tab-title-and-round-buttons), "Close") at the right. 16 at the sides, 8 below. | The same without the grabber, 14 above |
| Content | In a vertical scroll view with no scroll bar, 16 at the sides | 16 at the sides and below, in a vertical scroll view exactly as tall as the content while it fits (it does not bounce then). On a screen too short for it (a phone on its side) the popup stops above the tab bar and the content scrolls, where until 2026-12-12 every line of the welcome note was cut to one |

**The header is glass, as on the tabs** (decided 2026-12-12, the owner: "Apply the header logic (gradient blur) on all of the sheet's header. Essentially, anything that scrolls that has views pinned to the top should use this as well"). The header lies over the card's scroll view (`glassHeaderInContainer`), which is inset by the header's height and draws the same fade behind it (`underGlassHeader(color:)` with the card's own colour: the same `HeaderFadeStyle`, the ramp over the bottom third, the tint, the Header blur setting, and the card's colour, solid, with Reduce Transparency). The card is clipped to its corners so the fade ends at them. One piece does it for every sheet and popup: Settings, a train's stops, the banner notes, an issue, the Issues archive, the welcome note and every guide, Go to date. No screen has header code. Until then the header was a block above the content ([UI](ui.md#glass-headers) has what had failed before). What scrolls in a train's stops sheet (its banner, the time and the two arrows) passes under the header too: they are content, not pinned. Seen in pictures, dark and light: rows show through as soft shapes and the title stays readable (`/tmp/pathglance-shots/v21/F-*`). At half height a train's stops can be scrolled by exactly as much as before (212 points measured, the header's 73 now an inset instead of a block), so a push up still raises the card when the content is at its end; **not dragged by a finger**.

### Rests

A sheet has three places to be: **full**, **half** and **closed**. It opens at half. A phone on its side (little height) has no half: it opens full.

`SheetMetrics` works them out from the height of the area the sheet is given (`height`, the screen less the status bar and whatever is at the bottom) and what is at the bottom (`bottomInset`: the tab bar and the home indicator):

| Value | Formula | With height 874, bottom inset 34 |
|---|---|---|
| `full`, the card's height | height + bottomInset − 8 | 900 |
| `halfRest`, how far below full it rests at half | full − (0.56 × height + bottomInset); 0 with no half | 376.56 |
| Where the card is drawn | 8 from the top, plus the rest (0 or `halfRest`), plus the drag; never higher than the top edge itself | |
| Room under the content | bottomInset + 24 + the rest | 58 at full, 434.56 at half |

So at half the card's top is 44% of the way down and 56% of the height shows. **The card is always laid out at full height and only moved, never resized**; the part that hangs below the screen at half is made up for by the room under the content, so everything can be scrolled into view, clear of the tab bar, at either height. (The tests build it with 32 of spare room where the app passes 24: `theContentEndsClearOfTheTabBarAtEitherHeight` expects 66.)

### Dragging

There is one gesture: the content's own scroll (`SheetScrollBridge`, `SheetDragTracker`). The content scrolls until it reaches an edge in the drag's direction; from then on the content is held at that edge and the card moves with the finger.

| The drag | What happens |
|---|---|
| Down, with the content at its top | The card follows the finger down (lowers or closes) |
| Up, with the content at its end, at half | The card follows the finger up (raises to full) |
| Up at full, or up while the content can still scroll | The content scrolls |
| Down while the content is not at its top | The content scrolls |
| Content that fits without scrolling | It is at both edges, so every vertical drag moves the card |
| Sideways (the first movement is more across than down) | Never moves the card, for the whole drag: it turns a page inside the sheet |

- "At an edge" is within 0.5 of it. Once the card has a drag it keeps it until the finger lifts; how far it has moved is counted from the point it took over.
- The grabber and header drag the card too, after 8 points of travel.
- Short content still bounces, so that a drag on it produces movement at all.
- A drag never also taps what it began on.
- The card cannot be pulled above full height by more than the 8-point gap.

### Letting go

`SheetRest.target` decides from where the card is and how fast it was moving. Position is counted down from full height.

| Condition, tried in this order | Goes to |
|---|---|
| Moving down faster than 500 points a second (a flick) | One step down: full to half, half to closed. With no half: closed. |
| Moving up faster than 500 | Full, wherever the card is |
| No half (a phone on its side) | Closed if it is more than 35% of its height down, else full |
| Less than half of `halfRest` down | Full |
| Less than `halfRest` + 40% of (full − `halfRest`) down | Half |
| Otherwise | Closed |

Exactly 500 is not a flick. With the numbers above: half way to half is 188.28; closing starts 209.38 below half (585.94 below full). The card then settles with the `sheet` spring (0.3 s).

### Closing, and one over another

- **Closes on:** the X, a tap on the dim, the screen reader's escape gesture, a drag or flick down. Closing closes that sheet and nothing under it.
- **One over another** is a second sheet with its own state, applied after the first so it lies on top (an archived issue over the archive). The one underneath is told it is covered (`isCovered`): it stops hiding the screen from the screen reader and stops being modal, so the reader stays in the top one. It is still drawn.
- While a sheet fades out it no longer takes touches meant for what is under it.

**Motion.** Arriving and leaving: the dim fades; a sheet slides from the bottom edge while fading; a popup grows from 92% while fading. All 0.3 s (`sheet`), none with Reduce Motion.

**Accessibility.** The card is a modal container with an escape action. A sheet hides the screen under it from the screen reader; a popup does not (its card being modal is enough). The dim is hidden from the reader.

**Rules tested** (`DesignSystemRulesTests.swift`): suite "Where a sheet comes to rest": `aFlickGoesOneStepDownOrAllTheWayUp`, `aSlowReleaseGoesToTheNearestRest`, `aPhoneOnItsSideHasNoHalfHeight` (height 402, inset 21: full 415, no half; closes past 145.25), `theCardIsFullHeightAndRestsBelowItAtHalf`, `theContentEndsClearOfTheTabBarAtEitherHeight`, `onlyAHalfHeightCardCanGrow`. Suite "A drag on a sheet's content": `contentThatFitsIsAtBothEdges`, `longContentIsAtOneEdgeOrNeither`, `aPullDownAtTheTopMovesTheCardFromWhereItTookOver`, `aPushUpAtTheEndRaisesAHalfHeightCardOnly`, `pushingUpAtTheTopAndPullingDownAtTheEndScrollTheContent`, `aSidewaysDragNeverMovesTheCard`, `theDirectionIsJudgedByTheFirstMovementNotAStillFinger`.

## Header fade

**Purpose.** On the three tabs nothing that stays put has a solid block behind it: what scrolls passes up under the header and still shows, blurred more the higher it goes. The reasons and what was tried are in [UI](ui.md#glass-headers); this is what to draw.

### Layout

- **The header** (title row, tabs, anything else that stays) is laid over the pages, with nothing behind it and 8 kept under its last thing. Its lower edge is measured from the very top of the screen, status bar included, and rounded to a whole point: that is the **inset**.
- **Each page** runs to the top of the screen. Its scroll view starts its content below the inset plus the page's own **pinned bar** (the Trains column names, the Widget tab's preset strip; Issues has none), whose height is measured and rounded the same way. The bar is pinned right under the header.
- **The fade** is drawn behind the header and the bar and over what scrolls, from the top of the screen down to its lower edge. It takes no touches and is hidden from the screen reader. Each page has its own; side by side they meet edge to edge.
- **The header must keep one height however far a page is scrolled**, since the pages are inset by it (see the Trains header in [UI](ui.md#glass-headers)).
- **A part of the header that comes and goes with the scrolling gives its room back to what is drawn, never to the inset** (`HeaderRoom`, decided 2026-12-12). Such a part (the Trains banners, which follow the day scrolled to) is laid out at its height at rest (`rest`) and drawn at its own (`shown`); `givesBack` is the difference, below zero when it is taller now. The header says it with `glassHeader(givesBack:)`; a page's pinned bar and its fade are then drawn that much higher (`HeaderRoom.drawn(inset:givesBack:)`, never above the top of the screen) while the scroll view's inset stays the resting height. Otherwise the part and the page's place move each other without end. Test: `PageSidesTests.aPartThatFollowsTheScrollingGivesItsRoomBackToWhatIsDrawnAndNeverToTheInset`.

**One vertical padding** (`Theme.Spacing.underHeader`, 14; the owner, 2026-12-11) stands between the last pinned thing and the first content on every tab, and the fade is measured from it. A page's first content takes it with `firstUnderGlassHeader()` (Issues: 6 more than the 8 the header keeps; the Widget tab: 14 under its dots). The Trains list is one continuous list that rests on the next train with earlier trains above it, so it has no first row to pad.

### Two effects, one switch (2026-12-13)

`HeaderEffect` (`UI/Header/HeaderEffect.swift`, plain and tested in `HeaderFadeTests.oneSwitchPicksAppleSEdgeOrTheCustomFadeAndReduceTransparencyMakesEitherSolid`): `.system`, Apple's soft scroll edge effect, or `.custom`, the fade below. Read from the environment (`\.headerEffect`, default `.system`, the package's), set at the root from `AppModel.headerEffect` (default `Theme.Header.effect`, `.custom`, kept 2026-12-14; the switch in Settings stays visible to everyone), or given to one container (`glassHeader(effect:)`, `glassHeaderInContainer(effect:)`).

| | `.system` | `.custom` | Reduce Transparency (either) |
|---|---|---|---|
| A page's scroll view | `scrollEdgeEffectStyle(.soft, for: .top)`, the effect shown | the same style, the effect hidden | the effect hidden |
| Its `safeAreaBar(edge: .top)` | the header's room (a clear spacer as tall as the inset) and the pinned bar; **in a card, the header itself** in place of the spacer, not laid over | the header's room and the pinned bar; the header over it | as `.custom` |
| Behind the bar | nothing: the system draws | `HeaderFade` | the page's colour, as tall as the header and bar drawn |
| The softness (`HeaderBlur`: the rider's share of Apple's from Settings, else the theme's 75%) | not used | `AppModel.headerSoftness`, starting at `Theme.Header.softness` | not used |

- The inset, the pinned bar's place, `firstUnderGlassHeader`, `HeaderRoom` and the padding are the same under both. `HeaderRoom`'s given-back room moves the pinned bar under both, but only the custom fade follows it: the system's effect keeps the bar's resting height.
- A tab's header over a pager stays an overlay under both: one header serves every page and cannot be in each page's bar. The system then draws only where the page's own bar has controls (the Trains column names, the preset strip), not on Issues.
- The blur behind the tab bar (`footerContainer`, off by default) is the custom fade when it is on: the footer container lies in no scroll view's bar, so Apple's effect stands in as the custom fade there (`BlurSetting.drawing(reduceTransparency:inScrollBar:)`).

### One BlurView for the header and footer containers (2026-12-13)

The owner, 2026-12-13: "1h 2 (or HeaderContainerView). Then let's create a BlurView that is used by this HeaderContainerView and FooterContainerView (where the blur view is reversed and default to off, while header is default to be on that shows the blur view)"; then "make sure FolledoUI has this HeaderView and FooterView that uses Apple's blur view by default but can use this custom BlurView".

- **`HeaderContainerView`** is the header container (`UI/Header/HeaderFade.swift`): `glassHeader { }` makes one over a whole screen's pages (`Place.screen`), `glassHeaderInContainer { }` over a sheet's or popup's scroll view (`Place.card`). Until 2026-12-13 two private modifiers had no names of their own.
- **`FooterContainerView`** is the footer container: `footerContainer(blurs:effect:)` on what stands at the bottom (the root's tab bar and the footer over the keypad). It was renamed from `underBarFade(fades:)` the same day.
- **`BlurView`** (`UI/Blur/BlurView.swift`) is the one blur both draw, from a plain `BlurSetting` (`UI/Blur/BlurRules.swift`): its **edge** (`BlurEdge.top` for a header; `.bottom` for a footer, the same fade upside down), whether it is **on** (a header's on by default, `BlurSetting.headerIsOnByDefault`; a footer's off, clear, `footerIsOnByDefault`), the **effect** (`HeaderEffect`) and the **strength** (the Header blur slider, the custom fade's only; a footer takes the header's unless it keeps its own). What it draws (`drawing(reduceTransparency:inScrollBar:)`): off, nothing; Reduce Transparency, the page's colour, solid; Apple's effect where the container lies in a scroll view's bar, which is a scroll view's own modifier (`blurEdgeEffect`) and not a view; otherwise the custom fade. Tests: `BlurViewTests`.
- **FolledoUI's default is Apple's effect in both containers, with `effect: .custom` to draw BlurView's own fade** (decided by the owner 2026-12-13). PathGlance ships `.custom` until the owner has compared them on the phone ([todos](../todos.md)).

### The shape (2026-12-11)

`HeaderFadeStyle` (`UI/Header/HeaderFadeStyle.swift`, a plain value with every number and all the arithmetic; `HeaderFade.swift` only draws). With **P** the distance from the top of the screen, status bar included, to the last pinned thing (`pinned`: inset + bar, less the 8 kept under the header when the page has no bar):

| Part | Where | With P = 270 |
|---|---|---|
| Fully on | the top two thirds of P | from the top of the screen down 180 |
| The ramp, fully on to nothing | the bottom third of P (`rampShare` 1/3) and on to three quarters of the padding under the pinned edge (`reachShare` 0.75, `reach` 10.5) | 100.5 points: 90 above the pinned edge, 10.5 under it |
| Nothing | from 10.5 under the pinned edge | the first content starts at 14, so nothing at rest is blurred |

`extent(header:headerPadding:bar:)` gives the fade's `height` (P + reach) and its `ramp`. Until 2026-12-11 the fade was fully on 24 points up from its lower edge, which the owner found too short a change.

### The numbers

**Apple's soft edge effect, matched** (decided 2026-12-13, the owner: "Apple's built in blurry implementation on header looks so much better (It has a smoother transition from less blurry to blurry. thats what we're using in UsualSpots in both TabViews and sheets. Can you match the look as much as possible in our custom header?)", then "make Apple's blurriness the default value and settings can then change it where apple's current implementation is in the middle"). UsualSpots gets it from the system: `.scrollEdgeEffectStyle(.soft, for: .top)` with its header in a `.safeAreaBar(edge: .top)` (`PinnedBarTopModifier`, `uiPinnedBarTop`; its sheets the same in `SheetView`). The system's effect was not taken here: it takes no strength, so it cannot stand in the middle of the Header blur slider, and it was tried on 2026-12-02 and 2026-12-03 and taken back (pages of a pager left unblurred, too little behind the Widget tab's dots, sheets whose drag broke, a header whose height fed the scrolling: [UI](ui.md)). Our fade was matched to it instead, side by side on the same rows under the same header, dark and light (`/tmp/pathglance-shots/v23/H-*`, crops in `crops/`): **Apple dims most of the way at once just above the bar's lower edge and on to nearly the page's colour at the top, and blurs a little more at every height, the most at the top; ours blurred fully over the top two thirds and dimmed little.** Matched: the dimming comes in over 8% of the pinned height and the reach under it, to half, then on to 0.85 at the top; the blurs come in over the whole height, to 0.25. How close: the same dimming at the edge and at the top, the same soft edge; Apple's top rows stay a little more legible than ours (its blur grows more slowly in the middle). **Not seen on a phone.**

**Since 2026-12-15 (later the same day) the standard style draws a share of Apple's, height by height** (`followsApple`, `HeaderProfile`; [UI](ui.md#glass-headers)); what follows is how it was matched before.

**Apple's soft edge, measured** (decided 2026-12-14, the owner: "ours is too solid at the very top compared with Apple's … study Apple's soft scroll edge effect's blur gradient … and mimic that transition"). Measured on the same Trains rows under each effect, light and dark (iPhone 17 Pro simulator), by fitting each row of text under the header to the same row drawn with no fade, blurred by a Gaussian of some radius, times a contrast, plus a lift; and the card's plain white column read every 3 points. **Apple's blurs every height the same** (a Gaussian of 1.7 to 2.0 points) and **keeps 0.14 to 0.15 of the text's contrast** from the top of the screen down to the pinned bar; its dimming eases from about 20 points above the pinned edge, is about half its most at the edge and runs on as a light dimming, no blur, some 40 points below it (the first row at rest keeps 0.87 to 0.93 of its contrast). Ours of 2026-12-13 blurred 3.5 points at the top and 2.2 near the bar, and kept 0.12 of the contrast at the top but 0.37 near the bar: more blurred at the top, less near the bar. Now ours blurs 1.8 points and keeps 0.14 of the contrast at every height above the bar, and matches Apple's dimming to within 1 of 255 down to the pinned edge, light and dark; below the edge it stops where the fade ends, 10.5 points down, where Apple's thins out over 40. Pictures and numbers: [UI › Apple's and Custom](ui.md#apples-and-custom-side-by-side).

`HeaderFadeStyle.standard` (since 2026-12-14; the values of 2026-12-13 in brackets):

| Name | Value | Meaning |
|---|---|---|
| `padding` | 14 (`Theme.Spacing.underHeader`) | The room between the last pinned thing and the first content |
| `reachShare` | 0.75 | How far under the pinned edge the fade ends, as a share of the padding (10.5) |
| `clearShare` | 0.5 | The clear room between where the fade ends and the first content at rest, as a share of the padding (7). The first content starts `contentStart` = 10.5 + 7, rounded up, **18** under the pinned edge (decided 2026-12-13, the owner: "the top of the stop sheet's banner is getting blurred a little bit. Can you make sure there are always enough padding (whatever the global top padding is in FolledoUI or half of it…) between the blurs and the content"). Until then content started one padding, 14, under the edge, 3.5 inside the ramp's end; and a sheet's content started right under its header, 10.5 inside it |
| `rampShare` | 0.14 (0.08) | How much of the pinned height the ramp takes, above the reach: the dimming and the blurs both come in over it |
| `blurRampShare` | none, the ramp (1, the whole height) | How much of the fade's whole height the blurs come in over |
| `maxBlur` | 0.75 by default, the theme's softness: **a share of Apple's soft edge** (since 2026-12-15) | With `followsApple`, the share of Apple's blur and dimming drawn at every height: 1 is Apple's look (`HeaderBlur.apple`), 0.75 the default (`Theme.Header.softness`); the rider's slider in Settings › Header moves it from 0.5 to 1.5. Earlier on 2026-12-15 it was the strength of one blur at every height, 0.15 by default with Apple's look at 0.20 (0.20 from 2026-12-14; 0.25; 0.35 on the old shape, 2026-12-11; 0.5 from 2026-12-03) |
| `blurScale` | 0.375 (1) | How much of the system's blur one unit of softness puts where the fade is fully on: 0.075 at 0.20, a 1.8-point blur; 0.056 at 0.15 |
| `followsApple` | true (false until 2026-12-15) | **The blurs follow Apple's, height by height** (`HeaderProfile`): at each height above the pinned edge the stacked blurs draw `maxBlur` times the blur Apple's was measured to have there, about 1 point at the edge rising to 6.5 a quarter of the way up and on to the top; none under the edge. The dimming is this table's shape (`rampShare`, `tint`, `tintCurve`, the tail) times `maxBlur`, never past 0.97; in dark appearance Apple's dark dimming (`HeaderProfile.darkDimming`, 0.14 at the edge to 0.61), raised to make up for the material's lightening (`darkLift`). `blurScale`, `blurRampShare` and `spread` are not used then. How it was measured: [UI](ui.md#glass-headers) |
| `tailReach` | 42 (none until 2026-12-15) | Apple's dimming tail: how far under the pinned edge a light dimming runs on, with no blur (`Extent.tail` is the part past `reach`). Content at rest still starts 18 under the edge, under the tail |
| `tailPower` | 1.8 | How the tail thins: the fade's dimming at the pinned edge times `(1 − d / 42)` to this power, `d` points under the edge: at Apple's look 0.2, 0.12, 0.06, 0.02 at 0, 10, 20, 30 (since 2026-12-15, later the same day: the dimming at the edge measured as contrast; 0.39, 0.24, 0.12, 0.04 before), times the share |
| `tintCurve` | `.quick` (`.smooth`) | How the dimming comes in from the lower edge: `1 − (1 − x)²`, half of it about three tenths of the way up, where `.smooth` is `3x² − 2x³` |
| `steps` | 8 | How many blurs are stacked along the ramp (4 until then) |
| `spread` | 1 | Where along the ramp the blurs begin: 1 is at even distances |
| `tint` | 0.85 (0.85) | The page's colour over the blur at the top of the screen (0.5 until 2026-12-13, 0.62 for part of 2026-12-11) |
| `tintAtFull` | 0.85 (0.5) | The page's colour over the blur where the ramp ends: the same as at the top, so the dimming is even above the ramp, as Apple's (0.2 until 2026-12-13, 0.45 for part of 2026-12-11) |
| `solidBelowEdge` | none | For a strip nothing may be read through: fully on down to this far under the pinned edge |
| `tail` | 0 | Room at the end of a page's bar that shows nothing |


**Clear of the fade at rest** (2026-12-13; `HeaderFadeStyle.contentStart`, `firstUnderGlassHeader`, `glassHeaderInContainer(bottomPadding:)`). Applied once, by the header container, on tabs and in sheets alike; no screen adds a padding of its own. What moved, on a 402-point phone:

| Where | Before | Now |
|---|---|---|
| Issues tab, first card | 6 under the header's frame (14 under its last line) | 10 (18): **4 lower** |
| Widget tab, upright (strip pinned), first card | 10 above the strip's frame (14 under the dots) | 6 above it (18 under the dots): **4 lower** |
| Widget tab, on its side (strip released) | as the Issues tab | **4 lower** |
| Every sheet and popup (a train's stops, an issue, a banner's note, Settings, the archive, the calendar, the welcome note and every guide) | content right under the header's frame, which keeps 8 under the title row; the fade ended 10.5 under that frame | content 10 under the frame (18 under the title row): **10 lower**; the fade now ends 10.5 under the title row, **8 higher** than before |
| Trains tab | the list's rows start under the pinned column names, as before | **unchanged** (below) |

**The Trains list is not moved.** Its column names are the page's pinned bar, part of the header, and the list scrolls under them; at rest at the next train the rows above it already stand under the header by design, so "nothing under the fade at rest" cannot hold there, and a gap under the names would cost a row of an 85-point room on its side. The first row's text stands 12 under its own top (a 44-point row) and the ramp's end 10.5 under the names, so the text is not blurred. A question for the owner ([todos](../todos.md)).
### The blurs

Eight backdrop blurs, each covering the whole fade and each showing only through a mask that is solid above and clear below. Measured upward from the fade's lower edge, with R the ramp: layer i (the lowest is 0) is clear at and below R × i/8 and solid at and above R × (i+2)/8, never past R. Each is still coming in when the next begins, so no step stands out, and all are solid where the ramp ends.

- **The mask's ramp** between "clear" and "solid" is eased: 1 − ease(x), with ease(t) = t²(3 − 2t), drawn as a gradient with eleven stops.
- **Every layer blurs by the same amount**: `maxBlur` × `blurScale` / √`steps` ≈ 0.027 of the system's blur at the default (0.12 until 2026-12-14). Blurs laid over each other add like the sides of a right triangle, so eight make 0.35, and a quarter of the way up the ramp the blur is already about half its most.
- **Why the blurs begin at even distances and the blur itself does not grow evenly** (`spread` 1, tried at 0.5 first): with even growth the lowest third of the ramp was nearly sharp, and on the Trains tab, whose list rests with earlier trains under the header, a row's time could be read straight through the column names (seen in the first pictures of 2026-12-11). At 1 a label pinned low in the header is not read through, and the ramp is still the whole third.
- **Colour shows through, and that is accepted** (the owner, 2026-12-11): with the glass as light as it was approved, the Timeline look's yellow rail shows as a soft column up the header again. For a day a stronger blur and tint hid it, and the header read as a solid grey block.
- **iOS:** each layer is a system backdrop blur (the "ultra-thin material" effect) taken part-way from no effect to its full strength and held there. A part-way material lifts a black page a little. **Not verified:** the blur radius of the full material, so a port has no exact pixel radius.

### The tint

Over the blurs, a vertical gradient of the page's own colour (`systemGroupedBackground`): `tintAtFull` × ease(up / R) along the ramp (the same curve as the masks), then a straight line to `tint` at the top of the screen. It is never solid.

### Behind the tab bar

**Clear** (the owner, 2026-12-11: "by default, especially for TabViews, the background should be clear. I prefer the previous clear look"). The tab bar and a tab's pinned footer float over the content with nothing behind them, as before the eleventh round. The container keeps the fade as an opt-in: `footerContainer(blurs: true)` (`FooterContainerView`; `underBarFade(fades: true)` until it was renamed 2026-12-13) draws the header's fade upside down behind a bar, from the bottom of the screen to one padding above it, its ramp the top third (`HeaderFadeStyle.bottomExtent`). Nothing asks for it today. It was on for part of 2026-12-11.

**Any fade at the bottom blurs as the headers do** (decided 2026-12-12, the owner: "if I change the header blur in the settings, does it also update the footer's if needed? I want the default to be yes so they match (unless the tabbar, footer or the header was set to be solid)"). The footer container draws with the header blur setting (`HeaderFadeStyle.bottom(headerBlur:followsHeader:)`, from `EnvironmentValues.headerBlur`); a caller keeps its own with `followsHeaderBlur: false`. A bar that is solid (no fade asked for, which is the default, or Reduce Transparency) draws no blur and is not changed by the setting. Test: `HeaderFadeStyleTests.aFadeAtTheBottomTakesTheHeadersBlurUnlessItKeepsItsOwn`. Not seen: nothing asks for the fade today.

### The Widget tab's strip

The preset strip passes its own style, `StripMetrics.fade`: the standard with `tail` 24 (the strip's frame ends 24 under its dots, room for a touch on a dot, so everything is measured from the dots) and nothing else changed. **It is the long ramp** (the owner's choice, 2026-12-11): fully on over the top two thirds of everything pinned, the ramp over the bottom third, which runs up across the dots, the preset names and the lower part of the cards, and gone 10.5 points under the dots. What scrolls under the strip shows through there, blurred. Until then the ramp was a 14-point band wholly under the dots (`solidBelowEdge` 0, `reachShare` 1), so that nothing could be read across the names; `solidBelowEdge` stays in the style for a bar that wants that.

### At rest and moving alike

The header is glass whether its page stands still or moves, on every tab (the owner, 2026-12-11: "I like the previous implementation"). For a few hours that day a solid cover stood behind the header while its page was at rest (`HeaderFadeStyle.covers`, `ListWindow.coversHeader`, `underGlassHeader(isCovered:)`); the owner turned it down and it is gone. What that leaves, knowingly: on the Trains tab, whose list rests with earlier trains above it, the row above shows as grey smudges beside the column names at rest; and on the Issues tab a line's colour can glow under the tabs when the page is stopped mid-scroll. No backing is to be added for either.

### One fade a page, held once (2026-12-12)

Each page of a tab's sideways pager still draws its own fade, behind its own pinned bar (`underGlassHeader`): the fade has to lie over the rows and under the bar (the column names, the Widget tab's strip), and the bar belongs to the page. Each stacked blur is set up **once**, when it first comes on screen, and again only on returning from the background or on a change between light and dark (`PartBlurView.isHeld`). Until 2026-12-12 it was set up again every time its page re-entered the window, which is every swipe between destinations: the system's blur animation was re-run mid-swipe and stopped a moment later, and a run stopped at the wrong moment leaves a layer at the full blur. That is the likeliest cause of the owner's "making the header more solid the more I swipe between different lines"; it was **not reproduced in the simulator**, where twenty rounds of swipes leave the header's pixels identical, before the change and after.

**Not built: one full-width fade drawn by the header.** It needs the pinned bars lifted out of the pages into the header, or the fade would lie over them; then the column names and the Widget tab's preset strip no longer slide sideways with their page but change in place as the swipe passes its middle. That is a change to how two tabs move, and the owner's to decide ([todos](../todos.md)). (Until 2026-12-12 the fade also ended at the screen's side insets with the phone on its side; that is solved without this rework, below.)

**A page is as wide as the screen, on its side as upright** (*its cards reaching the screen's edges, and both insets kept at both sides, were replaced the same day: [A page's sides follow the sensor housing](#a-pages-sides-follow-the-sensor-housing-2026-12-12)*) (decided 2026-12-12, the owner: "the header (and footer if needed…) should look and behave the same on portrait and landscape"). Until then, with the phone on its side, each end of the header was a darker strip: the pages, their card and their fade ended at the screen's side insets and only the page's plain colour lay beyond. Now:

- `glassHeader` lets its pages run under the side insets as well as the top (`ignoresSafeArea(.container, edges: [.top, .horizontal])`), measures the insets (`PageSides`: `leading`, `trailing`, whole points, never under zero) and hands them down as `EnvironmentValues.pageSides`. The header's own title, tabs and buttons stay inside the insets.
- A page's **background, cards and fade** run the full width. `card()` reaches out past its content by the sides (`PageSides.bleed`), so a card ends 16 points from the screen's edge in both orientations.
- A page's **words and controls** stay inside the insets: the pinned bar is padded by `underGlassHeader`; what scrolls is padded by `firstUnderGlassHeader` (Issues, Widget) or, where each row draws its own stretch of card, by `insidePageSides()` on the row before its background (the Trains rows). The Trains columns are fitted in the width between the sides (`PageSides.inner`).
- One page a tab still: a page is now exactly as wide as the screen, and the pager is still clipped at its sides (`clippedSideways`).
- Not done as scroll-view margins: turned on its side, a scroll view kept its old sideways offset and the page stood 62 points to the left (seen in a picture, 2026-12-12).
- **Known difference:** in the Cards and Plain looks of the train list there is no continuous card, so nothing but the page's colour lies under the header's ends, as at the 16-point margins upright; a marked train's tint ends at the insets.

Seen in pictures on a 874 × 402 screen, both sides, each tab, dark and light (`/tmp/pathglance-shots/v20/B2-*`); not on a phone. Tests (as it stood that day): the page sides suite in `HeaderFadeTests.swift`; the rule was changed later the same day ([below](#a-pages-sides-follow-the-sensor-housing-2026-12-12)).

**A tall pinned part is released in compact height** (decided 2026-12-12, the owner: "very tall headers on compact landscape on iPhone only (e.g. not pinning the presets when on landscape mode on compact iPhones only since I want it to still be pinned on iPhone duo)"). `PinnedPart`: `.regular` is pinned in every height; `.tall` is pinned unless the vertical size class is compact, which is an iPhone on its side; an iPad and a wide foldable keep it pinned whichever way up. The page asks (`PinnedPart.tall.isPinned(compactHeight:)`) and puts a released part at the top of what scrolls instead of in its bar. The Widget tab's preset strip is the one tall part today; the title and the tabs stay pinned. The Trains header (tabs, banner, column names: 228 of 402 points on its side) is **not** changed: its banners live in the tab's header, not in a page, and the list is carried by distance with rows of one height, so a banner cannot simply be put among them. What to do there is asked of the owner ([todos](../todos.md)). Test: `PageSidesTests.aTallPinnedPartIsReleasedInCompactHeightAndNothingElseIs`.

**Checked for layers adding up, in combinations too** (a second probe, 2026-12-12, after the owner met the header going more solid again, "maybe … a combination of landscape to portrait mode and changing from stations a couple of times"): four rounds of turn on its side, change station, turn back, swipe destinations; the same with a station pick waiting and then Cancel, and then Save; three rounds with the app told it came to the front in the middle of a turn and of a station change; the blur setting changed on its side and put back upright; then a turn and three swipes on each tab. After every round the probe read each blur layer's real strength (the gaussian radius on its backdrop layer) and which fades can be seen: **one fade seen, eight layers, every layer at 2.78, each time**, and the same on the pages that are not showing. A station change leaves no second fade mounted (the old pager's are gone). Nothing was found to fix; the cause on the phone is still not known. The first probe: twenty swipes between destinations, between the Issues lines and between the Widget shapes, twenty station changes, look changes, sheets opened and closed, and turns of the phone. One fade on screen every time, the same count of blur layers before and after, and the header's sampled pixels the same.

### A page's sides follow the sensor housing (2026-12-12)

Replaces, the same day, "a card runs to the screen's edges" of the section above. The owner: "not a fan of the look of the list item's background color in all 3 tabs on landscape mode… They should be horizontally constraint like how the banner (or widget's legend)", and: "when the camera notch is on the left, then the right constraints should go further since there is no notch there… the content's left padding from the notch should be the same as the right side's padding to the edge of the screen."

**The rule** (`PageSides`, `SensorHousing`, `ScreenTurn` in `UI/Header/PageSides.swift`). Inputs: the page's width, what the screen keeps clear at its left and right, the side the sensor housing (the island, a notch) is at, and the page margin M (16). Outputs: where content begins and ends.

| Where | Housing | Content begins | Content ends |
|---|---|---|---|
| A phone on its side, the housing at the left (874 wide, 62 kept clear at each side) | left | 62 + 16 = 78 | 874 − 16 = 858 |
| The same phone turned the other way | right | 16 | 874 − 62 − 16 = 796 |
| Upright (402 wide) | none | 16 | 386 |
| An iPad, or a phone with a home button on its side (nothing kept clear) | none | 16 | width − 16 |
| The sides kept clear but the housing's side not known | none | inset + 16 | width − inset − 16 |

- **Which side the housing is at** comes from the way the interface is turned, which the window's scene says (`ScreenTurnReader`, `readsScreenTurn()` once at the app's root, by key-value observing of the scene's geometry; nothing private): the interface's "landscape right" has the device's top at the left, "landscape left" at the right. A side that keeps nothing clear has no housing.
- **What follows it:** everything of a page but its background and the header's fade, which still run the full width: rows, words, controls and now **cards** (`card()` is as wide as what is on it; `insidePageSides()` on the Trains rows is applied after their stretch of card; `firstUnderGlassHeader` on Issues and Widget; a page's pinned bar). And a header's **banner** (`reachingPageSides()`), which is as wide as the cards under it.
- **The page's colour alone lies beyond the cards**, under the header too, so the header reads the same from end to end: the fade is still full width and what is under it at the ends is the page's colour, as it is at the 16-point margins upright (seen in pictures).
- **Two exceptions:**
	- **A strip that scrolls sideways with cards peeking in is drawn to the screen's edges** (`outsidePageSides()`), under the housing too; only where it rests is kept inside the page's content edges (`StripRest`, [Carousel](#carousel)).
	- **A header's own row keeps both of the screen's insets**: its title, its buttons and its underline tabs, "that way on phone screens that has rounded corners, they will always remain visible" (the owner). `glassHeader` leaves the header inside the safe area and hands it `pageSideSlack` for the parts that reach out.
- **One top padding, the same in every orientation** (decided 2026-12-13, the owner: "No I'd rather have the same to be consistent… never hard coded numbers"; `Theme.Spacing.top`, `TopPadding`): the header container keeps `Theme.Spacing.headerTop` (12, the top padding × 1) over the header's first row, from the top safe edge, or from the screen's top on a phone on its side where nothing is kept clear there; a header's own row brings none. Upright on a 402-point phone the first row starts 74 from the top (62 + 12; 70 before), the round button's glass about 16 under the island (12 before); on its side 12 from the top, its glass about 5.5 (14 and 7.5 before). Two thirds of 12 (8, the old upright room) left the glass 1.5 points from the top on its side (pictures `/tmp/pathglance-shots/v23/C-eight-*`). Replaces the fifth rule (`HeaderTop`, 2026-12-12).
- **Turning** from one side straight to the other changes no size and no inset, only the scene's turn; the sides change places inside one 0.35 s animation (`Theme.Motion.page`), none under Reduce Motion. Not seen moving.
- Seen in pictures on a 874 × 402 screen, both ways round, each tab, dark and light, and upright unchanged (`/tmp/pathglance-shots/v21/E-*`). Which side the simulator's housing is at cannot be seen in its pictures: the mapping is the system's documented one. **Not on a phone.**
- Tests (`HeaderFadeTests.swift`, suite "A page's sides and what stays pinned"): `contentStartsAMarginInsideTheHousingAndEndsAMarginFromTheOtherEdge` (the table above), `theRoomFromTheHousingToContentIsTheRoomFromContentToTheOtherEdge`, `theHousingIsAtTheSideTheDevicesTopIsTurnedToAndOnlyWhereTheScreenKeepsClear`, `whatStandsInsideTheScreensInsetsReachesOutToThePagesSides`, `oneTopPaddingAndThePaddingsNearTheTopAreSharesOfIt`.

### A blur is never held twice: it is made new (2026-12-12)

The owner, 2026-12-12: the header "sometimes becomes more solid… I can reproduce it sometimes when switching from light mode to dark mode". **Reproduced and fixed.** Measured in the simulator by reading each layer's real strength: after a change between light and dark every one of the eight layers of a fade stood at the system's whole blur (a radius of 22.5 where 2.78 is right), some of the time, and stayed there until the next change. Eight whole blurs deep is the "more solid" header.

- **Why.** A layer is the system's blur held part-way by stopping its animation; the view's own effect is still the whole blur. Whenever the system works that effect out again, the hold is gone and the whole blur shows. It does so on every change of appearance, in each view's own time, and it changes appearance by itself for the app switcher's two pictures whenever the app leaves the screen, so the phone met it without the setting being touched. Setting the hold up again in place, as was done until now, raced that: done before the system's turn it was undone, done after it held.
- **Two more ways a hold failed**, found on the way: stopped before its animation had reached the layers it kept nothing (no blur at all, one hold in ten when it was not begun inside a layout pass), and the same when it was stopped within a few thousandths of a second.
- **Now** (`BlurRebuild`, `ProgressiveBlurView`, `PartBlurView`):
	- a layer is held **once**, when it first has a size on screen (`holdsNow`), and is never held again;
	- it is stopped only after the run loop has committed the layers' changes twice since the hold and a tenth of a second has passed (`stops(afterCommits:elapsed:)`, an observer right behind the system's own, `afterCommit`);
	- on a change of any trait that affects colour, on the fade or on one of its layers, and on coming back to the front, the layers that changed are hidden at once and **every layer of that fade is thrown away and made new** on the next turn of the run loop, once however often it was asked (`ask`, `done`); a new layer that is itself caught by the change asks again, until nothing changes;
	- another blur setting replaces the layers from the first that differs (`kept(parts:wanted:)`).
- **Checked:** a probe that sets the simulator light and dark through the system 60 times, alone at paces from 20 ms to 900 ms and mixed with turns of the phone, station changes, destination swipes, the blur setting, a sheet opened and closed, the app told it came to the front, and all three tabs, reading every layer of every fade 0.8 s after each step: before, the fade on screen stood at 22.5 after 2 of 10 changes alone and 3 of the mixed rounds; after, every reading is 2.78 (or 4.77 at the 0.6 setting). Pictures before and after in the same appearance are alike (`/tmp/pathglance-shots/v21/B-*`). **Not seen on a phone.**
- Public API only: `UIVisualEffectView`, `UIViewPropertyAnimator`, `registerForTraitChanges`, a run loop observer.
- Tests: `PageSidesTests.theBlursAreMadeNewOnceATurnAndFromTheFirstThatIsToChange`, `aBlurIsHeldOnceItHasASizeOnScreenAndStoppedAfterTheSecondCommit`.

### The blur is the theme's

`HeaderBlur` (beside the style): **a share of Apple's soft edge** (since 2026-12-15): `apple` 1, `packageDefault` 0.75 (decided 2026-12-15), `standard` (the theme's, `Theme.Header.softness`), `range` 0.5...1.5 and `step` 0.05 (the slider's twenty-one stops, Apple's look the middle one; 75%, 90% and 110% are stops), `clamped(_:)` (into the range and onto a stop; not a number is the standard), `text(_:)` ("75% of Apple's"), `storedKey` (`headerShareOfApple`), `forgottenKeys` (what earlier sliders kept, `headerSoftness` among them, removed at launch). `HeaderFadeStyle.with(blur:)` changes `maxBlur` and nothing else. The root sets `EnvironmentValues.headerBlur` to `AppModel.headerSoftness` and every `underGlassHeader` draws with it. The slider was in Settings from 2026-12-11 to 2026-12-14, removed that day (Q6c) and brought back on 2026-12-15 (C3); the same day its scale became a share of Apple's. → [Settings](../app/settings.md#header)

### Reduce Transparency

With the system's Reduce Transparency on there is no fade: the page's colour stands behind the header and the pinned bar, solid, to the bar's lower edge. Nothing shows through. The tab bar and the station button get the system's regular material behind their glass (`barGlass`) and stay readable.

**Rules tested** (`HeaderFadeTests.swift`, suite "The header fade"): `oneVerticalPaddingSetsItAndTheFadeEndsThreeQuartersOfItUnderTheHeader`, `contentAtRestStartsHalfAPaddingClearOfWhereTheFadeEnds`, `theTopTwoThirdsAreFullyOnAndTheRampTakesTheBottomThirdAndTheReach` (at 90, 142, 186, 270 and 420), `theBlursBeginOneAfterAnotherAlongTheRamp`, `theBlurComesInAlongTheWholeRampAndIsHalfWayAQuarterUp`, `theBlursAddUpToTheMostWhereTheFadeIsFullyOn`, `aStrongerSettingBlursMoreAndNoneBlursNothing`, `theTintFollowsTheSameCurveAndIsNeverSolid`, `theRampHasNoEdgeAtEitherEnd`, `behindTheTabBarItIsTheSameFadeUpsideDown`, `settingsThatMakeNoSenseAreHeldToOnesThatDo`; `StripTests.swift`, suite "The fade under a strip".

## Explanations on a press and hold

**Purpose.** `infoPopover` explains a row, title or control when it is pressed and held. It replaces grey footer text under rows. Almost every row in Settings and on the Widget tab has one.

**Timing.**

1. The finger rests on the view for **0.35 s**. The hold is recognized alongside the view's own tap, not after it, so it works on a row that is a button.
2. At that moment the view is marked as held (`HoldMark.isOpen`), so the lift that ends the hold is not taken as a tap.
3. **0.08 s** later, unless it has to stand down (below), the phone gives a medium tap and the popover opens.
4. The popover closes on a touch outside it. The mark is cleared when it closes: a tap is a tap again.

**Nesting.** An explanation can sit inside another: each entry of the Widget legend has one, and so does the legend around it. One hold reaches both, in no set order. The inner one notes the time on the outer one's mark as it hears of the hold (`innerHeldAt`); each waits its 0.08 s; the outer one, finding that something inside it took a hold less than 0.5 s ago, stands down and clears its mark. Only the innermost opens. An inner hold from 0.5 s ago or more was another hold and is ignored.

**Anatomy.** **iOS:** a system popover with an arrow pointing at the view, also on a phone. Inside: 16 at the sides, 22 above and below, and a column exactly 288 wide, its parts 10 apart:

- the title (`headline`);
- optionally a **preview strip** of what the option does (below);
- one paragraph per tip (`callout`).

**The preview strip** (`effect`, used by the ticks and radios on the Widget tab): one or more lines of widget text on a fixed dark-blue gradient with 12-point corners (12 at the sides, 10 above and below; white, 15-point medium, monospaced digits, at most two lines each, 2 apart). It shows the widget's line with the option off and on merged into one: **what the option adds is green; what it takes away is red and struck through**; the rest is white. The texts are compared piece by piece, a piece being a time ("9:20", ":40", "9:20→9:43"), a word or a number; everything else (a space, a comma) is a piece of its own (`TextDiff`). It is worked out when the popover opens, from how things stand then. Empty lines are left out, and with none left there is no strip. A radio that is the "off" side of a pair shows the same picture read backwards.

**`HoldSafeButton`.** A button that does nothing while its own explanation is marked as held. Every row that explains itself is built on it (`RadioRow`, `CheckRow`, `DetailRow`, `OpenRow`, `LinkRow`, `RoundButton`). A port needs the same guard wherever a long press and a tap share a target: the tap must not fire when the press ends.

**Accessibility.** The tips, joined by spaces, are the view's hint. A custom action named "More information" opens the popover without a hold. The preview strip reads "Preview: " and its lines joined by full stops, and is `effectPreview`.

**Rules tested** (`DesignSystemRulesTests.swift`, suite "Rows: holds, marks and words"): `anExplanationStandsDownWhenOneInsideItTookTheSameHold` (an inner hold 0.08 s ago: stand down and clear; 0.5 s ago: open), `anExplanationsPreviewLeavesOutEmptyLinesAndGoesWhenNoneAreLeft` ("Preview: 33rd 4 12 22. WTC 2 8").

## Popover menu

**Purpose.** `PopoverMenu` is a short list that points at what opened it: the station list, the Trains tab's menu of looks.

**Anatomy.** **iOS:** a system popover with an arrow. Inside, a column 240 to 300 wide and at most 480 high, scrolling when it is longer (it bounces only then), with 8 above and below.

| Row | Look | Behaviour |
|---|---|---|
| Section title (`PopoverSectionTitle`) | `footnote` semibold, `secondary`; 16 at the sides, 12 above, 4 below; a heading. Only when the menu has more than one section. | None |
| Radio row (`PopoverRadioRow`) | A radio mark (`largecircle.fill.circle` in brand when on, `circle` in `secondary` when off), 12, the title, and at the end an optional detail (`footnote`, `secondary`). 16 at the sides, 10 above and below. | A choice that stays picked. The whole row is the button. Selected when on. |
| Its accessory (`PopoverAccessory`) | A symbol in a 44 × 40 touch area at the row's end, yellow when on, `tertiary` when off | A separate button: it does not pick the row and does not close the menu |
| Action row (`PopoverActionRow`) | The title, then its symbol at the end. `primary`, or red when destructive. Same padding. | Something that happens once |
| Divider | A hairline with 4 above and below | Between sections |

## Station menu

**Purpose.** `StationMenu` chooses the station to start from, and stars favorite stops. It is the same wherever it opens: the Trains title, the station button, the From row in Settings.

**Rows, top to bottom.**

1. **"Nearest to you"**, by location access (`StationChoice.nearest`):

	| Access | Row |
	|---|---|
	| Allowed (while using or always) | A radio row: the nearest station's name ("Nearest station" before one is known), detail "Follows you". On when no station was picked and none is being visited from a widget's line. `station-nearest` |
	| Never asked | An action row "Use my location" (`location`): closes the menu and raises the system's question |
	| Refused | An action row "Turn on location in Settings" (`arrow.up.right`): closes the menu and opens the app's page in the Settings app. `station-openSettings` |
	| Restricted on this phone | No section at all |

2. A divider (when there was a first section), then the list's title: **"Always from"** with location allowed, **"From"** without.
3. **All thirteen stations**, always in this order: Newark, Harrison, Journal Square, Grove Street, Exchange Place, World Trade Center, Newport, Hoboken, Christopher Street, 9th Street, 14th Street, 23rd Street, 33rd Street. Each is a radio row, on for the station in use (whether it was picked or is the nearest), with a star as its accessory. `station-<name>`, `star-<name>`, the name as in the app link (`journalSquare`).
4. Only when there is at least one favorite stop: a divider and a destructive action row **"Clear favorite stops"** (`star.slash`), `menuClearFavorites`.

**Interactions.**

- **Tap a station, or the nearest row:** the menu closes.
	- **Without location access** the `change-station` [guide](../app/welcome-and-guides.md#guides-before-an-action) asks first (unless silenced), since the widgets change with it. On Change the station is remembered.
	- **With location access** (2026-12-11) nothing asks: the app shows the picked station at once and it is stored only on Save, in the Trains tab's [pinned footer](#pinned-footer) (`AppModel.chooseStation(_:hasLocation:)`, `StationPick`; [Trains](../app/trains.md#title-from-journal-square)). The nearest row is such a pick too; saved, it makes the station follow the phone again.
- **Tap a star:** that station becomes a favorite stop (it gets its own column of arrival times on Trains) or stops being one. The menu stays open and the station in use does not change. `star` when off, `star.fill` in yellow when on. Its label says what a tap will do: "Add Newport to favorite stops", "Remove Newport from favorite stops". Unstarring also un-hides that stop's column.
- **Clear favorite stops:** the menu closes and the `clear-favorites` guide asks.

**Rules tested** (`PreviewAndMenuTests.swift`, suite "The station menu and the tab bar"): `theNearestSectionDependsOnLocationAccess`, `theStationFollowsThePhoneOnlyWithNothingPickedOrVisited`, `changingTheStationSaysHowLongItStays`, `theStarSaysWhatATapWillDo`.

## Guides

**Purpose.** A `Guide` explains before an action that matters and waits for a yes. Every guide, with its exact words and when it shows, is in [Welcome note and guides](../app/welcome-and-guides.md); this is the part they share.

**Anatomy.** A [popup](#sheet) whose title is the guide's title, with the X at its right. Inside, a column with 12 between its parts:

1. **The points**, one paragraph each (`callout`). In a numbered guide (only the welcome note) each has its number before it, "1." in `secondary`, semibold, monospaced digits, 8 from the text, on the first line's baseline.
2. **Boxes to tick** (`options`), if the guide has any: square [check rows](#check-and-radio-rows), all unticked every time it opens. `guideOption-<id>`.
3. **"Don't show this again"**, a square check row, unless the guide cannot be silenced. `guideDontShowAgain`.
4. **The buttons**, 4 further down, side by side and 12 apart: the cancel button (when the guide has one) and the confirming button. Each is a `WideButton`: as wide as the room it is given, so one spans the popup and two split it evenly.

**`WideButton`.** A label (semibold, one line, shrinking to 80%) at least 30 high, optionally with a symbol before it. **iOS:** a Liquid Glass button; the confirming one is the prominent kind, filled with brand, or with red when the guide is destructive. A port wants a filled button for the confirm and a quiet translucent one for cancel.

**Behaviour.**

- **Raised** with `AppModel.ask`: if the guide can be silenced and has been, its action just runs; otherwise it is shown and waits. One guide shows at a time.
- **Confirm:** the popup leaves the screen first (what it does may open the next guide), then the guide is silenced if the box was ticked, then its action runs, with the ticked boxes when it has any (`Guide.confirmed`).
- **Cancel:** the popup closes, and the guide's cancel action runs if it has one. Nothing is silenced.
- **The X, a tap on the dim, the escape gesture:** the popup closes and nothing else happens. The tick is not kept.
- **Silenced guides** are a list of ids kept under `silencedGuides` in the app's own settings ([storage](storage.md)). Restore defaults empties it.

**Accessibility.** Each point is one element, read with its number in a numbered guide ("2. The next train…"). `guideCancel`, `guideConfirm`.

**Rules tested.** `GuideTests.swift`: `welcomeShowsAtLaunchUntilSilenced`, `welcomeOnlyInformsAndCanBeSilenced`, `onlyTheWelcomeNoteIsNumbered`, `otherGuidesKeepTheirCancelButton`, `silencingOneGuideLeavesTheOthers`. `AppModelTests.swift`: `aSilencedGuideJustRunsAndOneThatCannotBeSilencedAlwaysAsks`.

## Banners

**Purpose.** `IssueBanner` is one banner that says something is up; `IssueBannerStack` shows several, one at a time. It knows nothing about issues: the screen hands it items (`IssueBannerItem`: an id, a symbol, a colour, a title, a subtitle, a time). Trains uses it for issues, a suspended or quiet line, the day note and an old schedule ([Trains](../app/trains.md#banners)).

**Anatomy of one banner.** A rounded rectangle (corners 14) with a **solid** fill (decided 2026-12-12, the owner: "make banners have a solid background"): the colour of what the banner stands on, opaque, with the item's colour over it at 14%; outlined, 1 point, with the item's colour at 45%. Over a plain page it looks as the see-through fill did until then; over rows, a header's blur or glass, nothing shows through. The surface is the page's colour (`systemGroupedBackground`) by default and is handed in where the banner stands on something else: a train's stops sheet passes the sheet's (`secondarySystemBackground`). One modifier draws it, `bannerSurface(_:over:)`, with its numbers in `BannerSurface` (`base` 1, `tint` 0.14, `border` 0.45); the Widget tab's legend uses the same one in grey. Test: `BannerPagingTests.aBannersFillIsSolidAndTintedInItsOwnColour`. Seen in pictures, dark and light, with rows blurred above and below the banner and none through it; not on a phone.

- At the left, 12 in and 10 from the top: the symbol (`body` semibold, in the colour, in a 24-wide column).
- 12 further: the title (`subheadline` bold, at most two lines) with the time at the end of its first line (`caption`, monospaced digits, `secondary`; left out when empty), and 2 below it the subtitle (`footnote`, `secondary`, at most two lines; left out when empty).
- At the right: the X (`caption` bold, `secondary`) in a 40 × 40 touch area at the top.

**The stack.** The banners lie side by side, each exactly as wide as the stack, in a row that scrolls sideways one whole banner at a time. The row is as tall as the tallest banner; **each banner keeps its own height**, so its fill is the same with one banner or several, and a shorter banner leaves the rest of the row empty. Under the row, outside every fill, is the room of the [page dots](#carousel-and-page-dots): 6 points and a dot (12 in all) when there are two banners or more, nothing for one banner. With `reservesDots` a single banner keeps that room too, empty, so what lies under the stack does not move between one banner and several (the Trains header asks for it; a train's stops sheet does not). The dots here only show where things stand (they are not buttons). `BannerPaging.dotsRoom(count:reserves:)`. (2026-12-11; until then every banner was stretched to the tallest of its stack)

**The stack takes no margin from the page above or below its row** (decided 2026-12-24): its scroll view sets `.contentMargins(.vertical, 0, for: .scrollContent)`, as the [carousel](#carousel) does, so a page's bottom room (`bottomRoom()`) or any other content margin set around it can never grow under the banners and push the dots or what lies below. Today no stack sits inside such a page (the Trains banners are in the tab's header, outside the lists' bottom room; a train's stops sheet sets no content margin), so nothing on screen changed: the Trains banners were pictured in demo mode before and after, the same to the pixel. `TODO: iOS-65`.

**Interactions.**

- **Tap a banner** (anywhere but the X): opens what it is about, when the screen gave it something to open. Otherwise the banner is text, not a button.
- **Swipe sideways:** the next or previous banner.
- **Tap the X:** the banner is put away. The one after it takes its place, or the one before when it was the last (`BannerPaging.page(afterDismissing:)`). What "put away" means is the screen's business (on Trains: until tomorrow, or until PATH posts something new).
- **The banners change under the stack:** it stays on its page while that banner is still there, and otherwise goes to the first (`BannerPaging.page(keeping:)`).

**Motion.** A banner leaving or arriving animates with `content` (0.35 s).

**Accessibility.** A banner's text is one element, with the hint "Shows the details" when it opens something; its identifier is the stack's `name` (default `issueBanner`). The X is labelled with what it does (default "Hide until tomorrow") and is `<name>Dismiss`. The dots read "Notice 2 of 3" (the noun is the stack's) and are `<name>Dots`.

**The Widget tab's legend** looks like a banner in grey but is its own view (`LegendBanner`): every entry in one strip, one X that puts the whole legend away. See [Widget](../app/widget.md#legend).

**Rules tested** (`DesignSystemRulesTests.swift`, suite "Which banner of a stack shows"): the dots' room is 0 for no banner and for one, 12 for two or more, and 12 for one when it is kept; with banners a, b, c: dismissing a shows b, b shows c, c shows b; the only banner leaves nothing; a stack on a banner that went returns to a.

**Leaving with the header's title is a parameter, off by default** (`BannerHiding`, decided 2026-12-12). `IssueBannerStack(hiding:titleIsShown:)`: `.never` (the default) keeps the banners whatever the title does; `.withTitleOnACompactPhone` hides the whole stack while the header says its title is not shown, on a phone in compact height only (`hides(titleIsShown:compactHeight:isPhone:)`). The stack does not know the title's rule; the header hands it the answer. A header that uses it keeps the banners' resting room and gives it back to what is drawn (`HeaderRoom`, [Header fade](#header-fade)). The Trains tab is the one user ([Trains](../app/trains.md#banners)).

## A sheet more than one tab opens

`AppPopup`, `AppPopupContentView` (`PathGlance/App/`), `AppModel.popup`, `AppModel.present(_:)`. (decided 2026-12-11)

A sheet that only one tab shows is that tab's own state (`TrainsView`'s stops and notes, `IssuesView`'s archive). One that a second tab also shows is a case of `AppPopup`, hosted once over all the tabs by `ContentView`, under the guides; a tab opens it with `model.present(.issue(issue))`. One id per kind: another issue takes the open sheet's place. A second tap on the tab, or another tab, closes it (`AppModel.select`). Today there is one case, `issue`.

This is UsualSpots' shape at PathGlance's size: there `AppPopup` holds only the popups that show on more than one tab, each case named after its view, `router.present(…)` opens one, and a single host draws it (`Features/Tabs/Shared/Navigation/AppPopup.swift`, `AppRouter.swift`, `AppPopupContentView.swift`). PathGlance has no router or popup stack; its model holds the one open popup.

## Back to top

`BackToTop` (the rule), `ScrollRun`, `ScrollRunner` (`DesignSystem/UI/BackToTop/`). Nothing in it knows about trains. (decided 2026-12-06) **Since 2026-12-13 the way back is a [tab bar accessory](#tab-bar-accessories)** (the owner: "the 'Back to now' button in TrainView (which is essentially a scroll to top in Usualspots)… should be a FolledoUI rule as well"): the floating button (`BackToTopButton`), its two modifiers (`backToTop`, `backToTopWhenScrolled`) and the footer overlap rule (`PinnedFooterRules.lift`) were removed with it, since nothing else floated. What is below describes the rule; the button's place is the accessory's.

- **The rule** is one plain type, [written out with its numbers under Rules: trains](rules-trains.md#back-to-now): the button is offered when the list's home is out of the visible room and the list stands six items, or three fifths of the room where that is less, from it.
- Until 2026-12-13 **the button** was a glass capsule 36 high floating at the bottom right, rising over a pinned footer by their overlap (`PinnedFooterRules.lift`), with two ways to adopt it (`.backToTop`, `.backToTopWhenScrolled`).
- **Used by:** the Trains tab only ("Now"). It would fit the Issues tab's pages (a long line with many issues), the archive sheet, the Widget tab's settings and the Settings sheet; none has it yet.
- **Not in UsualSpots' design system** (looked 2026-12-06), so there is no shape to match.

## Loading screen

`LoadingScreen`, `LoadingTab`, `LoadingCredit`, `LoadingLayout`, `TrainLoader`, `TrainShape`, `TrainRun`, `TrainFigure` (`DesignSystem/UI/Loading/`). Nothing in it knows about PATH or the app: the name, the words, the tabs and the colours are handed in; PathGlance's are in `FirstLoadScreen`. (decided 2026-12-08)

- **The screen:** the name a fifth of the way down (never closer than 24 points to the status bar), a bold one-line headline with a detail of any length under it halfway between the name and the bottom (two equal flexible spaces, each at least 24 points), then the tabs as symbols and names, then a `TrainLoader` across the whole width, and under it an optional `LoadingCredit` for the app's maker, small and centred at the very bottom as splash screens credit theirs ("from Meta"). One accessibility element, identifier `loadingScreen`. Every word is 75% larger than its text style (`LoadingLayout.textScale`) and follows the phone's text size from there, except the tabs'; on a screen under 568 points high (a phone on its side) every size is the text style's own (`LoadingLayout.sizeFactor`, 2026-12-12). The numbers are in [Loading screen](../app/loading.md#the-screen-top-to-bottom).
- **`TrainLoader`:** a 2-point track at 28% strength, filled behind a five-car train that makes one trip from off the left edge to off the right edge: 2.4 seconds at cruise speed, running off the right edge and slowing there while loading goes on so only its last car waits, then speeding up to leave once `finishedAt` is set, after which it calls `onGone` when the last car is gone (`TrainRun`). Still, about a third of the way, with Reduce Motion. Decorative, hidden from VoiceOver. Usable on its own as a loading bar anywhere.
- **`TrainFigure`:** the train in units of a 10-high box: coaches 20 long, gaps of 2, a rounded lead car; 112 units for five cars.
- **Not in UsualSpots' design system** (looked 2026-12-08: it has spinners only), so there is no shape to match; it would go up to FolledoUI as a new piece.

## Carousel and page dots

**Purpose.** `Carousel` is a row of cards, several whole on screen and a sliver of the next at each edge; one card is the chosen one. It is used for the widget presets of all three shapes. `PageDots` are the dots under anything that pages.

### Carousel

**Anatomy.** A sideways scroll view with no scroll bar. Cards are `itemWidth` wide and `spacing` apart, with `sideMargin` clear at each side at rest; `perScreen` of them are whole on screen. All four numbers come from a `StripMetrics`, made from the screen's width so that the cards sit where the widgets do on the lock screen: [Widget](../app/widget.md#preview-and-presets) has the arithmetic and the values per phone. 8 below the cards (`Theme.Spacing.sm`) are the page dots.

**It takes no margin from the page above or below its cards** (decided 2026-12-24): its scroll view sets `.contentMargins(.vertical, 0, for: .scrollContent)`. A content margin set on a view reaches every scroll view inside it, sideways ones too, so a page's bottom room (`bottomRoom()`) reached the Widget tab's strip, pinned in the page's header bar, and grew under the cards by about 72 points when Cancel and Save came: the dots dropped and the settings jumped (found in simulator video frames, 2026-12-21). Its own leading and trailing margins are set as before. `TODO: iOS-65`: FolledoUI's carousel sets its own content margins on every edge.

**Which sideways scroll views take this guard** (checked 2026-12-24, every `ScrollView(.horizontal)` in the app): a strip nested in a page does (`Carousel`, `IssueBannerStack`); a pager does not. The Trains, Issues and Widget pagers (`TrainsView.pages`, `IssuesView.body`, `WidgetView.body`) stand above the pages' margins, never inside them, and each page's own vertical scroll view takes `bottomRoom()` itself; a guard on the pager would reach those pages too. The stops sheet's pager (`StopsView.pager`) sits in a sheet that sets no content margin and its pages hold no scroll view, so it is left as it is.

**Turned or resized it keeps the chosen card** (decided 2026-12-13; `PagerTurn`): once the new size is laid out (0.45 s) the strip is put back with the chosen card whole, and a swipe that comes to rest meanwhile hands the choice to nothing; one held through the turn is put back when it lets go. As [Underline tabs](#underline-tabs). **Only a finger's swipe hands the choice on** (`PagerTurn.choosesOnRest`): a strip that comes to rest after a scroll made by code, or one drawn anew, keeps its choice. Found the same day by a probe: on a turn the Widget tab's strip moves between the header and the page and is drawn anew, came to rest at its start before its first place took, and handed the choice to its first or second card, for every shape and every pick (27 of 27 checks wrong before, none after; `/tmp/pathglance-shots/v22/S-log.txt`).

**Beside the housing the neighbours show equally up to both screen edges** (decided 2026-12-13, the owner's pick of three compared in a debug card the same day: "Equal on screen"): the rests between the two ends are moved towards the housing by half the difference of the two sides (`StripRest.shift`, 31 on a 402-point phone on its side), so the neighbour by the housing shows as much as the one at the open edge (64 with Rectangle). The first and last rests stay clear of the housing and of the edge. Until then the peeks were equal inside the page's sides and about 62 points more showed by the housing. **A swipe coasts at the fast pace of a system pager** (`UIScrollView.DecelerationRate.fast`, set on the strip's scroll view; 2026-12-13): the strip's own rests are a custom scroll target, which left the normal, slower pace on its side only, while upright the strip is view-aligned and fast.

**Beside the sensor housing** (`StripRest`, `UI/Carousel/StripRest.swift`; the owner, 2026-12-12). On a page whose two sides differ (a phone on its side) the strip is still drawn from one edge of the screen to the other, but:

- **it rests inside the usable area**, which is the page's own content edges (78 to 858 of 874 with the housing at the left): at the first card with that card's leading edge at the leading edge, whole and clear of the housing; at the last with its trailing edge at the trailing edge;
- **in between, the whole cards are centred and the card before and the card after peek in by the same amount**, measured inside the usable area ("visually better if the left and right peeking items shows the same amount of peek"). Beyond the usable area the strip goes on to the screen's edges, so on the housing's side more of the neighbour is drawn, under and beside the housing;
- **the gap may grow, the cards never change size**: the gap is the one that leaves the upright peek at each side, to twice the upright gap by choice and two and a half times at most (`preferredGrowth`, `mostGrowth`; "dont grow the spacing more than 2x or 2.5x"); past that it stays at twice and the peeks are what is left, still equal. Worked example, 17 Rectangle cards 160 wide, 16 apart upright, 17 of the next showing: four whole, the gap 21.2 (1.3 times), 17 peeking at each side, rests at 0, 143, 324 … 2,136 and 2,279;
- **when every card fits, nothing scrolls and nothing peeks**: the cards stand from the leading edge on, left to right, at the upright gap ("fill them up from left to right and no items peeking"). The nine Round presets do on a 874-point screen;
- **a card is faded only while any of it is outside the usable area** (`isPeek`); whole and not chosen, it looks like any other that is not chosen.

Upright, on an iPad and wherever the page's two sides are alike, the strip is laid out as before, by `StripMetrics`. **In FolledoUI a carousel's items keep their size by default** and stretching to fill is the caller's opt-in (confirmed by the owner, 2026-12-12); PathGlance's previews are never stretched. Seen in pictures for the three shapes at the first, a middle and the last preset, both ways round (`/tmp/pathglance-shots/v21/E-strip-*`); where it rests after a tap or a dot was measured (0, 143, 867, 1,592, 2,279); **never swiped by a finger**. Tests: `StripRestTests` (seven).

**States.** A card that is whole on screen is at full strength; one that only peeks in is at opacity 0.4, as a whole. The chosen card is marked by whoever draws the cards (on the Widget tab, an outline in brand).

**Interactions.**

- **Tap a card that is not chosen:** it is chosen, and if it was only peeking in, the strip scrolls just far enough to bring it whole on screen. The chosen card keeps its own controls; any other is one tap target.
- **Tap a dot:** the same, for that card.
- **Swipe:** the strip scrolls and snaps to cards. **The choice does not follow the scrolling.** Only when the strip has come to rest and the chosen card is no longer whole on screen does the choice pass on, to the nearest card that is: gone off the left, the leftmost whole card; off the right, the rightmost whole one, never the one peeking in (`StripMetrics.chosen`, `handover`).

**Arithmetic** (`StripMetrics`), with pitch = `itemWidth` + `spacing`:

- The first whole card at a scroll offset: offset / pitch, rounded, held between 0 and count − `perScreen`.
- The offset that makes a card the first whole one: card × pitch − `sideMargin`.
- To show card i when card f leads: if i < f the new leader is i; if i ≥ f + `perScreen` it is i − `perScreen` + 1; otherwise nothing moves.

**Motion.** Scrolling to a tapped card or dot: `page` (0.35 s). A card fading as it comes whole on screen or leaves: `mark` (0.25 s). Neither with Reduce Motion.

**Rules tested** (`DesignSystemRulesTests.swift`, suite "Page dots and the strip, coming to rest", on a 440-point screen with two Rectangle cards a screen and 16 cards): `theStripMovesOnlyWhenTheCardIsNotWholeOnScreen` (showing the second of two whole cards moves nothing; showing the third makes the second lead), `theChoicePassesOnOnlyWhenTheChosenCardLeftTheScreen` (chosen 0 with card 3 leading: the choice passes to 3; chosen 9: to 4). More in `StripTests.swift`.

### Page dots

**Anatomy.** One dot per page, 6 across and 6 apart. The current one is `primary`, the others `tertiary`. Not drawn when there is one page.

**Two kinds.**

- **Showing only** (the banner stack): the row is one element for the screen reader, "Notice 2 of 3".
- **Buttons** (the carousel, given `onSelect`): each dot goes to its page. The dots look the same. Each takes touches in a column 12 wide (half the gap to each neighbour; the first and last reach 16 past the row's ends) and **44 tall: 14 above the dot, 24 below**. Sideways and upward that room stands out past the row's own frame, so nothing beside or above moves. Downward it is real room, 24 points laid out under the dots, which whoever pins the row must count as part of the pinned bar (a touch below a pinned bar's frame goes to what scrolls under it).

**Accessibility.** A dot's label is "Preset 2 of 17, Packed" (the noun, the place, and the page's own name when it has one); selected when current; `pageDot-<index>` inside `pageDots`.

**Rules tested:** `dotsThatAreNotButtonsSayWhereThingsStand`, `theEndDotsReachPastTheRowAndTheOthersHalfWayToTheirNeighbours` (of three dots: 16 and 3, 3 and 3, 3 and 16; a single dot 16 and 16); `DefaultPresetAndDotsTests.swift`.

## Rows

Every list of settings is built from these (`Rows.swift`). Two rules hold for all of them: **the whole row is the button**, not only its label or mark; and **a chevron points right** on a row that opens something.

### Fold card

**Purpose.** `FoldCard` is a titled group in its own card that folds away.

**Anatomy.** A [card](tokens.md#surfaces) (corners 22) with 16 at its sides. The title bar: the title (`title3` bold) at the left; at the right, when folded, the group's current value (`secondary`, one line) and a chevron (`chevron.down`, `footnote` bold, `secondary`); 12 above and below. Open, the rows follow and the card has 8 under them.

**States.** Open: chevron pointing down. Folded: chevron turned 90° to point right, the value showing, no rows.

**Interactions.** A tap anywhere on the title bar folds or unfolds, in 0.5 s (`section`); the cards below make room.

**What is kept.** The ids of the folded groups, under `foldedSections` in the app's own settings ([storage](storage.md)), so a group is as you left it at the next launch. Every group starts open except Lines preferred in Settings (`settings-lines`). A group added in a later version starts folded once, even for someone who already has a saved set. Restore defaults puts the set back to that start.

**Accessibility.** The title bar is a button and a heading; its value is "Expanded" or "Collapsed"; `fold-<id>`.

**Rules tested:** `AppModelTests.swift`, `newSectionsStartFoldedOnceEvenForSomeoneWithASavedSet`; `DesignSystemRulesTests.swift`, `aSwitchAndAFoldSayTheirState`.

### Check and radio rows

**Purpose.** `RadioRow` is one of several; `CheckRow` is any number of several. They differ only in the mark, so every list of choices looks alike.

**Anatomy.** The mark (`title3`), 12, then the label, which is whatever the screen gives (a line of text, or a title with an example and a note under it). 11 above and below. A hairline under the row.

| Mark | Off | On |
|---|---|---|
| Radio | `circle`, `secondary` | `largecircle.fill.circle`, brand |
| Round check (the default: a list of choices) | `circle`, `secondary` | `checkmark.circle.fill`, brand |
| Square check (a check that stands alone: in a guide, beside a section title) | `square`, `secondary` | `checkmark.square.fill`, brand |

Radios and checks never share a section.

**Interactions.** A tap anywhere on the row chooses it (radio) or toggles it (check). A press and hold explains it, where the row has an explanation, and does not also tap.

**Motion.** The mark fills in from its middle: the filled symbol grows from 40% to full size while fading in as the outline fades out, 0.25 s (`mark`); emptying is the reverse. With Reduce Motion it swaps.

**Accessibility.** One button, selected when on. The mark is hidden from the reader.

**Rules tested:** `aCheckIsRoundInAListAndSquareOnItsOwn`.

### Dependent rows

A row that belongs to the row above it (an option that only matters while the one above is on, or the choices under a radio) sits directly under it, **set in by 34 points at its leading edge** (`dependent()` in `WidgetView`). It is never greyed out and it keeps what it is set to. Since 2026-12-03 it is always listed, whatever the row above is set to, and says in a note under its name when it waits for the other choice; before that it slid in and out. Which rows these are is in [Widget](../app/widget.md#look-settings). The rows that open under Muted issues in Settings are set in by 12 instead, and do slide in and out with the row that opens them.

### Slider row

`SliderRow` (`Rows.swift`; 2026-12-11, stepped with a reset 2026-12-12): the system slider in the tint, **in steps, with its stops drawn on the track**, a word (`caption`, secondary) or any view at each end, a title and a value text for VoiceOver only, 8 of padding above and below. Used by Settings' "Header blur" (words: "Sharper", "Softer") and "Text size" (a small and a large "A"). **This is FolledoUI's default slider** (the owner, 2026-12-12).

- **Two ways in:** `SliderRow(title:value:range:step:valueText:lower:upper:…)` with a word at each end, or the same with `lower:` and `upper:` view builders.
- **The value stands beside the title**, not on the slider: the card that holds the row shows it (`FoldCard.showsValueWhenOpen`) and follows the knob through `onShown`.
- **It runs on its stops, not on its values** (`SliderSteps`: `count`, `indices`, `value(at:)`, `index(of:)`): the system's slider gets 0 to the number of steps, in ones, and each stop is turned into its value, the last being the range's upper end exactly. Run on decimal values it stopped one short of the end (0.15 to 0.70 by 0.05 is 10.99… steps). Worked example: stop 4 of 0.15...0.70 by 0.05 is 0.35; 0.37 is stop 4, 0.38 stop 5.
- **A reset row under it, when asked** (`SliderReset(title:value:identifier:)`): a hairline, then a row with `arrow.uturn.backward` at its end that puts the slider at its default at once. On the default's own stop it is disabled and has no symbol (`isNeeded(shown:steps:)`).
- UsualSpots has `UI.Form.slider(_:value:in:step:valueText:)` (looked 2026-12-11 and 2026-12-12): a symbol at each end, written as it moves, no stops counted, no reset.
- Tests: `SliderStepsTests` (five), `SliderDraftTests` (four).

**It writes as it moves by default, or when the finger lifts when asked** (decided 2026-12-13, the owner: Text size "was not causing any UI issues or lag … since this is Apple's default behavior, we'll also make it FolledoUI's default behavior with a param that applies it at the end"; until then every slider wrote on release, decided 2026-12-12 for the header blur's lag). `SliderDraft` (`RowRules.swift`) with `SliderApply`: **`.whileDragging`, the default**, writes `value` at every stop the knob crosses, as the system's slider does; **`.onRelease`** lets the knob and the value's words follow the finger (`shown`) and writes the last value once when the drag ends. Header blur asks for `.onRelease`: every step rebuilt every header's blurs. Either way a change with no drag under way (a tap on the track, VoiceOver's increment and decrement) is written at once, and a value changed from outside moves the knob unless a finger has it. `onShown` reports every value the knob passes, so a label beside the row can follow; `valueText` is a function of the value. Tests: `SliderDraftTests` (four). Never dragged by a finger.

### Full screens and the room under their content (2026-12-13)

The owner, 2026-12-13: "Let's make the top padding the same as bottom padding on top of safe area … if a phone has a home button bar (then it should be the home button's bar + topPadding), if view has a tabbar showing, then content should be topPadding on top of the tabbar, if footer buttons, then content's bottom padding will be footer button + topPadding, and if a view has accessory buttons … on top of the footer views then it should be accessory button's top + topPadding. Make sure to create this FullScreenView … that is used by TabView and other full screen, it should come with ScrollView (by default …) and the client just passes the content to it."

- **`FullScreenView`** (`UI/Layout/FullScreenView.swift`; UsualSpots' name for its full screen, `UI.Screen.full`, kept so the move is a swap): the header container on top (`glassHeader`, blurred), **a scroll view by default** with the content between the page's sides and margins, the top padding under the header (`firstUnderGlassHeader`), the bottom room below, the page's colour behind it all, and an optional bar at the bottom in a `FooterContainerView` (clear). `scrolls: false` is for a screen that brings its own scroll views.
- **The bottom room** (`BottomRoom`, `UI/Layout/BottomRoom.swift`): the content's last line rests **the top padding (12, `Theme.Spacing.top`) above the highest of** the bottom safe edge (the home indicator's area; nothing on a phone with a home button), the tab bar's row, the pinned footer while it shows, and the accessories lifted above them. The root (`ContentView`) works it out from heights above the bottom safe edge, from the bar's own sizes (its row's top 56; Cancel and Save 12 over the bar's 62-point region plus their measured height; the lifted accessories' reach over the row, from the row's layout, `TabBarRow(onLifted:)`), never from where they stand on screen (2026-12-13: read from the screen, the room followed the bar frame by frame through a turn and the app hung turning back upright, in a probe), and tells every page (`EnvironmentValues.bottomRoom`); each page's scroll view adds at its end only what the system does not already keep clear (`bottomRoom()`, `BottomRoom.margin(room:scrollSafeBottom:padding:)`). It follows the footer coming and going; it is a margin at the list's end, so where a list stands does not move. **A lifted accessory counts by its resting place, shown or not**, so "Now" appearing as the list moves never moves the list's end (as the header's inset counts its resting height). Until 2026-12-13: 24 under the Issues pages' last card, a fixed 80 under the Widget tab's (`Theme.Spacing.clearOfTabBar`, removed), and nothing at the Trains list's end. Tests: `BottomRoomTests`.
- **Where it is used:** the three tabs (`FullScreenView(scrolls: false)` around their pagers; each page's scroll view takes `underGlassHeader` and `bottomRoom()`), and the Trains tab with no schedule yet (`FullScreenView` with its scroll view: the title as the header). **What does not use it, and why:** the Trains lists, the Issues pages and the Widget shapes keep their own scroll views inside their pagers (a page each, and the Trains list is windowed), with the same insets; the loading screen draws over everything and does not scroll; sheets and popups are cards with their own container (`AppSheet`, `glassHeaderInContainer`).
- Measured in a probe (iPhone 17 Pro, 402 × 874, home indicator 34; `/tmp/pathglance-shots/v25/C-log.txt`): the Issues and Widget pages' bottom inset is 102 with the tab bar alone (34 + 56 + 12) and 174 with Cancel and Save (34 + 62 + 12 + 54 + 12), the same in light and dark and in the first pass after launch; pictures `C-*`. Not on a phone.

### Content width

`ContentWidth` (`DesignSystem/UI/Layout/ContentWidth.swift`; decided 2026-12-13, the owner: "FooterView's 1 button should fill the entire width of the screen (on portrait) and on landscape it try to but have a max width (how is the sheet determining how wide it can be? …) Minimum is the tabbar's width + if theres leading and trailing rounded accessory buttons… Maybe this logic can also be used elsewhere so extract it out").

- **The width** is the page between its sides ([PageSides](#a-pages-sides-follow-the-sensor-housing-2026-12-12)) and its margins, at most `cap`, and at least `floor` where the page has room for it: `min(room, max(cap, floor))`. **Where:** centred on the screen, moved only as far as it must to stay inside the sides and margins (`minX`).
- **The cap is the app's sheet width, 560** (`Theme.Size.readableWidth`, which `AppSheet`'s card also takes). What iOS does was measured on 2026-12-13 in the simulator (402 × 874): a system `.pageSheet` or `.formSheet` is 402 wide upright and **the whole 874 × 402 on its side** (iOS shows it full screen in compact height), and the readable content guide is 370 upright and 710 to 718 on its side, the safe area less the margins. So iOS has no narrower width to borrow on a phone on its side; the app's own sheet cap is the one in use. Apple's Sheets page could not be read by the tools here.
- **The floor for a footer** is the tab bar's row with a round accessory at each side: 250 + 2 × (54 + 8) = 374.
- **Used by:** the pinned footer. **Where it should apply next** (not built): the popup card (420 today, its own number), the Settings sheet's and the Widget tab's cards on a phone on its side (they run the page's whole width), a lone `WideButton` on a full screen, an empty state's button.
- **Rules tested:** `ContentWidthTests`.

### Pinned footer

`PinnedFooter.swift`, `PinnedFooterRules.swift` (`DesignSystem/UI/Footer/`; 2026-12-11). One piece for whatever a tab pins over its bottom edge: today the Widget tab's Cancel and Save and the Trains tab's (the station picked by hand). It replaced the Widget tab's own bar (`LookSaveBar`, `SaveCancelButtons`, `CountEditBar`), so both tabs use the same piece.

- **One page at a time on a phone held sideways** (2026-12-12): the three tabs' sideways pagers are clipped at their left and right edges only (`View.clippedSideways()`), so the page beside the one showing never shows in the screen's side insets while lists still run on under the header and the tab bar.
- **The three tab pagers page as the system pages, upright and on their side** (decided 2026-12-13, the owner: "In landscape, can we also make the horizontal scroll not smooth slow down like how it does when on portrait mode"): `.scrollTargetBehavior(.paging)`. Each page is exactly the scroll view's width (measured: 402 of 402 upright, 874 of 874 on its side, content three pages wide, no inset), so a step is a page; tab taps rest at 0, 874 and 1,748. From 2026-12-12 they were aligned (`.viewAligned(limitBehavior: .always)`), because `.paging` then stepped by a width that was not a page's (the page was then narrower than the scroll view); aligned, a swipe coasted to its page at the scroll view's normal pace, which over 874 points on its side read as a slow, smooth glide where upright 402 points seemed to snap. **Not verified by touch**: a finger's swipe cannot be made in the simulator from here.
- **A page says what its footer is**: `.pinnedFooter(id:isShown:buttons:)`, the built-in form, with one or more `PinnedFooterButton`s (`.cancel(id:…)`, `.save(id:…)`, or any title, symbol and role), or `.pinnedFooter(id:isShown:token:content:)` with any view. A page that is not the tab showing says it has none.
- **What lies over what** (decided 2026-12-13, the owner: "the footerview of a FullScreen View like TabViews … should not be on top of any sheet … I actually prefer the tabbar on top of a sheet … which is the default I want for FolledoUI but can be toggled off"; `ScreenLayers`): from the bottom up, the page; the page's footer; sheets and popups; the tab bar and its [accessories](#tab-bar-accessories) (which hide while a sheet is up). So a sheet or popup opened on a tab covers that tab's Cancel and Save, and the tab bar stays over the sheet, in reach. `ScreenLayers.barUnderSheets` puts the bar under the sheets instead: then, since a sheet covers it, it is not shown or touched while one is up. PathGlance takes the default (`Theme.Layers.screen`). Until 2026-12-13 the root drew every tab's footer over all of the tabs, so the Widget tab's Cancel and Save stood over the Settings sheet.
- **The page draws its own footer; the root hears of it** (2026-12-13): `.pinnedFooter` draws the footer over the page's bottom edge, so it must come before the page's own `.appSheet`s; the root (`ContentView`: `onPinnedFooterChange`, `pinnedFooterArea`, `pinnedFooterBar` on the bottom bar) tells the pages whether a keyboard is up, hears where the footer stands (for the accessories that rise over it, `pinnedFooterArea(_:isKeyboardUp:onFrame:)`), and draws the footer in the bar's place while a keyboard is up. Every tab's footer stands in the same place:
	- **keyboard down:** over the bottom of the page, 12 above the tab bar, sliding up from the bar and fading (`Theme.Motion.sheet`, 0.3 s; nothing moves under Reduce Motion);
	- **keyboard up** (a count being typed): in the tab bar's own place, riding on the keypad; the tab bar's room stays, empty, so the bottom edge keeps one height: the bar itself is taken out (decided 2026-12-24; until then it stayed there transparent and hidden from VoiceOver, and its buttons were still in the accessibility tree) and drawn again when the keypad goes. With nothing to show the place is empty and a touch there is the page's. It fades in and out (`Theme.Motion.mark`). Where it stands is reported (`onFrame`), so the field that watches touches elsewhere knows a touch on it is not elsewhere. `PinnedFooterRules.place`.
- **The buttons:** their word only, no symbol (decided 2026-12-13, the owner: "remove the cancel and save button's icon and just keep the text"; until then a turn-back arrow and a tick), `headline`, each 40 high (`Theme.Size.footerButton`), glass capsules, the confirming one filled with the tint. **Together they fill the footer's width**, 8 apart, sharing it equally: one button alone takes all of it. **The width is [content width](#content-width)** (`ContentWidth.footer`): upright, all of the page less its 16-point margins (370 on a 402-point phone, 408 on 440); on its side, at most 560 and never under 374 (the pill and a round button with its gap at each side), centred on the screen like the tab bar (157 to 717 on an 874-point phone). Over the keypad the same. No strip and no background behind them: the page shows between and around them, as UsualSpots' pinned footers do (`uiPinnedBarBottom`, `UI.Stack.buttonPair`, `UI.Sheet.footerTransition`). UsualSpots has no footer that belongs to a tab or moves over the keyboard; that part is new here and marked `TODO: iOS-65` with three ways the package could own it.
- **Identifiers:** a button's `id` (`cancelLook`, `saveLook`, `cancelStation`, `saveStation`); over the keypad a button may answer to another (`countCancel`, `countSave`), as the Widget tab's did before.
- **A tab bar accessory that does not fit the bar's row stands above the footer** ([Tab bar accessories](#tab-bar-accessories)); one in the row stays in the row.
- **Rules tested:** `PinnedFooterRulesTests` (where it stands, the frame told to the root, the built-in pair, what makes two footers the same), `StationPickTests`, `StationDraftModelTests`, `CountEditSessionTests`.

### Count row and its edit bar

*(Since 2026-12-11 the bar is the [pinned footer](#pinned-footer): what this section says of `CountEditBar`, `LookSaveBar` and `SaveCancelButtons` is how it was until then; where they stood and how they looked is unchanged.)*

**Purpose.** `CountRow` sets a small whole number, from 1 to a most, two ways: a stepper, and beside it a field to type into, as the system's Print sheet sets copies. The Widget tab's "Number of trains to show" and "Number of lines to show" are these.

**Anatomy.** The name (and optionally a note under it, `footnote`, `secondary`) at the left, taking what room is left. At the right, 8 apart: the **field**, then the **stepper**. 6 above and below, a hairline under the row. Nothing in it is tinted.

- **The field** is an outline (1 point, `separator`, corners 8) at least 32 wide and as high as the stepper, holding the number centered in the `body` font with monospaced digits. It is sized for the largest number, so nothing moves as the value changes. It takes touches 6 further out at each side, 44 in all.
- **The stepper** is **iOS**'s own: a capsule with − and + halves, 94 wide; the half that would leave the range is dimmed.
- **The name keeps one line** at the default text size on a 402-point phone: the field, the stepper and the two gaps leave it 196 points of a card's 338, and "Number of trains to show" is 192.

**Saved and shown.** The row writes its count as it is typed or stepped (since 2026-12-11), so whatever draws from it (on the Widget tab, the preset's preview) shows the new number at once. It is also handed `saved`, the number the screen last saved for it: an erased field goes back to that. Whether there is something to save is the screen's to say; the row does not know.

**The stepper.** − and + move the count by one, within 1 to the most. If the field is open it shows the new number.

**Typing.**

1. **A tap on the field** opens a numbers-only keypad. The field shows the row's number with the caret after it, wherever the finger landed (decided 2026-12-24: a tap on the left of a single digit put the caret in front, and a delete there did nothing); the first digit typed takes the place of the whole number (as if it had been selected), and later digits go where the caret is. Deleting deletes.
2. **Only digits get in**, whatever is typed, pasted or dictated: letters, spaces, signs and a decimal point are dropped, digits of other scripts become 0 to 9, and anything past three digits is cut (`CountEntry.digits`, `maxDigits`). Something with no digit in it at all changes nothing; it does not even clear what it was pasted over.
3. **Each change is put right as it is made** (`CountEntry.typed`); only the field changes:

	| Typed | Field then reads | With a warning tap |
	|---|---|---|
	| A number from 1 to the most | That number | No |
	| A number over the most (most 8: "9", "12", "999") | The most ("8"); the next digit takes its place, as the first one does (decided 2026-12-24: the owner's sequence 9, then 2, reads 2; until then the 2 joined the 8 and read 8 again, `CountEntry.isFresh(after:wasFresh:)`) | Yes |
	| Something that would leave zero ("0", "00") | What it held before: the change is refused | Yes |
	| A zero in front of a digit ("05") | The digit ("5") | No |
	| Everything deleted | Empty, until typing ends | No |

4. **The keypad goes** by Save, by Cancel, or by **a touch anywhere else**, **another tab** or **another count's field**. The count keeps what was typed. A field left empty shows the saved number: an erased field is the saved number (`CountEntry.count(after:saved:)`).

**A touch anywhere else** puts the keypad away and then does what it would have done anyway: a tap taps, a scroll scrolls. Nothing lies over the screen to catch it. While the keypad is up the field watches every touch on the window without taking any (`OutsideTouch`): a touch that travels more than 10 points is a scroll or a swipe, and the keypad goes as it starts; a touch that lifts where it landed is a tap, and the keypad goes as it lifts. A touch on the field itself, or on the edit bar while it shows, is not "elsewhere". A second finger is not followed.

**Cancel and Save** belong to the screen, and a screen has one pair: its [pinned footer](#pinned-footer). They show exactly while the page says its footer is shown (`pinnedFooter(id:isShown:buttons:)`). On the Widget tab that is while what is viewed differs from what the widget has saved.

- **With the keypad up** (`pinnedFooterBar`, place `overKeyboard`): the tab bar gives up its place (its room stays, empty, so the bottom edge keeps one height; the bar is out of the hierarchy, 2026-12-24) and the bar's room rides up on the keypad. The pair stands in it, centered; while there is nothing to save the room is empty and a touch there is the page's. They fade in and out in 0.25 s.
- **With the keypad down** (`pinnedFooterArea`, place `aboveBar`): the same pair floats over the bottom of the page, 12 above the tab bar, sliding up from the bottom edge.

**The pair** (`PinnedFooterButton.cancel`, `.save`). Side by side, 8 apart, each 40 high, sharing the footer's width: "Cancel" (a quiet glass button) and "Save" (the prominent, brand-filled one), both `headline`, words only since 2026-12-13 (until then with `arrow.uturn.backward` and `checkmark`).

**Accessibility.** The row is a container with the number as its value and the row's id as its identifier; the field is labelled with the row's name and is `<id>-field`. The row's value is the count as it stands, saved or not. Over the keypad: Cancel is labelled "Cancel changes", `countCancel`; Save is `countSave`. Under the page: "Cancel changes", `cancelLook`, `saveLook`.

**Rules tested.** `CountEntryTests.swift`, suite "A typed count": `onlyDigitsGetIn` ("a1b2" is "12", "-3" is "3", "2.5" is "25", "٣" and "３" are "3", "½" and "²" are nothing), `aPasteWithNoDigitInItChangesNothing`, `aNumberOverTheMostBecomesTheMostAndSaysSo`, `anEmptyFieldWaitsUntilTypingEnds`, `zeroIsRefusedAtOnceAndTheFieldGoesBackToWhatItHeld`, `aZeroInFrontOfADigitIsDroppedAndAZeroAfterOneIsPartOfTheNumber`, `theRowAlwaysReadsItsNumber`. Suite "A typed count is the count at once" (`TypedCountTests`): `theOwnersSequenceAgainstTheSavedNumber` (saved 8: erase, 9, 2, 4, 8, a refused zero, erase, with the count at each step), `anErasedFieldGoesBackToASavedNumberHeldToTheRange`. Suite "A touch elsewhere while typing": `aTapPutsTheKeypadAwayAsItLifts`, `aTouchThatTravelsIsASwipeAndPutsItAwayOnce`, `aTouchOnTheFieldOrOnTheBarIsNotElsewhere`, `aSecondFingerIsNotFollowed`. `CountEditSessionTests`: `theFieldReadsWhatIsTypedWhileItHoldsTheKeypadAndTheCountOtherwise`, `theStepperMovesTheFieldOnlyWhileItHoldsTheKeypad`; `CountEditSessionTests`: `theScreensSaveOrCancelPutsTheKeypadAway`, `anotherFieldTakesTheKeypad`; `PinnedFooterRulesTests`. `DesignSystemRulesTests.swift`, suite "Typing a count: what the keyboard proposes": `theFirstDigitIntoAFieldJustOpenedReplacesTheNumber` ("3" then "5" is "5", then "35").

### Other rows

| Row | Anatomy | Behaviour |
|---|---|---|
| `DetailRow` | The title and, 2 under it, what it is set to or what a tap will do (`footnote`, `secondary`); at the end a symbol (`footnote` semibold, `tertiary`): `chevron.right` by default, another when the row does something else, none when it has nothing to do. 11 above and below. | The whole row acts. A fact that would be a line of text on its own goes on the second line instead. |
| `OpenRow` | The title; at the end the current value (`secondary`, one line) and `chevron.right` | Opens a sheet or popup |
| `LinkRow` | A coloured symbol (`title3`, in a 28-wide column), 12, the title; at the end `arrow.up.right` when it leaves the app, `chevron.right` when it does not. 11 above and below. | Leaves the sheet for mail, a web page, the share sheet |
| `ToggleRow` | The title; at the end **iOS**'s switch, which takes no touches itself | The whole row toggles it. One element: the title, value "On" or "Off", a button. |
| `StationBadge` | A circle 44 across filled with brand, the station's code in white bold rounded letters | Label: the station's name |
| `StatusDot` | A dot 8 across in a colour, or 18 across with a character inside ("!", white, 12-point heavy rounded) | Not a control. Its label says what it means ("Live", "Live, running late", "Counted on the Issues badge"). |
| `Shake` | Not a row: an effect. The view swings 5 points each way, three times there and back, in 0.4 s. | For "that cannot be done", with the error haptic. Used when a column of the train list cannot be hidden. |

### Label divider, split rail and split ring

`LabelDivider`, `SplitRail`, `SplitRing`, `RailColumn`, `Color(hex:)` (`DesignSystem/UI/Rows/LineMarks.swift`). They take colours and words and name nothing of the app. (2026-12-11)

- **`LabelDivider`**: a few words between two capsule lines across the width it is given, 8 points between words and lines, each line at least 16 long. Parameters: the words, their font (semibold footnote) and style (secondary), the colour of the line before and of the line after (the separator colour), and the lines' thickness (1). Used for the train list's `dayDivider` (bold subheadline; words and lines both in the primary label colour, or both in the brand colour for today, 2026-12-14) and `trainDivider` (primary words, lines 2 thick in the line colours).
- **`SplitRail`**: an upright rail of a given width, in one colour or in several side by side, sharing the width equally.
- **`SplitRing`**: a ring in one colour, or with its left half in the first colour and its right half in the last; `fill` is what shows inside it.
- **`RailColumn`** (2026-12-14): a rail down a column of equal rows with a mark in the middle of each, as one `Canvas`. Each row (`RailColumn.Stop`) has the colours from its top to its middle and from its middle to its bottom, either left out to start or stop the rail there, a mark (`.ring(colors, diameter, lineWidth)` or `.dot(color, diameter, border)`, cut out of the `cutout` colour) and an opacity. Widths as `SplitRail`: 3 for one colour, 4 split. The Trains Timeline look draws one per block of 20 rows; a stack of shapes per row made it lag.
- Not in UsualSpots' design system, which has only the plain hairline (`DividerBaseView`); looked 2026-12-11.

## Tags

**Purpose.** A `Tag` is a small rounded label: why something is shown, which line, whether it is still open.

**Anatomy.** A capsule with 9 at the sides and 4 above and below, holding, 5 apart: optionally a dot 8 across in a colour (a line's colour), optionally a symbol (`caption2` semibold, in the tag's colour), and the text (`caption` semibold, one line).

**Two looks.** Quiet (the default): text in `primary` on `tertiarySystemFill`. Strong: text in the tag's colour on that colour at 16% ("Your station" and "You" in brand, "Still open" in orange).

**Accessibility.** One element reading its text.

### Tag flow

`TagFlow` lays tags out in rows, 6 apart both ways, starting a new row when the next tag does not fit (`TagFlowMath`):

1. Take the tags in order. A tag with no size takes no place.
2. A tag joins the current row when the row's width + 6 + the tag's width is no more than the width given (exactly fitting fits). Otherwise it starts a new row. A tag wider than the whole width has a row to itself.
3. A row is as high as its tallest tag. The flow is as high as its rows plus 6 between each two, and as wide as the width given (or, when none is given, as its widest row).
4. Tags are placed from the top left corner, each row's tags at the row's top edge.

**Worked example** (`DesignSystemRulesTests.swift`, suite "Tags in rows"): four tags 80 × 20, 60 × 24, 100 × 20 and 40 × 20 in a width of 200 make two rows, [1, 2] and [3, 4], each 146 wide, 24 and 20 high; the flow is 200 × 50. Placed in a box whose corner is at (16, 100) they start at (16, 100), (102, 100), (16, 130) and (122, 130). In a width of 146 the rows are the same; in 145 every tag has its own row. With no width given all four are on one row, 298 × 24.
