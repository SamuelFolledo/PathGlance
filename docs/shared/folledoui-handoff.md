# FolledoUI handoff: what PathGlance built and decided

> **What this is:** one page for whoever builds FolledoUI (the UI package PathGlance and UsualSpots will share) and for this app's move onto it (ticket iOS-69; the package's own rules are iOS-65). For every reusable piece: what it is, its rules, its default numbers, whether a value is **PathGlance's override** or a **candidate default** for the package, the owner's words with dates, the exceptions, and where the code, the tests and the `TODO: iOS-65` / `TODO: iOS-69` notes are.
> **It does not replace the owning docs.** The full rules are in [Components](components.md), [Tokens](tokens.md), [UI](ui.md) and the rule pages; each section links there. When they disagree, the owning doc is right and this page is fixed.
> **Written 2026-12-12.** "Not on a phone" means seen only in simulator pictures or unit tests; the open checks are in the [watchlist](../watchlist.md).
> **Find every marked place:** `grep -rn "TODO: iOS-6" PathGlance` (see the count the command prints; 33 on the morning of 2026-12-12).

## The standing agreements

From the root [`CLAUDE.md`](../../CLAUDE.md) (decided 2026-12-05 to 2026-12-08):

- UsualSpots' look and behaviour are the package's **defaults**; PathGlance is where **overrides** are tried, set once in its theme at the app's root, never in a screen.
- A look both apps build the same way goes into the package as a named variant; a look only PathGlance has stays PathGlance's.
- Every view has two ways in: a built-in form for the common case, and an initializer that takes any content.
- Headers own their buttons through built-in actions; no toolbar code and no hand-made close button in a screen.
- Where the two apps differ, the owner decides; nothing is settled quietly.

**PathGlance's overrides today** (`Tokens/Theme.swift`, [Tokens](tokens.md)): 16-point side margins (`Spacing.contentSide`), PATH blue (`#0095D3` dark, `#0080B8` light, the accent asset), the motion durations (0.25 to 0.5 s by how much changes), 14 points under a header (`Spacing.underHeader`), corners 22 card / 28 sheet / 14 banner, a 54-point tab bar.

## Orientation, iPad and foldables

The owner, 2026-12-12: "the header (and footer if needed…) should look and behave the same on portrait and landscape", with one exception: "very tall headers on compact landscape on iPhone only (e.g. not pinning the presets when on landscape mode on compact iPhones only since I want it to still be pinned on iPhone duo)".

