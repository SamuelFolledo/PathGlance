# Shared UI

> **Code:** `PathGlance/DesignSystem/`: `Tokens/Theme.swift`, `UI/Header/ScrollEdgeHeader.swift`, `UI/Sheet/AppSheet.swift`, `UI/Popover/PopoverMenu.swift`, `UI/Popover/StationMenu.swift`, `UI/Alert/Guide.swift`, `UI/Rows/Rows.swift`

## Summary

- One sheet (`appSheet`), one popover menu (`PopoverMenu`), one guide popup (`Guide`), one set of rows. Screens are built from these, never their own.
- Explanations go in a press-and-hold popover, not in a footer under the row.
- A row is tappable across its whole width; a chevron always points right.
- A lone check box in a guide or beside a section title is square; checks and radios in a list of choices are round.
- A drag handle sits at the end of its row, as a list's reorder handle does; the check or radio leads. (2026-11-30)
- A button that explains itself on a hold is a `HoldSafeButton`, never a plain `Button`: a plain one takes the lift that ends the hold as a tap and does its action too. (2026-11-30)
- Radios and ticks never share a section. A row that only applies while another is chosen sits directly under it, set in, and slides in and out with it; it is not greyed out. Where a label would be unclear it starts with a verb ("Show the station from"). (2026-11-30)
- Sections and rows that every widget type shares come first and in the same order; ones only some types have come after. (the owner, 2026-12-02)
- An explanation can sit inside another (a legend entry in the legend). One hold reaches both; the inner one says it took the hold and the outer, which waits 0.08 s before opening, stands down (`HoldMark.innerHeldAt`). (2026-12-02, mended 2026-12-03)
- A header lets what scrolls show through it: see [Glass headers](#glass-headers). (2026-12-02)
- Buttons at the bottom of a popup fill its width.
- The app's blue is PATH's logo blue, set once.

## Colour

- **Brand:** `#0095D3` in dark mode, the blue of PATH's logo (read from the logo file on Wikimedia Commons; no official Port Authority spec was found). `#0080B8` in light mode, a little darker so small blue text stays readable on white. (decided 2026-11-23)
- **Where it is set:** the `AccentColor` asset (`PathGlance/Assets.xcassets`), named as the target's global accent colour, and `.tint(Theme.Colors.brand)` at the app root (`MyApp`). Use `.tint` where the system tint is meant and `Theme.Colors.brand` where a colour must be named. Never `.blue`. (decided 2026-11-23)
- **Exception:** a third party's own colour (PayPal's blue in Support the app).
- The lock screen widget has no colour code; the lock screen draws it in one tone.

## Measurements

`Theme` holds the app's one set of numbers: `Spacing` (xs 4, sm 8, md 12, lg 16, xl 24, `contentSide` 16, `row` 11), `Radius` (card 22, sheet 28), `Size` (tabBar 54, roundButton 32, dot 8), `Motion` (sheet, content, rows, mark). Screens use these names, never their own numbers. `.card()` is the grouped surface rows sit on.

## Sheet

`appSheet(item:title:subtitle:accessory:…)` presents over one tab's screen and nothing else: it runs on underneath the tab bar, which stays in view and in reach.

- **Styles** (`AppSheetStyle`): from the bottom edge at about half height (pull up for full, pull down to close), or `.popup`, a small card in the middle for one quick choice (a date, a guide).
- **Accessibility:** a sheet hides the screen under it from VoiceOver. A popup does not: its card is modal, which is enough, and hiding the screen a second time over a sheet that had already hidden its own left controls with the whole screen as their frame. (2026-11-27)
- **Dragging** works the way a system sheet does, with one gesture: the content's own scroll drag (`SheetScrollBridge`). The content scrolls at either height; a pull down from its top lowers or closes the sheet, a push up from its end raises a half-height sheet to full. A drag never also taps what it started on.
- **Closing:** the X, tapping the dimmed area, VoiceOver's escape gesture. Closing closes that sheet and nothing under it.
- **One over another:** a sheet that opens from inside another is a second `appSheet` with its own state, applied after the first so it lies on top. Never one sheet whose item is swapped: closing it would take the first with it, which is what the Issues archive did until 2026-11-29. The one underneath is told with `isCovered`: it stops hiding the screen (the one on top does that; twice breaks frames) and stops being modal, so VoiceOver stays in the top sheet. Its card is not hidden: switching that on and off stretched its X's accessibility frame across the whole header, and hiding from outside does not reach a sheet's card anyway. So a UI test still finds the lower sheet's controls.
- **Header:** grabber, title, optional subtitle saying what the sheet is for, optional accessory beside the X.

