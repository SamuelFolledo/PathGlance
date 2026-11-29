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

Every build has two sets of notes, both confirmed or edited in the script: **detailed** (the full list) and **short** (1 to 4 plain bullets, used for TestFlight's "What to Test" and the website). `RELEASE_NOTES_FILE` and `SHORT_NOTES_FILE` supply them without prompts.

## The site

`landing/` (`index.html`, `privacy.html`, `support.html`, `style.css`, `fonts/`, `screenshots/`) is uploaded to `samuelfolledo.com/apps/path-glance/`. `landing/releases.json` is the record of every build, newest first; `release_tool.py` reads and writes it and the version and TestFlight link in `index.html`. The in-app links (`AppInfo.website`, privacy, support) point at the same address.

It is styled to match samuelfolledo.com, the way the LT Pickleball Helper landing page is (restyled 2026-11-29): the site's fonts copied into `landing/fonts/`, the site's colour tokens, the site's header linking back, and the light and dark switch that shares the site's `theme` key. PATH blue (`--app`) is the app's own colour on buttons and marks. The upload is an `rsync` of the whole folder, so the fonts go with it. Three hooks in `index.html` must keep their ids: `testflight`, `testflight-note`, `app-version`.

The screenshots are from 2026-11-22 and show the old tabs; see [todos](../todos.md).

## Who changes what on the site

**Proposed 2026-11-29, waiting for the owner's confirmation.**

| Part of samuelfolledo.com | Owner | Changed by | How |
|---|---|---|---|
| `/apps/path-glance/` (landing page, privacy, support) | this repo | Samuel, or Claude in this repo | edit `landing/`, then `build_release.sh` option `s` (asked for each time) |
| `/projects/path-glance/` (project card and page), and the rest of the site | the site repo | Samuel, or Claude in the site repo | `npm run add:project`, the site's `docs/guides/release-project.md` |

- **Neither side writes in the other's part.** The site's deploy excludes `/apps/`, so it cannot overwrite the landing page; this repo never edits the site repo.
- **This repo deploys the landing page** on each TestFlight build (the version), when the public link changes (`l`), and when the landing copy or screenshots change (`s`).
- **The site repo needs a change** when the project is first listed, when its status changes (in progress, beta, live), when a store or TestFlight link is new, and when the screenshots change.
- **The handoff** is one command. `scripts/site_handoff.sh [status] [testflight-url]` prints the site's `npm run add:project` command with this repo's icon and screenshot paths filled in. Paste it to whoever is working in the site repo. It only prints.
- **If the site's look changes,** `landing/style.css` and `landing/fonts/` are copied from it by hand; nothing keeps them in step.

