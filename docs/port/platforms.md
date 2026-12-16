# Platforms: what is iOS-only, and what a port needs instead

> **Code:** `PathGlanceWidget/PathGlanceWidget.swift`, `Shared/SharedStore.swift`, `Shared/SharedFeed.swift`, `PathGlance/App/AppInfo.swift`, `PathGlance/Data/LocationService.swift`, `PathGlance/DesignSystem/UI/Header/HeaderFade.swift`, `PathGlance/App/ContentView.swift`, `PathGlance/DesignSystem/UI/Rows/CountRow.swift`

## Summary

- **Each section says what the iOS piece does for the rider first**, then what Android and the web have for the same job. Keep the job; choose the means.
- **The rules do not change.** What a widget writes, how many trains fit, when data counts as old: all of it is in the rule pages and is the same on every platform. Only who draws it and who wakes it differ.
- **Suggestions for Android and the web are suggestions.** They were not built or tried. Not verified: every statement here about what Android or a browser offers; check it against that platform's current documentation before relying on it.

## At a glance

| iOS piece | What it does for the rider | Android | Web |
|---|---|---|---|
| Lock screen widgets (WidgetKit accessory families) | The next trains without opening the app | Home screen widgets (Glance or `RemoteViews`), three sizes; a lock screen where the phone allows one | None. An installable page (PWA) that opens on the train list; perhaps a notification that stays |
| Timeline with a reload budget | The widget stays true while the phone sleeps | A scheduled worker and the widget's own update; an exact alarm only if minutes must tick | A timer while the page is open |
| App Group container and suite | The app and the widgets read one set of settings and files | One process: a single store (DataStore or preferences, plus files) | `localStorage` or IndexedDB |
| File coordination and atomic writes | Two processes never corrupt the issue log | A lock or a database transaction | One tab at a time, or a lock across tabs |
| Background refresh task | Issues and the schedule stay fresh unopened | WorkManager, periodic | None unless a server does it |
| Core Location with regions | The station follows the rider | Fused location; geofences for the same 200 m circles | The browser's geolocation, only while open |
| StoreKit distribution check | Tip links hidden in the App Store copy | The installer's name, or a build flavour | A build setting |
| Header fade (stacked backdrop blurs) | Rows show through the header, blurred more toward the top | A blur render effect behind the header, or a gradient scrim | `backdrop-filter` with `mask-image` |
| Liquid Glass tab bar and buttons | A floating bar with a station button beside it | A floating bottom bar of the port's own | A fixed bottom bar |
| Haptics | Four small confirmations | The matching haptic constants | None, or the vibration call where there is one |
| SF Symbols | About sixty icons | Material Symbols | Any icon set |
| Dynamic Type | Text follows the phone's size, within limits | Font scale, held to the same range | The page's root font size |
| System text measuring (`ViewThatFits`) | A train is dropped before any text is cut | The platform's text measurer | Canvas `measureText` or a hidden element |
| Numbers-only keypad and touch watcher | A count is typed like copies in a print dialog | A numeric input with the same filter | `inputmode="numeric"` with the same filter |

## The lock screen widgets

**What iOS gives.** Three accessory families, drawn by the system on the lock screen in one tint with no colour of the widget's own:

| Shape | Family | Slot | Room the widget lays out in |
|---|---|---|---|
| Rectangle | `accessoryRectangular` | by the phone, measured in iOS 27 simulators (2026-12-15): 174 by 76 on 430 and 440 points, 162 by 72 on 402, 153 by 68 on the SE ([Lock screen metrics](../shared/lock-screen-metrics.md)) | the room measured for the screen size: 158 by 60 on 430 and 440, 148 by 58 on 402, 141 by 56 on the SE (`LockScreenRoom.table`); what the widget itself measures on the phone wins when there is one |
| Round | `accessoryCircular` | 76, 73.3, 72 or 68 by the phone | a circle of 60, 57.5, 58 or 56 |
| Inline | `accessoryInline` | one line above the clock | the phone's widest line less the system's short date and 10.5 points (`InlineRoom.textRoom`) |

