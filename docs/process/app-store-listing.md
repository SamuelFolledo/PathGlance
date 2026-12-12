# App Store listing

> **Code:** none. This is what goes in each field of App Store Connect.
> **Related:** [Releases](releases.md), `marketing/store/`, `landing/`

Rewritten 2026-12-09 field by field, in the order App Store Connect shows them. First written 2026-11-30.

**What has been entered so far** (2026-12-09, checked after a reload):
- the app record;
- App Privacy: "Data Not Collected" and the privacy URL, published;
- the TestFlight test information;
- version 1.0: the promotional text, description, keywords, support and marketing URLs, copyright, the eight screenshots, build 1.0 (3), the review notes, "Sign-in required" off and manual release;
- App Information: the subtitle, Travel and Navigation, and the age rating (4+, every answer No or None);
- Pricing and Availability: Free, United States only.

**Still empty, for the owner:** the App Review contact (name, phone, email: App Store Connect wants all four, including the phone with its + country code) and Content Rights.

**Apple silicon Macs and Apple Vision Pro:** both turned off (2026-12-09). The iPhone app would run on either, but neither has lock screen widgets, so the app's main feature would be missing. A widget on the Mac's desktop is in [ideas](../ideas.md#widget).

**How to use this page:** each field has one block. Copy the whole block into its field: every block is the full text for that field, never a piece of a longer one. Character counts are next to each field; Apple's limit is in brackets. A field marked *choose* is a setting to pick, not text to paste.

Every claim here is something the app does today. Never claim what doesn't exist: home screen widgets, an Apple Watch app, notifications, trip planning.

## 1. TestFlight

### Test Information (TestFlight › Test Information; filled in once, shown to every tester)

**Beta App Description** — 733 characters [4000]

```
PathGlance puts the next PATH trains on your iPhone lock screen, so one glance tells you whether to run.

• The next trains from your nearest station, right under the clock: a Rectangle, a Round, or the Inline line above the time, each with ready-made looks you can change.
• Live times from PATH where it provides them. The schedule is saved on your phone, so times still show underground.
• A warning sign when your line has a delay or a service issue, and an Issues tab with PATH's alerts.
• Tap the widget for every train from your station, with each stop and its time.
• No account, no ads, nothing tracked. Free.

PathGlance is an independent app. It is not made, endorsed or supported by PATH or the Port Authority of NY & NJ.
```

**Feedback Email:** your support email (the one in `AppInfo.developerEmail`).
**Marketing URL:** `https://samuelfolledo.com/apps/pathglance/`
**Privacy Policy URL:** `https://samuelfolledo.com/apps/pathglance/privacy.html`

**Beta App Review Information:**
- **Contact:** your name, phone and email.
- **Sign-in required:** off.
- **Review Notes:** the same text as [App Review notes](#app-review-information) below.

### What to Test (each build's page; a new one for every build)

Paste the whole text into the build's "What to Test". Testers see it in the TestFlight app before they open the build.

**Build 1.0 (3), the first public build** — 2745 characters [4000]

```
Thanks for testing PathGlance! This is the first public build, so please try everything. Anything that looks wrong, confusing or slow is worth a note: take a screenshot and send it with TestFlight's Share Beta Feedback.

FIRST LAUNCH
- You should see a loading screen, with a train crossing it while the schedule downloads, and then the Trains tab. Tell me if it hangs or flashes white.
- Read the welcome note, then allow location so the app can find your nearest station. Later, "Always" (Settings › Preferences › Location access) lets the widgets follow you to a new station on their own.

TRAINS TAB
- The next trains from your nearest station, one tab per direction, with when each gets in. A green dot means a live time from PATH; the rest come from the schedule.
- Tap the station name to pick another one. Tap a station's star in that list to make it a favorite stop, with its own column of arrival times.
- Tap a train to see its stops, and use the arrows to step to the next or previous train.
- Use the date at the top to see another day's trains.
- The button at the top right changes how the list looks.
- Compare the times with the station boards. Are they right?

LOCK SCREEN WIDGETS
- Add one: touch and hold the lock screen, tap Customize, then add PathGlance as a Rectangle, a Round, or the Inline line above the clock.
- Check that the times drop off as trains leave and that the widget stays current through the day.
- Tap the widget: it should open the app on that line's trains.
- A warning sign means a delay or a service issue on that line.

WIDGET TAB
- Swipe through the presets for each shape and pick one.
- Change the font, the number of trains and lines, and clock times or minutes left. You can type the number of trains instead of using + and –.
- Tap Save, then check that your lock screen matches the preview.
- Turn on Live to preview with real trains.

ISSUES TAB
- PATH's current alerts, by line and station or as a plain list. Ended alerts move to the Archive.
- Compare them with PATH's own alerts. Is anything missing or late?
- Notices like "Suspended", "No live trains" or "Schedule may be out of date" open an explanation when tapped. Does it make sense?

SETTINGS (the gear on the Widget tab)
- Your station and location access, which kinds of issues to mute (elevator notices, for example), your preferred lines, the schedule (update it now, or see earlier ones) and the app's text size.
- "Report a problem" and "Email the developer" are under About, along with the widget legend.

ALSO TRY
- Underground or in airplane mode: times should still show from the saved schedule.
- A weekend or a holiday: are the times right for that day?
- A larger text size in iOS Settings: does anything get cut off?
```

For later builds, write only what changed and what to try, and keep the last paragraph about Share Beta Feedback.

## 2. App Information (App Store › App Information)

| Field | Count [limit] | What to put |
|---|---|---|
| Name | 10 [30] | `PathGlance` |
| Subtitle | 28 [30] | `Lock screen widgets for PATH` |
| Primary category | *choose* | Travel |
| Secondary category | *choose* | Navigation |
| Content Rights | *choose* | Not answered yet, on purpose (the owner, 2026-12-09): answer "Yes, it contains, shows, or accesses third-party content, and I have the necessary rights" once the Port Authority replies, and submit only after that. App Store Connect has no "Yes" without the rights statement, and the app shows PATH's public schedules, live times and alerts, so "No" isn't accurate. |
| Age Rating | *choose* | Answer every question "None" or "No", which gives the lowest rating. The app opens links in Safari and has no in-app browser, no user content, no messaging, no ads and no gambling. |

"PATH" is used in the referential form ("for PATH"). If App Review objects to it in the subtitle, use `Lock screen train widgets` and leave PATH to the description.

## 3. Pricing and Availability

- **Price:** *choose* Free.
- **Availability:** United States only (the owner's pick, 2026-12-09).

## 4. App Privacy

- **Privacy Policy URL:** `https://samuelfolledo.com/apps/pathglance/privacy.html`
- **Data collection:** *choose* "No, we do not collect data from this app", which shows as "Data Not Collected". The app contacts only panynj.gov, and location is used on the phone to pick a station without being sent anywhere. The answers are published (2026-12-09, as the list at the top of this page and the checklist at its end record).

## 5. Version 1.0 (App Store › iOS App › 1.0 Prepare for Submission)

### Screenshots (iPhone 6.9-inch)

Upload the eight files in `marketing/store/` in order: 01 to 08. App Store Connect's iPhone slot is now "iPhone with Dynamic Island (medium display)", which takes 1206 × 2622 (6.3-inch) and is used for every iPhone size, so the uploaded copies were the 1320 × 2868 files scaled to 1206 × 2622 (the same proportions to within 0.1%). See [Screenshots](#screenshots) below.

### App Previews (optional)

Leave empty for now. App previews have to be footage of the app itself, captured on the device. The reels (`marketing/PathGlance Demos/`) have drawn hands, a drawn city and narration over drawn scenes, so they don't qualify. A 15–30 second screen recording of the lock screen and the Widget tab would.

### Promotional Text — 165 characters [170]

You can change this one at any time without a new version.

```
See your next PATH trains without unlocking your phone: live times, a warning when your line has an issue, and widgets that follow you from station to station. Free.
```

### Description — 1649 characters [4000]

The first two or three lines show before "more", so the hook comes first and the independence line right after it.

```
PathGlance puts the next PATH trains on your iPhone lock screen, so one glance tells you whether to run. No unlocking, no opening an app, no picking stations.

PathGlance is an independent app. It is not made, endorsed or supported by PATH or the Port Authority of New York and New Jersey.

LOCK SCREEN WIDGETS
Three shapes: a rectangle or a circle under the clock, or one line above it. Each shows the next trains from your station. Start from a ready-made look or choose what each one shows: clock times or minutes left, how many trains and lines, the font, the station, the arrival time at the last stop.

FOLLOWS YOUR STATION
Allow location and the app and its widgets start from the PATH station nearest you, and keep up as you travel. Or pick one station and keep it.

EVERY TRAIN, EVERY STOP
The Trains tab lists every train from your station by line. Tap a train to see each stop and its time. Star your favorite stops to compare their arrival times side by side.

LIVE TIMES
The next train or two on each line are live from PATH's own feed, marked with a dot, and trains running late are marked. Every other time is PATH's published schedule.

SERVICE ISSUES
A warning sign on your widget when your line has a delay or a service issue. PATH's alerts have their own tab, by line and stop or as a list. Mute the kinds you do not need, such as elevator notices.

WORKS UNDERGROUND
The schedule is saved on your phone, so times still show with no signal.

PRIVATE AND FREE
No account, no ads, no analytics. Your location is only used to pick the nearest station and never leaves your phone.

Times are estimates. Check the signs at the station.
```

### Keywords — 97 characters [100]

The name and subtitle are already searched, so these leave out PathGlance, lock, screen, widgets and PATH. No spaces after the commas, since those count as characters.

```
train,Hoboken,Journal Square,WTC,Newark,33rd,Jersey City,Harrison,schedule,commute,NJ,NYC,transit
```

### URLs, version and copyright

| Field | What to put |
|---|---|
| Support URL | `https://samuelfolledo.com/apps/pathglance/support.html` |
| Marketing URL | `https://samuelfolledo.com/apps/pathglance/` |
| Version | `1.0` |
| Copyright | `2026 Samuel Folledo` (App Store Connect adds the ©) |
| Routing App Coverage File | Leave empty: the app doesn't give directions |
| Build | *choose* the newest processed build, at present 1.0 (3) |

### App Review Information

- **Sign-in required:** off.
- **Contact:** your name, phone and email.
- **Notes** — 1150 characters [4000]:

```
No sign-in is needed.

PathGlance shows train times for PATH, the rail line between New Jersey and New York. If you are not near New York, the app cannot find a nearest station: tap the station button at the bottom left of the Trains tab and pick any station, for example Journal Square.

Location. The app asks for "While Using" after its welcome note, and works fully if you decline. "Always" is requested only from Settings › Preferences › Location access, on an explicit tap. It is used to keep the lock screen widgets on the nearest station as the rider travels (region monitoring of the 13 stations). Location is processed on the device and never sent anywhere.

Widgets. Add them from the lock screen: press and hold the lock screen, Customize, then add PathGlance under the clock (rectangle or circle) or on the line above it.

Data. Train times, live arrivals and service alerts are read from the public PATH website (panynj.gov). The app is independent and says so in its welcome note, in Settings › About, and near the top of its description.

The tip links ("Support the app") are not in this build. They appear only in TestFlight builds.
```

Add the Port Authority's reply to the notes if one arrives before submission.

### Version Release

*Choose* "Manually release this version", so it goes out when you choose after approval, not the moment Apple approves it.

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
- [x] Publish the App Privacy answers
- [x] Decide the storefronts: United States only (2026-12-09)
- [ ] The App Review contact, with a phone number
- [ ] Content Rights: "Yes" once the Port Authority replies; don't submit before. The email to send is in [Asking the Port Authority](port-authority-email.md)
- [ ] The Port Authority's answer, if any, in the review notes
