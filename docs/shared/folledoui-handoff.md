# FolledoUI handoff: what PathGlance built and decided

> **What this is:** one page for whoever builds FolledoUI (the UI package PathGlance and UsualSpots will share) and for this app's move onto it (ticket iOS-69; the package's own rules are iOS-65). For every reusable piece: what it is, its rules, its default numbers, whether a value is **PathGlance's override** or a **candidate default** for the package, the owner's words with dates, the exceptions, and where the code, the tests and the `TODO: iOS-65` / `TODO: iOS-69` notes are.
> **It does not replace the owning docs.** The full rules are in [Components](components.md), [Tokens](tokens.md), [UI](ui.md) and the rule pages; each section links there. When they disagree, the owning doc is right and this page is fixed.
> **Written 2026-12-12; bugs and new defaults added 2026-12-13.** "Not on a phone" means seen only in simulator pictures or unit tests; the open checks are in the [watchlist](../watchlist.md).
> **Find every marked place:** `grep -rn "TODO: iOS-6" PathGlance` (see the count the command prints; 33 on the morning of 2026-12-12).

## The standing agreements

From the root [`CLAUDE.md`](../../CLAUDE.md) (decided 2026-12-05 to 2026-12-08):

- UsualSpots' look and behaviour are the package's **defaults**; PathGlance is where **overrides** are tried, set once in its theme at the app's root, never in a screen.
- A look both apps build the same way goes into the package as a named variant; a look only PathGlance has stays PathGlance's.
- Every view has two ways in: a built-in form for the common case, and an initializer that takes any content.
- Headers own their buttons through built-in actions; no toolbar code and no hand-made close button in a screen.
- Where the two apps differ, the owner decides; nothing is settled quietly.

**PathGlance's overrides today** (`Tokens/Theme.swift`, [Tokens](tokens.md)): 16-point side margins (`Spacing.contentSide`), PATH blue (`#0095D3` dark, `#0080B8` light, the accent asset), the motion durations (0.25 to 0.5 s by how much changes), a top padding of 12 with 12 over a header's row and 14 under a header (`Spacing.top`, 2026-12-13), corners 22 card / 28 sheet / 14 banner, a 54-point tab bar.

## Orientation, iPad and foldables

The owner, 2026-12-12: "the header (and footer if needed…) should look and behave the same on portrait and landscape", with one exception: "very tall headers on compact landscape on iPhone only (e.g. not pinning the presets when on landscape mode on compact iPhones only since I want it to still be pinned on iPhone duo)".