The widget kinds are `PathBoard`, `PathRound` and `PathInline`. Everything they write and how it is fitted is in [Widget rules](../shared/rules-widgets.md); every preset and setting in [Presets and settings](../shared/presets-and-settings.md).

**What that means for a port.**

- **Emphasis is by weight only.** The lock screen keeps weight and drops colour, so the widgets use bold names and nothing coloured. A port with colour to spare can keep that restraint or not; the red and green in the app are only in the previews' explanations.
- **Inline is drawn by iOS** in its own font, size, weight and colour, with the date in front. The widget offers candidates from fullest to shortest and iOS takes the first that fits. A port measures for itself; the arithmetic the app's own preview uses is in [Widget rules](../shared/rules-widgets.md#inline-the-line-above-the-clock).
- **The fit counts belong to Apple's fonts.** How many trains each preset names in 156 points is pinned by `RectangleFitTests` for SF, SF Rounded, SF Mono, SF's condensed width and New York. A port picks five faces of its own, keeps the rule (measure the widest line of each candidate at the body size; drop a train before cutting text; never shrink, except the last one-train fallback), and writes down its own counts.

**Android.** Home screen widgets are the nearest thing: three widgets, one per shape, or one resizable widget that takes the Rectangle's rules at small sizes. Glance draws with a limited set of layouts and cannot measure text itself, so the fitting is done before drawing, with a `Paint` or a text measurer, and the widget is handed the lines that fit. Not verified: which phones and versions show widgets on the lock screen; plan for the home screen and treat the lock screen as a bonus.

**Web.** There is no widget. What stands in for the glance is an installable page that opens straight on the train list from the chosen station, fast, from cached data. The Widget tab then has nothing to configure; a web port can drop that tab, or keep the three shapes as "views" of the home page.

## The timeline and its budget

