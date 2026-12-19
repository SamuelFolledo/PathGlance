# Process

| Doc | What's in it |
|---|---|
| [Releases](releases.md) | From a commit to TestFlight and the site, with `scripts/build_release.sh` |
| [App Store listing](app-store-listing.md) | What goes in each App Store Connect field, and what is entered (most of it, 2026-12-09) |
| [Asking the Port Authority](port-authority-email.md) | The email asking PATH about using its schedules, live times and alerts, where to send it, and what to do with the answer |
| [Where logic lives and how it is tested](testing.md) | The rule that a file either draws or decides, where each kind of file goes, the 85% floor and `scripts/coverage.py` |
| [Moving onto FolledoUI](folledoui-migration.md) | The plan for this app's move onto FolledoUI (iOS-69): what it waits on, the package setup, the theme, every component's FolledoUI counterpart with counts, the before-and-after pictures, steps P0–P8, the rules and docs that change (2026-12-17) |
| [FolledoUI move: working doc](folledoui-migration-session.md) | Samuel's decisions for the move (2026-12-18), who does what, FolledoUI's O1–O10 as decided, what to ask FolledoUI's session, the Android with Skip notes, where to resume |
| [UI tests](ui-tests.md) | Running the unit and UI tests, screenshots, launch arguments, known traps |
| [Demo](demo.md) | Recording the demo videos and pictures: demo mode's launch arguments and sample data, `scripts/shots.sh`, recording the simulator and the phone, where the files go, what never to show (2026-12-18) |

## A change, start to finish

1. Build it; keep the tests passing.
2. In the same change, rewrite the section of the doc that owns the decision and date it `(decided YYYY-MM-DD)`.
3. Tick or add the line in [`todos.md`](../todos.md).
4. Commit and push only when asked. A release is run only when asked.
