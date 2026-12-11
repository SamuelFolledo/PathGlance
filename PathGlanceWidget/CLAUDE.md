# PathGlanceWidget/ — the widget extension

One file, `PathGlanceWidget.swift`: three lock screen widgets (Rectangle, Round, Inline), their timeline providers, the refresh intent.

1. **No unit test loads this file**, so it decides nothing: put the rule in `Shared/` (`WidgetPlanner`, `WidgetTimeline`, `RoundFace`, `InlineFace`) and call it from here.
2. **The widgets and the in-app previews draw the same views** from `Shared/`; change the view once, and check the preview.
3. **Budget.** iOS grants each widget some 40 to 70 rebuilds a day: do not ask more often than `WidgetTimeline.reloadDate` does.
4. **The lock screen keeps weight, not colour**, and iOS draws the Inline text in its own font.
5. **Not seen on a phone is "not verified".** The simulator's lock screen cannot be driven from here; say so, and add the case to [`docs/watchlist.md`](../docs/watchlist.md).

Detail: [`docs/app/widget.md`](../docs/app/widget.md) ("The widgets themselves"), [`docs/shared/rules-widgets.md`](../docs/shared/rules-widgets.md).
