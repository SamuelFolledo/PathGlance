# Shared/ — built into the app and the widget extension

The board the widgets draw (`Board`, `WidgetPlanner`, `RoundWidget`, `InlineWidget`), issues and their matching (`Issues`, `IssueMatch`, `IssueWording`), what an issue does and to whom (`IssueEffect`, `ClosureDates`: the one reading every screen and widget asks), live trains (`Realtime`, `LiveGap`, `SharedFeed`), the schedule and day types, stations, the App Group's store (`SharedStore`), the lock screen's sizes (`LockScreenRoom`), and the widgets' views.

1. **Everything here compiles into both targets**: no `UIApplication`, no `AppModel`, nothing the extension cannot have. Its coverage is counted once, from the app's copy.
2. **The widgets decide nothing of their own.** What a widget writes, fits and schedules is worked out here and unit-tested; the extension's file only wraps it for WidgetKit.
3. **`SharedStore` is the contract between the app and the widgets.** A key's name and meaning are in [`docs/shared/storage.md`](../docs/shared/storage.md); a look saved by an older build must still read (add a default, never rename).
4. **A widget is read late.** A timeline must stay true for hours after it was made: clock times past two hours, never a stale count. → [`docs/shared/rules-widgets.md`](../docs/shared/rules-widgets.md)
5. **PATH's alerts are free text.** Where an issue applies and how big it is are read from the wording (`IssueMatcher`, `IssueWording.bigWords`, `IssueEffect`, `ClosureDates`; these three files are held to 100% coverage by `scripts/coverage.py`, and every stored alert of PATH is a kept reading in the tests): every such reading is a guess, tested with PATH's real sentences and listed in [`docs/watchlist.md`](../docs/watchlist.md).
6. **Network calls go through `Net`** so tests can stand in for it; nothing here talks to anyone but PATH's own feeds and page.

Detail: [`docs/shared/data-sources.md`](../docs/shared/data-sources.md), [`rules-widgets.md`](../docs/shared/rules-widgets.md), [`rules-issues.md`](../docs/shared/rules-issues.md), [`time-and-days.md`](../docs/shared/time-and-days.md).