| Rule | Detail | Code | Tests | Status |
|---|---|---|---|---|
| **The same look and behaviour in every orientation** | Nothing asks which way up the device is; rules read sizes and size classes | all of the below | | decided 2026-12-12 |
| **Backgrounds run the full width; content keeps inside the page's sides, which follow the sensor housing** | A page's background and its header fade go to the screen's edges. Everything else, **cards included**, begins the page margin M inside the housing's inset on the side the housing is at and ends M from the screen's edge on the other side (the owner, 2026-12-12: "the content's left padding from the notch should be the same as the right side's padding to the edge of the screen"). Upright, on an iPad and on a phone with a home button: M at both sides. Insets with the housing's side unknown: both stand. Replaces, the same day, cards that ran to the screen's edges | `PageSides`, `SensorHousing`, `ScreenTurn`, `readsScreenTurn()`, `insidePageSides()`, `card()` | `PageSidesTests` | built 2026-12-12; pictures both ways round, not on a phone. **Default** (`TODO: iOS-65` in `PageSides.swift`) |
| **Exception: a strip that scrolls sideways with peeks** | "horizontally scrolling items with peeks like the preset preview… can always go past safe area": drawn edge to edge, it **rests** inside the usable area: first card whole and clear of the housing, last card likewise, between them the neighbours showing equally up to both screen edges (2026-12-13; equal inside the usable area until then), the gap growing to 2× (2.5× at most) and the cards never resized; when all fit, left to right with no peek; only a peek is faded | `StripRest`, `outsidePageSides()`, `Carousel` | `StripRestTests` | built 2026-12-12; pictures, where it rests measured, never swiped. **Default** |
| **Exception: a header's own row keeps both insets** | Its title, buttons and underline tabs keep the symmetric safe area, "that way on phone screens that has rounded corners, they will always remain visible". A banner in the header follows the page's sides | `glassHeader`, `reachingPageSides()` | `PageSidesTests` | built 2026-12-12. **Default** |
| **One top padding, the same in every orientation; the paddings near the top are shares of it** | The owner, 2026-12-13: "I'd rather have the same to be consistent… let tokens or whatever the client's these used for the top padding… never hard coded numbers (we can also use decimals…)". A theme sets a base and shares: over a full-screen page's content the base, over a header's first row base × `headerShare`, under a header base × `underHeaderShare`; the fade's clear room is a share of that. From the top safe edge, or the screen's top where nothing is kept clear. PathGlance: base 12, header 1 (12), under 7/6 (14) | `TopPadding`, `Theme.Spacing.top`, `glassHeader(topPadding:)` | `HeaderFadeTests.oneTopPaddingAndThePaddingsNearTheTopAreSharesOfIt` | built 2026-12-13; pictures, not on a phone. **Default** (`TODO: iOS-65` in `TopPadding.swift`); replaces the fifth rule (2026-12-12) |
| **The room under content is the top padding above whatever is highest at the bottom** | The owner, 2026-12-13 (top padding "on top of" the home indicator, the tab bar, the footer, or the lifted accessories). The bottom safe edge, the tab bar's row, the footer while it shows, the accessories lifted above them (counted at their resting place, shown or not, so the room never follows the scrolling). Each scroll view adds only what the system does not already keep clear | `BottomRoom`, `bottomRoom()`, `EnvironmentValues.bottomRoom`, `TabBarRow(onLifted:)` | `BottomRoomTests` | built 2026-12-13; probe numbers and pictures, not on a phone. **Default** (`TODO: iOS-65` in `BottomRoom.swift`) |
| **A full screen container with a scroll view by default** | `FullScreenView`: header container, a scroll view (opt out with `scrolls: false` for a pager or a windowed list), top padding, bottom room, page sides and margins, footer container; the client passes its content only. UsualSpots' `FullScreenView` (`UI.Screen.full`: a scrolling body over a pinned bottom) is the same idea and name | `FullScreenView` | | built 2026-12-13: the three tabs (around their pagers) and Trains with no schedule. **Default** (`TODO: iOS-65`, `TODO: iOS-69` in `FullScreenView.swift`) |
| **A tall pinned part is released in compact height** | A part marked tall (a strip of previews) scrolls away with the content when the vertical size class is compact (an iPhone on its side). In regular height (upright, iPad, a wide foldable) it stays pinned. Everything else stays pinned in every height | `PinnedPart.tall.isPinned(compactHeight:)` | `PageSidesTests.aTallPinnedPartIsReleasedInCompactHeightAndNothingElseIs` | built for the Widget tab's strip. **Candidate rule of the header container** (`TODO: iOS-65`) |
| The Trains header on a phone's side | Its banners leave with the station title and come back with it, in compact height on a phone only (`BannerHiding`); the column names and the fade follow, the list's inset does not (`HeaderRoom`) | `IssueBannerStack(hiding:titleIsShown:)`, `glassHeader(givesBack:)` | `BannerPagingTests`, `PageSidesTests` | built 2026-12-12; pictures, not on a phone |
| **One page a tab, on its side too** | A pager's page is exactly as wide as the scroll view, so the system's own paging (`.paging`) steps by a page in every orientation, and the pager is clipped at its sides. From 2026-12-12 to 2026-12-13 pages were aligned (`.viewAligned`), which coasted at the scroll view's normal pace: on its side a page is 874 points and it slowed gently where upright it seemed to snap (the owner) | `clippedSideways()` (`Tabs/BarGlass.swift`, `TODO: iOS-69`) | | built 2026-12-12, paging 2026-12-13; not swiped by a finger |
| **Tab bar accessories fit the bar's row or rise** | Each accessory stands in the bar's row where it fits and rises above the bar (and its footer) where it does not. **An outer one follows the bar on a phone held upright** (compact width, regular height) and stands at the screen's edge otherwise, there level with the header's end buttons (the margin inside the screen's insets, both sides alike); lifted, any accessory comes and goes by its screen edge (the owner, 2026-12-13). No orientation is asked: "landscape" is a compact height | `TabBarRowLayout`, `TabBarStack` | `TabBarAccessoryTests` | built 2026-12-13; pictures, not on a phone. **Default** (replaces "what floats moves only by its real overlap", 2026-12-11) |
| A sheet has no half rest on a phone's side | Little height: it opens full | `SheetMetrics` | `SheetMetricsTests` | built |
| A popup scrolls when the screen is too short for it | | `AppSheet` | | built 2026-12-12 |
| iPad | iPadOS 26 runs the app in a window; a header's leading item is moved clear of the window's controls (`containerCornerOffset`, `TODO: iOS-65` in `WidgetView`). An iPad on its side was **not seen** | | | partly seen |

## Header: glass and fade

**Decided by the owner (2026-12-13): FolledoUI's `HeaderContainerView` and `FooterContainerView` use Apple's scroll edge effect by default, and take a parameter to use the custom `BlurView` instead** ("let's default FolledoUI to use Apple's solution then my custom solution if needed (mentioning in the bug doc why this HeaderFade is needed)"; then "Let's save and make sure FolledoUI has this HeaderView and FooterView that uses Apple's blur view by default but can use this custom BlurView we have already created"). The footer's blur stays **off by default**. **The known exception:** a header with no controls of its own over a pager (PathGlance's Issues tab) is not blurred under Apple's effect and passes `effect: .custom` ([Why HeaderFade exists](#why-headerfade-exists)). See [One BlurView](#one-blurview-for-both-containers) below. One switch at the header container, `HeaderEffect`: `.system` draws `.scrollEdgeEffectStyle(.soft, for: .top)` under a `.safeAreaBar(edge: .top)` the way UsualSpots does (its pinned top bar and its sheet view, in its PinnedBarTopModifier and SheetView files); `.custom` draws `HeaderFade`. Set once at the app's root (`\.headerEffect`; the package's default `HeaderEffect.packageDefault` is `.system`) or on one container (`glassHeader(effect:)`, `glassHeaderInContainer(effect:)`). Everything else of the container is the same in both: the inset, the pinned bar, `firstUnderGlassHeader`, `HeaderRoom`, Reduce Transparency (the page's colour, solid, either way: `HeaderEffect.drawing`). In a card (`glassHeaderInContainer`) Apple's effect puts the header *into* the scroll view's bar, as UsualSpots' sheet does, since the system draws its effect only under a bar that holds controls it can see; over a pager the header cannot go into each page's bar, and that is where the system's fails ([Why HeaderFade exists](#why-headerfade-exists)). **PathGlance ships `.custom` for now** (`Theme.Header.effect`), until the owner has tried both on the phone; Settings' "Header" card switches (named "Header blur" until 2026-12-13). Built 2026-12-13; pictures, not on a phone. `TODO: iOS-65` in `HeaderEffect.swift`.

### The header effect: Apple's or Custom, and Custom's softness (decided 2026-12-14)

