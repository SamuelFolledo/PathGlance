# Decisions

A dated log, newest first: one line per decision and a link to the doc that owns it. The owning doc says how it works now and why; this page only says what was decided and when. When the two disagree, the owning doc is right.

Add a line here in the same change that rewrites the owning doc. A choice made from a drawing that is not built yet is marked **drawing only**.

## 2026-12-03

Fifth round, after the owner saw the fourth on their phone. Built and seen in the simulator, dark and light.

- **The header's fade is our own**, not the system's scroll edge effect (the owner: "we'll make our own"). One layer from the top of the screen to 14 points below the last pinned thing, blurred more the higher it goes, tinted with the page's color, tunable in one place (`HeaderFadeStyle`). The system's effect, its `safeAreaBar` and the hidden button that made it draw are gone. This replaces "the system's soft scroll edge effect over one bar" below. → [UI](shared/ui.md#glass-headers)
- **The Trains card scrolls with its rows**, under the header's fade; it no longer stands still while rows leave it. → [Trains](app/trains.md#title-from-journal-square)
- **Every time in a train row is semibold and in the primary color**, not only the first column. What marks a train that has left, a live train and a late one is unchanged. → [Trains](app/trains.md#train-rows)
- **An animation lasts 0.25 to 0.5 s by how much changes**: one row or mark 0.25, several rows longer, a whole section 0.5. All in `Theme.Motion`; none under Reduce Motion. This replaces "about 0.25 s" below. → [UI](shared/ui.md#motion)
- **Where a copy came from is asked of StoreKit** (`AppTransaction`: sandbox is TestFlight, production the App Store, xcode development), once at launch, in place of the receipt's file name, which iOS 18 deprecated. Until StoreKit answers, a release copy behaves as the App Store's: tip links hidden. → [Widget and Settings](app/widget.md)
- **A stepper row is laid out as the system's Settings does it**: name and note at the left, the value in the primary color before the stepper, no blue. → [Widget](app/widget.md#train-format)
- **Choosing a preset moves nothing under or in it.** The chosen Rectangle card's top row slid out and in when the choice changed, because the chosen card drew it as a button and the others as bare text; every card now draws it the same way and only the chosen one takes touches. → [Widget](app/widget.md#preview-and-presets)
- **The Trains date bar keeps sliding away as it does** (the owner confirmed). → [Trains](app/trains.md#title-from-journal-square)

Fourth round of feedback on the dev build. Built and seen in the simulator; not yet seen on the owner's phone.

- **The preset strip is the lock screen in small.** Each card is the widget at its real size, spaced as the lock screen spaces it, measured from the owner's photo: two Rectangles whole on screen with a sliver of the next, four Rounds, one Inline line centered. The first preset leads, so nothing peeks in from the left at the start. → [Widget](app/widget.md#preview-and-presets)
- **Tapping chooses; swiping only scrolls.** The choice moves when the chosen card has left the screen: to the leftmost card still whole on it, or the rightmost whole one (never the one peeking in). → [Widget](app/widget.md#preview-and-presets)
- **Round cards are only the circle**, with a ring outside the chosen one. **Inline is plain text**, centered, with no background and no clock. Inline has no outline: my reading of "plain text on the strip" against "the chosen card has its outline", since the one line on screen is always the chosen one. → [Widget](app/widget.md#preview-and-presets)
- **Nothing is drawn behind a preview.** First built with the navy card kept behind Rectangle previews and under the Round circle; the owner had it taken off all three shapes the same day: the lock screen has no such background. Text stands on the strip; the chosen item keeps its outline or ring and its tinted name. Round keeps iOS's dim circle, a plain grey at 0.35 (my number), and with "Show a background" off a trace of it at 0.15, never none, with the text at full strength. A card that only peeks in is 0.4 as a whole. → [Widget](app/widget.md#preview-and-presets)
- **Equal room at both sides of the strip**, so the same amount peeks in left and right. → [Widget](app/widget.md#preview-and-presets)
- **An issue update's date stands above its time**, not beside it, on the Issues tab. → [Issues](app/issues.md)
- **About 8 points between a banner and the train list under it.** → [Trains](app/trains.md#header-design-u7)
- **The header helper is one self-contained file**, `ScrollEdgeHeader.swift`, so it can become a package. The owner wants to agree the header's design on a wireframe before more is done to it: nothing further was changed. → [UI](shared/ui.md#glass-headers)
- **Round text is one size with or without the background.** It was a tenth larger without, in the widget and the previews. → [Widget](app/widget.md#layout)
- **"Show the station from" is on every Round preset.** Two lines, which had no row, sets the station small above its two rows. No face is left without it. → [Widget](app/widget.md#layout)
- **One see-through header per tab**, from the top of the screen to the lower edge of what the tab pins (the preset strip, the column names), on Widget, Trains and Issues: the system's soft scroll edge effect over one bar, as usualspots' Calendar does it. Sheets' headers stay solid. → [UI](shared/ui.md#glass-headers)
- **The Trains header keeps its height when the station gives way to the date.** That is what made the third attempt at this header hold: the two before fed the list's scrolling back into the header's height. → [UI](shared/ui.md#glass-headers)
- **Motion is quick, about 0.25 s, and none under Reduce Motion.** Rows in the settings slide in and out and the rows below make room; rows in a preview do the same (the station row, a second or third line, the Round's station); ticks and radio marks fill in. → [Widget](app/widget.md#how-a-change-is-shown-in-the-preview), [UI](shared/ui.md#rows)
- **Words in a line still fade** on the Rectangle and Inline previews, compact text included: sliding them was built and taken back the same day, because the two drawings overlapped half way. → [Widget](app/widget.md#how-a-change-is-shown-in-the-preview)
- **The hold-to-explain popover has one width and more room above and below its text**: the first and last lines were being cut off. **Holding a legend entry opens that entry's explanation**; as built on 2026-12-02 it opened the legend's. → [UI](shared/ui.md#popovers)

## 2026-12-02

Third round of feedback on the dev build after TestFlight build 2. All built; none of it seen on a lock screen.

- **Live or sample previews.** A small "Live" switch sits at the Widget tab's top left, opposite the Settings button, and starts **off**: the previews draw fixed sample trains (`SampleBoard`: from Journal Square at 9:16 AM, trains in 4, 14 and 24 minutes), so each preset shows what it was made to show. On, they draw what this phone's widgets would show right now. The switch only ever changes the in-app previews: the widgets on the lock screen always draw live data. First built as a row under the preview and on by default; the owner moved it to the header and turned the default round the same day. → [Widget](app/widget.md#live-or-sample-trains)
- **"Now" hides nothing.** With a train leaving now, the round face set to two trains said only "Now"; it says "Now, 14m". No shape or preset loses text to "Now". The previews' clock also moves on while the tab is open, so a preview no longer keeps saying "Now" about a train that has gone. → [Widget](app/widget.md#live-or-sample-trains)
- **Headers let the content show through.** The Widget and Issues tabs' title and tabs lie over the pages on a blurred material, and the Trains tab's column names are a bar with the system's soft scroll edge effect. What scrolls goes up under each and can still be made out. Sheets' headers stay solid: as a bar they broke three sheets, and the change was taken back. → [UI](shared/ui.md#glass-headers)
- **Font style**, a section under Font on Rectangle and Round: "Bold stations" (on, how it always looked) and "Bold times" (off). Inline has none: iOS sets its weight. → [Widget](app/widget.md#look-settings)
- **The Inline preview's room comes from the phone's screen**, not a fixed 320 points: the screen's width less 28 points each side, 22-point text, 12 points after the date (`InlineRoom`). On the owner's 440-point phone that is room for the three trains they saw. The phone's text size changes nothing in it: the lock screen's date was not seen to follow it. → [Widget](app/widget.md#inline-room)
- **Nothing is drawn past a widget's frame in the previews**, and a test measures every Rectangle preset, font and size against both widget sizes. The owner saw the Large preset's text run past its card; that was not reproduced. → [Widget](app/widget.md#preview-and-presets)

### Later the same day: the owner's answers, eight presets, the rest of the headers

- **Eight more presets**, all the ideas the owner asked to see built, under working names until they pick: Rectangle Countdown, Ride time, My line and Night owl; Round Badge, There by and Bare; Inline Both lines. Ids do not depend on the names. Three of them needed options that are now ordinary, editable rows: "Show only my first line" and "Show it after every time" (under Show AM and PM) on the Rectangle, "Show two lines" on Inline. Badge and There by are new kinds of round face. → [Widget](app/widget.md#preview-and-presets)
- **Both signals that a line is not running stay as built**: "Suspended" from PATH's alert, and the softer "No live trains" inferred from the live feed. (the owner, 2026-12-02; proposed 2026-11-30) → [Widget](app/widget.md#a-line-that-is-suspended-or-has-no-live-trains)
- **Live stays off by default, and the choice is remembered** from one launch to the next (`widgetPreviewLive`); Restore defaults turns it off. Units off writing bare minutes, Round's "4m, 14" and the Inline room estimate are accepted as built. (the owner, 2026-12-02)
- **The Live switch is the word over the switch**, stacked, one control. → [Widget](app/widget.md#live-or-sample-trains)
- **The legend lost four entries**, counted in the Rectangle's order: the 1st "From J Sq: 9:04 PM", the 3rd "From J Sq: schedule", the 7th "33rd! Suspended" and the 8th "33rd ~9:20", and the same marks on the other shapes. The marks are still drawn. → [Widget](app/widget.md#legend)
- **One animation for every change in a preview** (`PreviewMotion`): a color arriving or leaving, or one drawing fading into the next. A change that redraws the line (font, size, bold, Compact text, the circle) fades with no red or green. The owner had called the change to Compact text "bad": the line jumped to its new width while the old words faded. → [Widget](app/widget.md#how-a-change-is-shown-in-the-preview)
- **Sheets' headers and the Trains tab's station, date and tabs stay solid**, after a second attempt at each. Both were built and taken back, and why is now known: a sheet's drag only moves the card once its content is at its end, and content under the header changes where that end is; the Trains header changes height as the list scrolls, and a list inset by that height fed it back until a UI test hung. What scrolls under the Widget tab's preset name and dots is now blurred. → [UI](shared/ui.md#glass-headers)
- **The alert triangle on Round and Inline**: an open issue that names none of the lines shown, or a holiday whose schedule is a guess, shows as a small triangle at the top of the circle and as the warning symbol before the Inline text, as the Rectangle's top row has shown it. → [Widget](app/widget.md#legend)
- **The lock screen pictures are from the owner's second photo** (2026-12-02, no notifications). → [Listing](process/app-store-listing.md#screenshots)

### That evening: one warning sign, the top row, the sections, the presets, holidays

The owner's answers to the day's questions. All built and unit-tested; none of it seen on a lock screen.

- **One warning sign in two weights replaces "33rd?" and "33rd!".** The outline triangle is small, the filled one big, and with nothing wrong there is no sign at all, on Inline too (no train or check symbol). No mark is written after a line's name any more. → [Widget](app/widget.md#the-warning-sign)
- **Small is 10 to 29 minutes late; big is 30 or more.** A short delay started at 5 minutes with a second step at 10; the threshold is now 10 and there is one step. A gap of 30 minutes or more was left unmarked as "a break in service"; it is the filled sign. → [Widget](app/widget.md#the-warning-sign), [Data](shared/data.md#live-times)
- **A PATH issue is big when its latest words say** suspended or suspension, no service, not running, bypassing a station, or single-tracking; every other issue about the line or the station is small. The words are one list, `IssueWording.bigWords`. → [Data](shared/data.md#issues)
- **"No live trains" shows the outline sign on its line, and "~" is gone everywhere**: from the times of a line the live feed is silent about, from Round and Inline when live times could not be read, from the legend and from these docs. → [Widget](app/widget.md#a-line-that-is-suspended-or-has-no-live-trains)
- **Where the sign goes on the Rectangle.** About the station you leave from: left of "From" in the top row. About a line: left of that line's name. Both can show at once. A suspended line reads "Suspended" and has no sign. With the station row hidden, the station's sign goes left of the first line's name. → [Widget](app/widget.md#the-warning-sign)
- **Station or line is read from PATH's wording**, the way the Issues tab already sorts issues (`IssueMatcher.place`): a line code that runs from your station to a line shown is a line issue, your station's name is a station issue, and one issue can be both. An issue that names no place is taken to be about all of PATH, your station included; one that only names other lines or stations is not shown on the widget. **The last two are my reading, not the owner's words.** → [Data](shared/data.md#issues)
- **Round:** the sign sits on top where the triangle was, outline or filled. A suspended line is the filled sign and the line's name with "Suspended" small under it, shrunk to fit and never cut, the same on every preset. → [Widget](app/widget.md#the-warning-sign)
- **Inline:** the sign leads the line, after iOS's date. The word "delays" is no longer added. A suspended line reads "JSQ → 33rd Suspended" behind the filled sign. "Show the issue mark" is "Show a warning sign". → [Widget](app/widget.md#the-warning-sign)
- **The legend** lost "33rd?", "33rd!" and the triangle's own entry and gained two: the outline sign, "Small issue or short delay", and the filled sign, "Big issue or long delay". Each entry also explains itself in a sentence or two when its text is pressed and held; the banner and its own explanation are as they were. → [Widget](app/widget.md#legend)
- **The Rectangle's top row** is "From **J Sq**" at the left and "9:16 AM ⟳" at the right, two texts with the row's spare room between them and no colon; "Schedule ⟳" when the times are the schedule's alone. A tap anywhere on the row still refreshes. → [Widget](app/widget.md#the-top-row)
- **The sections, in one order on every shape:** Font · Font Style · Font Size · Time Format · Train Format · Line Format · Layout. Rectangle and Round have all seven; Inline has Font ("Set by iOS"), Time Format, Train Format, Line Format and Layout. "Size" is Font Size, "Font style" is Font Style, and the old Line Format is split in three. → [Widget](app/widget.md#look-settings)
- **The owner's ordering rule:** sections and rows the types share come first and in the same order; ones only some types have come after. → [Widget](app/widget.md#look-settings)
- **"Trains toward" is gone as a section.** Its rows are in Line Format on Round and Inline, the first reading "Use my first preferred line". It stays off the Rectangle, which shows the lines in the order set in Settings. → [Widget](app/widget.md#look-settings)
- **Rows renamed:** Bold the stations, Bold the times, Show AM and PM after every time, Show the arrival at the last stop, Show the ride to the last stop, Show min and hr, Use compact text, Show the station from, Show a background (was Show the circle, which settles its name; on by default as before, the owner not having said otherwise), Show a warning sign, Use my first preferred line. → [Widget](app/widget.md#look-settings)
- **"Number of trains to show"** leads Train Format on every shape: 1 to 8 on the Rectangle, where 8, the most, reads "As many as fit"; 1 or 2 on Round; 1 to 4 on Inline. → [Widget](app/widget.md#look-settings)
- **"Number of lines to show"** leads Line Format: 1 to 3 on the Rectangle, 1 or 2 on Inline, none on Round. It replaces "Show only my first line", "Show a third line of trains" and "Show two lines"; looks saved with those read as 1, 3 and 2. On the Rectangle 3 is offered only with the station hidden and a size below Extra large; shown the station again, the widget draws 2 and remembers the 3. → [Widget](app/widget.md#look-settings)
- **"Fill the room with more trains"**, under the lines stepper while it is 1, on by default: the one line carries on over the other rows without repeating its name, up to the Number of trains to show. Off, it stays on one row, as "Show only my first line" did. → [Widget](app/widget.md#look-settings)
- **Presets.** Round loses Badge and There by: a phone left on either opens on Minutes, and a look saved with either face reads as Minutes. Inline's "Both lines" is "Two lines". Every other name stays, Night owl included. → [Widget](app/widget.md#preview-and-presets)
- **Major US holidays run the weekend schedule and show no sign** when the app has learned nothing about the day: New Year's Day, Martin Luther King Jr. Day, Presidents' Day, Memorial Day, Juneteenth, Independence Day, Labor Day, Columbus Day, Veterans Day, Thanksgiving and Christmas Day. PATH publishes a Saturday and a Sunday schedule; the Sunday one is used (my choice of the two). Other unknown days are as before: the calendar's schedule, flagged. → [Data](shared/data.md#day-types-and-holidays)


## 2026-11-30

Second round of feedback on TestFlight build 2, after the owner saw the three widgets on a real lock screen. All built; none of it seen on a lock screen yet.

- The legend has no "Bold names" entry and says each mark in a few words. "?" and "!" are separate entries: "Short delay on this line." and "Long delay on this line." The arrow is "Arrival time at that line's last stop." and the refresh button "Refreshes the times shown." → [Widget](app/widget.md#legend)
- The Widget tab's sections are "Time Format" (was Times) and "Line Format" (was Show). → [Widget](app/widget.md#look-settings)
- Under "Show clock times": "Show AM and PM", then "Show last stop's arrival time". Under "Show minutes left": "Show units" with its two radio rows, then "Show last stop's duration". The like options come first and are named alike. → [Widget](app/widget.md#look-settings)
- Units keep both styles, "hr min" and "h m". The owner's "20m, 50, 1h 20m, 1h 50" was an example; the same rule holds for "20 min, 50, 1 hr 20 min, 1 hr 50". (My reading on 2026-11-29 that one style was enough was wrong.) → [Widget](app/widget.md#look-settings)
- The unit is written once for each kind of wait, on the first: the first wait under an hour carries the minutes' unit, the first of an hour or more carries both, the rest are numbers ("1h 50"). With units off every wait is bare minutes, an hour or more included ("20, 50, 80"): my choice, since "1:20" would read as a clock time. → [Widget](app/widget.md#look-settings)
- The arrival time and the duration belong to the first train on the line and are joined to it by an arrow, never a dot: "9:20→9:42, 9:40" and "20m→23m, 50". The duration used to trail the last wait. → [Widget](app/widget.md#look-settings)
- "Compact text" (was "Squeeze the text") is the one switch for fitting more: clock times drop the hour where it repeats, waits lose their spaces ("20m,50,1h20m"), and on the Rectangle the letters sit closer. "Use compact times" is gone as a row of its own. A look saved with only one half still draws as it did and reads as on. Inline has the row too; Round has no such option. → [Widget](app/widget.md#look-settings)
- Round keeps "4 min" for a single wait; two waits read "4m, 14", the letter being all the circle has room for. → [Widget](app/widget.md#look-settings)
- The preset "Easy read" is "Large" again and "Print" is "Schedule"; the largest size is "Extra large" again, so no preset shares a size's name. Ids unchanged. → [Widget](app/widget.md#look-settings)
- The welcome note is followed by a location step on a phone that has never been asked: what location is for, then "Allow location" or "Not now". Allowed, the app starts from the nearest station; otherwise it stays on Journal Square. "Not now" is remembered and the app never asks by itself again. → [Welcome and guides](app/welcome-and-guides.md)
- "Support the app" (the tip links) shows in debug and TestFlight copies and is hidden in the App Store copy; the website keeps the links. A TestFlight copy is told by its receipt's name. → [Widget](app/widget.md#settings)
- The Inline preview is drawn as a real lock screen draws it (seen 2026-11-29): a short date first ("Sun 29"), then the text, regular weight. Both unknowns are settled: iOS keeps the date in front, and it ignores an app's font and weight on this widget. How wide the line may run is still an estimate (320 points). → [Widget](app/widget.md)
- No terms of service page: a free app with no accounts is covered by Apple's standard licence, which the support page now says. **My recommendation, not asked for by the owner.** → [Releases](process/releases.md)
- An App Store listing is drafted: name, subtitle, description, keywords, review notes. → [App Store listing](process/app-store-listing.md)

### Proposed, awaiting the owner's confirmation

- **A suspended line.** With an open, unmuted PATH suspension that names the line, the widget writes "Suspended" in place of the line's times, and the Trains tab puts a "Suspended" strip over the line's list with scheduled rows greyed. A live train on that line outweighs the alert: its trains show as usual. → [Widget](app/widget.md#look-settings), [Trains](app/trains.md)
- **"No live trains", inferred.** PATH's feed lists only destinations with a train coming, so a line that is not running is simply missing. When the feed answers for the station, lists another line's train later than this line's first scheduled one (plus five minutes), the schedule has two or more of this line's trains due within twenty minutes, and that has held for four minutes or more, the line's times are marked "~" (schedule only) on the widgets and the Trains tab shows a "No live trains" strip. Never inferred when the feed failed, is stale or is empty for the station. → [Shared data](shared/data.md#two-signals-that-a-line-is-not-running)
- **Why two signals and two wordings.** PATH has no "suspended" field. The alert is PATH's own statement, so it says "Suspended"; the feed's silence is a guess with other possible causes, so it says "No live trains" and keeps the schedule, marked. The doc above lists what triggers each, what the real feed looked like on 2026-11-30, that neither has been seen firing on a real outage, and what to change if PATH changes its feeds. (Documentation asked for by the owner, 2026-12-02.)
- "Support the app" only outside the App Store copy is **confirmed** by the owner (2026-12-02).

## 2026-11-29 (evening)

Feedback on TestFlight build 2. All built, none of it on a real lock screen yet.

- "Changes on the Inline widget are not applied": no setting was failing to reach the widget, and Inline reads nothing from the Rectangle. The line has little room, so more trains than fit change nothing, and the issue mark is only seen during an issue. The trains row now says how many fit, and a test walks every Inline option through Save. → [Widget](app/widget.md#look-settings)
- AM and PM follow the last time on the line, and the last time on each side of noon or midnight ("11:50 PM, 12:10, 12:30 AM"), not the first. → [Widget](app/widget.md#look-settings)
- A wait always says what it counts. Round shows its unit on every preset, including Big number and Two lines ("33rd 4m") and with the station shown; the text shrinks before the unit is dropped. → [Widget](app/widget.md#look-settings)
- Units are a tick, "Show units", with two radio rows under it while it is on: "hr min" and "h m". The owner's third choice, Off, is the tick. On all three shapes. → [Widget](app/widget.md#look-settings)
- "Show ride time to the last stop", off by default, under Show minutes left on all three shapes (Round: a single wait with the station hidden). → [Widget](app/widget.md#look-settings)
- A wait is never written as a clock time, with no exception: an hour or more away is "1 hr 5 min" ("1h 5m" in the circle). This ends the exception kept on 2026-11-29. → [Widget](app/widget.md#look-settings)
- Radios and ticks never share a section: clock times or minutes left is its own section, Times. Rows start with a verb. Dependent rows slide in under their parent. → [Widget](app/widget.md#look-settings), [UI](shared/ui.md)
- Each shape owns its settings. Round's Font and Size are "Use the same as Rectangle" or "Choose your own"; every preset starts on its own. Round has a Size for the first time. Inline has one row saying iOS sets its font and size. → [Widget](app/widget.md#look-settings)
- "Line" is "Trains toward", with "Follow Lines preferred" as its first row. → [Widget](app/widget.md#look-settings)
- "Show up to N trains" is one row, worded the same, on every shape: 1 to 8 per line on Rectangle, 1 or 2 on Round, 1 to 4 on Inline, each saying its limit. → [Widget](app/widget.md#look-settings)
- Pressing and holding a tick or radio row now opens its explanation. It never did on rows that are buttons: the hold waited for the button's tap to fail. Recognized alongside the tap now, as in usualspots, and the lift is not a tap. → [UI](shared/ui.md#popovers)
- A row's press-and-hold explanation can carry a picture of what the option does: added text green, removed text red and struck through. Every tick and radio on the Widget tab has one. → [UI](shared/ui.md#popovers)
- A preview shows a change as it happens: what goes turns red, the new look arrives with what it added in green, then the colors settle. Skipped with Reduce Motion. → [Widget](app/widget.md#how-a-change-is-shown-in-the-preview)
- The Widget legend shows every mark at once in one grey banner; no pages. → [Widget](app/widget.md#legend)

### Faults found by reading the code (third pass)

Two reviews of the code (a lead engineer's and a tester's who tries to break things) listed faults. These are the ones that were bugs and not choices. All fixed with a test each; none seen on a real lock screen.

- A scheduled time is a time on the clock, not minutes after midnight, so the two days a year the clocks change are right. → [Trains](app/trains.md#train-rows)
- A live train takes the place of one scheduled train, the one it is, and no longer wipes every scheduled train up to four minutes after the last live one. A prediction more than 90 minutes out is not believed. → [Trains](app/trains.md#train-rows)
- A live message counts down from when PATH wrote it, and one written more than three minutes ago is left out. → [Trains](app/trains.md#train-rows)
- The three widgets and the app share one look at PATH's feeds (`SharedFeed`), kept for two minutes; only the one that made it writes the logs. Widgets ask for a reload every 30 minutes, not 20. → [Widget](app/widget.md#the-widgets-themselves)
- A timeline stays true when read late: an entry a minute for two hours, then two more hours of clock times, then "Open PathGlance to refresh". A count is never left frozen. → [Widget](app/widget.md#the-widgets-themselves)
- When PATH's live times cannot be read, the Rectangle's top row says "schedule" where the time was, and Round and Inline write "~" before a wait. **The "~" and the word are my choice of mark; the owner has not seen them.** → [Widget](app/widget.md#the-widgets-themselves)
- "Skip the next train" skips the next one still to leave, not one that has just gone. → [Widget](app/widget.md#look-settings)
- A delay the app measured itself ends when nothing has measured it for 40 minutes, is only closed by a look at its own line, and keeps its first and latest reading, not every one. → [Issues](app/issues.md#where-an-issue-goes-issueboard)
- The issue log and the day-type log are changed under a file lock, so the app and a widget do not undo each other. The archive keeps 90 days, not 400. → [Issues](app/issues.md#archived)
- Issue kinds are read by whole words, and trains stopped or late come before a passing mention of an elevator; a heading still decides planned work and elevator notices. A line said to be fine again is not marked. → [Issues](app/issues.md#where-an-issue-goes-issueboard)
- One alert the app cannot read no longer loses the whole feed, and a damaged day-type file can no longer stop the app or a widget. → [Issues](app/issues.md#where-an-issue-goes-issueboard)
- A location fix has to be good enough to name a station: recent, within 1 km of accuracy, and within 30 km of PATH. Otherwise the last station stays. → [Trains](app/trains.md#title-from-journal-square)
- A day's schedule is only changed from live trains seen in at least three looks over half an hour, each train counted once. The app learns it too, not only a widget. Last year's holiday is carried forward only if it ran something unusual, and never a weekday schedule onto a weekend. → [Trains](app/trains.md#banners)
- A holiday whose schedule is a guess shows the warning triangle on the Rectangle widget. → [Widget](app/widget.md#legend)
- Round and Inline say "Open app" and "Open PathGlance" before the app has a schedule, not "No trains". → [Widget](app/widget.md#the-widgets-themselves)
- The Trains tab says so when the schedule is over three days old or the last check failed. The background check reads issues first and leaves a schedule under 20 hours old alone. → [Trains](app/trains.md#banners)
- The schedule page is refused when a line is missing in one direction, or a train appears to take over three hours. → [Trains](app/trains.md#train-rows)
- The release script stops on uncommitted changes or a branch other than main, runs the unit tests before archiving, and keeps the build number once Apple has the build. → [Releases](process/releases.md#running-it)
- A train list resting at the present stays there when live times change its rows. Before, the next train could land above the top of the list, and the station title would give way to the date as if the list had been scrolled. → [Trains](app/trains.md#title-from-journal-square)
- The home screen (medium) size is no longer offered: it was never designed. → [Widget](app/widget.md#the-widgets-themselves)

### Settings, schedules and wording (same feedback, second pass)

- One word, **schedule**: the app, the widgets, the site and the docs no longer say "timetable". Likewise **issues**, not "alerts", wherever a rider reads. → [Glossary](glossary.md)
- A schedule is listed once in Settings. PATH's page was read in no fixed order, so the same schedule was filed again at every download; trains are now put in one order first, and the duplicates already on a phone are folded together. The list is headed "Earlier schedules". → [Widget](app/widget.md#settings-sheet)
- Debug builds only: a stored schedule opens to show what it holds, line by line. → [Widget](app/widget.md#settings-sheet)
- A learned day opens to show how the schedule it ran differs from its usual one. → [Widget](app/widget.md#settings-sheet)
- The drag handle is at the end of a row, not the start. → [UI](shared/ui.md)
- The Save bar reads **Save** and **Cancel** (was "Save to widget" and an unlabelled arrow): one Save sends all three widgets. → [Widget](app/widget.md)
- Trains toward waits for Save like every other change on the tab. → [Widget](app/widget.md#look-settings)
- Muting a kind from Settings asks first, with the same guide as an issue's sheet. → [Guides](app/welcome-and-guides.md)
- "Favorite stops" in a train's menu opens the station list, where the stars are. The older sheet of check rows is removed. → [Trains](app/trains.md)
- The welcome note no longer says "(yet)" after "not made, endorsed or supported by PATH or the Port Authority". → [Guides](app/welcome-and-guides.md)
- Restore defaults: the first box reads "Keep favorite stops, line order and hidden lines", which is what it always kept. → [Guides](app/welcome-and-guides.md)
- Sizes are Compact, Regular and Large ("Extra large" until now). The Rectangle preset "Large", which uses Regular, is **Easy read**; "Timetable" is **Print**. Their ids are unchanged, so saved looks are untouched. → [Widget](app/widget.md#rectangle-presets)
- The calendar has "Stay on <day>" beside "Back to now": the system calendar does not report a tap on the day it already shows. The floating button on Trains also reads "Back to now". → [Trains](app/trains.md)
- The route divider in the train list reads "From here: to 33rd via Hob", not the bare route name. → [Trains](app/trains.md)
- An issue opened from the Issues tab can be tagged "Your line", not only "Your station". → [Issues](app/issues.md)
- The landing page shows the build with the version ("1.0 (2)"), set by the release script, and Settings reads both from the app itself. → [Releases](process/releases.md)
- The site says what the app does today: location is asked for from the station list, there are three widgets, and Inline sits above the clock. The privacy page says the widgets read location and what "Always" adds, and names Apple's opt-in statistics. → [Releases](process/releases.md)
- Everything that reaches PATH's website goes through one function (`Net.fetch`), and Core Location through one protocol (`LocationManaging`), so tests stand in for both. What the widgets draw from moved into `Shared/` (`WidgetPlanner`). → [Data](shared/data.md), [Running the tests](process/ui-tests.md)
- Not decided here, waiting for the owner: the donation rows, the data source, asking for location on first launch, and what a suspended line shows.

## 2026-11-29

- AM and PM with an arrival time: when the train leaves and arrives on different sides of noon or midnight, each time gets its own ("11:50 AM→12:13 PM"). Before, the arrival carried the departure's period. Found by the coverage pass before build 2; fixed. → [Widget](app/widget.md)
- Tests that change stored preferences or App Group files run one at a time under one suite (`StoredState`) and put back what they found. → [Running the tests](process/ui-tests.md)
- Round: a single wait reads "4 min", also with From station on ("JSQ", "4 min", "33rd"). A Show option, "“min” after the wait", turns it off. Built. → [Widget](app/widget.md#look-settings)
- A face never mixes a wait with a clock time. Round "Wait and time" is removed (a look saved on it reads as Minutes), and Round Arrival always writes clock times. The one exception kept: a train an hour or more away reads as a clock time among minutes. Built. → [Widget](app/widget.md#round-presets)
- Rectangle "Roomy" is removed; anyone on it is back on Default. The Extra large size it brought stays as a size. Built. → [Widget](app/widget.md#rectangle-presets)
- The One line widget never shows a train symbol. Only the warning symbol leads the line, and only for an issue. Built. → [Widget](app/widget.md#look-settings)
- Big number shrinks to the circle's width, with or without "min" and From station. Built. → [Widget](app/widget.md#round-presets)
- The preset row pairings across Rectangle, Round and One line are confirmed by the owner.
- The site folder is `pathglance`, no dash: `samuelfolledo.com/apps/pathglance/` and `/projects/pathglance/`. → [Releases](process/releases.md#the-site)
- In-page links on the landing page stop below the sticky header (`scroll-padding-top`), the fix the site and the LT Pickleball Helper page have. → [Releases](process/releases.md#the-site)
- Options that depend on another are shown the usual iOS way (option T1 of four drawn): "Clock times" and "Minutes left" are two radio rows, and the options that belong to the chosen one appear under it, set in. AM and PM, Compact times and Arrival time belong to Clock times; Show “min” to Minutes left. "A third line of trains" is listed only with From station off. Nothing is greyed out any more. "Time format" is gone as a section; it is the Compact times tick. Built. → [Widget](app/widget.md#look-settings)
- The one-line widget is named **Inline** wherever it is read: the tab, and "PATH trains inline" in the widget gallery. Its kind stays `PathInline`. Built. → [Widget](app/widget.md#look-settings)
- First TestFlight build, 1.0 (1), uploaded and tagged `v1.0-build.1`; the landing page is live at `samuelfolledo.com/apps/pathglance/`. → [Releases](process/releases.md)
- "From station" is a toggle on all three lock screen shapes, on by default, kept with the preset. Off, the room is used: Rectangle sets two lines further apart or takes a third line; Round moves the line on top and frees the bottom; One line fits another train. Built. → [Widget](app/widget.md#look-settings)
- A third lock screen widget, One line (`accessoryInline`), with a third tab on the Widget tab: one From, one To (the end of the chosen line), five presets, no font or size. Built. → [Widget](app/widget.md#look-settings)
- The Round "Countdown ring" preset is removed; a look saved on it reads as Minutes. Three Round presets added: Arrival, Big number, Wait and time (Wait and time removed again the same day). Built. → [Widget](app/widget.md#round-presets)
- Two Rectangle presets added, both with From station off: Three lines and Roomy (Roomy removed again the same day). With them, a third size, Extra large, and a "third line of trains" option. Built. → [Widget](app/widget.md#rectangle-presets)
- Any station as "To" on the One line widget is an idea, low priority: it needs a rule for when that stop is shown. → [Ideas](ideas.md)
- Who changes what on samuelfolledo.com, confirmed by the owner. This repo owns `/apps/pathglance/` (`landing/`, uploaded by `build_release.sh`); the site repo owns everything else, including the project card at `/projects/pathglance/`. This repo never edits the site repo: `scripts/site_handoff.sh` prints the command for it. → [Releases](process/releases.md#who-changes-what-on-the-site)
- The landing page is restyled to the site's theme, as the LT Pickleball Helper page was: same fonts and tokens, the site's header, the shared light and dark switch, a link back to the project page. PATH blue stays as the app's own colour on buttons and marks; the header keeps the site's accent. Not deployed. → [Releases](process/releases.md#the-site)
- Closing a sheet closes only that sheet. An archived issue's sheet now lies over the archive, and its X goes back to the list. Fixed. → [Issues](app/issues.md#archived), [UI](shared/ui.md)
- Text size zero is exactly the phone's text size; the one-step boost is gone and zero reads "Phone size". Built. → [Widget](app/widget.md#settings-sheet)
- Restore defaults: the favorite stops box also keeps the lines preferred, their order and which are hidden. Still three boxes; it reads "Keep favorite stops and line order". Built. → [Welcome note and guides](app/welcome-and-guides.md)
- "Minutes instead of clock times" is a Show option on both widgets, kept with the preset. Rectangle: "33rd 4, 14, 24 min", redrawn every minute. Round: on for every preset but Clock time; off, any of them writes clock times. Built. → [Widget](app/widget.md#look-settings)
- A closed banner comes back the same day when PATH posts something new about that issue, unless the new update only says it is over (`BannerRules`). Built. → [Trains](app/trains.md#banners)
- The Issues tab has a second view: a plain list of the tab's issues, newest first. A round button beside the title switches between it and the stops; the choice is remembered. Built. → [Issues](app/issues.md#list-view)
- Confirmed by the owner: AM and PM once per line, not after every time. → [Widget](app/widget.md#look-settings)
- Confirmed by the owner: the quieter green or yellow of a tab's wait when the tab is not selected is fine as it is. → [Trains](app/trains.md)
- Confirmed by the owner: an issue that names two stops is written out in full at both. → [Issues](app/issues.md)

## 2026-11-27

- Issues tab is IG's line tabs with IH-b's content: a tab per line (the two Hoboken lines share one), the line as its stops, every update written out at the stop, tap for the sheet. Unplaced issues go under "Other" on every tab; ended ones are one "Archived" row. Built. → [Issues](app/issues.md)
- Every child of the train list is one fixed height, late trains included. A shorter heading or taller late row made the lazy list misjudge the rows above and jump hours back on the first scroll. → [Trains](app/trains.md)
- The train list always shows at least two columns: your station and one more. A tap that would hide the last other column is refused with a shake and an error tap. Built. → [Trains](app/trains.md)
- The station list is one popover, the same from the Trains title, the station button and Settings. Each station has a star that makes it a favorite stop without closing the list. Favorite stops leave the Widget tab. Built. → [Trains](app/trains.md), [UI](shared/ui.md)
- Settings sheet reworked: no subtitle under its title; "Station" is "Preferences" and holds From, Location access and Muted issues; a new "Lines preferred" group follows it; no row is only text. Built. → [Widget](app/widget.md#settings-sheet)
- "Lines shown" is "Lines preferred": it moved from the Widget tab to Settings, starts folded, and its rows can be dragged into the order you want. The order leads the Trains tabs, the rectangle widget's rows and the round widget's first line. Built. → [Widget](app/widget.md#settings-sheet)
- With Lines, Muted issues and Favorite stops gone from the Widget tab, its "Both widgets" group is gone too, which settles the "shared settings first or last" question. → [Widget](app/widget.md)
- Text size follows the phone: the slider adds steps to, or takes them from, the phone's own text size. Built. → [Widget](app/widget.md#settings-sheet)
- Restore defaults asks what to keep: favorite stops, muted issues, lock screen presets. All three boxes start unticked every time. Built. → [Welcome note and guides](app/welcome-and-guides.md)
- "Learned day types" is hidden until there is something in it. "Timetables" is folded into Schedule and only listed when there is more than one. Schedule's rows are "Last updated" and "Schedule". Built. → [Widget](app/widget.md#settings-sheet)
- Issue sheet brought to the DA drawing: no subtitle, no sort row, no bell beside the X; the time PATH puts in front of its text is dropped, since the rail shows it; the day shows only when it is not today. Built. → [Issues](app/issues.md)
- No Custom preset: an edit changes the preset in hand, and Save keeps it with that preset, which then reads "Edited". Turning to another preset drops what was not saved. "Restore preset" at the bottom puts one back as built. An older custom look becomes edits on Default or Minutes. Built. → [Widget](app/widget.md#preview-and-presets)
- Widget tab sections: "Times" is "Time format" and holds only the two radio rows. A new "Show" section holds trains per line and arrival time, plus Skip the next train, AM and PM, Compress more and From station. Round gets Show with the two that apply. Built. → [Widget](app/widget.md#look-settings)
- Turning "From station" off is explained first (`hide-widget-header` guide, can be silenced). Built. → [Welcome note and guides](app/welcome-and-guides.md)
- A grey legend under the widget preview says what each mark means, one per page, in the issue banner's shape. Its X closes it for good; "Widget legend" under About brings it back. Built. → [Widget](app/widget.md#legend)
- Fixed: Settings could not be opened again after a guide had been shown from inside it. → [UI](shared/ui.md)
- **The owner has not seen this one yet:** the app still draws one step above the phone's text size at "Standard", because that is the size every screen was designed and approved at. → [Widget](app/widget.md#open-questions)

## 2026-11-26

- Two lock screen widgets: Rectangle (the existing one) and Round (one slot). Apple's WidgetKit has nothing wider than the rectangle, so a full-width widget is dropped. Round has five presets: Minutes, Clock time, Countdown ring, Next two, Two lines. Built. → [Widget](app/widget.md)
- The Widget tab's preview is a carousel of presets with the neighbours peeking in; it replaces the Presets row and its sheet. Underline tabs pick the shape and the pages slide like the Trains lines. Built. → [Widget](app/widget.md), [UI](shared/ui.md)
- Each shape remembers one custom look, kept the moment a preset is changed. Built. → [Widget](app/widget.md)
- **Default, waiting for the owner's answer:** the settings both shapes share sit last, under "Both widgets"; and the round presets' fonts (Standard, Standard, Standard, Rounded, Condensed). → [Widget](app/widget.md#open-questions)
- Trains tab shows banners (design IN) for issues at your station or on the line on screen, plus the holiday note: one at a time, swipe for the next, dots, an X that hides one until tomorrow, tap for details. Also at the top of the stops sheet. Built. → [Trains](app/trains.md#banners)
- An issue opens as design DA: tags, a time rail of PATH's updates, mute at the bottom. Built. → [Issues](app/issues.md)
- The live dot sits in the row's left margin so times line up. Built. → [Trains](app/trains.md)
- A tab's wait keeps its green or yellow when the tab is not selected, only quieter; tab names are bigger and bold, the line under them smaller and not bold, everywhere the tabs are used. Built. → [Trains](app/trains.md), [UI](shared/ui.md)
- Tapping a column's name hides that stop's column; hidden names wait above and a tap brings one back. Built. → [Trains](app/trains.md)

- The app icon is G5: eyes peeking over the silver, a blue arrow below. In the app and on the site. Dark and tinted variants are not drawn. → [The app](app/README.md)
- Everything is named PathGlance: the Xcode project, targets, folders, bundle IDs (`com.samuelfolledo.PathGlance`, `.Widget`), the App Group (`group.com.samuelfolledo.PathGlance`) and the GitHub repo. This replaces the 2026-11-23 note that the project kept its first name. → [The app](app/README.md)
- Widget: station names heavier than times is confirmed for every widget and preset. → [Widget](app/widget.md)
- Checks in a list of choices stay round; the lone box in a popup or beside a section title stays a rounded square. Confirmed. → [UI](shared/ui.md#check-marks)

## 2026-11-25

- Trains header is U7: the date is the title's subtitle and takes its place when scrolled; underline tabs with the next train stacked under each. Built. → [Trains](app/trains.md)
- The station button, tapped from Issues or Widget, brings the Trains tab forward before opening the station list. Built. → [The app](app/README.md)
- Widget: station names are bold and times medium, in the widget, the preview and every preset. Built. → [Widget](app/widget.md)
- Welcome note's points are a numbered list until the onboarding carousel replaces it. Built. → [Welcome note and guides](app/welcome-and-guides.md)
- Issues detail sheet is DA, the timeline. **Drawing only.** → will be owned by [Issues](app/issues.md); tracked in [`todos.md`](todos.md)
- IN (issue strip on the Trains tab) is liked. **Drawing only**, not yet agreed to build. → [`ideas.md`](ideas.md)

## 2026-11-23

- The app is named PathGlance. → [The app](app/README.md)
- Three tabs, the app's own tab bar, the station button beside it; Settings is a sheet from the Widget tab. → [The app](app/README.md)
- The welcome note is the first thing a new user sees, every launch until silenced. → [Welcome note and guides](app/welcome-and-guides.md)
- Popup buttons fill the width: one spans it, two split it. → [UI](shared/ui.md)
- Check boxes in a popup or beside a section title are rounded squares; checks in a list stay round. → [UI](shared/ui.md#check-marks)
- The brand colour is PATH's logo blue, used in place of system blue. → [UI](shared/ui.md)
- Press-and-hold popovers replace footer text; whole rows are the button; chevrons point right. → [UI](shared/ui.md)
- The welcome note says "the next train or two", because that is what the live feed covers. → [Data](shared/data.md)
- Eleven built-in widget presets. → [Widget](app/widget.md)
- Docs live in `docs/`, modelled on usualspots without tickets. → [docs README](README.md)