**What iOS gives.** A widget is not running. It hands the system a list of dated pictures (a timeline) and a date to be asked again, and the system grants roughly 40 to 70 rebuilds a day. So the app plans ahead ([Widget rules](../shared/rules-widgets.md#the-planner-and-the-timeline)):

- an entry a minute after each departure, and one every minute while the look counts minutes;
- exact for 2 hours, then clock times only for 2 more (a count read late would be wrong; a clock time stays true), then "Open PathGlance to refresh";
- asked again after 30 minutes with live times on, 60 without, 30 when there is no schedule;
- the app forces a rebuild after a station change, a saved look, a schedule download, a change in open issues and each background check;
- a tap on the Rectangle's top row rebuilds it (not while the phone is locked).

**What a port keeps.** The rule that matters to the rider: **a wait in minutes is only shown while it can be trusted; when the data is old, clock times.** A port that can redraw every minute needs no stale tail, but still needs the fallback for when its worker did not run.

**Android.** A periodic worker (15 minutes is the shortest the system allows) fetches and updates the widgets; between runs the widget shows clock times, or counts from a chronometer-style view. An exact alarm each minute costs battery and a permission; the Rectangle's default look is clock times and does not need it.

**Web.** A timer while the page is open; on return to the page, fetch at once and show the age of what is on screen until it lands.

## Storage shared with the widgets

**What iOS gives.** The widgets run in another process. The App Group `group.com.samuelfolledo.PathGlance` is the one place both can read: a preferences suite for what the widgets need (station, looks, lines, mutes) and a folder of JSON files (the schedule, the issue log, learned day types, the shared look at PATH, the schedule archive). The app's own preferences (folded sections, text size, the preset books) are in the standard store. Every key and file is in [Storage](../shared/storage.md).

**What a port needs.**

- **One store** if the widget is drawn by the app's own process (Android: yes; the widget receiver runs in the app's process). The split into two stores can go.
- **The shapes can change; the meanings cannot.** Dates as seconds since 2001, bytes as base64 and omitted absent values are how Swift's JSON writer does it. They matter only if a port must read an iPhone's files, which nothing asks for.
- **Read-change-write under a lock** for the issue log and the learned day types: on iOS two processes can write them. With one process a mutex or a database transaction does it.
- **Whole files or none**: every file is written atomically so a reader never sees half of one.
- **One look at PATH for everyone.** Three widgets rebuilt at once make one pair of requests, kept for 120 seconds, and only the one that made the look writes the logs ([Data sources](../shared/data-sources.md#one-look-at-both-feeds)). A port needs the same single-flight in front of its network calls.

## Background refresh

**What iOS gives.** A background task (`com.samuelfolledo.PathGlance.refresh`) that the system runs when it chooses, not sooner than 12 hours apart as asked, for about 30 seconds. It reads issues first, downloads the schedule only if it is over 20 hours old, then rebuilds the widgets ([Data sources](../shared/data-sources.md#when-each-thing-is-refreshed)).

**Android:** a periodic WorkManager job with a network constraint does the same. **Web:** nothing runs while the page is closed; the page checks when opened, as the iPhone app does on every return to the foreground.

## Location

**What iOS gives, and how the app uses it** ([Data sources](../shared/data-sources.md#location), [Settings](../app/settings.md)):

- Asked only when the rider asks: "while using" first, then "always" as a second step. After each has been asked once, the row sends the rider to the system's settings.
- A fix is used only if it is at most 5 minutes old, accurate to 1,000 m, and within 30 km of a station.
- With "always", the app watches thirteen 200 m circles, one per station, entry only, plus significant location changes, so the system wakes it and the station follows the rider. The widget may also read the last known place itself, and the newer of the two wins.

**Android:** fused location for the fix, geofences for the thirteen circles, and the background location permission as its own second step, which matches the app's two steps. **Web:** `navigator.geolocation` while the page is open; no following in the background, so the "always" step and its row go.

## The store check

**What iOS gives.** StoreKit says where this copy came from: sandbox means TestFlight, production means the App Store, and a debug or simulator build is development. It is asked once at launch. **It decides one thing:** whether Settings shows "Support the app" (tip links), which is hidden in the App Store copy ([Settings](../app/settings.md#support-the-app)).

**A port** needs it only if it also hides the links in one channel: Android can ask which installer put the app there or use a build flavour; the web uses a build setting.

## The header fade

**What the rider sees.** Nothing that stays put while content scrolls has a solid block behind it. From the very top of the screen to a little below the last pinned thing there is one layer: rows pass up under it and can still be made out, sharpest just below the pinned part, blurred more and dimmed more the higher they go, with no edge and no seam.

**How it is made**, in terms any platform can follow ([Components](../shared/components.md#header-fade) has the per-layer table):

1. **The shape** (2026-12-15, Apple's soft edge measured height by height): the blur grows from about 1 point at the last pinned thing to 6.5 a quarter of the way up and stays there to the top of the screen; the fade draws a share of that at every height, 75% by default (the softness, a share of Apple's). (Until 2026-12-15 one blur at every height above a ramp of 14% of the pinned height; until 2026-12-14 the blur grew over the whole height; until 2026-12-13 it was fully on over the top two thirds.)
2. **Eight backdrop blurs stacked**, all the same strength: each is the system's thinnest material held part-way, so that the eight together, added like the sides of a right triangle, reach the strength that draws the most blur wanted (a table of strength against measured blur, `HeaderProfile.drawn`: 0.04 is a 1-point blur, 0.20 a 6.1-point one; not in proportion, the material comes in between 0.08 and 0.10). Where a lower height wants `s` of the most, `s²` of the layers are on.
3. **Each is masked** by a gradient that is solid above, clear below, with an eased ramp between (`3t² − 2t³`). Layer i of 8 is solid from where the blur wanted reaches the root of (i+1)/8 of its most, and half on where it reaches the root of (i+½)/8, so the first reaches a little under the pinned edge, where Apple's still blurs about a point.
4. **Over the blurs, the page's own colour**, Apple's dimming times the same share: in light, on a quick curve (`1 − (1 − x)²`), clear at the lower edge, 0.85 strong where a ramp of 14% of the pinned height ends and the same up to the top; in dark, Apple's dark dimming as measured, 0.14 at the pinned edge to 0.61 a third of the way up, raised to make up for the material's lightening. Never past 0.97. (One 0.85 at every share until 2026-12-15; 0.5 to 0.85 until 2026-12-14; 0.2 to 0.5 until 2026-12-13.)
5. **The blurs' lower edge** is `reach` points (10.5: three quarters of the 14-point padding) below the last pinned thing, and **the dimming runs on to 42 points below it** (Apple's dimming tail, 2026-12-15): the colour's strength at the pinned edge times `(1 − d / 42)^1.8`, `d` points under the edge, with no blur; the first content at rest starts half a padding (7) clear of that, 18 below the pinned thing (2026-12-13; 14 until then, inside the ramp's last 3.5 points), on tabs and in sheets and popups alike, so nothing at rest is blurred.
6. **Under the Widget tab's preset strip** it is the same fade, measured from the strip's page dots: what scrolls shows, blurred, through the dots, the names and the lower part of the cards (the owner's choice, 2026-12-11; until then the fade was fully on from the dots upward so that nothing could be read across them) ([Widget](../app/widget.md#preview-and-presets)).
7. **Behind the tab bar there is no fade**: the bar is the system's glass with nothing behind it.
8. **With Reduce Transparency on**, the page's colour stands behind the header, solid.

The header's height must not follow the scrolling: pages are inset by it, and a height that changes with the scroll feeds the scroll back. A part of a header that has to come and go with the scrolling (the Trains banners, which follow the day scrolled to and, on a phone on its side, leave with the station title) keeps its resting room in the inset and gives what it does not use back to what is drawn only ([Components](../shared/components.md#header-fade), `HeaderRoom`).

**Every pinned header is this glass**, a sheet's and a popup's too (2026-12-12): the same fade, in the card's own colour.

**A blur built from part-way effects must be rebuilt on any trait change.** PathGlance's header blur is a system effect held part of the way by an animator that is then stopped. When the system works the effect out again (a change between light and dark, including the one it makes itself for the app switcher's pictures), a held layer can come back at the whole blur and stay there: the header read "more solid" (2026-12-12). The cure is to throw the layers away and make them new after every change of appearance and on return to the front, never to hold them again in place, and to stop a hold only after the layers' changes have been committed twice and a tenth of a second has passed. A port that builds a graded blur from part-way system effects needs the same; one that draws its blur with explicit radii (a render effect, `backdrop-filter`) does not.

**A layer of blur must come out the same after the system changes appearance** (light and dark, and the pictures the system takes of an app that leaves the screen). On iOS a part-way blur does not survive that and is made new each time ([Components](../shared/components.md#a-blur-is-never-held-twice-it-is-made-new-2026-12-12)); a platform that can ask for a blur by its radius has no such trouble.

## Sides, a camera housing, and a screen on its side

**What the rider sees** ([Components](../shared/components.md#a-pages-sides-follow-the-sensor-housing-2026-12-12)): with a phone on its side, content begins one page margin (16) inside the camera housing's inset on the side the housing is at, and ends one page margin from the screen's edge on the other side, so the room from the housing to content equals the room from content to the far edge. A page's background and the header's fade run the full width; cards, rows and banners stay inside. Upright, and on a device with no housing, it is the margin at both sides.

**What iOS gives.** Equal insets at both sides on a phone on its side, though the housing is at one; which side follows from the interface's orientation. **A port** asks its platform where the display cutout is (Android: the window's display cutout insets are per side already; the web: `env(safe-area-inset-left)` and `-right` are equal on iOS Safari, so the orientation is needed there too) and applies the same rule: `PageSides`, tested in `contentStartsAMarginInsideTheHousingAndEndsAMarginFromTheOtherEdge`.

**Two exceptions:** a row of cards that scrolls sideways is drawn edge to edge and comes to rest inside the usable area, the first card clear of the housing and the neighbours peeking in equally (`StripRest`, `StripRestTests`); a header's own row (title, buttons, tabs) keeps both insets so it clears rounded corners either way round. A header's top padding is the same in every orientation, from the top safe edge or the screen's top (`TopPadding`, 2026-12-13).

**Web:** an element per layer with `backdrop-filter: blur(...)` and a `mask-image` gradient, then a gradient of the page colour on top. Not verified: the pixel radius that matches the system's material at about 0.12 a layer; start with a few pixels a layer and tune against a picture of the iPhone app. **Android:** a blur render effect on what is behind the header (Android 12 and later), masked the same way; on older versions, the tint gradient alone, made stronger.

## The tab bar and glass buttons

**What the rider sees** ([Components](../shared/components.md#tab-bar-and-station-button)): a floating capsule 250 by 54 points with three tabs, and a 54-point circle at its left with the station's short name, which opens the station list. The chosen tab is in the brand colour over a faint brand capsule. Sheets rise from under the bar, which stays in view and in reach. Tapping the tab already showing resets it. The bar does not grow with the text size.

**What lies over what** (2026-12-13): the page; its footer (Cancel and Save) and floating buttons; sheets and popups; the tab bar. A sheet covers the footer; the bar stays over the sheet unless the theme puts it under (then it is hidden while a sheet is up). A port keeps the same order.

**A pager keeps its selection across a change of size** (2026-12-13): after a rotation or a resize the pager is put back at the selected page without an animation and its reports are ignored meanwhile; a strip of cards changes its choice only after a finger's swipe. On Android and the web the same bug appears wherever a scroll position is kept in pixels across a width change.

**A port** draws its own bar; the glass is the system's and need not be imitated. Two kinds of button are enough: a quiet translucent one (the round header buttons, Cancel) and a filled one (Save, the main button of a guide).

## Haptics

Four places only ([Tokens](../shared/tokens.md#haptics)): a medium tap when a hold opens an explanation; a warning when a typed count was changed for the rider; a selection tick as a line is dragged past another in Lines preferred; an error with the shake of something that cannot be done. Android has a constant for each; a web port can leave them out.

## Typing a count

**What iOS gives.** A field whose delegate sees every change before it is made, so a letter never appears; a numbers-only keypad; and a watcher on the window that sees every touch without taking it, so a touch elsewhere closes the keypad, keeps the number, and still does its own job.

**A port keeps the rules** ([Presets and settings](../shared/presets-and-settings.md#typing-a-count)): digits only; the first digit into a field just opened replaces the number; over the most becomes the most with a warning; zero is refused as it is typed; what is typed or stepped is the count at once, as an unsaved change of the preset being viewed, so its preview follows, while the widget keeps the saved number until Save (2026-12-11; until then nothing that read the count changed before Save); Cancel and Save show exactly while what is viewed is not what is saved; an erased field is the saved number again. On the web a numeric input with an input handler does it, and the "touch elsewhere" rule is a blur handler that leaves the typed number in the field and does not swallow the click.

## Smaller things

| iOS piece | What it does | A port |
|---|---|---|
| URL scheme `pathglance://line?from=<station>&to=<station>` | A tap on a widget line opens the Trains tab on that line | An intent with the same two values; a route on the web |
| System popovers | The station list, the looks menu and every hold explanation point at what opened them and close on a touch outside | A popup anchored to its source |
| Hold for an explanation (0.35 s, then 0.08 s for one inside another) | Every row explains itself without leaving the screen | Long press on Android; on the web also an info button, since a hold is not expected with a mouse |
| Share sheet and `mailto:` | Share the app; the two emails in About | The platform's share intent; `mailto:` links |
| `os.Logger` | Local logs under three categories | Any local log |
| Privacy manifest | States that nothing is tracked or collected | The store's data safety form says the same: location is used on the device and sent nowhere |
| Safe areas | Pages run under the status bar; the bar rides the keyboard | Edge-to-edge insets; the keyboard inset |
| Accessibility traits and custom actions | Tabs and marks say "selected"; rows offer "More information", "Move up", "Move down" | Semantics with the same states and custom actions; ARIA on the web |

## Open questions

- **Lock screen widgets on Android** differ by phone and version. Not verified: which.
- **Reading PATH's pages from a browser** may need a server in between ([Porting](README.md#open-questions-for-path)).
- **The widget fonts** on another platform: which five faces stand in for the five the iPhone offers.
