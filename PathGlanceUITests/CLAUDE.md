# PathGlanceUITests/ — UI tests

One XCTest file that drives the real app against PATH's live data.

1. **Do not run these unless the owner says so.** They take long and the owner runs them. Keep the file compiling (building the scheme's tests builds it) and matching the behaviour you changed.
2. **When behaviour changes, change the test that walks it** and add one for a new flow; in your report, list by name the tests to run.
3. **Launch through `launch(tab:extra:)`**: it skips the welcome note, resets the Trains look and forgets where the last test left the app (`-forgetChoices YES`). A test about something being remembered opts out.
4. **Find things by accessibility identifier**, never by position; a row under the pinned strip or the tab bar still counts as hittable, so use `revealBelowPreview`.
5. **A test puts back what it changed** (the preset, the tab), since the next one starts from the same simulator.

The launch arguments, the screenshots and every known trap: [`docs/process/ui-tests.md`](../docs/process/ui-tests.md).
