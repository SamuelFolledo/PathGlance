# PathGlance/Features/ — the three tabs

`Trains/`, `Issues/`, `Widget/` (the Widget tab and the Settings sheet). In each: view files, and beside them the plain types that decide (`TrainsBoard`, `TrainBanners`, `IssueWords`, `WidgetWords`, `SettingNotes`, `PreviewFeed`...).

1. **Read the tab's doc before changing it** and rewrite its section in the same change: [`trains.md`](../../docs/app/trains.md), [`issues.md`](../../docs/app/issues.md), [`widget.md`](../../docs/app/widget.md), [`settings.md`](../../docs/app/settings.md).
2. **Words made from values are not written in a view**: a label, a VoiceOver sentence, a note under a row is a function in the tab's `…Words` or `…Text` file, tested.
3. **Every control has an accessibility identifier and a press-and-hold explanation** (`infoPopover`); the identifiers are what the UI tests find, so renaming one means changing the test.
4. **No toolbar code and no hand-made close button in a screen**; no padding or duration of the screen's own (`Theme`).
5. **Banners, not strips.** The coloured notices over the train list are `IssueBanner`s; one banner for one thing (`TrainBanners`).
6. **Widget tab:** an edit shows in its preset's preview at once and reaches the widget only on Save; Save and Cancel act on the preset being viewed (`PresetDesk`). Every preset of a shape shows the same rows.

The rules as specifications a port can follow: [`rules-trains.md`](../../docs/shared/rules-trains.md), [`rules-issues.md`](../../docs/shared/rules-issues.md), [`presets-and-settings.md`](../../docs/shared/presets-and-settings.md).