| Rule | Detail | Code | Tests | Status |
|---|---|---|---|---|
| **The same look and behaviour in every orientation** | Nothing asks which way up the device is; rules read sizes and size classes | all of the below | | decided 2026-12-12 |
| **Backgrounds run the full width; content keeps inside the page's sides, which follow the sensor housing** | A page's background and its header fade go to the screen's edges. Everything else, **cards included**, begins the page margin M inside the housing's inset on the side the housing is at and ends M from the screen's edge on the other side (the owner, 2026-12-12: "the content's left padding from the notch should be the same as the right side's padding to the edge of the screen"). Upright, on an iPad and on a phone with a home button: M at both sides. Insets with the housing's side unknown: both stand. Replaces, the same day, cards that ran to the screen's edges | `PageSides`, `SensorHousing`, `ScreenTurn`, `readsScreenTurn()`, `insidePageSides()`, `card()` | `PageSidesTests` | built 2026-12-12; pictures both ways round, not on a phone. **Default** (`TODO: iOS-65` in `PageSides.swift`) |
| **Exception: a strip that scrolls sideways with peeks** | "horizontally scrolling items with peeks like the preset preview… can always go past safe area": drawn edge to edge, it **rests** inside the usable area: first card whole and clear of the housing, last card likewise, equal peeks at both sides between, the gap growing to 2× (2.5× at most) and the cards never resized; when all fit, left to right with no peek; only a peek is faded | `StripRest`, `outsidePageSides()`, `Carousel` | `StripRestTests` | built 2026-12-12; pictures, where it rests measured, never swiped. **Default** |
| **Exception: a header's own row keeps both insets** | Its title, buttons and underline tabs keep the symmetric safe area, "that way on phone screens that has rounded corners, they will always remain visible". A banner in the header follows the page's sides | `glassHeader`, `reachingPageSides()` | `PageSidesTests` | built 2026-12-12. **Default** |
| **A header's top padding in compact height is a fifth of the regular one** | "make it like 1/5 of whatever top padding being used on portrait mode": upright the status bar's inset and the header's own 8; on its side a fifth of that (14 on a 402-point phone) | `HeaderTop`, `Theme.Spacing.headerTop` | `PageSidesTests.onItsSideAHeadersTopPaddingIsAFifthOfTheUprightOne` | built 2026-12-12; which padding was meant is a guess ([watchlist](../watchlist.md)). **Default** |
| **A tall pinned part is released in compact height** | A part marked tall (a strip of previews) scrolls away with the content when the vertical size class is compact (an iPhone on its side). In regular height (upright, iPad, a wide foldable) it stays pinned. Everything else stays pinned in every height | `PinnedPart.tall.isPinned(compactHeight:)` | `PageSidesTests.aTallPinnedPartIsReleasedInCompactHeightAndNothingElseIs` | built for the Widget tab's strip. **Candidate rule of the header container** (`TODO: iOS-65`) |
| The Trains header on a phone's side | Its banners leave with the station title and come back with it, in compact height on a phone only (`BannerHiding`); the column names and the fade follow, the list's inset does not (`HeaderRoom`) | `IssueBannerStack(hiding:titleIsShown:)`, `glassHeader(givesBack:)` | `BannerPagingTests`, `PageSidesTests` | built 2026-12-12; pictures, not on a phone |
| **One page a tab, on its side too** | A pager's page is exactly as wide as the screen, comes to rest with its edge at the screen's edge (`.viewAligned(limitBehavior: .always)`, not `.paging`), and the pager is clipped at its sides | `clippedSideways()` (`Tabs/BarGlass.swift`, `TODO: iOS-69`) | | built 2026-12-12; not on a phone |
| **What floats moves only by its real overlap** | See [Back to top](#back-to-top-and-what-floats): no rule names an orientation | `PinnedFooterRules.lift` | `PinnedFooterRulesTests` | built 2026-12-11 |
| A sheet has no half rest on a phone's side | Little height: it opens full | `SheetMetrics` | `SheetMetricsTests` | built |
| A popup scrolls when the screen is too short for it | | `AppSheet` | | built 2026-12-12 |
| iPad | iPadOS 26 runs the app in a window; a header's leading item is moved clear of the window's controls (`containerCornerOffset`, `TODO: iOS-65` in `WidgetView`). An iPad on its side was **not seen** | | | partly seen |

## Header: glass and fade

What scrolls shows through the header, in one fade from the top of the screen to a little under the last pinned thing. **Every pinned header over scrolling content is this glass, a sheet's and a popup's too: the default** (the owner, 2026-12-12). Our own layer, not the system's scroll edge effect (the owner, 2026-12-03: that one cannot be tuned). → [Components: Header fade](components.md#header-fade)

| Value | Default | Whose |
|---|---|---|
| Fully on over the top two thirds of the pinned height; the ramp takes the bottom third (`rampShare` 1/3) and runs on to 3/4 of the padding under the pinned edge (`reachShare` 0.75) | the owner's shape, 2026-12-11 | candidate default |
| Padding under a header before the first content | 14 (`Theme.Spacing.underHeader`) | PathGlance's theme value |
| **Clear room between the fade's end and the first content at rest** | half the padding (`clearShare` 0.5): the fade ends 10.5 under the pinned edge, content starts 18 under it (`contentStart`, rounded up). The header container applies it on tabs (`firstUnderGlassHeader`) and in sheets and popups (`glassHeaderInContainer(bottomPadding:)` with the card's content): no screen pads itself (the owner, 2026-12-13: "whatever the global top padding is in FolledoUI or half of it"). Half was chosen over a whole padding: pictures of both, `/tmp/pathglance-shots/v22/E-half-*` and `E-full-*`. A list that rests in its middle (Trains) is exempt: its rows above stand under the header by design | **candidate default** |
| Blur where fully on (`maxBlur`) | **0.35** of the system's ultra-thin material ("0.35 definitely looks good and my prefered look", 2026-12-11) | candidate default |
| Blur as a setting (`HeaderBlur`), named "Header blur" | 0.15 to 0.70 in steps of 0.05, words "Sharper" / "Softer", "Reset to default" and Restore defaults return to 0.35 | candidate default |
| Applied when | **the slider is released** (2026-12-12): the Header blur card asks for it (`applies: .onRelease`), since each step rebuilt every header's blurs; at once for a tap on the track or a VoiceOver step. The slider's own default is to apply as it moves (2026-12-13) | PathGlance's choice for this setting |
| Stacked blurs (`steps`) | 8, each at `maxBlur ÷ √8`, beginning one after another along the ramp (`spread` 1) | implementation |
| Tint of the page's colour | 0.2 where the ramp ends, 0.5 at the top | approved 2026-12-03 |
| A pinned bar that ends with room only for a touch (a strip's page dots) | the fade is measured from the last thing seen, not the bar's lower edge (`tail`, `StripMetrics.fade`); a bar nothing may be read through can ask to be fully on to below its edge (`solidBelowEdge`, unused today) | PathGlance's strip |

Rules:

- **`glassHeader { }`** lays the header over the pages; **`underGlassHeader { bar }`** on each page insets it, pins the page's own bar and draws the fade behind both. The fade belongs to the page because it lies over the page's rows and under the page's bar.
- **Keep the header's height independent of how far a page is scrolled**: the pages are inset by it. A part that must come and go with the scrolling keeps its resting room and gives the rest back to what is drawn only: `glassHeader(givesBack:)`, `HeaderRoom` (2026-12-12, after a banner that followed the scrolled day threw the Trains list back and hung the app). **Candidate rule of the header container** (`TODO: iOS-65` in `HeaderFadeStyle.swift`).
- **Each blur is held once and never again in place**: when it first has a size on screen. After a change of appearance (which the system also makes by itself for the app switcher) and on return to the front, the fade's blurs are **thrown away and made new**; a hold is stopped only after the layers' changes have been committed twice and a tenth of a second has passed (`BlurRebuild`, 2026-12-12). Held again in place, the layers came out as the system's whole blur some of the time: the header "more solid". Public API only: a `UIVisualEffectView` taken part-way by a property animator that is then stopped.
- **Reduce Transparency:** no fade; the page's colour stands behind the header, solid.
- **Not built, the owner's to decide:** one full-width fade drawn by the header itself; it needs the pages' bars to move into the header and change in place mid-swipe ([todos](../todos.md)).
- The header going "more solid" (the owner, 2026-12-12) was that: reproduced with changes between light and dark, fixed, to be confirmed on the phone ([watchlist](../watchlist.md)).

Code: `UI/Header/HeaderFade.swift`, `HeaderFadeStyle.swift` (`TODO: iOS-69` on both; `TODO: iOS-65` on `PageSides`, `PinnedPart`, `underBarFade`). Tests: `HeaderFadeTests.swift` ("The header fade", "A page's sides and what stays pinned"), `StripTests.swift`.

## Bottom container: tab bar, footer, fade

- **Clear by default** (the owner, 2026-12-11: "by default, especially for TabViews, the background should be clear"). The tab bar and a pinned footer float over the content with nothing behind them.
- **The fade is an opt-in**: `underBarFade(fades: true)` draws the header's fade upside down, from the bottom edge to one padding above the bar. Nothing asks for it today.
- **It follows the header's blur by default** (the owner, 2026-12-12: "I want the default to be yes so they match (unless the tabbar, footer or the header was set to be solid)"): `HeaderFadeStyle.bottom(headerBlur:followsHeader:)`; opt out with `followsHeaderBlur: false`. A solid bar (no fade, or Reduce Transparency) draws no blur.
- **Tab bar and leading button glass**: the system's regular glass with nothing behind it, as UsualSpots' tab bar (`barGlass(in:)`, 2026-12-12); with Reduce Transparency the regular material stands behind it. PathGlance's own: a 250 × 54 pill centred, a 54-point round button at its leading side, 8 apart. → [Components: Tab bar](components.md#tab-bar-and-station-button)

Code: `UI/Tabs/BarGlass.swift`, `UI/Header/HeaderFade.swift`, `App/ContentView.swift`. Tests: `HeaderFadeStyleTests.behindTheTabBarItIsTheSameFadeUpsideDown`, `aFadeAtTheBottomTakesTheHeadersBlurUnlessItKeepsItsOwn`.

## Pinned footer

One piece for whatever a tab pins over its bottom edge (2026-12-11). → [Components: Pinned footer](components.md#pinned-footer)

- **Two ways in:** `.pinnedFooter(id:isShown:buttons:)` with built-in buttons (`.cancel`, `.save`, or any title, symbol and role), or `.pinnedFooter(id:isShown:token:content:)` with any view.
- **What lies over what — the default** (the owner, 2026-12-13): page → the page's footer and floating buttons → sheets and popups → the tab bar with its leading button. A sheet covers the footer; the tab bar stays over the sheet, in reach. **A parameter puts the bar under the sheets** (`ScreenLayers.barUnderSheets`; it is then hidden while a sheet is up). The footer is drawn by the page, under its sheets, and the root only hears of it (`ScreenLayers`, `ScreenLayersTests`; `TODO: iOS-65` in `ScreenLayers.swift`). **Candidate default.**
- **Where it stands:** keyboard down, 12 above the tab bar, sliding up from the bar and fading (0.3 s, `Theme.Motion.sheet`); keyboard up, in the tab bar's own place, riding the keypad, while the tab bar keeps its place unseen so the bottom edge keeps one height (`PinnedFooterRules.place`).
- **The buttons:** glass capsules side by side, 8 apart, 40 high, the confirming one filled with the tint; no strip behind them (as UsualSpots' `uiPinnedBarBottom`).
- **New here, not in UsualSpots:** a footer that belongs to a tab and moves over the keyboard (`TODO: iOS-65` in `PinnedFooter.swift`, with three ways the package could own it).

Tests: `PinnedFooterRulesTests`, `CountEditSessionTests`.

## Back to top, and what floats

→ [Components: Back to top](components.md#back-to-top), [Train rules: Back to now](rules-trains.md#back-to-now)

- **Shown when** the list's home is out of the visible room **and** the list stands **six rows, or three fifths of the room where that is less**, from it (`BackToTop`: `items` 6, `share` 3/5). The room is the scroll view less everything that lies over it. Nothing is remembered between answers.
- **The button:** a glass capsule 36 high, 16 from the trailing edge, 12 above what it lies over; slides in from the side, fades with Reduce Motion.
- **The overlap rule for anything floating** (the owner, 2026-12-11): it rises above a pinned footer **only where their horizontal extents overlap**, and by its real overlap plus 12 (`PinnedFooterRules.lift(of:over:gap:)`). Side by side (a phone on its side, a wide screen) nothing moves. No orientation is asked.
- Two ways in: `.backToTop(…isShown:)` for a list that keeps its own place, `.backToTopWhenScrolled(…)` for a plain scroll view.
- Not in UsualSpots (looked 2026-12-06): a candidate addition.

Code: `UI/BackToTop/` (`TODO: iOS-65` in `BackToTopButton.swift`). Tests: `BackToTopTests`, `PinnedFooterRulesTests`.

## Carousel

→ [Components: Carousel](components.md#carousel)

- Cards at a fixed size, several whole and a sliver of the next at each edge; the choice moves only when the chosen card has left, once the swipe rests.
- **Items keep their size: the default, confirmed by the owner (2026-12-12).** Stretching items to fill is the caller's opt-in ("not distorting the horizontally scrolling items does not have to be the default… since Apple defaults to distorting"; then confirmed: keep-their-size is the default). Not built here: PathGlance's previews are the lock screen's own sizes (`TODO: iOS-65` in `Carousel.swift`, `StripRest.swift`).
- **Beside a sensor housing it rests inside the page's usable area** and is drawn past it (`StripRest`): see the orientation table above.
- **A peek is the only faded card**: whole and not chosen looks enabled and unselected.
- **Only a finger chooses where a strip rests** (2026-12-13): a strip drawn anew or moved by code keeps its choice; turned or resized it is put back at its choice (`PagerTurn`). **Candidate default.**
- **Peeks beside a housing, three ways, for the owner to choose** (2026-12-13, debug builds' Settings): as built (equal inside the usable area), faded at the housing's side, or equal on screen (`StripPeek`). Not decided: the default the package takes waits on the owner's look.

Tests: `StripMetricsTests`, `StripRestTests`.

## Underline tabs and the pager

→ [Components: Underline tabs](components.md#underline-tabs)

- **Tabs:** plain text on a hairline, equal widths, a 3-point bar of the tint under the chosen one; an optional second line that keeps its hue at 60% when not chosen.
- **The indicator follows the swipe** (the owner, 2026-12-12): while a finger moves the pages or they coast, the underline stands at the pager's place in proportion, and the name emphasised is the nearest tab, changing at half-way (`TabSlide`, `PagerProgress`, `pagerProgress(_:pages:)`). A tap on a tab slides the underline in 0.25 s as before. The selection itself changes when the swipe lands. **Not verified by touch.**
- **The pager:** one page per tab, **eager by default** (`HStack`) with a lazy switch for many or heavy pages (the Trains tab's lists are lazy), items only `Hashable`, clipped at its sides, each page aligned to the screen's edge. Three hand-made pagers stand in for it today (`TODO: iOS-69` in `TrainsView.pages`, `IssuesView.body`, `WidgetView.body`); the package pager must own the tab-to-page syncing and let the tabs be placed apart from the pages.
- **The selection is the one source of truth across a change of size** (the owner, 2026-12-13: "make sure this wont be an issue at all"): turned or resized, the pager is put back at the selected page without an animation and without changing the selection, and what it reports meanwhile (its place, a swipe coming to rest) is not heard; a swipe held through the turn ends back at the selection. The same for a carousel and its chosen card (`PagerTurn`, `pagerKeepsSelection`, `PagerTurnTests`; `TODO: iOS-65` in `TabSlide.swift`). **Candidate default.**
- UsualSpots' pager (`UI.TabView.pager`) moves pages with the finger and changes its tabs when the swipe lands; it has no following indicator (looked 2026-12-12). **Candidate default.**

Tests: `TabSlideTests`.

## Banners

→ [Components: Banners](components.md#banners)

- **Solid fill** (the owner, 2026-12-12: "make banners have a solid background"): the surface's colour, opaque, with the banner's colour over it at 14%; outline at 45% (`BannerSurface`, `bannerSurface(_:over:)`). The surface is the page's colour by default, a sheet's inside a sheet.
- **Solid is the default** for every banner.
- **One banner for one thing** (2026-12-11); a stack shows one at a time, a full width each, with page dots under it.
- **Stack height:** as tall as its tallest banner; each banner keeps its own height. The dots stand under the fill in room of their own: 6 and a dot (12 in all) for two or more; `reservesDots` keeps that room under a single banner so nothing under the stack moves (`BannerPaging.dotsRoom`).
- **Put away:** the next takes its place, or the one before when it was last.
- **Leaving with the header's title: a parameter, off by default** (the owner, 2026-12-12: "This shouldnt be the default behavior for banners in FolledoUI"). `BannerHiding.never` is the default; `.withTitleOnACompactPhone` hides the stack while the header's title is not shown, on a phone in compact height only. **PathGlance's override:** the Trains tab sets it. (`TODO: iOS-65` in `IssueBannerItem.swift`.)
- Name to settle: UsualSpots has `UI.Banner`, a capsule that leaves by itself, a different thing (`TODO: iOS-69` in `IssueBanner.swift`). The default strings "Hide until tomorrow" and "Notice" are app strings to become parameters (`TODO: iOS-65`).

Tests: `BannerPagingTests`.

## Sheets and the shared popup

→ [Components: Sheet](components.md#sheet), [A sheet more than one tab opens](components.md#a-sheet-more-than-one-tab-opens)

- One way to show something over a screen (`appSheet`), two styles: a sheet from the bottom edge (opens at half: 56% of the height shows; pull up for full, down to close; no half on a phone's side) and a popup (a small card in the middle; buttons fill its width).
- Dim: black at 35%; a tap closes. Arriving and leaving 0.3 s.
- **Closing a sheet closes only that sheet** (2026-11-29). Sheets run on under the tab bar, which stays in view.
- **A sheet's and a popup's header is glass**, as every pinned header is: **the default** (the owner, 2026-12-12: "anything that scrolls that has views pinned to the top should use this as well. Default behavior now in FolledUI"). One piece does it, `glassHeaderInContainer` with `underGlassHeader(color:)` on the card's scroll view; no screen has header code. Until then solid sheet headers were PathGlance's own look.
- `AppPopup` (a sheet more than one tab opens) already has UsualSpots' shape and becomes a case list for the package's router. The close button's English-only label is a known debt (`TODO: iOS-69` / `iOS-65` in `AppSheet.swift`).

Tests: `SheetMetricsTests`.

## Explanations: a press and hold, not a footer

→ [Components: Explanations](components.md#explanations-on-a-press-and-hold), [UI](ui.md)

- Every control explains itself in a popover on a press and hold (`infoPopover`); no footer text under rows (2026-11-23).
- A button that explains itself is a `HoldSafeButton`, so the lift that ends the hold is not a tap (2026-11-30).
- One hold reaches an explanation inside another; the inner one takes it (`HoldMark`, 0.5 s).

## Settings rows

→ [Components: Rows](components.md#rows), [UI](ui.md#summary)

- A row is tappable across its whole width; a chevron always points right; a drag handle sits at the end of its row.
- **Labels start with a verb where they would be unclear** ("Show the station from") (2026-11-30).
- **Radios and ticks never share a section.** A dependent row sits under its parent set in by 34 points, is never greyed out, is always listed and says in a note when it waits (2026-11-30, 2026-12-03).
- Checks and radios in a list are round; a lone check box is square.
- **Slider row** (`SliderRow`): **the stepped slider is the package's default slider** (the owner, 2026-12-12). The system slider in steps with its stops drawn; **the value beside the title**, not on the slider; **the value is written as the knob moves, as the system's slider does, by default; `applies: .onRelease` writes it when the finger lifts while the knob and the value follow the finger** (the owner, 2026-12-13: "since this is Apple's default behavior, we'll also make it FolledoUI's default behavior with a param that applies it at the end"; `SliderDraft`, `SliderApply`; PathGlance's Header blur asks for on-release, Text size takes the default); it runs on whole-number stops so both ends are reachable (`SliderSteps`, after 0.15 to 0.70 by 0.05 stopped at 0.65); **a reset row under it** ("Reset to default", disabled on the default's own stop; `SliderReset`). Two ways in: a word at each end, or any view at each end. UsualSpots' `UI.Form.slider` has a symbol at each end, writes as it moves and has no reset (`TODO: iOS-69`, `TODO: iOS-65`).
- **A card may be named for the thing, not the act, where the owner says so**: "Header blur", not "Adjust header blur" (the owner, 2026-12-12), an exception to the verb rule above.
- **Count row** (`CountRow`): a field and the system stepper; a typed count shows at once and waits for Save.
- Fold cards fold a section and show its value while folded.

Tests: `SliderStepsTests`, `SliderDraftTests`, `CountEntryTests`, `DesignSystemRulesTests`.

## Drafts with Cancel and Save

- **Preset drafts** (Widget tab): an edit shows in its preset's preview at once and reaches the widget only on Save; Cancel and Save act on the preset being viewed; a preset left behind keeps its unsaved changes and is marked "Unsaved"; a relaunch drops every draft. → [Widget: Drafts](../app/widget.md#drafts-save-and-cancel), [Presets and settings](presets-and-settings.md#presets-edits-save-and-cancel) (`PresetDesk`, `PresetDeskTests`)
- **Station draft** (Trains tab): with location on, a station picked by hand is a draft until Save; without location a guide asks first and the pick is stored at once. → [Train rules](rules-trains.md) (`StationPick`, `StationPickTests`)
- **What counts as leaving** (the owner, 2026-12-11; `StationPick.Event`): another main tab coming forward, a view over the whole screen, and a relaunch let an unsaved pick go; a sheet, an alert, a menu, another destination's list and a trip to the background do not. Each is reported by whoever causes it, never guessed from a view appearing.
- Both use the [pinned footer](#pinned-footer). **Candidate default:** drafts are a screen's own state; the package offers the footer and the "leaving" events.

## Remembered choices

The app opens on the tab, the widget shape, the Issues line and the destination last looked at; Restore defaults forgets them (the owner, 2026-12-11). One stored object, `rememberedChoices`. → [Storage](storage.md) (`RememberedChoices`, `RememberedChoicesTests`). **Candidate default** for the package's tab view and pager: remember the last selection, with a switch.

## Motion and haptics

- 0.25 to 0.5 s by how much changes (0.05 s per further row); every animation is a named `Theme.Motion` token through `withMotion`; none under Reduce Motion. → [Tokens](tokens.md), [UI: Motion](ui.md#motion)
- PathGlance's durations are its theme's (override); the rule that motion is named and Reduce Motion is honoured in one place is a candidate default.

## What has not been seen on a phone (2026-12-12)

Solid banners; the page's sides beside the housing, both ways round, and a turn from one side to the other; the strip's rests by a swipe; banners leaving with the title; glass sheet headers and a sheet dragged at half height; the remade blurs after a change of appearance; the sliders' drag; the swipe-following underline; an iPad on its side. Each has a check in the [watchlist](../watchlist.md).
