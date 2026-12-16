# Custom as a share of Apple's, side by side (2026-12-15)

The Trains tab upright, scrolled so rows stand under the whole header, in the simulator (iPhone 17 Pro Max, 440 points, iOS 27.0): Settings › Header set to **Apple's**, and to **Custom** at its new default, **75% of Apple's**, and at **100%**, where Custom draws Apple's measured blur and dimming at every height. Taken by a temporary probe inside the app (never committed, never installed on a phone), `xcrun simctl io … screenshot`, the top 780 pixels kept; the three of each appearance within a minute of each other, so the rows are the same. Not a phone.

| | Apple's | Custom, 75% (the default) | Custom, 100% |
|---|---|---|---|
| Light | ![Apple's, light](trains-header-apples-light.png) | ![Custom 75%, light](trains-header-custom-75-light.png) | ![Custom 100%, light](trains-header-custom-100-light.png) |
| Dark | ![Apple's, dark](trains-header-apples-dark.png) | ![Custom 75%, dark](trains-header-custom-75-dark.png) | ![Custom 100%, dark](trains-header-custom-100-dark.png) |

The rows under the top of the header are the most blurred and dimmed under all three, and the 75% rows read a little more than Apple's at every height. The numbers measured from pictures like these, band by band: [UI › Glass headers](../../shared/ui.md#glass-headers).

**Settings › Header** at the default (light), the slider's twenty-one stops with Apple's look marked under the middle one:

![The Header card at 75% of Apple's](settings-header-default.png)

The owner of the card's words and behaviour: [Settings › Header](../../app/settings.md#header).
