# Moving PathGlance onto FolledoUI

> **What this is:** the step-by-step plan for this app's move onto FolledoUI, the UI package it shares with UsualSpots (ticket iOS-69, phase 4 of `usualspots/docs/planning/plans/shared-ui-package.md`). Nothing here is built (written 2026-12-17). **The finish line:** every view comes from FolledoUI or from this app's own pieces built on it, `PathGlance/DesignSystem/` keeps only what is PathGlance's alone, and **every screen looks and behaves exactly as it does today**.
> **Waits on:** FolledoUI 0.1.0 for the header and footer containers, rows and sections; 0.1.1 for the sheet, guides (alerts) and the shared popup; **0.2.0 for most of this app** (underline tabs and the pager, the tab bar and its accessories, the carousel, tags, banners, back to top, the hold-safe button, the slider). FolledoUI's plan: `FolledoUI/docs/plan/foundation-plan.md` §17 (release shape = its open item O9, pick b).
> **Working doc:** [folledoui-migration-session.md](folledoui-migration-session.md): decisions, questions for FolledoUI's session, the Android notes and where to resume. **Samuel's decisions of 2026-12-18** are there; in short: separate sessions (FolledoUI's may edit this plan and the working doc, never the code); **P0 now, P1 only after UsualSpots' M14**; pictures and comparisons without asking (O10); pieces move unchanged, UI changes after; PathGlance proves Skip; a missing piece is asked of FolledoUI, never built here; commits only when asked.
> **Owning docs it changes when built:** [components](../shared/components.md), [tokens](../shared/tokens.md), [UI](../shared/ui.md), the [FolledoUI handoff](../shared/folledoui-handoff.md), [`decisions/shared.md`](../decisions/shared.md). Open work: [`todos.md`](../todos.md) → "Moving the UI into FolledoUI".

## Summary

- **PathGlance moves after UsualSpots' move is done** (its M14; Samuel, 2026-12-18), family by family; only P0, the "before" pictures, runs now. Its App Store release already waits for FolledoUI (root `CLAUDE.md`).
- **Its look becomes a FolledoUI theme**: *UITheme.pathGlance*, the overrides FolledoUI already draws as its "PathGlance's overrides" sample (16-point sides, 22 cards, 28 sheet corners, PATH blue, the custom fade with 14 under the header, the tab bar staying over sheets, side-by-side alert answers). Set once in `ContentView`'s root, never in a screen.
- **`.uiLayoutMode(.portraitOnly)`**: the app turns on its side (iPhone only, upright and both landscapes) but keeps one column and the same look in every orientation (decided 2026-12-12). In FolledoUI `.portraitOnly` means "never a wide layout", not "locked upright".
- **No namespace clash**: PathGlance has no `UI` enum; its components (`FoldCard`, `RadioRow`, `appSheet`, `glassHeader`…) are replaced by `UI.<Kind>` factories call site by call site.
- **Strings stay English and stay where they are**: a literal becomes a `UI.Words` key that, with no String Catalog in the app, shows as written; text built at runtime goes in as `.verbatim(_:)`. Close, Done and the other built-in actions gain FolledoUI's words in every language it ships.
- **Timeline (replanned 2026-12-18):** P0 Fri Dec 18 – Mon Dec 21; P1 starts the working day after UsualSpots' M14 (about Thu 2027-01-14 on its timeline), so about **Fri Jan 15 to Wed Jan 27** for P1–P8 if FolledoUI's `0.2.0-a`, `-c` and `-d` have landed by then; then the Android proof. The dates follow UsualSpots' and are moved with them. ("Core done" about Fri 2027-01-08 was the plan of 2026-12-17, replaced.)
- **About 9 session-days**, in small steps, each one a commit that builds, keeps the unit tests and the 85% coverage floor, and matches the baseline pictures within their measured noise.
- **Pictures and comparisons run without asking** for this move only (FolledoUI's open item O10, allowed by Samuel 2026-12-18).

## Contents

- [What it waits on](#what-it-waits-on)
- [Package setup](#package-setup)
- [The theme and the layout mode](#the-theme-and-the-layout-mode)
- [Old component → FolledoUI, with counts](#old-component--folledoui-with-counts)
- [Strings](#strings)
- [Proving it looks the same](#proving-it-looks-the-same)
- [The steps, in order](#the-steps-in-order)
- [What gets deleted](#what-gets-deleted)
- [Rules that change](#rules-that-change)
- [Tests, coverage and checks](#tests-coverage-and-checks)
- [How work is tracked and tested](#how-work-is-tracked-and-tested)
- [Rollback](#rollback)
- [Risks](#risks)
- [Android](#android)
- [Docs to update after the move](#docs-to-update-after-the-move)
- [Gaps found in FolledoUI's plan](#gaps-found-in-folledouis-plan)
- [Open questions](#open-questions)

## What it waits on

| Steps | Needs FolledoUI | Families |
|---|---|---|
| P0–P2: baselines, the package line, the theme | nothing for P0 (O10 allowed 2026-12-18); **UsualSpots' M14** and the skeleton (by path) for P1; **0.1.0** for P2 | — |
| P3–P4 | **0.1.0** | the header and footer containers (`glassHeader`, `underGlassHeader`, `HeaderEffect`, `BlurView` — FolledoUI already holds PathGlance's fade), rows and fold cards as sections |
| P5 | **0.1.1** | `AppSheet` and `SheetMetrics`, the guides (`Guide`, `GuideView`, `WideButton`), the shared popup (`AppPopup`) |
| P6 | **`0.2.0-a`** (FolledoUI's fourth lane, during 0.1.1) | `UnderlineTabs` and the pager, `TabBarRow` and its accessories |
| P7–P8 | **`0.2.0-c`, `-d`** (tagged one family group at a time) | `Carousel` and page dots, `Tag` and `TagFlow`, `IssueBanner…`, `BackToTop`, `HoldSafeButton` / `HoldMark`, `SliderRow`, `PopoverMenu`, `PinnedFooter`, `FullScreenView`, `LabelDivider` |
| Never | — | the app's own: `StationMenu`, `StationChoice` (move to `Features/` first, they name `Station` and `AppModel`), `LoadingScreen` / `TrainLoader` / `TrainRun`, `LineMarks`, `StatusDot`, `CountRow` (unless FolledoUI takes the edit-bar pattern), the widget's views |

**Also first**: UsualSpots' whole move (M0–M14) is done before P1 (Samuel, 2026-12-18), so every option UsualSpots needed is already in FolledoUI. Before that rule, the plan read: UsualSpots' first families should have landed on 0.1.0 (its plan, `usualspots/docs/planning/plans/folledoui-migration.md`), so an option PathGlance needs that UsualSpots doesn't is found in FolledoUI, not here.

## Package setup

- **By path while working on both** (`../FolledoUI`, beside *PathSchedule*), then **pinned `exact:`** from the release the step needs (Xcode → Package Dependencies → Exact Version).
- Link **`FolledoUI`** to the app target; ***FolledoTokens*** alone to the widget (`PathGlanceWidget`) if a widget view reads a theme value (today it reads none: 0 uses of `Theme.` there).
- **Trust & Enable** the `skipstone` plugin the first time Xcode resolves the package (Skip's, used to make FolledoUI's Android side; nothing of Skip ships in this app).
- **Every command-line build gets `-skipPackagePluginValidation`**: `scripts/coverage.py` (its `xcodebuild test`), `scripts/build_release.sh` (lines 255, 407 — the test run and the archive; `-exportArchive` doesn't build), the commands in [`ui-tests.md`](ui-tests.md) and [`testing.md`](testing.md) (line 78, the coverage run), and the new *scripts/shots.sh*. Not running `build_release.sh` to check it (root rule 7): the archive line is checked by Samuel's next release.
- **No new tools for the app.** Xcode's MCP (`xcrun mcpbridge`: previews and build errors for a Claude session) and sosumi (Apple's documentation for a session) are optional helpers, never required; neither ships in the app or runs in its checks. FolledoUI keeps them for its own work (*FolledoUI/docs/plan/foundation-plan.md* → Tooling, open item O6).
- **Clean build time** (FolledoUI's P25, done for this app too): a clean `xcodebuild build` before P1 and after, both times in the P1 commit.
- Six Skip packages appear in *Package.resolved*, pinned by FolledoUI.

## The theme and the layout mode

PathGlance's overrides already exist in FolledoUI, as the sample theme its Playground calls "PathGlance's overrides" (*UITheme.sampleOverrides*, values from this app's `Theme.swift` and the handoff). The app writes its own copy once, at P2:

```swift
// PathGlance/App/UITheme+PathGlance.swift — the app's only theme code
import FolledoUI

extension UITheme {
    /// FolledoUI's defaults with PathGlance's overrides: PATH blue (the AccentColor asset,
    /// which .standard already reads), 16 sides, 22 cards, 28 sheets, its own fade.
    static let pathGlance = UITheme.standard.with { t in
        t.spacing.contentSide = 16
        t.spacing.underHeader = 14
        t.radius.card = 22
        t.radius.sheet = 28
        t.motion.standard = .easeInOut(duration: 0.25)
        t.motion.quick = .easeOut(duration: 0.25)
        t.notice.close = .trailing
        t.notice.border = .hairline
        t.header.background = .fade
        t.sheet.tabBar = .stays
        t.alert.buttons = .sideBySide
    }
}
```

```swift
// PathGlance/App/PathGlanceApp.swift — at the root, once
ContentView()
    .uiTheme(.pathGlance)
    .uiLayoutMode(.portraitOnly)
```

| PathGlance today (`DesignSystem/Tokens/Theme.swift`, 47 statics; [tokens](../shared/tokens.md)) | FolledoUI | Note |
|---|---|---|
| `Theme.Spacing.contentSide` 16, `underHeader` (a share of `top`, 14) | `t.spacing.contentSide`, `t.spacing.underHeader` | the one top padding and its shares (`TopPadding`, decided 2026-12-13) need FolledoUI to take "shares of one top padding" — [gaps](#gaps-found-in-folledouis-plan) |
| `Theme.Colors.brand` = `AccentColor` | `.standard`'s accent reads the asset | nothing to set |
| `Theme.Header.effect = .custom`, `HeaderBlur` 0.75 of Apple's | `t.header.background = .fade`, FolledoUI's default softness | the same numbers (FolledoUI took them from here) |
| `Theme.Motion` (31 uses in screens; `mark`, `row`, `rows(n)`, `section`, `sheet`, `duration(changes:)`) | `t.motion.standard`, `.quick`; the rest stays the app's (*AppMotion*) | FolledoUI has two curves; PathGlance's "by how much changes" scale is its own until FolledoUI takes it |
| `Theme.Spacing` in screens (104 uses), `Theme.Size` (16), `Theme.Colors` (20) | `@Environment(\.uiTheme) theme` where FolledoUI has the "for" name; the app's own values in *AppTokens* | screens still hold no numbers |

**Layout mode** (checked 2026-12-17 in `PathGlance.xcodeproj`): `TARGETED_DEVICE_FAMILY = 1` (iPhone only), *UISupportedInterfaceOrientations_iPhone* = portrait, landscape left, landscape right. The app turns, and keeps the same look in every orientation (decided 2026-12-12) with one exception: a tall pinned part is released in a compact height (decided 2026-12-12). So `.portraitOnly`: no FolledoUI piece goes wide; the rotation stays allowed. The compact-height exception is a height rule FolledoUI's room (width only) doesn't read yet: [gaps](#gaps-found-in-folledouis-plan).

## Old component → FolledoUI, with counts

Counts are uses in `PathGlance/Features/` and `PathGlance/App/` (grep, 2026-12-17).

| PathGlance today | Uses | FolledoUI | In | Note |
|---|---|---|---|---|
| `glassHeader` / `glassHeaderInContainer` (header fade), `underGlassHeader`, `HeaderEffect`, `BlurView`, `HeaderFadeStyle`, `HeaderContainerView`, `FooterContainerView` | 4 + 2, 2, 8, — | `.uiPinnedBarTop { }`, `.uiHeaderContainer { }`, `.uiUnderHeader { }`, `.uiFooterContainer()`, `t.header.background` | 0.1.0 | FolledoUI's are PathGlance's own code moved up (2026-12-14) |
| `TabTitle` and `RoundButton` in a header | 5 (`RoundButton`) | `UI.Header.title(…).actions([…])` with built-in *UIAction*s | 0.1.0 | the English-only "Close" becomes FolledoUI's `.close` |
| `FoldCard` | 25 | `UI.Section.plain(…).detail(…).folding(…)` | 0.1.0 | `FoldCard` reads `AppModel.foldedSections`; the binding comes from the screen |
| `RadioRow` | 12 | `UI.Row.choice(…)` | 0.1.0 | with its own label view: [gaps](#gaps-found-in-folledouis-plan) |
| `LinkRow`, `OpenRow`, `DetailRow` | 7, 1, 5 | `UI.Row.link`, `.opensSheet`, `.info` + `.accessories([.value(…)])` | 0.1.0 | |
| `WideButton` | 3 | `UI.Button.primary` / `.secondary` | 0.1.0 | |
| `AppSheet` (`.appSheet(item:isCovered:title:style:)`), `SheetMetrics`, `SheetDragTracker`, `SheetScrollEdges` | 6 | `UI.Sheet` and its host; the half and full rests as `t.sheet` values | 0.1.1 | the sheet rests and drags are PathGlance's numbers; FolledoUI's sheet comes from UsualSpots — where they differ is a question for Samuel |
| `Guide`, `GuideView` (guides and alerts) | 17, 1 | `UI.Alert` | 0.1.1 | `Guide`'s factories name the app's settings and words: the view goes, the factories stay (todos) |
| `AppPopup` | — | the package's popup host with the app's case list | 0.1.1 | |
| `UnderlineTabs`, the pagers (Trains lazy, Issues and Widget eager) | 5 | `UI.TabView` / the underline tabs and pager | 0.2.0 | the pager asks only `Hashable`, eager by default, a lazy switch (todos, 2026-12-11) |
| `TabBarRow`, `TabBarAccessory`, `BarGlass`, `TabSlide` | 2 | the tab bar and its accessories | 0.2.0 | |
| `Carousel`, `PageDots`, `StripMetrics` | 3 | the strip with peeks | 0.2.0 | |
| `Tag`, `TagFlow` | 8, 1 | tags and the tag flow | 0.2.0 | |
| `IssueBannerStack`, `IssueBanner` | 2 | `UI.Notice` (decided 2026-12-13) | 0.2.0 | X and border from the theme (`t.notice`) |
| `BackToTop`, `ScrollRun` | 4 | back to top | 0.2.0 | |
| `HoldSafeButton`, `HoldMark` | 6 | the hold-safe button | 0.2.0 | first up from PathGlance in FolledoUI's original plan |
| `SliderRow` (`SliderSteps`, `SliderReset`…) | 3 | `UI.Slider` (`.stepped`) | 0.2.0 | |
| `PopoverMenu`, `PopoverRadioRow` | 1, 1 | *UI.Popover* / `UI.Menu` | 0.2.0 | |
| `PinnedFooter` (`.pinnedFooter`) | 2 | the pinned footer and its button pair | 0.2.0 | Cancel and Save words only, filling the width (decided 2026-12-13) |
| `FullScreenView`, `ContentWidth`, `BottomRoom`, `ScreenLayers`, `PageSides` (`.reachingPageSides`) | 7, —, 5, 2, 3 | the full-screen container; page sides are FolledoUI candidates | 0.2.0 | page sides beside the sensor housing: [gaps](#gaps-found-in-folledouis-plan) |
| `LabelDivider`, `SplitRail`, `SplitRing` | 2 | dividers | 0.2.0 | `SplitRail` / `SplitRing` stay the app's (trains) |
| `StationMenu`, `StationChoice`, `LoadingScreen`, `TrainLoader`, `LineMarks`, `StatusDot`, `CountRow` | 3, 4, 2, —, —, 3, 3 | stay the app's | never | built on FolledoUI's pieces where they use rows or buttons |

**Before and after**, from `PathGlance/Features/Widget/WidgetView.swift:614`:

```swift
// Before
FoldCard(id: "widget-font", title: "Font", value: model.fontStyle.name) {
    ForEach(WidgetFontStyle.allCases) { style in
        RadioRow(isSelected: model.fontStyle == style) {
            model.fontStyle = style
        } label: {
            FontSample(style)
        }
    }
}
```

```swift
// After (P4): a foldable section of choice rows; the label is the app's own view
UI.Section.plain("Font") {
    ForEach(WidgetFontStyle.allCases) { style in
        UI.Row.choice(isSelected: model.fontStyle == style) {
            model.fontStyle = style
        } label: {
            FontSample(style)
        }
    }
}
.detail(.verbatim(model.fontStyle.name))
.folding(model.isOpenBinding("widget-font"))
```

(*FontSample* stands for the label's `VStack` of two `Text`s, which becomes a small view of its own in the same step, as PathGlance's "a file either draws or decides" rule wants.)

From `PathGlance/Features/Trains/TrainsView.swift:140`:

```swift
// Before
.appSheet(item: $sheet, isCovered: model.popup != nil, title: sheetTitle) { sheet in
    sheetContent(sheet)
}
```

```swift
// After (P5): FolledoUI's sheet; the title is the header's, Close a built-in
.uiSheet(item: $sheet) { sheet in
    sheetContent(sheet)
        .uiSheetHeader(.verbatim(sheetTitle))
}
```

(The exact `UI.Sheet` API is FolledoUI 0.1.1's, built from UsualSpots' sheet; this shape is illustrative and is replaced by the real one in P5's commit.)

## Strings

- **Today**: English only, no String Catalog in the app; screens write literals (`Text("Go to date")`, 45 in `Features/`) and build sentences in plain types (`RowWords`, `TrainRowWords`, `WidgetWords`, tested).
- **With FolledoUI**: a literal passed to a piece is a `UI.Words` key; with no catalog it shows as written, so nothing changes on screen. A string built at runtime (a station's name, `TrainRowWords`' sentences) goes in as `.verbatim(text)`.
- **What improves**: FolledoUI's built-in actions (Close, Done, Back, Share, Settings, Info…) carry their own words and VoiceOver labels, which ends the English-only "Close" (root `CLAUDE.md`, FolledoUI rule 3).
- **What could go wrong: half-translated screens.** FolledoUI ships its built-ins' words in several languages, but PathGlance is English only (`developmentRegion = en`, `knownRegions` en and Base). iOS picks a bundle's language from the languages *the app* declares, so a phone set to Spanish should still show "Close"; but a framework's strings can follow the device where the main bundle declares nothing, so **P3 checks it**: the simulator set to Spanish (`-AppleLanguages "(es)"`), every header and sheet — every word English. If a built-in shows in Spanish, **the fix is the app's `Info.plist` key `CFBundleLocalizations = [en]`** (the app says it speaks English only), not a FolledoUI change; if that isn't enough, FolledoUI is asked for an option that limits its built-ins to the app's languages.
- **No bridge generator** is needed (UsualSpots needs one for its *L10n*); if PathGlance is localized later, its literals become keys in a new String Catalog without touching the call sites.

## Proving it looks the same

PathGlance has no screenshot script, and runs no UI tests without the owner's word (root rule 3). The move needs a before-and-after picture of every screen that a machine can compare, so P0 adds one, built like the probes `ui-tests.md` describes (the app launched with its launch arguments, `xcrun simctl io … screenshot`). **Pictures must not move between two runs of the same build**, which today they would: the Trains tab follows the clock and the live feed (`Features/Trains/TrainsBoard.swift`, `Data/TrainList.swift`).

| Part | What it does |
|---|---|
| **A frozen clock** | a Debug-only launch argument, `-fixedNow <ISO date>`, freezes the app's "now" at that instant (a plain type with a unit test, the testing rule) |
| **No live data at all** | a Debug-only `-offlineFeed YES` turns the realtime feed off and draws the trains from the schedule at the frozen time (or from `-stagedScene`'s made-up state); with `-sampleBanners YES` and `-sampleWidgetData YES` (both existing), **every scene shoots only staged or offline data**. A unit test checks that the feed isn't asked for while it's on |
| **A fixed status bar** | `xcrun simctl status_bar <sim> override --time 9:41 --dataNetwork wifi --wifiBars 3 --cellularBars 4 --batteryState charged --batteryLevel 100` before a run, cleared after |
| ***scripts/shots.sh*** (new; its purpose at its top as `scripts/CLAUDE.md` asks) | launches each scene — each tab (`-startTab`), each look (`-trainsLook`), the banners, a staged outage, the Widget tab's shapes, the sheets (stops, date picker), the guides, the welcome note, the largest text (`-textSizeOffset`), Spanish for P3's check — upright and on its side (a Debug launch argument, `-forceLandscape YES`, since the simulator can't be turned from the command line). **Full resolution, never resized**, into `~/Library/Caches/PathGlance/migration/<label>/` (not the repo: about 40 full-size pictures; the baseline can be recorded again from the tag at any time because nothing in it moves). It waits until two pictures in a row are identical (at most 15 s), not a fixed sleep |
| **Named masks** | *scripts/shots-masks.json*: per scene, named rectangles left out of the comparison, each with a reason — expected to be few or none, since nothing is live (the loading screen's moving train is shot after it ends). **`trains-date` ("Go to date") is left out of the comparison whole** (2026-12-20): it stands at the real today so the calendar's marks agree, and its date changes each run ([demo](demo.md#go-to-date-stands-at-today)) |
| **The comparison** | UsualSpots' `compare-shots.swift` (CoreGraphics; copied into `scripts/`): a pixel differs when a colour channel moves by more than the measured noise; a scene fails when more pixels differ outside its masks than its limit; **every failure writes a diff image** (before, after, the differing pixels in red) |
| **Noise, measured** | P0 records the baseline **twice** from the tag `pg-pre-folledoui` and compares them; the limits are set just above what two runs differ by — **a channel delta of noise + 2 (of 255), at most noise + 24 differing pixels per scene** — and written into the masks file with the date |

Also:

- **Unit tests and coverage** stay green throughout; the design system's tests that move to FolledoUI with their code (`HeaderFadeTests`, `BlurViewTests`, `BottomRoomTests`, `ContentWidthTests`, `PagerTurnTests`, `DesignSystemRulesTests`, `BackToTopTests`…) are deleted here only when FolledoUI has them (its guard G-017 already lists `HeaderFadeTests`).
- **On a phone**: Samuel checks the header fade and a sheet's drag by hand at P3 and P5 (motion and blur aren't in a still picture); anything unseen goes in [`watchlist.md`](../watchlist.md).
- **Root rule 3 is broken on purpose, only for this move**: the pictures are taken and compared at every step without asking (FolledoUI's open item **O10**, allowed by Samuel 2026-12-18).

## The steps, in order

Each step: one AI session, one or a few commits, builds clean, tests and coverage pass, the pictures match. Estimates in session-days.

| Step | What | Waits on | Est. |
|---|---|---|---|
| **P0** (now; part done 2026-12-18: the launch arguments, `shots.sh` and 16 baseline pictures, see the [working doc](folledoui-migration-session.md#where-to-resume)) | `-fixedNow`, `-offlineFeed`, `-forceLandscape` (each with its unit test), *scripts/shots.sh*, the masks file, the comparison; the baseline recorded twice and the noise measured; tag `pg-pre-folledoui`; `StationMenu` and `StationChoice` moved to `Features/` (they name the app) | nothing (O10 allowed 2026-12-18) | 2 |
| **P1** | The package by path; `-skipPackagePluginValidation` in `coverage.py`, `build_release.sh`, `ui-tests.md`, `testing.md`, `shots.sh`; clean build time before and after | **UsualSpots' M14**; FolledoUI's skeleton | 0.5 |
| **P2** | *UITheme.pathGlance* and `.uiLayoutMode(.portraitOnly)` at the root; screens unchanged | FolledoUI 0.1.0 | 0.5 |
| **P3** | The header and footer containers: `glassHeader…` → `.uiPinnedBarTop` / `.uiHeaderContainer`, `HeaderEffect` → `t.header.background`; `RoundButton`s in headers → *UIAction* built-ins; **the Spanish check** (above) | P2 | 1 |
| **P4** | Rows and fold cards: `FoldCard` → `UI.Section`, `RadioRow`, `LinkRow`, `OpenRow`, `DetailRow` → `UI.Row.<kind>`; `WideButton` → `UI.Button` | P3 | 1 |
| **P5** | `AppSheet` → `UI.Sheet`; `Guide` → `UI.Alert`; `AppPopup` on the package's host | FolledoUI 0.1.1 | 1.5 |
| **P6** | Underline tabs, the pager, the tab bar and its accessories (back to top waits for `0.2.0-d`) (back to top waits for `0.2.0-d`); no longer early: since 2026-12-18 it runs in order, after P5 | FolledoUI `0.2.0-a` | 1 |
| **P7** | Carousel, tags, banners (`UI.Notice`), the hold-safe button, back to top, the slider, the popover menu, the pinned footer — one commit per FolledoUI tag as it lands | `0.2.0-c`, `-d` | 1 |
| **P8** | Full screens and page sides; what's left of `DesignSystem/` is the app's own; docs; the `TODO: iOS-69` markers (27 today) all gone | P7 | 0.5 |

**About 9 session-days.** On the timeline (replanned 2026-12-18): P0 Fri Dec 18 – Mon Dec 21; then nothing until UsualSpots' M14 (about Thu Jan 14); P1–P2 Fri Jan 15; P3 Mon Jan 18; P4 Tue Jan 19; P5 Wed Jan 20 – Thu Jan 21; P6 Fri Jan 22; P7 Mon Jan 25 – Tue Jan 26; P8 Wed Jan 27; then the Android proof ([Android](#android)). Replaced: the plan of 2026-12-17 had P1 on Tue Dec 22 and core done on Thu Jan 7, with P6 early on `0.2.0-a`. PathGlance's sessions run beside UsualSpots' (different repos), never two in this tree at once (root rule 1).

## What gets deleted

| After | From `PathGlance/DesignSystem/` (48 files today) |
|---|---|
| P3 | `UI/Header/` (`HeaderEffect`, `HeaderFade`, `HeaderFadeStyle`, `HeaderProfile`, `ScreenTurnReader`; `PageSides` waits for P8), `UI/Blur/` |
| P4 | the generic rows in `UI/Rows/Rows.swift` (`FoldCard`, `RadioRow`, `LinkRow`, `OpenRow`, `DetailRow`, `ToggleRow`), `RowRules.swift`'s generic parts, `WideButton` |
| P5 | `UI/Sheet/` (`AppSheet`, `SheetMetrics`), `UI/Alert/` (`GuideView`; `Guide`'s app factories move to `Features/`) |
| P6 | `UI/Tabs/` (`UnderlineTabs`, `TabBarRow`, `BarGlass`, `TabSlide`, `TabBarAccessoryRules`), `UI/BackToTop/` |
| P7 | `UI/Carousel/`, `UI/Tags/`, `UI/Banner/`, `UI/Popover/PopoverMenu.swift`, `UI/Footer/`, the slider rows, `HoldSafeButton` |
| P8 | `UI/Layout/` (as FolledoUI takes full screens and page sides), `Tokens/Theme.swift` (what's left becomes *AppTokens* and *AppMotion*) |

Their unit tests go with them to FolledoUI, or are deleted when FolledoUI's cover the same rule; `scripts/coverage.py`'s list shrinks accordingly.

## Rules that change

| Rule today | Where | What changes | Why | When |
|---|---|---|---|---|
| **"No UI tests unless the owner says"** | root `CLAUDE.md` rule 3 | **broken on purpose, only for this move**: the baseline pictures (P0) and a capture and comparison at the end of every step run without asking each time; the existing UI tests still don't run unless he says | a move that must look the same can only be proved by pictures from before it | P0 (O10 allowed 2026-12-18) |
| "Before building any piece of UI, look for it in UsualSpots" | root `CLAUDE.md` → FolledoUI, item 1; `DesignSystem/CLAUDE.md` rule 2 | look in FolledoUI first (`FolledoUI/CATALOG.md`, its `folledoui` skill), then UsualSpots | FolledoUI exists and has the pieces | P1 |
| "Every FolledoUI view has two ways in … an initializer that takes any content" | root `CLAUDE.md` → FolledoUI, item 6 | factories per variant, typed modifiers, and a `content` factory; no public initializers | FolledoUI lock 3 (decided 2026-12-17) | P1 |
| "Numbers are tokens … added to `Theme` and to `tokens.md`" | `DesignSystem/CLAUDE.md` rule 4 | shared values are FolledoUI's theme (`t.spacing…`, read from the environment); a new shared value is asked of FolledoUI; app-only values in *AppTokens* | the theme is FolledoUI's | P2 |
| "Header buttons and close buttons live here … never with an English-only label" | root `CLAUDE.md` item 3; `DesignSystem/CLAUDE.md` rule 5 | done by FolledoUI's built-in actions; the rule becomes "headers take *UIAction*s" | FolledoUI owns header buttons | P3 |
| "Nothing here names the app" | `DesignSystem/CLAUDE.md` rule 1 | FolledoUI's boundary lint holds it for the package; what stays in `DesignSystem/` is the app's own and may name it | the boundary moved to the package | P8 |
| "Ticket ids in code: `TODO: iOS-69`" | root `CLAUDE.md` rule 11 | each marker is removed with its code; rule 11 goes at P8 | the move is the ticket | P8 |
| "Nothing outside this repo is edited (usualspots is read-only reference)" | root `CLAUDE.md` rule 12 | unchanged: a FolledoUI change is made from a FolledoUI session, never from here; this plan lists what to ask for ([gaps](#gaps-found-in-folledouis-plan)) | — | — |
| Header effect `Theme.Header.effect`, `HeaderBlur` | [tokens](../shared/tokens.md), [handoff](../shared/folledoui-handoff.md) | `t.header.background = .fade` and FolledoUI's softness | moved up 2026-12-14 | P3 |
| "Every decision is dated and written twice" | root `CLAUDE.md` rule 8 | unchanged; a piece's rules that FolledoUI now owns are replaced in `components.md` by a link to FolledoUI's piece doc, with a dated `decisions/shared.md` entry saying so | one owner per rule | P3–P8 |

## Tests, coverage and checks

- **Unit tests and `scripts/coverage.py`** (85% for every logic file) pass after every step (root rule 4). Logic that moves to FolledoUI takes its tests there; `coverage.py`'s file list loses it in the same commit.
- **`scripts/check_docs.py`** (every name the docs quote is in the code): run after each step; the docs that quote a deleted component are rewritten in the same step.
- **No UI tests** unless Samuel says (root rule 3); `PathGlanceUITests/` keeps compiling: its queries by accessibility id are checked against FolledoUI's identifiers at P3–P5 (FolledoUI's question 69 gives the identifier scope).
- **FolledoUI's app lint** (`folledo-lint app`, its 0.2.0) is added to a check script when it ships: no `.uiTheme { }` in a screen, `// ui-custom:` on every `UI.Custom`.

## How work is tracked and tested

- **No board here** ([docs README](../README.md)): each step is a dated line in [`todos.md`](../todos.md) → "Moving the UI into FolledoUI", ticked when done. The umbrella ticket is iOS-69 on UsualSpots' Notion board (sub-epic Sub-17), moved by the UsualSpots side.
- **Commits** are plain sentences saying what the app now does (root rule 2), e.g. "Settings and the Widget tab's fold cards and choice rows come from FolledoUI's sections and rows; they look and work as before (40 of 40 pictures match)."
- **How Samuel tests a step**: open the tabs the step names, on the simulator or the phone; nothing should look or move differently; the step's commit says which pictures it compared and what was checked by hand. Anything only seen in the simulator goes in [`watchlist.md`](../watchlist.md).

## Rollback

Every step is its own commit(s): revert them and the app is back on the previous step, which the pictures prove. While FolledoUI is used by path, a FolledoUI change that breaks this app is reverted there; once pinned, this app stays on its pin until a fixed FolledoUI version is tagged.

## Risks

| Risk | Mitigation |
|---|---|
| FolledoUI's sheet (from UsualSpots) rests and drags differently from `AppSheet` | the difference is a question for Samuel, never settled quietly (root `CLAUDE.md` item 7); PathGlance's numbers become theme values if he keeps them |
| The tall pinned part's compact-height rule has no home in FolledoUI (room is width only) | stays as the app's code on top of FolledoUI's header until FolledoUI reads height ([gaps](#gaps-found-in-folledouis-plan)) |
| Live data makes pictures differ | `-fixedNow`, `-offlineFeed` and the sample data (P0); the baseline recorded twice to measure what's left |
| Blur and motion aren't in pictures | checked on the phone at P3 and P5; the watchlist |
| Coverage drops below 85% as logic files leave | each step removes the moved files from `coverage.py`'s list with their tests |

## Android

**PathGlance proves Skip** (Samuel, 2026-12-18; replaces "a separate decision, not part of this move" of 2026-12-17): UsualSpots' Android moves to Skip only after PathGlance runs on Android with it. **After P8**, the app's three tabs are built for Android through Skip; the widgets have no Skip path (WidgetKit), so they are written for Android in Kotlin with Jetpack Glance in the Skip project's Kotlin side, as home screen widgets (most Android phones have no lock screen widgets), reusing the rules in `Shared/` if Skip converts them (S1, decided 2026-12-18). Everything learned — setup, what had to change, what Skip couldn't do — is written in the working doc's [Android with Skip](folledoui-migration-session.md#android-with-skip-what-we-learn) so UsualSpots can follow it. Until FolledoUI's Android Playground has been checked, its pieces on Android are "compiles; not looked at". [`port/README.md`](../port/README.md) holds what a port needs.

## Docs to update after the move

None changed by this plan yet; each is changed in the step named.

| Doc | What changes | Step |
|---|---|---|
| Root `CLAUDE.md` → "The UI is moving into a shared package" | becomes "The UI is FolledoUI": look in FolledoUI first, factories, the theme at the root; items 1, 3, 6 rewritten; rule 11 removed | P1, P8 |
| `PathGlance/DesignSystem/CLAUDE.md` | rules 1, 2, 4, 5 rewritten for "the app's own pieces on FolledoUI" | P2, P8 |
| [`shared/components.md`](../shared/components.md) | each moved component's section → a link to FolledoUI's piece doc and the theme line PathGlance sets | P3–P8 |
| [`shared/tokens.md`](../shared/tokens.md) | the theme's values → *UITheme.pathGlance*; app-only tokens | P2 |
| [`shared/ui.md`](../shared/ui.md) | the reasons that moved to FolledoUI → links | P3–P8 |
| [`shared/folledoui-handoff.md`](../shared/folledoui-handoff.md) | marked done piece by piece; deleted at P8 (FolledoUI's docs own it) | P8 |
| [`decisions/shared.md`](../decisions/shared.md) and its index | a dated entry per step ("now FolledoUI's …") | P3–P8 |
| [`process/ui-tests.md`](ui-tests.md) | the build flag; `-fixedNow`; `shots.sh` | P0, P1 |
| [`todos.md`](../todos.md) → "Moving the UI into FolledoUI" | the steps as lines (one added with this plan) | each step |

## Gaps found in FolledoUI's plan

Things this app needs that FolledoUI's plan doesn't name yet. **This session tells Samuel what to ask FolledoUI's session** and builds none of it here (Samuel, 2026-12-18); the working doc keeps the [list as asked](folledoui-migration-session.md#questions-for-folledouis-session):

1. **A choice row whose label is the app's own view** (each font drawn in itself): `UI.Row.choice(isSelected:) { } label: { }`.
2. **Reading the height**: the tall pinned part released in a compact height (decided 2026-12-12) needs FolledoUI to say "compact height", which *UIRoom* (width) doesn't.
3. **One top padding and its shares** (`TopPadding`, decided 2026-12-13) and **page sides beside the sensor housing** (`PageSides`): candidate defaults in FolledoUI's `from-pathglance.md`, not yet in its families.
4. **The motion scale by how much changes** (`Theme.Motion.duration(changes:)`): FolledoUI's *UIMotion* has two curves.
5. **`.portraitOnly`'s name**: for an app that turns but never goes wide (this one) the name reads like an orientation lock; FolledoUI's lock 5 chose it — worth a one-line doc note in FolledoUI, or a rename if Samuel wants.

## Open questions

- ~~**Pictures and comparisons without asking** (O10)~~: allowed for this move only (Samuel, 2026-12-18).

- **Sheet rests and drags**: FolledoUI's sheet is UsualSpots'; PathGlance's half and full rests and its drag rules differ in places. Keep PathGlance's as theme values (pick: the look stays the same, as the move promises) · take UsualSpots' · decide per rule. Samuel decides; asked when FolledoUI 0.1.1's sheet lands.
- **The landscape pictures**: a Debug launch argument that turns the app (pick: repeatable) · by hand once per step · skip landscape pictures and check on the phone.
