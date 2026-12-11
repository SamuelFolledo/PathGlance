# PathGlanceTests/ — unit tests

Swift Testing (`@Suite`, `@Test`, `#expect`), run inside the app. One file per area, named for what it covers.

1. **A test's name is the rule in words**; a surprising expectation carries its reason in the `#expect` comment. Assert what it does, never just that it ran.
2. **Search before adding**: one rule is asserted in one place. Tables (`@Test(arguments:)`) for one rule with many cases; give the table its type.
3. **Anything that writes preferences or the App Group goes under `StoredState`** and runs inside `StoredState.fresh` (a new stored key is added to `StoredState.standardKeys` or `sharedKeys`).
4. **Run them with coverage and run `scripts/coverage.py`**; no logic file under 85%. The commands are in [`docs/process/testing.md`](../docs/process/testing.md).
5. **A probe test that drives the app for pictures is never committed** (name it `Probe…`, keep it out of `git add`).
6. **`#expect` compares a `CGFloat` with an `Int` sum as unequal**: write the number.

Detail and the list of traps: [`docs/process/testing.md`](../docs/process/testing.md); what a port should take first: [`docs/port/conformance.md`](../docs/port/conformance.md).
