# App Store listing

> **Code:** none. This is the text and the pictures for App Store Connect.
> **Related:** [Releases](releases.md), `marketing/store/`, `landing/`

A draft, written 2026-11-30. Nothing here has been entered in App Store Connect except the app record, the privacy answers ("Data Not Collected", saved, not published) and the TestFlight test information.

## Text

| Field | Limit | Text |
|---|---|---|
| Name | 30 | PathGlance |
| Subtitle | 30 | Lock screen widgets for PATH |
| Promotional text | 170 | Your next PATH train before you unlock your phone. Three lock screen widgets that follow you from station to station. Free, no account, nothing collected. |
| Keywords | 100 | `PATH train,Hoboken,Journal Square,WTC,Newark,33rd,widget,lock screen,schedule,commute,NJ,transit` |
| Category | | Travel (secondary: Navigation) |
| Copyright | | © 2026 Samuel Folledo |
| Support URL | | https://samuelfolledo.com/apps/pathglance/support.html |
| Marketing URL | | https://samuelfolledo.com/apps/pathglance/ |
| Privacy Policy URL | | https://samuelfolledo.com/apps/pathglance/privacy.html |

"PATH" is used in the referential form ("for PATH"). If App Review objects to it in the subtitle, move it to the keywords only and use "Lock screen train widgets".

### Description

> PathGlance is an unofficial app. It is not made, endorsed or supported by PATH or the Port Authority of New York and New Jersey.
>
> See your next PATH train before you unlock your phone.
>
> LOCK SCREEN WIDGETS
> Three shapes: a rectangle or a circle under the clock, or one line above it. Each shows the next trains from your station. Pick a ready-made look or choose what each one shows: clock times or minutes left, how many trains, the station, the arrival time at the last stop.
>
> FOLLOWS YOUR STATION
> Allow location and the app and its widgets start from the PATH station nearest you. Or pick one station and keep it.
>
> EVERY TRAIN, EVERY STOP
> The Trains tab lists every train from your station by line. Tap a train to see each stop and its time. Add favorite stops as columns to compare arrivals side by side.
>
> LIVE TIMES
> The next train or two on each line are live from PATH's own feed, marked with a dot, and trains running late are marked. Every other time is PATH's published schedule.
>
> SERVICE ISSUES
> PATH's service issues have their own tab, by line and stop or as a list. Mute the kinds you do not need, such as elevator notices.
>
> WORKS UNDERGROUND
> The schedule is saved on your phone, so times still show with no signal.
>
> PRIVATE
> No account, no ads, no analytics. Your location is only used to pick the nearest station and never leaves your phone.
>
> Times are estimates. Check the signs at the station.

Every claim above is something the app does today. Not claimed, because they do not exist: home screen widgets, an Apple Watch app, notifications, trip planning.

## Age rating

4+. Every content question is "None" or "No": no violence, mature themes, gambling, contests, unrestricted web access, user-generated content, messaging or advertising. The app opens links in Safari (the website, the privacy page, PATH's own pages); it has no in-app browser.

## App Privacy

"Data Not Collected". The app contacts only `panynj.gov`. Location is used on the phone to pick a station and is not sent anywhere.

## Review notes

> No sign-in is needed.
>
> PathGlance shows train times for PATH, the rail line between New Jersey and New York. If you are not near New York, the app cannot find a nearest station: tap the station button at the bottom left of the Trains tab and pick any station, for example Journal Square.
>
> Location. The app asks for "While Using" after its welcome note, and works fully if you decline. "Always" is requested only from Settings › Preferences › Location access, on an explicit tap. It is used to keep the lock screen widgets on the nearest station as the rider travels (region monitoring of the 13 stations). Location is processed on the device and never sent anywhere.
>
> Widgets. Add them from the lock screen: press and hold the lock screen, Customize, then add PathGlance under the clock (rectangle or circle) or on the line above it.
>
> Data. Train times, live arrivals and service alerts are read from the public PATH website (panynj.gov). The app is unofficial and says so in its welcome note, in Settings › About, and in the first line of its description.
>
> The tip links ("Support the app") are not in this build. They appear only in TestFlight builds.

Add the Port Authority's reply here if one arrives before submission.

## Screenshots

`marketing/store/`, 1320 × 2868 (the 6.9-inch size), in this order:

| File | What it shows |
|---|---|
| `01-lock-screen.png` | A real lock screen, whole, with the Inline, Rectangle and Round widgets |
| `02-trains.png` | The Trains tab |
| `03-stops.png` | One train's stops |
| `04-widget-rectangle.png` | The Widget tab, Rectangle |
| `05-widget-round.png` | The Widget tab, Round |
| `06-widget-inline.png` | The Widget tab, Inline |
| `07-issues.png` | The Issues tab |
| `08-settings.png` | Settings |

How they were made:

- **The lock screen** is the owner's own screenshot of 2026-12-02 (`IMG_0831.PNG`, 1320 × 2868), which has no notifications on it. It replaced the photo of 2026-11-29 everywhere. Two things were painted out, each by filling its box row by row from the sky at its left and right edges, with a little grain: the other app's weather widget between the Rectangle and Round widgets (columns 690 to 925, rows 655 to 880), and the carrier's name at the top left. Both boxes are over plain sky and neither can be made out in the result. The store picture is the whole screen (`01-lock-screen.png`); the landing page's hero is its clock-and-widgets band (rows 205 to 905).
	- **No single untouched crop was possible:** the weather widget sits under the clock between the Rectangle and Round widgets, so any rectangle that holds the Inline line, the whole clock and the Rectangle widget holds it too. Untouched pieces are kept in `marketing/lockscreen/` (the Inline line with the clock, the Rectangle widget, the Round widget) in case the hero should be built from them instead.
- **The app screens** are simulator screenshots from the UI tests (iPhone 17 Pro, 1206 × 2622), enlarged by 9.45% to the 6.9-inch size. The two sizes have the same proportions to within 0.1%. Shots from a 6.9-inch simulator would be sharper.
- **The Issues screen shows the app's built-in sample issue** (a made-up "Signal Problem" at Grove Street, from the `-sampleBanners` launch argument), not a real PATH alert, so that the layout has something in it. Replace it with a real one, or with the empty state, if a made-up alert is not wanted on the store or the site.

The landing page uses the same pictures: the lock screen band as its hero (`landing/screenshots/lockscreen.png`) and the app screens at 600 × 1304.

## Still to do before submission

- [x] A lock screen screenshot without notifications (2026-12-02). One with only the PATH widgets on it would need no retouching at all
- [ ] Dark and tinted app icons
- [ ] Publish the App Privacy answers
- [ ] Decide the storefronts (US only was discussed)
- [ ] The Port Authority's answer, if any, in the review notes