The owner, 2026-12-14: the header effect is an option in FolledoUI, **Apple's (the default) or Custom**; then, replacing a slider in the package: "FolledoUI does NOT need a softness slider for Custom … Custom's softness is a parameter the client (the app) sets once in its theme; if the client doesn't set it, the default is half as soft as Apple's built-in effect (i.e. less blurry: half of Apple's softness)."

| What | FolledoUI | PathGlance today |
|---|---|---|
| The effect, a theme value set once at the root | `t.header.background`: `.edgeEffect` (Apple's, **the default**), `.fade` (Custom), `.solid` | `Theme.Header.effect = .custom` (`HeaderEffect`); a rider can switch in Settings › Header |
| Custom's softness, a theme value set once at the root | `t.header.fadeSoftness`; **unset, half as soft as Apple's effect** (`HeaderBlur.packageDefault`, 0.125 on the scale where Apple's look is 0.25) | `Theme.Header.softness = HeaderBlur.packageDefault`: PathGlance sets none of its own |
| A softness slider | **none** in the package, and none in its catalog or demo | Settings › Header keeps its own "Header blur" slider, app code only (0.05 to 0.45 in steps of 0.025; Reset returns to the theme's softness) |
| Apple's effect | not tunable | the slider is dimmed under Apple's |

- **Where the code would move** (`TODO: iOS-65`): `HeaderEffect` (`HeaderEffect.swift`) becomes the theme's `header.background`; `HeaderBlur.packageDefault` and `apple` (`HeaderFadeStyle.swift`) become the theme's `header.fadeSoftness` and its default; `BlurSetting` (`BlurRules.swift`) reads the softness from the theme instead of a setting. `HeaderBlur.range`, `step`, `migrated` and the Settings card stay in PathGlance.
- **Names follow the package's skill**: `t.header.background` is the package's word for the effect (`.edgeEffect` / `.fade` / `.solid`, decided 2026-12-13 there); `fadeSoftness` is proposed here, not yet in the package.
- **The slider-styles showcase** proposed earlier the same day is dropped (the owner's change of 2026-12-14): the catalog shows the effect option only.

The custom fade's look is **Apple's soft scroll edge effect, matched** (the owner, 2026-12-13: "Apple's built in blurry implementation on header looks so much better… Can you match the look as much as possible"; "make Apple's blurriness the default value and settings can then change it where apple's current implementation is in the middle"). Matched side by side: dimming comes in fast just above the bar's edge and runs on to 0.85 at the top; blur grows over the whole height to 0.25. **Candidate default** for `.custom`; not on a phone.

What scrolls shows through the header, from the top of the screen to a little under the last pinned thing. **Every pinned header over scrolling content is this glass, a sheet's and a popup's too: the default** (the owner, 2026-12-12). From 2026-12-03 to 2026-12-13 only our own layer (the owner, 2026-12-03: the system's cannot be tuned); since 2026-12-13 either, by `HeaderEffect`. → [Components: Header fade](components.md#header-fade)

The table below is the **custom fade's** numbers; Apple's effect has none to set.

| Value | Default | Whose |
|---|---|---|
| The dimming comes in over 8% of the pinned height (`rampShare` 0.08) and 3/4 of the padding under the pinned edge (`reachShare` 0.75), to half (`tintAtFull` 0.5), then on to 0.85 at the top (`tint`); the blurs come in over the whole height (`blurRampShare` 1). Until 2026-12-13: fully on over the top two thirds, the ramp the bottom third, tint 0.2 to 0.5 (the owner's shape, 2026-12-11) | Apple's soft edge, matched, 2026-12-13 | **candidate default** |
| Padding under a header before the first content | 14 (`Theme.Spacing.underHeader`) | PathGlance's theme value |
| **Clear room between the fade's end and the first content at rest** | half the padding (`clearShare` 0.5): the fade ends 10.5 under the pinned edge, content starts 18 under it (`contentStart`, rounded up). The header container applies it on tabs (`firstUnderGlassHeader`) and in sheets and popups (`glassHeaderInContainer(bottomPadding:)` with the card's content): no screen pads itself (the owner, 2026-12-13: "whatever the global top padding is in FolledoUI or half of it"). Half was chosen over a whole padding: pictures of both, `/tmp/pathglance-shots/v22/E-half-*` and `E-full-*`. A list that rests in its middle (Trains) is exempt: its rows above stand under the header by design | **candidate default** |
| Blur at the top (`maxBlur`) | **0.25** of the system's ultra-thin material: Apple's look (2026-12-13); drawn at the theme's softness, 0.125 by default since 2026-12-14. 0.35 on the old shape ("0.35 definitely looks good and my prefered look", 2026-12-11) | candidate default |
| The effect as a setting, in the same card | "Apple's" / "Custom" radios first in the "Header" card ("Header blur" until 2026-12-13), then the slider, which applies to Custom only: dimmed (disabled) under Apple's, and the line under "Apple's" says "Apple's soft edge. The slider is for Custom." Stored (`headerEffect`), Restore defaults returns the theme's (2026-12-13, the owner: the choice in the same section as Header blur) | PathGlance's setting; the package offers the switch, an app decides whether riders see it |
| Blur as a setting (`HeaderBlur`), named "Header blur" | **PathGlance's only** (2026-12-14): 0.05 to 0.45 in steps of 0.025, Apple's look at 0.25 in the middle; the default, and where "Reset to default" and Restore defaults return, is the theme's softness, 0.125, half of Apple's (0.25 from 2026-12-13 to 2026-12-14). Words "Sharper" / "Softer". A value kept on the old scale (0.15 to 0.70) moves once keeping its distance from Apple's look (`HeaderBlur.migrated`) | PathGlance's setting; FolledoUI has none (its softness is the theme's) |
| Applied when | **the slider is released** (2026-12-12): the Header card's slider asks for it (`applies: .onRelease`), since each step rebuilt every header's blurs; at once for a tap on the track or a VoiceOver step. The slider's own default is to apply as it moves (2026-12-13) | PathGlance's choice for this setting |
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

### One BlurView for both containers

The owner, 2026-12-13: "1h 2 (or HeaderContainerView). Then let's create a BlurView that is used by this HeaderContainerView and FooterContainerView (where the blur view is reversed and default to off, while header is default to be on that shows the blur view)".

| Piece | What it is | Default | Code | Tests |
|---|---|---|---|---|
| `HeaderContainerView` | the header over a screen's pages (`glassHeader`) or a card's scroll view (`glassHeaderInContainer`); measures the inset, hands the pages their blur | blur **on**, Apple's effect (package), `.custom` in PathGlance's theme | `UI/Header/HeaderFade.swift` (`TODO: iOS-65`) | `HeaderFadeTests`, `PageSidesTests` |
| `FooterContainerView` | what stands at the bottom: the tab bar, a footer over the keypad (`footerContainer(blurs:effect:)`, renamed from `underBarFade(fades:)` 2026-12-13) | blur **off** (clear); on, Apple's effect by default, the header's strength | the same file (`TODO: iOS-65`) | `BlurViewTests` |
| `BlurView` + `BlurSetting` | the one blur both draw: edge (top, or bottom = reversed), on/off, effect, strength; Reduce Transparency solid | as the container's | `UI/Blur/BlurView.swift` (`TODO: iOS-69`), `BlurRules.swift` (`TODO: iOS-65`) | `BlurViewTests` (four) |

- **Apple's effect is a scroll view's own** (`blurEdgeEffect`: `scrollEdgeEffectStyle(.soft, for:)` shown or hidden), drawn only under a scroll view's bar of controls. Where a container lies in no scroll view's bar (a footer over a whole screen of tabs) `BlurSetting.drawing(reduceTransparency:inScrollBar:)` draws the custom fade in its place: a footer asked for Apple's blur over PathGlance's tab pages would get the custom fade. Not seen: nothing turns the footer's blur on.
- Built 2026-12-13; the header's look did not change (one build, pictures in `/tmp/pathglance-shots/v25/A-*`); not on a phone.

Code: `UI/Header/HeaderFade.swift`, `HeaderFadeStyle.swift` (`TODO: iOS-69` on both; `TODO: iOS-65` on `PageSides`, `PinnedPart`, `FooterContainerView`). Tests: `HeaderFadeTests.swift` ("The header fade", "A page's sides and what stays pinned"), `StripTests.swift`.

## Bottom container: tab bar, footer, fade

- **Clear by default** (the owner, 2026-12-11: "by default, especially for TabViews, the background should be clear"). The tab bar and a pinned footer float over the content with nothing behind them.
- **The blur is an opt-in**: `footerContainer(blurs: true)` (`FooterContainerView`, renamed from `underBarFade` 2026-12-13) draws the header's `BlurView` upside down, from the bottom edge to one padding above the bar. Nothing asks for it today.
- **It follows the header's blur by default** (the owner, 2026-12-12: "I want the default to be yes so they match (unless the tabbar, footer or the header was set to be solid)"): `HeaderFadeStyle.bottom(headerBlur:followsHeader:)`; opt out with `followsHeaderBlur: false`. A solid bar (no fade, or Reduce Transparency) draws no blur.
- **Tab bar and accessory glass**: the system's regular glass with nothing behind it, as UsualSpots' tab bar (`barGlass(in:)`, 2026-12-12); with Reduce Transparency the regular material stands behind it. PathGlance's own: a 250 × 54 pill centred, the 54-point station button 8 at its leading side and "Now" at the page's trailing side ([Tab bar accessories](#tab-bar-accessories)). → [Components: Tab bar](components.md#tab-bar-and-station-button)

Code: `UI/Tabs/BarGlass.swift`, `UI/Header/HeaderFade.swift`, `App/ContentView.swift`. Tests: `HeaderFadeStyleTests.behindTheTabBarItIsTheSameFadeUpsideDown`, `aFadeAtTheBottomTakesTheHeadersBlurUnlessItKeepsItsOwn`.

## Pinned footer

One piece for whatever a tab pins over its bottom edge (2026-12-11). → [Components: Pinned footer](components.md#pinned-footer)

- **Two ways in:** `.pinnedFooter(id:isShown:buttons:)` with built-in buttons (`.cancel`, `.save`, or any title, symbol and role), or `.pinnedFooter(id:isShown:token:content:)` with any view.
- **What lies over what — the default** (the owner, 2026-12-13): page → the page's footer → sheets and popups → the tab bar and its accessories (the accessories hide while a sheet is up). A sheet covers the footer; the tab bar stays over the sheet, in reach. **A parameter puts the bar under the sheets** (`ScreenLayers.barUnderSheets`; it is then hidden while a sheet is up). The footer is drawn by the page, under its sheets, and the root only hears of it (`ScreenLayers`, `ScreenLayersTests`; `TODO: iOS-65` in `ScreenLayers.swift`). **Candidate default.**
- **Where it stands:** keyboard down, 12 above the tab bar, sliding up from the bar and fading (0.3 s, `Theme.Motion.sheet`); keyboard up, in the tab bar's own place, riding the keypad, while the tab bar keeps its place unseen so the bottom edge keeps one height (`PinnedFooterRules.place`).
- **The buttons:** their words only (2026-12-13), glass capsules side by side, 8 apart, 40 high, **sharing the footer's width**, the confirming one filled with the tint; no strip behind them (as UsualSpots' `uiPinnedBarBottom`).
- **The footer's width is [content width](components.md#content-width)** (`ContentWidth`, 2026-12-13): the page between its sides and margins, at most a sheet's width (560), at least the tab bar's row with a round accessory each side (374); centred like the bar. iOS gives a sheet the whole screen on a phone on its side, so the cap is the app's. **Candidate default**, for any content that spans a page (`TODO: iOS-65` in `ContentWidth.swift`).
- **New here, not in UsualSpots:** a footer that belongs to a tab and moves over the keyboard (`TODO: iOS-65` in `PinnedFooter.swift`, with three ways the package could own it).

Tests: `PinnedFooterRulesTests`, `CountEditSessionTests`.

## Tab bar accessories

→ [Components: Tab bar accessories](components.md#tab-bar-accessories). The owner, 2026-12-13: "This should be a FolledoUI rule as well. This is essentially a rule for tabbar's leading and trailing accessory at the bottom of the screen."

| Rule | Default | Whose |
|---|---|---|
| A **leading** and a **trailing** accessory, each optional | UsualSpots uses the leading one (its checked-in spot button), PathGlance both | **default** |
| **Placement** `.inner` (pinned to the bar, slides out from behind it) or `.outer` (pinned to the screen's edge, level with the header's end buttons, `alignsWithHeader`; slides in from that screen edge) | | **default** |
| **Upright on a phone an outer one follows the bar** (`outerFollowsBar`: compact width and regular height), so the two sides look symmetric; on its side, at the edge. Lifted, any accessory slides from and to its screen edge (the owner, 2026-12-13: "Actually yes, let's make this the default behavior") | 402 upright: "Now" beside the pill at 334, in the row | **default** |
| **The bar's height, level with it**; at least as wide as high | 54 in PathGlance | **default**; the height is the theme's |
| **In the bar's row where it fits, else above the bar**: inner 8 beside the pill and 4 inside the screen's inset; outer 8 clear of the pill; judged one at a time | 402 and 440 upright and every phone on its side: both fit (until 2026-12-13 a 54-wide trailing outer one rose on 402, two points short) | **default** |
| **Stacking**, bottom up: the bar's row (with what fits), the footer 12 above it, what did not fit 12 above that | `TabBarStack` | **default** |
| **Hidden while a sheet or popup is up**; `showsOverSheets` keeps one | both apps take the default | **default** |
| **Visibility is the owner's value** (`isHidden`), not a binding: the bar never changes it | the way SwiftUI's own visibility modifiers take a value | **default** |
| Slides: `Theme.Motion.row`; fades only with Reduce Motion | | PathGlance's durations |

Code: `UI/Tabs/TabBarRow.swift`, `TabBarAccessoryRules.swift` (`TODO: iOS-65`, `TODO: iOS-69`). Tests: `TabBarAccessoryTests`.

## Back to top

→ [Components: Back to top](components.md#back-to-top), [Train rules: Back to now](rules-trains.md#back-to-now)

- **Since 2026-12-13 the way back is a trailing tab bar accessory** ("Now" in PathGlance, outer), not a floating button: [Tab bar accessories](#tab-bar-accessories). UsualSpots' counterpart is its list's scroll-to-top button.
- **Shown when** the list's home is out of the visible room **and** the list stands **six rows, or three fifths of the room where that is less**, from it (`BackToTop`: `items` 6, `share` 3/5). The room is the scroll view less everything that lies over it. Nothing is remembered between answers.
- Until 2026-12-13: a floating glass capsule 36 high that rose over a pinned footer by its real overlap (`PinnedFooterRules.lift`); removed with the accessory, as nothing else floats.
- UsualSpots has a scroll-to-top map button on its spot list (`UI.Button.map(.scrollToTop…)`), shown always, not by a rule (looked 2026-12-13): the rule is a candidate addition.

Code: `UI/BackToTop/` (the rule). Tests: `BackToTopTests`.

## Carousel

→ [Components: Carousel](components.md#carousel)

- Cards at a fixed size, several whole and a sliver of the next at each edge; the choice moves only when the chosen card has left, once the swipe rests.
- **Items keep their size: the default, confirmed by the owner (2026-12-12).** Stretching items to fill is the caller's opt-in ("not distorting the horizontally scrolling items does not have to be the default… since Apple defaults to distorting"; then confirmed: keep-their-size is the default). Not built here: PathGlance's previews are the lock screen's own sizes (`TODO: iOS-65` in `Carousel.swift`, `StripRest.swift`).
- **Beside a sensor housing it rests inside the page's usable area** and is drawn past it (`StripRest`): see the orientation table above.
- **A peek is the only faded card**: whole and not chosen looks enabled and unselected.
- **Only a finger chooses where a strip rests** (2026-12-13): a strip drawn anew or moved by code keeps its choice; turned or resized it is put back at its choice (`PagerTurn`). **Candidate default.**
- **Peeks beside a housing are equal up to both screen edges** (the owner's pick, 2026-12-13, after comparing three in a debug card now removed): the rests between the ends move towards the housing by half the difference of the two sides (`StripRest.shift`). **Default.**
- **A strip coasts at the fast pace** of a system pager in every orientation, its custom rests included (`FastDeceleration`, 2026-12-13). **Default.**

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
- **A card may be named for the thing, not the act, where the owner says so**: "Header" (2026-12-13; "Header blur" from 2026-12-12), not "Adjust header blur" (the owner, 2026-12-12), an exception to the verb rule above.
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

## Bugs seen: cause, fix, and what keeps it from coming back

One entry per bug in a piece FolledoUI will own (the owner, 2026-12-13: record bugs seen, their causes and fixes, so the package does not meet them again). Facts from `git log`, [`decisions/`](../decisions/README.md) and the [watchlist](../watchlist.md); "not on a phone" where the fix was only seen in the simulator.

| # | What the owner saw | Cause | Fix | Requirement on the package | Test or guard | Date, commit |
|---|---|---|---|---|---|---|
| 1 | **The header going solid** after switching between light and dark, and "the more I swipe" (2026-12-12) | The header blur is eight system blur effects each held part of the way by a property animator that is then stopped. When the system works an effect out again (any change of appearance, including the one it makes by itself for the app switcher's pictures when the app leaves the screen), a held layer comes back at the whole blur (radius 22.5 for 2.78) and stays there until the next change. Holding it again in place lost to the system some of the time | The fade's layers are **thrown away and made new** after any change of appearance and on return to the front, never held again in place; a hold is stopped only after the layers' changes have been committed twice and 0.1 s has passed (`BlurRebuild`: `stops(afterCommits:elapsed:)`, `afterCommit` order 2,000,001, `leastHold` 0.1) | **A progressive blur built from held effects must rebuild on every trait change** (appearance, and return to the front), and must never re-hold a layer in place. Public API only | `HeaderFadeTests` (`BlurRebuild`); a probe of 60 changes mixed with turns, station changes, swipes, the setting and sheets | 2026-12-12, `84b4369` ([decision](../decisions/shared.md#d-20261212-41)); **confirmed on the phone 2026-12-13** |
| 2 | The header more solid after many swipes (2026-12-12) | Each blur was held again every time its page came back on screen (every swipe), which can leave it at full strength | Each blur held **once**, when it first has a size on screen (`BlurRebuild.holdsNow`) | Set a blur up once per view, never at every re-entry | `HeaderFadeTests`; a probe counting one fade a visible page and identical pixels after twenty swipes | 2026-12-12, `88c1c3e` ([decision](../decisions/shared.md#d-20261212-06)); its "again on return" part replaced by #1 |
| 3 | **Two Trains views** after a station change: "it pushes another TrainsView and the blurry header is not as see through anymore" (2026-12-11) | The pick ran inside the animation that slides Cancel and Save up, so the pager's pages were replaced in place, animated: the new lists slid in over the old with a second header fade over the first | One pager per station (`TrainsBoard.pagerID`), swapped whole, at once, outside any animation (`.transition(.identity)`, no animation on the change) | A pager's content swap for a new data set never runs inside someone else's animation | `TrainsTabTests` (`pagerID`) | 2026-12-11, `0c77971` ([decision](../decisions/trains.md#d-20261211-32)) |
| 4 | **The list under the wrong tab** after a station change (2026-12-11) | The same in-place swap could come to rest on a page other than the tab underlined | The same pager swap, standing on the page the tabs underline | The tabs' selection decides the page; see #10 | as #3 | 2026-12-11, `0c77971` |
| 5 | **Back to now jumping sideways** as it rose over Cancel and Save, and rising on its side where nothing overlapped (2026-12-11) | The button left and came back in because a list just rebuilt said "not away" for a moment; and it rose by a fixed height | It rises by its **real overlap** with the footer (none when side by side) and only its height animates; a list just built says nothing until its rows have stood somewhere (`isAway` `nil`) | What floats moves only by its real overlap, and never by an orientation | `PinnedFooterRulesTests` | 2026-12-11, `f24f334` ([decision](../decisions/shared.md#d-20261211-40)); confirmed on the phone 2026-12-12 |
| 6 | **The slider not reaching its last stop**: "I cant put it all the way to the right, theres a small gap" (2026-12-12) | The system slider ran on decimal values; 0.15 to 0.70 by 0.05 is 10.99… steps as binary numbers, so it stopped at 65% | It runs on whole-number stops and turns each into its value, the last being the upper end exactly (`SliderSteps`) | A stepped slider counts its stops in whole numbers | `SliderStepsTests` | 2026-12-12, `84b4369` ([decision](../decisions/settings.md#d-20261212-42)); confirmed on the phone 2026-12-13 |
| 7 | **The slider lagging** under the finger (2026-12-12) | Every stop stored the value, redrew all three tabs and the sheet, and set up every header's eight blur layers again | The Header blur slider applies when the finger lifts (`SliderDraft`, now `applies: .onRelease`); the card is a view of its own | A slider whose value is costly to apply offers apply-on-release; the default applies as it moves (#14) | `SliderDraftTests` | 2026-12-12, `bd59ff1` ([decision](../decisions/settings.md#d-20261212-11)) |
| 8 | **The list thrown back and the app hanging** where today's trains end (2026-12-12), and a UI test hanging (2026-12-02) | A header whose height followed the scrolling (the title leaving; later the banners of the day scrolled to) changed the lists' inset, which moved the first row, which changed the day, which changed the header: a feedback loop | **The inset is the header at rest**, whatever is drawn; what a part does not use is given back to what is drawn only (`HeaderRoom`, `glassHeader(givesBack:)`) | A header's inset never depends on how far a page is scrolled | `PageSidesTests.aPartThatFollowsTheScrollingGivesItsRoomBackToWhatIsDrawnAndNeverToTheInset` | 2026-12-03 (the title; [decision](../decisions/shared.md#d-20261202-13)) and 2026-12-12, `1212a93` (the banners; [decision](../decisions/trains.md#d-20261212-40)) |
| 9 | **The neighbour page peeking in** on its side, the second page 14 points to the left (2026-12-12) | `.paging` pages by a fixed step that is not a page's width with the phone on its side; and nothing clipped the pager at its sides | Each page aligned to the room (`.viewAligned(limitBehavior: .always)`), and the pager clipped at its sides (`clippedSideways()`). The alignment was taken back to `.paging` on 2026-12-13 (#18): the pages are now exactly the scroll view's width | One page a tab in every orientation; a page as wide as the scroll view so the system's paging steps by a page | not unit-testable; seen in pictures | 2026-12-12, `4d5b430`, `b5d7c33` ([decision](../decisions/trains.md#d-20261212-22)) |
| 10 | **Inline underlined, Rectangle showing** after dragging on its side and turning upright (2026-12-13) | Through a turn a pager's scroll view came out at its first page while the selection, and so the tabs, stayed; the next swipe that came to rest then took the page showing as the new selection | **The selection is the one source of truth**: a size change puts the pager back at the selected page without an animation and without changing the selection, and nothing it reports meanwhile is heard; a swipe held through the turn ends back at the selection (`PagerTurn`, `pagerKeepsSelection`). The same for the preset strips, which also handed their pick to their first card on every turn (drawn anew, they came to rest before their first place took): a strip now chooses only after a finger's swipe | A pager and a carousel keep their selection across any size change, and only a finger's swipe changes it | `PagerTurnTests`; probes: 45 pager checks (18 wrong before, none after), 27 strip checks (27 wrong before, none after) | 2026-12-13, `55aa0c8`, `3d55e87` ([decision](../decisions/shared.md#d-20261213-02)); not on a phone |
| 11 | **The tab bar's Cancel and Save over the Settings sheet** (2026-12-13) | The root drew every tab's footer over all the tabs, so over the sheets a tab opens over itself | Each page draws its own footer under its sheets; the root only hears of it (and draws it over the keypad) (`ScreenLayers`) | Layers: page → footer and floating buttons → sheets → tab bar (a switch puts the bar under sheets) | `ScreenLayersTests` | 2026-12-13, `0d3f571` ([decision](../decisions/shared.md#d-20261213-01)); not on a phone |
| 12 | **The tab bar reading flat grey**, not glassy like UsualSpots' (2026-12-12) | A `.regularMaterial` stood behind the bar's glass, put there so rows would not show through the labels | The system's glass with nothing behind it; the material only with Reduce Transparency (`barGlass(in:)`) | The bar is the system's glass; nothing behind it | not unit-testable; pictures | 2026-12-12, `b5d7c33` ([decision](../decisions/shared.md#d-20261212-01)) |
| 13 | **The blur's percentage hidden while its card is open** (2026-12-12) | A fold card showed its value only while folded, and the slider shows no number | The value stands beside the title folded and open (`FoldCard.showsValueWhenOpen`) | A slider's value is beside its title, not on the slider | pictures | 2026-12-12, `b5d7c33` |
| 14 | Sheet dragging broken by a glass header, twice (2026-12-02) | A sheet's drag moves the card only once its content is at its end, and content laid under the header changed where that end was | Taken back twice; built again 2026-12-12 with the scroll view inset by the header's height, so its end is where it was (`glassHeaderInContainer`) | A sheet's glass header insets its content by the header's height | `SheetMetricsTests`; the half-height scroll room measured the same; **never dragged by a finger** | 2026-12-02 ([decision](../decisions/shared.md#d-20261202-13)), 2026-12-12, `75c6745` ([decision](../decisions/shared.md#d-20261212-50)) |
| 15 | **The top of a sheet's banner blurred** (the stop sheet, 2026-12-13) | A sheet's content started right under its header's frame, and the fade ran on 10.5 points below it; on tabs the content started 3.5 points inside the ramp's end | The first content starts half a padding clear of where the fade ends, 18 under the pinned edge, applied by the header container on tabs and in cards (`HeaderFadeStyle.contentStart`, `firstUnderGlassHeader`, `glassHeaderInContainer(bottomPadding:)`) | At rest no content lies in the fade's ramp | `HeaderFadeTests.contentAtRestStartsHalfAPaddingClearOfWhereTheFadeEnds`, `whateverIsPinnedTheFirstContentIsClearOfTheFade` | 2026-12-13, `99b2874` ([decision](../decisions/shared.md#d-20261213-03)); not on a phone |
| 16 | **The Trains list going back to now on its side**, past today's last train (2026-12-12 and 2026-12-13) | **Not found.** Not reproduced by moves from code, nor by a finger's own sequence (the scroll view told it was tracking, dragging and decelerating; the delegate's whole sequence), on its side both ways and upright, in three looks. On its side the list's room between the header and the tab bar is 85 points | Nothing changed by guess. Debug builds log every move of the list made by code, with its reason and where it stood (`ListAimLog`, category `listAim`) | A list that keeps its own place logs why it moved, in debug builds | the log; [watchlist](../watchlist.md) | 2026-12-13, `a834883` ([decision](../decisions/trains.md#d-20261213-01)); open |

| 17 | (found by a probe, 2026-12-13) **The station button stayed over the stops sheet**, which the accessories' rule hides | The root heard whether a sheet was up through a preference each sheet set with `.preference(key:value:)`, which replaces what the views inside it said: a page with two sheet modifiers (Trains: the stops sheet, then the calendar) reported the outer one's "closed" over the inner one's "open", and the root's own two sheets did the same over every tab's | Each sheet adds its word to what is under it (`transformPreference`: open if any is open) | A preference that tells a container whether anything inside is up must combine, never set | pictures `A-*-4-sheet` before and after | 2026-12-13, part A of this round; not on a phone |
| 18 | **On its side, a sideways swipe slowing down gently** where upright it snapped (the owner, 2026-12-13), on the tab pagers and the preset strips | Tab pagers: aligned to each page (`.viewAligned`, put in on 2026-12-12 against #9), a swipe coasts to its page at the scroll view's pace; over a whole 874-point page on its side that reads as a slow glide. Strips: their own rests are a custom scroll target, which keeps the scroll view's normal deceleration (0.998, measured) on its side only; upright they are view-aligned, at the fast one (0.99) | Pagers: the system's `.paging` again, now that a page is exactly the scroll view's width (measured, no inset). Strips: the fast deceleration set on their scroll view (`FastDeceleration`, set again after a turn) | A pager pages by the platform's paging with pages exactly the scroll view's width; a carousel with its own rests coasts at the fast pace | probe `D-log.txt`: paging on, pages at 0, 874, 1,748; strips at 0.99 both ways round | 2026-12-13, part D of this round; **not swiped by a finger** |
| 19 | (found by a probe, 2026-12-13) **The app hung turning back upright** from a phone's side, and SwiftUI warned "Invalid frame dimension" and "onChange(of: TabBarRowFrames) action tried to update multiple times per frame" | The room under the pages' content was worked out from where the tab bar's row stood on screen (a global frame read as it moved): through a turn it changed every frame, each change set every page's scroll margin again, and before its first layout the row read as zero, which made the room the whole screen | The room is worked out from heights above the bottom safe edge, from the bar's sizes, the footer's measured height and the lifted accessories' reach from the row's layout (`BottomRoom.tops`, `TabBarRow(onLifted:)`); nothing reads the bar's place on screen | A container's insets for its content come from sizes and rules, never from a sibling's position on screen | `BottomRoomTests`; probe D rerun through all four turns | 2026-12-13, part D of this round; not on a phone |

## Why HeaderFade exists

The package's default is Apple's scroll edge effect; **HeaderFade is the fallback for where the system's fails**. Each failure the system's effect had in this app, as first seen, and what a probe of the `.system` switch found on 2026-12-13 (iPhone 17 Pro simulator, iOS 26; pictures in `/tmp/pathglance-shots/v24/`, not on a phone; the owner's phone check is in the [watchlist](../watchlist.md)). The cause behind most of them: **the system draws its effect only under a `safeAreaBar` that holds controls it can see** (it tracks them as "pocket elements"; an empty bar, or one with only a clear spacer, gets none). A header laid *over* a pager, so that one header serves every page, is not in any page's bar.

| # | First seen | What was seen | Probe, 2026-12-13 | Verdict |
|---|---|---|---|---|
| H1 | 2026-12-03, the owner's phone | **The Issues tabs unblurred**: the rows readable behind the title and line tabs ([decision](../decisions/shared.md#d-20261203-01)) | Issues has no pinned bar of its own, so its pages' bars hold only the header's room. No effect view on any of the three pages, before or after swipes; rows sharp through "Issues" and the line tabs (`I-dark-portrait-issues-system.png` beside `-custom`) | **still fails**. In 2026-12-03 a hidden do-nothing button in each bar made it draw; that hack is not rebuilt |
| H2 | 2026-12-03, the owner's phone | **Too little blur behind the Widget tab's dots** | The strip (buttons) is in the bar: the effect is drawn on every shape's page after swipes and back, and rows under the strip and dots are blurred as much as the custom fade blurs them or more (`A-system-widget-*`, `side-dark-tabs.png`) | **no longer fails** in pictures; strength on a phone to judge |
| H3 | 2026-12-02 | **A sheet's drag broken by a glass header** (content that fitted at half height became scrollable by the header's height; three sheets) ([decision](../decisions/shared.md#d-20261202-13)) | The stops sheet at half height: inset 73, scroll room 98 (192 with a banner) under both effects; pushed up through the sheet's own drag it **rises** from 377 to 70 under both (`C-log.txt`, `I-log.txt`) | **no longer fails**: the inset is the header's height either way |
| H4 | 2026-12-13, this probe | **A sheet's header not blurred**: with the header over the card's scroll view, the stop sheet's banner and the Settings rows read sharp under the sheet's title | Fixed the UsualSpots way: with `.system` the card's header goes into its scroll view's bar (`glassHeaderInContainer`); the effect is then drawn (`side-dark-sheets2.png`, `side-light-sheets2.png`) | **fixed** in the container |
| H5 | 2026-12-02 (a UI test hung) | **The Trains header changing height fed the list back** ([decision](../decisions/shared.md#d-20261202-13)) | No loop: the list's inset stayed 306 upright and 226 on its side through four 300-point drags under both effects (`D-log.txt`). But the system's effect covers the whole bar, resting height and all: on its side, once the banners leave with the title, rows under the column names stay dimmed and blurred down to where the banners stood (`cmp-D-left-3.png`, left); the custom fade follows the room given back (`HeaderRoom`) | **the loop does not come back; the system's effect cannot follow a header part that comes and goes** |
| H6 | 2026-12-12, the custom fade | The header going solid after light/dark changes (bug #1 above) | Under `.system`: dark, light, dark again, turned both ways and back, on all three tabs: the effect stays as it was (`E-*`) | **not reproduced**: the system's effect has no held blur to lose |
| H7 | 2026-12-03 | Reduce Transparency | Both effects give way to the page's colour, solid; no blur (`rt-dark-*`, with the simulator's Reduce Transparency on) | **not reproduced** |
| H8 | 2026-12-03 | The system's effect **cannot be tuned**: no strength, no shape | Still so: the Header blur slider applies to Custom only | **still so, by design** |

**So the package needs both**: `.system` where the header and what is pinned sit in one scroll view's bar (a sheet, a popup, a list with a pinned bar of controls: UsualSpots' cases), and `.custom` where one header lies over a pager whose pages have no bar of controls (PathGlance's Issues tab), where a header part gives room back as it scrolls (the Trains banners on a phone's side), or where a strength is wanted. A rule worth making the package's (`TODO: iOS-65`): **a header over a pager with no pinned controls falls back to `.custom`**, or the package moves the header into each page's bar.

### New defaults recorded with these fixes (2026-12-13)

- **The room under scrolling content is the top padding above whatever is highest at the bottom**, and **`FullScreenView` brings a scroll view by default** ([Orientation, iPad and foldables](#orientation-ipad-and-foldables)).

- **The header effect is Apple's scroll edge effect by default, the custom fade the fallback**, one switch at the header container ([Header](#header-glass-and-fade), [Why HeaderFade exists](#why-headerfade-exists)). **Decided by the owner** the same day for both containers.
- **`HeaderContainerView` and `FooterContainerView` draw one `BlurView`**: the header's on, the footer's off (clear) and upside down ([One BlurView](#one-blurview-for-both-containers)).

- **A slider applies as it moves**, as the system's does; `applies: .onRelease` is the parameter (PathGlance's Header blur uses it). Text size is live again ([Settings rows](#settings-rows)).
- **The tab bar is over sheets and popups; a page's footer and floating buttons are under them**; a parameter puts the bar under ([Pinned footer](#pinned-footer)).
- **First content at rest starts half a padding clear of the fade's end** ([Header](#header-glass-and-fade)).
- **A pager and a carousel keep their selection across a size change; only a finger's swipe changes a carousel's choice** ([Underline tabs and the pager](#underline-tabs-and-the-pager), [Carousel](#carousel)).
- **A strip's peeks beside a housing are equal up to both screen edges** (chosen 2026-12-13; the debug comparison was removed) ([Carousel](#carousel)).

## What has not been seen on a phone (2026-12-12)

Solid banners; the page's sides beside the housing, both ways round, and a turn from one side to the other; the strip's rests by a swipe; banners leaving with the title; glass sheet headers and a sheet dragged at half height; the remade blurs after a change of appearance; the sliders' drag; the swipe-following underline; an iPad on its side. Each has a check in the [watchlist](../watchlist.md).
