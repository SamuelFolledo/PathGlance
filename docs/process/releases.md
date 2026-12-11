# Releases

> **Code:** `scripts/build_release.sh`, `scripts/release_tool.py`, `scripts/release.env.example`, `landing/`

One script takes a build to TestFlight and publishes the site, modelled on LTPickleballHelper's. Run it only when a release has been asked for.

## Status

Only the menu, cancelling and `release_tool.py` have been run. The archive, the upload and the site deploy have not been run yet, and the landing site is not deployed. See [todos](../todos.md).

## One-time setup

1. App Store Connect API key (Users and Access > Integrations > Team Keys, App Manager): the `.p8` goes in `~/.appstoreconnect/private_keys/AuthKey_<KEY ID>.p8`, and the Issuer ID in `~/.appstoreconnect/issuer_id` (or `ASC_ISSUER_ID`).
2. The app record exists in App Store Connect for `com.samuelfolledo.PathGlance`.
3. Claude Code CLI on `PATH` (it summarizes commits into release notes).
4. Copy `scripts/release.env.example` to `scripts/release.local.env` (gitignored) and fill in `ASC_KEY_ID`, `DREAMHOST_USER`, `DREAMHOST_HOST`.

## Running it

```
./scripts/build_release.sh            # interactive
./scripts/build_release.sh --dry-run  # same flow; exports an .ipa to the Desktop, uploads and commits nothing
```

It asks first:

| Key | Does |
|---|---|
| `t` | TestFlight: archive, upload to App Store Connect, record the build in `landing/releases.json`, update and upload the site, commit and tag |
| `s` | Site only: upload `landing/` as it is |
| `l` | Put the TestFlight public link on the site's button, then upload the site |
| `x` | Cancel |

Before a `t` run does anything it checks that the branch is `main` and nothing is uncommitted, and stops if not: the archive is made from the working tree, and only the project file and `landing/` are committed afterwards, so anything else uncommitted would ship without being in the tag. (A dry run only notes it.) After the notes are confirmed it runs the unit tests on a simulator (`RELEASE_TEST_DESTINATION`, default "iPhone 17 Pro") and stops if one fails; `RELEASE_SKIP_TESTS=1` skips them. Once the upload has succeeded the project keeps the new build number even if the site upload or the push then fails, because Apple already has that build. (added 2026-11-30; checked with a dry run and by cancelling a real run at the version prompt, never by a full release)

Every build has two sets of notes, both confirmed or edited in the script: **detailed** (the full list) and **short** (1 to 4 plain bullets, used for TestFlight's "What to Test" and the website). `RELEASE_NOTES_FILE` and `SHORT_NOTES_FILE` supply them without prompts.

## The site

`landing/` (`index.html`, `privacy.html`, `support.html`, `style.css`, `fonts/`, `screenshots/`, `videos/`) is uploaded to `samuelfolledo.com/apps/pathglance/`, except `index.html`: since 2026-12-09 that address is the portfolio site's app page (the site repo uploads it). `landing/releases.json` is the record of every build, newest first; `release_tool.py` reads and writes it and the version and TestFlight link in `index.html`. The in-app links (`AppInfo.website`, privacy, support) point at the same address.

It is styled to match samuelfolledo.com, the way the LT Pickleball Helper landing page is (restyled 2026-11-29): the site's fonts copied into `landing/fonts/`, the site's colour tokens, the site's header linking back, and the light and dark switch that shares the site's `theme` key. PATH blue (`--app`) is the app's own colour on buttons and marks. The upload is an `rsync` of the whole folder, so the fonts go with it. Three hooks in `index.html` must keep their ids: `testflight`, `testflight-note`, `app-version`.

**Where the version shows, and what sets it.** One release sets all of them, so they cannot drift:

| Place | Shows | Set by |
|---|---|---|
| The project (app, widget and both test targets) | `MARKETING_VERSION`, `CURRENT_PROJECT_VERSION` | `release_tool.py project-set`, every occurrence |
| Settings > About, and every report email | "1.0 (3)" | `AppInfo.versionText`, read from the app's own bundle at run time |
| The landing page, `#app-version` | "1.0 (3)": the build too, since during a beta only the build changes (version alone until 2026-11-30) | `release_tool.py site-version` |
| `landing/releases.json` | version, build, date and notes | `release_tool.py upsert` |

A hotfix keeps the marketing version (answer `c` at the version prompt); the build number always rises, which is what Apple requires of every upload.

The screenshots are from 2026-11-22 and show the old tabs; see [todos](../todos.md).

## Terms

There is no terms of service page. A free app with no accounts is covered by Apple's standard end user licence, and the support page says so and links to it (2026-11-30). The store text and review notes are in [App Store listing](app-store-listing.md).

## Who changes what on the site

Confirmed by the owner 2026-11-29; changed 2026-12-09, when the site renamed its `/projects/` pages to `/apps/` and took over the app page ([d-20261209-02](../decisions/release.md#d-20261209-02), replacing d-20261129-72).

| Part of samuelfolledo.com | Owner | Changed by | How |
|---|---|---|---|
| `/apps/pathglance/` itself, the app page (its `index.html`), and the rest of the site | the site repo | Samuel, or Claude in the site repo | `npm run add:project`, the site's `docs/guides/release-project.md` |
| The other files under `/apps/pathglance/`: `privacy.html`, `support.html`, `releases.json`, `style.css`, `fonts/`, `screenshots/`, `videos/` (the approved reels R5, R3, R1 as `.mp4` with a `.jpg` poster each, copied from the approved 9x16 reels (`marketing/PathGlance Demos/old/version1/9x16/`, `_v4`, until version2 is approved) with `-movflags +faststart`; the site's app page plays them) | this repo | Samuel, or Claude in this repo | edit `landing/`, then `build_release.sh` option `s` (asked for each time), which uploads all of `landing/` but `index.html` |

- **Neither side writes in the other's part.** This repo's upload skips `index.html`, so it neither overwrites nor deletes the site's page; this repo never edits the site repo.
- **This repo uploads its files** on each TestFlight build (`releases.json`), and when the privacy or support page, the screenshots or the videos change (`s`).
- **`landing/index.html` is no longer what visitors see.** `release_tool.py` still writes the version and TestFlight link into it, but it is not uploaded: the version and link on the live page come from the site repo.
- **The site repo needs a change** when the project is first listed, when its status changes (in progress, beta, live), on a new version, when a store or TestFlight link is new, when the screenshots change, and when a reel in `videos/` is added or replaced.
- **The handoff** is one command. `scripts/site_handoff.sh [status] [testflight-url]` prints the site's `npm run add:project` command with this repo's icon and screenshot paths filled in. Paste it to whoever is working in the site repo. It only prints.
- **If the site's look changes,** `landing/style.css` and `landing/fonts/` are copied from it by hand; nothing keeps them in step.

