# Shared UI

> **Code:** `PathGlance/DesignSystem/`: `Tokens/Theme.swift`, `UI/Header/HeaderFade.swift`, `UI/Sheet/AppSheet.swift`, `UI/Popover/PopoverMenu.swift`, `UI/Popover/StationMenu.swift`, `UI/Alert/Guide.swift`, `UI/Rows/Rows.swift`

This is the overview: the rules and why they are so. Two docs go deeper and are what a port is built from: **[Design tokens](tokens.md)** (every colour, text style, spacing, radius, duration, haptic and symbol, as tables) and **[Components](components.md)** (each shared part: anatomy with sizes, states, interactions, accessibility, motion, tested rules).

## Summary

- One sheet (`appSheet`), one popover menu (`PopoverMenu`), one guide popup (`Guide`), one set of rows. Screens are built from these, never their own.
- Explanations go in a press-and-hold popover, not in a footer under the row.
- A row is tappable across its whole width; a chevron always points right.
- A lone check box in a guide or beside a section title is square; checks and radios in a list of choices are round.
- A drag handle sits at the end of its row, as a list's reorder handle does; the check or radio leads. (2026-11-30)
- A button that explains itself on a hold is a `HoldSafeButton`, never a plain `Button`: a plain one takes the lift that ends the hold as a tap and does its action too. (2026-11-30)
- Radios and ticks never share a section. A row that only applies while another is chosen sits directly under it, set in by 34 points; it is not greyed out, and since 2026-12-03 it is always listed and says in a note when it waits for the other choice (until then it slid in and out). Where a label would be unclear it starts with a verb ("Show the station from"). (2026-11-30, 2026-12-03)
- Sections and rows that every widget type shares come first and in the same order; ones only some types have come after. (the owner, 2026-12-02)
- An explanation can sit inside another (a legend entry in the legend). One hold reaches both; the inner one says it took the hold and the outer, which waits 0.08 s before opening, stands down (`HoldMark.innerHeldAt`). (2026-12-02, mended 2026-12-03)
- A header lets what scrolls show through it, through a fade of our own that blurs more the higher it goes: see [Glass headers](#glass-headers). Every pinned header does, a sheet's too. (2026-12-02; our own fade 2026-12-03; sheets 2026-12-12)
- With a phone on its side, content begins a margin inside the sensor housing's inset and ends a margin from the screen's other edge; cards are inside that too. A strip that scrolls sideways is drawn edge to edge and rests inside it; a header's own row keeps both insets. [Components](components.md#a-pages-sides-follow-the-sensor-housing-2026-12-12) (2026-12-12)
- An animation lasts 0.25 to 0.5 seconds by how much changes, and there is none under Reduce Motion: see [Motion](#motion). (2026-12-03)
- Buttons at the bottom of a popup fill its width.
- The app's blue is PATH's logo blue, set once.

## Colour

- **Brand:** `#0095D3` in dark mode, the blue of PATH's logo (read from the logo file on Wikimedia Commons; no official Port Authority spec was found). `#0080B8` in light mode, a little darker so small blue text stays readable on white. (decided 2026-11-23)
- **Where it is set:** the `AccentColor` asset (`PathGlance/Assets.xcassets`), named as the target's global accent colour, and `.tint(Theme.Colors.brand)` at the app root (`MyApp`). Use `.tint` where the system tint is meant and `Theme.Colors.brand` where a colour must be named. Never `.blue`. (decided 2026-11-23)
- **Exception:** a third party's own colour (PayPal's blue in Support the app).
- The lock screen widget has no colour code; the lock screen draws it in one tone.
- Every other colour is a system one, used for one meaning each (green live and on time, yellow late, orange needs a look, red wrong or destructive, the grouped backgrounds for pages and cards). The full table, with light and dark values, is in [Design tokens](tokens.md#colours).

## Measurements

`Theme` holds the app's one set of numbers: `Spacing` (the one top padding `top` 12 and its shares `headerTop` 12 and `underHeader` 14; xs 4, sm 8, md 12, lg 16, xl 24, `contentSide` 16, `row` 11, and the small named paddings), `Radius` (card 22, sheet 28, banner 14), `Size` (tabBar 54, roundButton 32, dot 8), `Motion` (see [Motion](#motion)). Screens use these names, never their own numbers. `.card()` is the grouped surface rows sit on. The tables, with where each is used, the type scale and the app's own text size: [Design tokens](tokens.md).

## Motion

How long a change takes depends on how much changes (the owner, 2026-12-03): **0.25 s for one row or one mark, longer for several rows, up to 0.5 s for a whole section opening or closing.** Every duration is in `Theme.Motion`; no screen writes its own.

| Name | Seconds | Used for |
|---|---|---|
| `mark` | 0.25 | a tick or radio filling in, a tab's underline moving, the preset strip's dots, the back-to-top button fading with Reduce Motion |
| `row` | 0.25 | one row moving (a line being dragged in Lines preferred, a count row brought into view while it is typed into), and any change to a widget's look that did not ask for longer |
| `rows(n)` | 0.25 + 0.05 for each row after the first, at most 0.5 (`duration(changes:)`) | a control that moves a known number of rows. One use is left: Move up and Move down in Lines preferred, two rows, 0.30. The Widget tab's controls that used it (the units' two styles, clock times or minutes, Round's own font or size) no longer move rows, since dependent rows are always listed (2026-12-03) |
| `several` | 0.35 | several rows, number not known: hiding or showing a column of the train list, the legend closing, an archive entry opening, the station title giving way to the date |
| `section` | 0.5 | a `FoldCard` or Muted issues opening or closing; a whole look changing (choosing a preset, Cancel, Restore preset) |
| `sheet` | 0.3 | a sheet rising or closing, Save and Cancel coming into view |
| `content` | 0.35 | content swapped in place: the next train's stops, a banner, the Issues tab's two views, Live |
| `page` | 0.35 | a sideways turn after a tap on a tab; the strip scrolling to a tapped card |
| `scroll` | 0.45 | a list carried to another place: back to now, back to the top |
| `shake` | 0.4 | the shake of a column that cannot be hidden |

- On the Widget tab a change to a look moves rows in 0.25 s unless the control that made it asked for longer (`transaction(value:)` on the page; before, every change took the one 0.25 s whatever it moved).
- **Reduce Motion:** none of these run. Changes made in code go through `withMotion`, which is `withAnimation` unless Reduce Motion is on; animation modifiers check the environment. Until 2026-12-03 only the Widget tab's rows, the marks and the previews checked. Cancel and Save fading in over the keypad check it too since the pinned footer (2026-12-11).
- Each name's curve (ease out, ease in and out, or one of two springs) and every place it is used: [Design tokens](tokens.md#motion).
- The previews' own timings (`PreviewMotion`) take `Theme.Motion.shortest`, slowed by `-motionScale` in debug builds.
- **In a widget preview a word that comes or goes makes the rest of its line slide** (Rectangle and Inline, 2026-12-04), in that same 0.25 s: see [Widget](../app/widget.md#how-a-change-is-shown-in-the-preview).

## Sheet

`appSheet(item:title:subtitle:accessory:…)` presents over one tab's screen and nothing else: it runs on underneath the tab bar, which stays in view and in reach.

- **Styles** (`AppSheetStyle`): from the bottom edge at about half height (56% of the height shows; pull up for full, pull down to close), or `.popup`, a small card in the middle for one quick choice (a date, a guide). A phone on its side has no half height.
- **The numbers** (where it rests, how a drag and a flick are resolved, the card's sizes) are `SheetMetrics`, `SheetRest` and `SheetDragTracker`, plain and unit-tested: [Components](components.md#sheet).
- **Accessibility:** a sheet hides the screen under it from VoiceOver. A popup does not: its card is modal, which is enough, and hiding the screen a second time over a sheet that had already hidden its own left controls with the whole screen as their frame. (2026-11-27)
- **Dragging** works the way a system sheet does, with one gesture: the content's own scroll drag (`SheetScrollBridge`). The content scrolls at either height; a pull down from its top lowers or closes the sheet, a push up from its end raises a half-height sheet to full. A drag never also taps what it started on.
- **Closing:** the X, tapping the dimmed area, VoiceOver's escape gesture. Closing closes that sheet and nothing under it.
- **One over another:** a sheet that opens from inside another is a second `appSheet` with its own state, applied after the first so it lies on top. Never one sheet whose item is swapped: closing it would take the first with it, which is what the Issues archive did until 2026-11-29. The one underneath is told with `isCovered`: it stops hiding the screen (the one on top does that; twice breaks frames) and stops being modal, so VoiceOver stays in the top sheet. Its card is not hidden: switching that on and off stretched its X's accessibility frame across the whole header, and hiding from outside does not reach a sheet's card anyway. So a UI test still finds the lower sheet's controls.
- **Header:** grabber, title, optional subtitle saying what the sheet is for, optional accessory beside the X. It is glass: what scrolls in the sheet passes under it ([Glass headers](#glass-headers)).

## Glass headers

Nothing that stays put while content scrolls has a solid block behind it: the content goes up under it and can still be made out. (decided 2026-12-02; before, the Widget and Issues titles and tabs were a block above the pages, and the Trains rows faded into the page's color under the column names)

- **What to draw, number by number** (each blur layer's ramp, the tint's stops, the fade's height, the Reduce Transparency fallback) is in [Components](components.md#header-fade); this section is the reasons and the history.
- **Two effects, one switch** (`HeaderEffect`, 2026-12-13; the owner: "add a settings to let me test both HeaderFade and Apple's built in", "default FolledoUI to use Apple's solution then my custom solution if needed"). `.system` is Apple's soft scroll edge effect, drawn as UsualSpots draws it: `scrollEdgeEffectStyle(.soft, for: .top)` with the header's room and the page's bar in a `safeAreaBar(edge: .top)`, and in a sheet or popup the header itself in that bar. `.custom` is our own fade, below. FolledoUI's default is `.system` in both the header and the footer container, with `.custom` as a parameter (**decided by the owner 2026-12-13**: "make sure FolledoUI has this HeaderView and FooterView that uses Apple's blur view by default but can use this custom BlurView"); **PathGlance's default stays `.custom`** (`Theme.Header.effect`; decided 2026-12-14, the owner now prefers our header view and `HeaderFade` over Apple's built-in for PathGlance), and Settings' "Header" card, which switches, **stays visible to everyone** (decided 2026-12-14; [Settings](../app/settings.md#header)). The custom fade is drawn to Apple's measure at 0.20 (below); its softness is a theme value, 0.15 by default, 25% less blurry than Apple's (decided 2026-12-15), and a rider can move it with the slider in Settings › Header (back on 2026-12-15). Every scroll view under a glass header has the same modifiers whichever is chosen (`.scrollEdgeEffectStyle(.soft)`, `.scrollEdgeEffectHidden` unless `.system`, a `safeAreaBar`), so a switch keeps each list where it stands; the two never stack. Where the system's fails and why the custom fade exists: [FolledoUI handoff](folledoui-handoff.md#why-headerfade-exists). In short: the system draws only under a bar holding controls, so over the Issues pager (no pinned controls) it draws nothing, and it covers a bar's whole resting height, so it cannot follow the Trains banners leaving on a phone's side.
- <a id="apples-and-custom-side-by-side"></a>**Apple's and Custom, side by side** (2026-12-15; first 2026-12-14). The Trains tab at rest, the rows before the next train under the header, in the simulator (iPhone 17 Pro, 402 points), Custom at its default softness, 0.15; the pictures are in [`visuals/header-effects-2026-12-15/`](../visuals/header-effects-2026-12-15/README.md) (those of 2026-12-14, at 0.20 and with no tail, in [`visuals/header-effects-2026-12-14/`](../visuals/header-effects-2026-12-14/README.md)).

	| | Apple's (`.system`) | Custom (`.custom`, PathGlance's default) |
	|---|---|---|
	| Light | ![Apple's, light](../visuals/header-effects-2026-12-15/trains-header-system-light.png) | ![Custom, light](../visuals/header-effects-2026-12-15/trains-header-custom-light.png) |
	| Dark | ![Apple's, dark](../visuals/header-effects-2026-12-15/trains-header-system-dark.png) | ![Custom, dark](../visuals/header-effects-2026-12-15/trains-header-custom-dark.png) |

	- **Apple's** blurs and dims the rows under the whole header evenly down to the bar's lower edge; the rows read as shapes only. Under the pinned edge it keeps dimming lightly, with no blur, for about 42 points, so the first row at rest is a little dimmed. It has no strength to set.
	- **Custom is drawn to Apple's measure, 25% less blurry** (decided 2026-12-14, the owner: ours was "too solid at the very top compared with Apple's"; 2026-12-15, the owner: "Custom's default is 25% less blurry than Apple's everywhere"): the same dimming at every height above the bar, coming in quickly from below (`HeaderFadeStyle.standard`), and its stacked blurs three quarters of their strength at Apple's look, 0.20, at every height (`HeaderBlur.packageDefault` 0.15). A rider can move it in [Settings › Header](../app/settings.md#header).
	- **Custom copies Apple's dimming tail** (decided 2026-12-15, the owner: "Copy Apple's dimming tail … the 2026-12-13 rule 'stops 10.5 pt below' is replaced"): under the pinned edge it keeps dimming, with no blur, for 42 points (`tailReach`), from its own dimming at the edge thinning as `(1 − d / 42)^1.8` (`tailPower`). Content at rest still starts 18 under the edge; the tail lies over it, as Apple's does. Until 2026-12-15 the fade ended 10.5 under the edge and content at rest was untouched.
	- **Measured** on 2026-12-15 as on 2026-12-14: each picture against the same rows drawn with no fade at all (a temporary build, never committed), taken within a minute of each other. **Under the pinned edge**, the page's colour laid over the list card's white (light) or dark grey (dark), in levels of 255, averaged across the card between the columns:

		| Under the pinned edge | Apple's, light | Custom, light | Apple's, dark | Custom, dark |
		|---|---|---|---|---|
		| 2 points | 5.5 | 4.2 | 10.5 | 10.3 |
		| 6 | 3.9 | 3.5 | 9.3 | 8.6 |
		| 10 | 2.8 | 2.7 | 7.3 | 7.0 |
		| 16 | 2.0 | 1.9 | 5.0 | 5.0 |
		| 20 | 1.5 | 1.5 | 3.3 | 4.0 |
		| 30 | 0.5 | 0.5 | 1.0 | 1.0 |
		| 40 | 0.15 | 0.16 | 0 | 0 |

		From 4 points under the edge down, Custom is within 0.4 of a level of Apple's in light and within 0.9 in dark; at the edge itself 1.3 lighter in light. **The first row at rest** (23 points under the edge) keeps 0.88 (light) and 0.86 (dark) of its ink, where Apple's keeps 0.89 and 0.88; until 2026-12-15 Custom kept 1.00. **Above the bar** the two dim alike (the rows keep 0.05 to 0.09 of their ink in both). **The blur alone** (the dimming taken out in a temporary build): fitted to a Gaussian, 1.2 points at 0.15 where 0.20 gives 1.4, 1.0 at 0.10, 1.7 at 0.30; the stacked blurs' strengths are exactly 75% of 0.20's (unit-tested), and the fit keeps a floor of about 0.6 points even at 0.05, so the drawn blur is 75 to 86% of Apple's look by this measure. The 2026-12-14 numbers (Apple's look matched above the bar at 0.20) are in [the 2026-12-14 pictures' page](../visuals/header-effects-2026-12-14/README.md). Simulator only, iPhone 17 Pro; not on a phone.
	- In both, the day's heading two rows above the next train shows faintly behind the status bar, as known since 2026-12-03 ([Trains](../app/trains.md)).
	- Which pieces draw it: `HeaderContainerView` lays the header over the pages, `underGlassHeader` insets each page and pins its bar, `BlurView` draws the one blur (`BlurSetting`): Apple's as the scroll view's own soft edge (`blurEdgeEffect`), Custom as `HeaderFade`; `FooterContainerView` draws the same blur upside down behind the tab bar, off by default. Each has a doc comment with when to use it and when not. Not on a phone.
- **Our own fade** (the owner, 2026-12-03: "we'll make our own"). The system's soft scroll edge effect, used from 2026-12-02 to 2026-12-03, cannot be tuned; on the owner's phone it left the Issues tabs unblurred, with the rows readable behind them, and blurred too little behind the Widget tab's dots. A hidden do-nothing button in each bar made it draw then; that is not rebuilt.
- **One layer**, from the very top of the screen, status bar included, to 42 points below the last pinned thing: the blurs end three quarters of the vertical padding (10.5 of 14 points) below it and a light dimming runs on to 42, Apple's dimming tail (2026-12-15; until then the whole fade ended at 10.5). Never a block, no seam. **Its shape is the owner's of 2026-12-11**: fully on over the top two thirds of the header's whole height, and a long ramp to nothing over the bottom third and the 10.5 points under it, in place of the 24-point band of 2026-12-03, which the owner found too small ("I want it to be like a gradient"). Content at rest starts one whole padding under the header and is not blurred.
- **One vertical padding for every tab**, `Theme.Spacing.underHeader` (14): between a header, a pinned bar or the tab bar and the first content. The fade is measured from it: it ends three quarters of it under the pinned edge, and the first content starts half of it clear of that, 18 under the edge (decided 2026-12-13, [Components](components.md#the-numbers)).
- **One room under every page's content** (2026-12-13): the top padding above whatever is highest at the bottom, the home indicator, the tab bar, Cancel and Save, or an accessory lifted above them (`BottomRoom`), applied by the full screen container every tab uses (`FullScreenView`). [Components](components.md#full-screens-and-the-room-under-their-content-2026-12-13).
- **Clear behind the tab bar.** The bar and a tab's pinned footer float over the content, as before the eleventh round; the same fade upside down is an opt-in of the footer container (`footerContainer(blurs: true)`, `FooterContainerView`), which nothing uses. (the owner, 2026-12-11; the containers and their one `BlurView` named 2026-12-13: [Components](components.md#one-blurview-for-the-header-and-footer-containers-2026-12-13))
- **How it is made** (`HeaderFade`, public API only):
	- eight backdrop blurs stacked, each a `UIVisualEffectView` taken part-way into the system's blur and masked by an eased gradient. They begin one after another along the ramp, so the blur grows from barely there at the lower edge to the most where the ramp ends. A stock material masked by a gradient only cross-fades sharp into fully blurred; stacking part-blurs is what makes the blur itself grow.
	- "part-way" is the system's own animation from no effect to its blur (`UIViewPropertyAnimator`), run to a fraction and then **stopped** there. Left paused instead, as it first was, it kept every UI test waiting about two minutes a step: XCTest waits for all animations to end, and a paused one never does. Each blur is set up once, when it first has a size on screen (2026-12-12; until then at every swipe between pages), and never again in place: after a change between light and dark, and on coming back to the front, a fade's blurs are thrown away and made new. Set up again in place they came out as the whole blur some of the time, which was the header the owner saw go "more solid" ([Components](components.md#a-blur-is-never-held-twice-it-is-made-new-2026-12-12)).
	- over the blurs, a gradient of the page's own color on the same curve: nothing at the lower edge, 20% where the ramp ends, 50% at the top; the blur under it is 0.35 of the system's by default and the rider's to set from 0.15 to 0.70 in Settings (45% and 62% for part of 2026-12-11, which read as a solid block).
- **Tuned in one place**, `HeaderFadeStyle`, since 2026-12-11 a file of its own (`UI/Header/HeaderFadeStyle.swift`: every number, and the arithmetic from a header's height and the padding to the fade's height, ramp, blur layers and tint; unit-tested in `HeaderFadeTests`), so `HeaderFade.swift` only draws. `.standard` is used by the Trains and Issues tabs (the tab bar has no fade since 2026-12-11); the Widget tab's pinned strip passes `StripMetrics.fade`, the standard long ramp measured from the strip's dots (`tail` 24), so it ends 10.5 points under them (until 2026-12-11 it was fully on from the dots upward with its whole ramp in the 14 points under them). The numbers are in [Components](components.md#header-fade). The look approved on 2026-12-03 was changed at the owner's request; the new numbers are after three rounds of pictures and are for the owner's eye on a phone.
- **Colour shows through the glass**, and the owner accepts it: the Timeline look's rail shows as a soft yellow column up the header.
- **Known look:** on a black page the part-blurs lift the header's background a little (about `#0b0b0b` at the top against `#000000`), fading out below the pinned part. It has no edge, but it is there at rest.
- **All of it is one file with nothing of the app in it**, `UI/Header/HeaderFade.swift` (SwiftUI and UIKit only; the room under the header, the page's color and the style are parameters), with how to use it at its top, so it can be lifted into a package. (the owner, 2026-12-03)
- **`glassHeader` with `underGlassHeader { bar }`**, on all three tabs: the header is laid over the sideways pager with nothing behind it and its lower edge is measured from the top of the screen; the pages run to the top of the screen; and each page's scroll view is inset by that height and by its own pinned `bar`, with the fade drawn behind both.
	- The fade belongs to each page, not to the screen, because it has to lie over the page's rows and under the page's pinned bar. Side by side the pages' fades meet edge to edge; where two pages pin bars of different heights (the Widget tab's three strips) the fades' lower edges differ only while a page is being turned.
	- Why the header is an overlay: a pager let up under a bar of its own gave its pages neither the bar's inset nor anything to blur (tried three ways on 2026-12-02).
	- The header and the pinned bar take touches as before; the fade takes none (`testHeadersLetContentShowThrough` taps through it).
- **Reduce Transparency:** the header and bar get the page's own color behind them, solid, under either effect (`HeaderEffect.drawing`). Seen in simulator pictures with Reduce Transparency on, 2026-12-13.
- **The Trains tab** has the same header: the station, the date, the line tabs and any banner lie over the lists, and the column names are pinned under them. Two attempts on 2026-12-02 failed because that header grew shorter as the list scrolled (the station gives way to the date) while the lists were inset by its height, so each fed the other until `testHeaderGivesWayToTheDateWhenScrolled` hung. **The header keeps the height it has at rest**: the station still leaves and the date still takes its size, centered in the same room (`TrainsView.top`). The list's card scrolls with its rows, under the fade ([Trains](../app/trains.md#title-from-journal-square)).
- **A part of a header that follows the scrolling never changes the pages' inset** (2026-12-12, `HeaderRoom`): it keeps its resting room and gives what it does not use back to what is drawn (the pinned bar, the fade). The Trains banners, which follow the day scrolled to, are the first such part: [Components](components.md#header-fade), [Trains](../app/trains.md#banners).
- **A sheet's header is glass too** (2026-12-12; `glassHeaderInContainer`), with every other pinned header: the card's scroll view is inset by the header, which lies over it, and the fade is the tabs'. Three ways of letting rows pass under it had been taken back on 2026-12-02 (a `safeAreaBar`, a safe-area inset under an overlaid header, padding inside the content) because a sheet at half height whose content used to fit became scrollable by the header's height; built as an inset of the scroll view that the sheet's drag reads, the room to scroll is what it was (measured). [Components](components.md#sheet)
- **Floating controls** (the tab bar, its accessories the station button and "Now", Save and Cancel) are Liquid Glass buttons, as before.

## Popovers

- **Menu** (`PopoverMenu`): a short list that points at what opened it. The Trains tab's menu of looks is one, behind its round button (2026-12-04). Choices that stay picked are `PopoverRadioRow`s; things that happen once are `PopoverActionRow`s. Sections get a small title only when there is more than one. The station list (`StationMenu`) is one.
- **Info** (`.infoPopover(title, tips…)`): press and hold a row, title or control for what it does: 0.35 s of holding, then 0.08 s, then a medium tap from the phone and the popover. This replaces footer text under rows. (decided 2026-11-23) Timing, nesting, layout and the preview strip: [Components](components.md#explanations-on-a-press-and-hold). The menus' rows and the station list's order: [Popover menu](components.md#popover-menu), [Station menu](components.md#station-menu).
- **The hold works on a row that is a button** (2026-11-30). Until then it did not: a plain long-press waited for the button's own tap to give up, which only happened once the finger moved, so holding a tick or radio row still did nothing. The hold is now recognized alongside the tap (`simultaneousGesture`), as usualspots does, and the lift that ends it is not taken as a tap: the popover marks the hold at once (`HoldMark`) and the row's button (`HoldSafeButton`, which `RadioRow`, `CheckRow`, `DetailRow`, `OpenRow`, `LinkRow` and `RoundButton` are built on) does nothing while it is marked. A plain `Button` given an `infoPopover` is not protected: build it on `HoldSafeButton`.
- **The popover has one width** (288 points) and more room above and below its text than at its sides (2026-12-03). With a range of widths it took its height from the text unwrapped and then wrapped it into less room, so the title and the last line were cut off at the rounded corners.
- **Info with a picture** (`.infoPopover(title, tips:, effect:)`): the same popover with a strip of stand-in lock screen above the tips, showing what the option does to the text: added words green, removed words red and struck through (`EffectPreview`, `TextDiff`). `effect` is worked out when the popover opens. Used by every tick and radio on the Widget tab. (2026-11-30)

## Guides and alerts

A `Guide` explains before an action that matters. Every one is listed in [Welcome note and guides](../app/welcome-and-guides.md); how the popup is laid out and what each button does, in order, is in [Components](components.md#guides).

- **Buttons fill the width** (`WideButton`): one button spans the popup; two in an `HStack` split it evenly. The confirming one is prominent; a destructive one takes the destructive role. Any popup's bottom buttons use it (guides, "Back to now" in the calendar). (decided 2026-11-23)
- **"Don't show this again"** is a square check box (below). A guide with `canBeSilenced: false` has none and always asks.

## Check marks

| Mark | When | Code |
|---|---|---|
| Round radio | one of several | `RadioRow`, `PopoverRadioRow` |
| Round check | any number of several, in a list of choices (lines preferred, muted issues) | `CheckRow` (default `shape: .round`) |
| **Square check** | a check that stands alone in an alert or guide, or beside a section title; onboarding when it exists | `CheckRow(isOn:shape: .square)` |

`CheckShape` holds the two outlines and their symbols (`checkmark.square.fill` / `square`, `checkmark.circle.fill` / `circle`). The square is the same exception usualspots makes for its "Don't show this again" box. (decided 2026-11-23)

## Rows

All in `UI/Rows/Rows.swift`. Each row's anatomy with sizes, its states and what it says to a screen reader: [Components](components.md#rows).

- `RadioRow`, `CheckRow`: a mark, a label, a hairline under it. The mark fills in from its middle when chosen and empties the same way (0.25 s, `Theme.Motion.mark`); with Reduce Motion it swaps. (2026-12-03)
- **An option that depends on another is not greyed out**: it sits directly under the row it depends on, set in by 34 points (`dependent()` in `WidgetView`), and keeps its value whatever the row above is set to. It is always listed (the owner, 2026-12-03: every option is on every preset) and says in a note under its name when it waits for the other choice; from 2026-11-29 until then it was only listed while it applied, and slid in and out. The rows under the Widget tab's "Show clock times" and "Show minutes left" work this way. The checks that open under Muted issues in Settings still slide in and out.
- `DetailRow`: a row that does something, with what it is set to on a second line under its title. A fact that would be a row of its own with nothing to tap goes there instead. (2026-11-27)
- `PopoverRadioRow` can carry a `PopoverAccessory`: a small button at its end that does its own thing without picking the row or closing the popover. The station list's stars are these. (2026-11-27)
- `Shake`: a short side-to-side shake for "that cannot be done", used with the error haptic. (2026-11-27)
- `RoundButton`: the round glass button at a tab's top right and on sheets. The symbol at a tab's top right comes from `HeaderSymbol` (`RowRules.swift`): `look` for a button that changes how its tab looks (Trains, Issues), `settings`, a gear, for the Widget tab's. (2026-12-04)
- `CountRow` (`UI/Rows/CountRow.swift`, its rules in `CountEntry.swift` beside it): a small whole number set two ways, as the Print sheet sets copies: the system's stepper, and beside it a field to type into. (2026-12-04)
	- `CountEntry` holds the rules as plain values, unit-tested: digits only (`digits`, `takes`), a number over the most becomes the most and a zero is refused while typing (`typed`), and what an erased field goes back to (`count(after:saved:)`). A row writes its count as it is typed or stepped, so a preview drawn from it follows at once; what is saved changes only on the screen's Save ([Components](components.md#count-row-and-its-edit-bar)). (2026-12-11; from 2026-12-04 a row held a pending number in `CountDrafts`, which is gone, and the preview waited for Save)
	- The screen's root owns a `CountEditSession` and puts it in the environment; while it `isEditing` the root holds the room of the pinned footer (`pinnedFooterBar`) at its bottom edge, in the tab bar's place, where the keyboard pushes it up, and the bar shows Cancel and Save while `showsButtons`: they are the screen's one pair, the same that stands under the Widget tab's page while the keypad is down. `ContentView.BottomBar` does this for every tab; the tab bar stays where it is, unseen, so the edge keeps one height.
	- **Nothing catches a touch elsewhere** (`CountEditCatcher` is gone, 2026-12-04). While the field holds the keypad it adds a gesture recognizer to the window that never recognizes anything (`TouchWatcher`): it takes no touch from a view, delays none and makes no other gesture wait. `OutsideTouch`, plain and unit-tested, says when the keypad goes: as a touch starts to travel, or as a tap lifts. A touch on the field or on the showing bar is not elsewhere.
	- The field is a `UITextField`: its delegate sees a change before it is made, so a letter never appears. Its outline is 32 points wide and as high as the stepper; it takes touches 6 points further out at each side, 44 in all.
	- **The name keeps one line** at the default text size on a 402-point phone (2026-12-04). The outline, the stepper (94 points) and the two 8-point gaps (`CountRow.gap`) leave the name 196 points of a card's 338; "Number of trains to show" is 192. With a 36-point outline and 12-point gaps it had 184 and broke in two. Larger text sizes may wrap.
	- **A row writes its count only when it is another number** (`CountRow.set`): the model tells every screen to draw again on any write, the same number or not.
	- The pair of glass buttons is the pinned footer's (`PinnedFooterButton.cancel`, `.save`), the same on every tab.
- `OpenRow`: title, current value, a chevron pointing right. Opens a sheet or popup.
- `LinkRow`: a coloured symbol, a title, and a mark when it opens outside the app.
- `FoldCard`: a titled group in its own card that folds away; open by default (Lines preferred in Settings starts folded), remembered between launches; the whole title bar folds it, and folded it shows its value.
- `ToggleRow`: a switch whose whole row toggles it.
- `TabTitle`: a tab's small centered title, in the tab's [glass header](#glass-headers).
- `RoundButton`, `StationBadge`, `StatusDot`.

Elsewhere in `UI/`:

- `UnderlineTabs` (`Tabs`): plain-text tabs on a hairline; the name bold at body size, an optional smaller line under it that keeps its colour when unselected. (2026-11-26)
- `IssueBanner`, `IssueBannerStack` (`Banner`): a tinted rounded banner with icon, title, a line under it, a time and an X; the stack pages sideways one full width at a time with dots under it. It knows nothing about issues: the screen hands it `IssueBannerItem`s. Without `onOpen` a banner is text, not a button; `name`, `noun` and `dismissLabel` say what it is for tests and VoiceOver. The Widget tab's legend looks like a banner in grey but is its own view, `LegendBanner` (`Features/Widget/LegendBanner.swift`): every entry at once in one strip, with one X; until 2026-11-30 it was this stack, one mark a page. (2026-11-26, 2026-11-27) Anatomy and paging rules: [Components](components.md#banners).
- `Tag`, `TagFlow` (`Tags`): small rounded labels that wrap onto new rows. (2026-11-26) The wrapping arithmetic (`TagFlowMath`) with a worked example: [Components](components.md#tag-flow).
- `Carousel` (`UI/Carousel`): cards in a row at the width, spacing and side margin a `StripMetrics` gives, several whole on screen and a sliver of the next at each edge. Tap a card, or its dot, to choose it; a swipe scrolls and snaps to cards. The choice moves only when the chosen card has left the screen, to the nearest card still whole on it, once the swipe has come to rest. The chosen card keeps its own controls; any other is one tap target. A card that only peeks in is fainter. Used for the widget presets of all three shapes. (2026-11-26; several at once since 2026-12-03)
- `PageDots`: the dots under anything that pages, hidden when there is one page. Shared by `Carousel` and the issue banner stack, which pages a full width at a time with no peeking. (2026-11-26)
	- **Given `onSelect`, each dot is a button** that goes to its page; `Carousel` passes it, so a dot under a preset strip chooses that preset. The dots look the same. A dot's touch is 12 points wide and 44 tall (`PageDotMetrics`); the 24 points under the dots are laid out, and whoever pins the row gives them back (see [Widget](../app/widget.md#preview-and-presets)). The banner stack's dots are not buttons. (2026-12-04)

Rules:

- **The whole row is the button**, not only its label or its mark. (decided 2026-11-23)
- **Chevrons point right** on a row that opens something; a fold's chevron turns down when open. (decided 2026-11-23)
