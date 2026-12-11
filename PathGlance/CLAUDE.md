# PathGlance/ — the app

`App/` (the model, the three tabs' shell, shared sheets), `Features/` (one folder per tab), `Data/` (the app's own data and rules), `DesignSystem/` (tokens and shared UI). What both the app and the widgets use is in `Shared/`, not here.

1. **A file either draws or decides.** A view asks a plain type a question and draws the answer; the plain type has a file and tests of its own. → [`docs/process/testing.md`](../docs/process/testing.md)
2. **`AppModel` is the one place state is kept and stored.** A screen reads it and calls it; a screen does not write `UserDefaults` or the App Group itself. Stored keys are listed in [`docs/shared/storage.md`](../docs/shared/storage.md): add yours there, and to `StoredState.standardKeys` in the tests, and to Restore defaults.
3. **Whatever the widgets also need goes in `Shared/`**, which is built into both targets.
4. **Every animation is a `Theme.Motion` token through `withMotion`**, so Reduce Motion is honoured in one place.
5. **A new launch argument is a debug hook**: document it in [`docs/process/ui-tests.md`](../docs/process/ui-tests.md).

Each subfolder has its own `CLAUDE.md`. This folder is a synchronized Xcode group: a new file is in the target at once; a `CLAUDE.md` must be listed in the project's exceptions (see the root of `PathGlance.xcodeproj/project.pbxproj`) or it is copied into the app.
