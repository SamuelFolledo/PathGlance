# Demo baseline (2026-12-18)

Eight screens in demo mode, light and dark, upright, from `scripts/shots.sh` on an iPhone 17 Pro Max simulator (440 points, iOS 27.0), Debug build of 2026-12-18. The app's clock stands at Wednesday, December 16, 2026, 8:14 AM and every train and issue is the sample (`DemoFeed`). Scaled to half size (660 pixels wide) with 256 colours to keep the repo light; the full-size set, 76 pictures with the landscape ones, is made again by the script at any time, since nothing in it moves. Not a phone.

| Scene | Light | Dark |
|---|---|---|
| Trains, Journal Square to 33rd Street (`trains-default`) | ![](trains-default-light.png) | ![](trains-default-dark.png) |
| The WTC tab: the sample delay's banner and the late live trains (`trains-wtc-delay`) | ![](trains-wtc-delay-light.png) | ![](trains-wtc-delay-dark.png) |
| From Hoboken, WTC suspended (`trains-hoboken-suspended`) | ![](trains-hoboken-suspended-light.png) | ![](trains-hoboken-suspended-dark.png) |
| The next train's stops (`trains-stops`) | ![](trains-stops-light.png) | ![](trains-stops-dark.png) |
| Issues, Journal Square – 33rd Street: the muted elevator notice (`issues`) | ![](issues-light.png) | ![](issues-dark.png) |
| The suspension's sheet (`issue-suspended`) | ![](issue-suspended-light.png) | ![](issue-suspended-dark.png) |
| Widget tab, Rectangle, Live on: the demo's trains, the warning sign on WTC (`widget-rectangle`) | ![](widget-rectangle-light.png) | ![](widget-rectangle-dark.png) |
| Settings › Header (`settings-header`) | ![](settings-header-light.png) | ![](settings-header-dark.png) |

**Two runs of the same build** were compared on six scenes (light, upright): four were the same to the byte; `trains-stops` and `settings-header` differed only on the rim of the sheet's round glass close button, by a few levels of 255. That is the noise a comparison must allow for.

How the demo works and what each scene is for: [Demo](../../process/demo.md).