## Glass headers

Nothing that stays put while content scrolls has a solid block behind it: the content goes up under it and can still be made out. (decided 2026-12-02; before, the Widget and Issues titles and tabs were a block above the pages, and the Trains rows faded into the page's color under the column names)

- **One bar, one effect** (the owner, 2026-12-03: "not smooth" before). From the top of the screen, status bar included, down to the lower edge of whatever a tab pins (the Widget tab's preset strip, the Trains tab's column names, the Issues tab's tabs) there is a single see-through backdrop: denser toward the top, clearer toward the bottom, with no block behind the title or the tabs and no seam where one piece ends. It is the system's soft scroll edge effect over one `safeAreaBar`, which is exactly how usualspots' Calendar tab pins Month / Week. Before, the title and tabs had a material of their own and the bar under them another, and the join showed.
- **All of it is one file with nothing of the app in it**, `UI/Header/ScrollEdgeHeader.swift` (SwiftUI and UIKit only; the room under the header and the Reduce Transparency color are parameters), with how to use it at its top, so it can be lifted into a package. (the owner, 2026-12-03)
- **`pinnedBarTop`**, for a bar over one scroll view with no header above it: a `safeAreaBar` with the soft scroll edge effect. Nothing uses it at the moment.
- **`glassHeader` with `underGlassHeader { bar }`**, for a tab's title and tabs over a sideways pager (all three tabs): the header is laid over the pages with nothing behind it and its lower edge is measured from the top of the screen; the pages run to the top of the screen; and each page's scroll view takes that height, then its own pinned `bar`, as one `safeAreaBar`. The system softens what scrolls under that bar in one sweep.
	- Why the header is an overlay: a pager let up under a `safeAreaBar` of its own gave its pages neither the bar's inset nor the scroll edge effect (tried three ways on 2026-12-02). The bar has to belong to each page's own scroll view.
	- A material with a gradient mask was tried first on 2026-12-03 and dropped: masked, it did not blur at all, and rows read sharply through the title.
- **Reduce Transparency:** the bar gets the page's own color behind it, solid (`underGlassHeader`). Not checked by eye.
- **The Trains tab** has the same header since 2026-12-03: the station, the date, the line tabs and any banner lie over the lists, and the column names are pinned under them in the same bar. Two attempts on 2026-12-02 failed because that header grew shorter as the list scrolled (the station gives way to the date) while the lists were inset by its height, so each fed the other until `testHeaderGivesWayToTheDateWhenScrolled` hung. **The header now keeps the height it has at rest**: the station still leaves and the date still takes its size, centered in the same room (`TrainsView.top`). The list no longer gains a line of room when scrolled on. The list's card starts where the header ends; rows that scroll past its top edge leave the card and carry on under the header.
- **A sheet's header** is still a block above its content. Three ways of letting the rows pass under it were tried on 2026-12-02 (a `safeAreaBar` on the scroll view, a safe-area inset under an overlaid header, and plain padding inside the content under an overlaid header) and all were taken back for the same reason: a sheet at half height whose content used to fit (a train's stops) became scrollable by the header's height, so a push up scrolled the content under the header, taking the later-train arrows with it, instead of raising the card. `SheetScrollBridge` only moves the card once the content is at its end. The sheet's drag has to learn about the header before this can land.
- **Floating controls** (the tab bar, the station button, Save and Cancel, Back to now) are Liquid Glass buttons, as before.

## Popovers

- **Menu** (`PopoverMenu`): a short list that points at what opened it. Choices that stay picked are `PopoverRadioRow`s; things that happen once are `PopoverActionRow`s. Sections get a small title only when there is more than one. The station list (`StationMenu`) is one.
- **Info** (`.infoPopover(title, tips…)`): press and hold a row, title or control for what it does. This replaces footer text under rows. (decided 2026-11-23)
- **The hold works on a row that is a button** (2026-11-30). Until then it did not: a plain long-press waited for the button's own tap to give up, which only happened once the finger moved, so holding a tick or radio row still did nothing. The hold is now recognized alongside the tap (`simultaneousGesture`), as usualspots does, and the lift that ends it is not taken as a tap: the popover marks the hold at once (`HoldMark`) and the row's button (`HoldSafeButton`, which `RadioRow`, `CheckRow`, `DetailRow`, `OpenRow`, `LinkRow` and `RoundButton` are built on) does nothing while it is marked. A plain `Button` given an `infoPopover` is not protected: build it on `HoldSafeButton`.
- **The popover has one width** (288 points) and more room above and below its text than at its sides (2026-12-03). With a range of widths it took its height from the text unwrapped and then wrapped it into less room, so the title and the last line were cut off at the rounded corners.
- **Info with a picture** (`.infoPopover(title, tips:, effect:)`): the same popover with a strip of stand-in lock screen above the tips, showing what the option does to the text: added words green, removed words red and struck through (`EffectPreview`, `TextDiff`). `effect` is worked out when the popover opens. Used by every tick and radio on the Widget tab. (2026-11-30)

## Guides and alerts

A `Guide` explains before an action that matters. Every one is listed in [Welcome note and guides](../app/welcome-and-guides.md).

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

All in `UI/Rows/Rows.swift`.

- `RadioRow`, `CheckRow`: a mark, a label, a hairline under it. The mark fills in from its middle when chosen and empties the same way (0.2 s, `Theme.Motion.mark`); with Reduce Motion it swaps. (2026-12-03)
- **An option that depends on another is not greyed out: it is only listed while it applies**, directly under the row it depends on, set in, and it slides in and out (`dependent()` in `WidgetView`). It keeps its value while hidden. The Widget tab's "Clock times" and "Minutes left" rows work this way. (2026-11-29)
- `DetailRow`: a row that does something, with what it is set to on a second line under its title. A fact that would be a row of its own with nothing to tap goes there instead. (2026-11-27)
- `PopoverRadioRow` can carry a `PopoverAccessory`: a small button at its end that does its own thing without picking the row or closing the popover. The station list's stars are these. (2026-11-27)
- `Shake`: a short side-to-side shake for "that cannot be done", used with the error haptic. (2026-11-27)
- `OpenRow`: title, current value, a chevron pointing right. Opens a sheet or popup.
- `LinkRow`: a coloured symbol, a title, and a mark when it opens outside the app.
- `FoldCard`: a titled group in its own card that folds away; open by default, remembered between launches; the whole title bar folds it, and folded it shows its value.
- `ToggleRow`: a switch whose whole row toggles it.
- `TabTitle` and `.pinnedBarTop { }`: a tab's small centered title, pinned with no background.
- `RoundButton`, `StationBadge`, `StatusDot`.

Elsewhere in `UI/`:

- `UnderlineTabs` (`Tabs`): plain-text tabs on a hairline; the name bold at body size, an optional smaller line under it that keeps its colour when unselected. (2026-11-26)
- `IssueBanner`, `IssueBannerStack` (`Banner`): a tinted strip with icon, title, a line under it, a time and an X; the stack pages sideways one full width at a time with dots under it. It knows nothing about issues: the screen hands it `IssueBannerItem`s. Without `onOpen` a banner is text, not a button; `name`, `noun` and `dismissLabel` say what it is for tests and VoiceOver. The Widget tab's legend is this stack in grey. (2026-11-26, 2026-11-27)
- `Tag`, `TagFlow` (`Tags`): small rounded labels that wrap onto new rows. (2026-11-26)
- `Carousel` (`UI/Carousel`): cards in a row at the width, spacing and side margin a `StripMetrics` gives, several whole on screen and a sliver of the next at each edge. Tap a card to choose it; a swipe scrolls and snaps to cards. The choice moves only when the chosen card has left the screen, to the nearest card still whole on it, once the swipe has come to rest. The chosen card keeps its own controls; any other is one tap target. A card that only peeks in is fainter. Used for the widget presets of all three shapes. (2026-11-26; several at once since 2026-12-03)
- `PageDots`: the dots under anything that pages, hidden when there is one page. Shared by `Carousel` and the issue banner stack, which pages a full width at a time with no peeking. (2026-11-26)

Rules:

- **The whole row is the button**, not only its label or its mark. (decided 2026-11-23)
- **Chevrons point right** on a row that opens something; a fold's chevron turns down when open. (decided 2026-11-23)
