# Header effects, side by side (2026-12-15)

The Trains tab at rest, the list at the next train, with the rows above it under the header: Settings › Header set to **Apple's** (`-headerEffect system`) and to **Custom** (`-headerEffect custom`) at its new default softness, 0.15 (25% less blurry than Apple's look, 0.20), with Apple's dimming tail under the pinned edge. Taken in the simulator (iPhone 17 Pro, 402 points, iOS 26.5), `xcrun simctl io … screenshot`, the top 900 pixels kept; Apple's and Custom within a minute of each other, so the rows are the same. Not a phone.

| | Apple's | Custom |
|---|---|---|
| Light | ![Apple's, light](trains-header-system-light.png) | ![Custom, light](trains-header-custom-light.png) |
| Dark | ![Apple's, dark](trains-header-system-dark.png) | ![Custom, dark](trains-header-custom-dark.png) |

What they show, the measurements, and the doc that owns them: [UI › Apple's and Custom, side by side](../../shared/ui.md#apples-and-custom-side-by-side). The first row at rest (7:48 PM) is a little dimmed under both.

**Settings › Header**, the card with the stepped slider back (light). These three were taken from a build with a temporary hook that opened Settings at full height on launch, never committed and never installed on a phone; the card itself is the committed code:

| At the default, 15% | On the middle stop, Apple's look (`-headerSoftness 0.2`) | Apple's effect chosen: the slider dimmed |
|---|---|---|
| ![Default](settings-header-default.png) | ![Apple's stop](settings-header-apples-stop.png) | ![Apple's effect](settings-header-apples-effect.png) |

The owner of the card's words and behaviour: [Settings › Header](../../app/settings.md#header).
