# Header effects, side by side (2026-12-14)

The Trains tab at rest, the list at the next train, with the rows above it under the header: Settings › Header set to **Apple's** (`-headerEffect system`) and to **Custom** (`-headerEffect custom`, at the theme's softness, 0.20, drawn to Apple's measure; retaken 2026-12-14 after that change), light and dark. Taken in the simulator (iPhone 17 Pro, 402 points), `xcrun simctl io … screenshot`, the top 760 pixels kept. Not a phone.

| | Apple's | Custom |
|---|---|---|
| Light | ![Apple's, light](trains-header-system-light.png) | ![Custom, light](trains-header-custom-light.png) |
| Dark | ![Apple's, dark](trains-header-system-dark.png) | ![Custom, dark](trains-header-custom-dark.png) |

What they show, and the doc that owns it: [UI › Apple's and Custom, side by side](../../shared/ui.md#apples-and-custom-side-by-side).

Before and after the change of 2026-12-14, each beside Apple's (left: Apple's; middle: Custom as it was, more blurred at the top and less near the bar; right: Custom now): [light](apple-before-after-light.png), [dark](apple-before-after-dark.png).

## Measured that day (2026-12-14)

Moved here from [UI › Apple's and Custom](../../shared/ui.md#apples-and-custom-side-by-side) on 2026-12-15, when Custom became 25% less blurry than Apple's and took Apple's dimming tail.

- **Measured**, row by row, light and dark, against the same rows drawn with no fade (the blur of each row of text as a Gaussian radius, and how much of the text's contrast is left):

	| Height, from the top of the screen | Apple's | Custom, now | Custom until 2026-12-14 |
	|---|---|---|---|
	| 7 to 25 points (behind the status bar) | 1.7 to 1.8 points, 0.14 to 0.15 | 1.8, 0.14 to 0.15 | 3.5 to 3.8, 0.12 to 0.13 |
	| 50 to 70 | 1.8, 0.15 | 1.8, 0.14 to 0.16 | 3.5, 0.21 to 0.22 |
	| 93 to 113 | 1.7 to 1.8, 0.14 to 0.15 | 1.8, 0.14 to 0.15 | 2.8, 0.29 to 0.30 |
	| 137 to 157 | 1.7 to 1.8, 0.14 to 0.15 | 1.8, 0.14 to 0.15 | 2.2, 0.37 |
	| 182 to 193 (behind the column names) | 1.7 to 2.2, 0.15 to 0.24 | 1.7 to 2.2, 0.11 to 0.17 | 0.8, 0.18 to 0.42 |

	The page's colour over the white list card, from 160 points down to the pinned edge at 212, is within 1 of 255 of Apple's at every 3 points in light (244.2 against 244.3 above 175; 247.0 against 247.6 at 202) and within 2 in dark. Before and after, side by side with Apple's: [light](../visuals/header-effects-2026-12-14/apple-before-after-light.png), [dark](../visuals/header-effects-2026-12-14/apple-before-after-dark.png) (Apple's, Custom until 2026-12-14, Custom now). Simulator only, iPhone 17 Pro; not on a phone.
