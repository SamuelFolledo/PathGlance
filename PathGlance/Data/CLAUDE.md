# PathGlance/Data/ — the app's own data and rules

Plain types more than one tab uses, and nothing that draws: the train list and its frame (`TrainList`, `TrainListFrame`), the Issues tab's board (`IssueBoard`), banner rules, PATH's line colours (`PathLine`), the presets' book and drafts (`PresetBook`, `PresetDesk`), what is remembered between launches (`RememberedChoices`), the schedule's import and archive, location.

1. **No SwiftUI views here.** Adding one turns the file into a view file in `scripts/coverage.py`'s table, and its coverage stops counting.
2. **A function takes what it reads, not the model**: `now` when it needs the time, a width when it needs the screen. That is what makes it testable.
3. **Time is New York's** (`PathTime`), whatever zone the phone is in; a day is a New York calendar day, and a train that started before midnight keeps its starting day's schedule past midnight. → [`docs/shared/time-and-days.md`](../../docs/shared/time-and-days.md)
4. **The code says "timetable" in older names** (`TimetableArchive`, `WebTimetableImporter`); everything a person reads says "schedule". Do not add new "timetable" names.
5. **A guess is labelled as one**, in the code's comment and in [`docs/watchlist.md`](../../docs/watchlist.md): what PATH's free text is taken to mean, a threshold, a window.

Detail: [`docs/shared/data.md`](../../docs/shared/data.md), [`data-sources.md`](../../docs/shared/data-sources.md), [`storage.md`](../../docs/shared/storage.md), [`rules-trains.md`](../../docs/shared/rules-trains.md), [`rules-issues.md`](../../docs/shared/rules-issues.md).
