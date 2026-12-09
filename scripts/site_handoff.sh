#!/usr/bin/env bash
# Prints the command that adds or updates PathGlance's project card on samuelfolledo.com.
#
# This repo owns privacy.html, support.html and the other landing/ files under
# samuelfolledo.com/apps/pathglance/ (uploaded by build_release.sh). The site repo owns everything
# else, including the app page at /apps/pathglance/ itself (since 2026-12-09). This script never touches the site repo: it
# prints the command for whoever works there (Samuel, or the Claude session in that repo)
# to run from the site repo's root. See docs/process/releases.md.
#
# Usage:
#   scripts/site_handoff.sh [status] [testflight-url]
#     status          in-progress (default) | beta | live | archived
#     testflight-url  the public TestFlight link, once there is one
set -euo pipefail

STATUS="${1:-in-progress}"
TESTFLIGHT="${2:-}"
case "$STATUS" in
    in-progress|beta|live|archived) ;;
    *) echo "status must be in-progress, beta, live or archived" >&2; exit 1 ;;
esac

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SHOTS="$REPO_ROOT/landing/screenshots"
ICON="$REPO_ROOT/landing/icon.png"
ORDER=(trains stops widget issues)  # presets.png was removed with 2759ca4

paths=()
for name in "${ORDER[@]}"; do
    [[ -f "$SHOTS/$name.png" ]] || { echo "missing $SHOTS/$name.png" >&2; exit 1; }
    paths+=("$SHOTS/$name.png")
done
[[ -f "$ICON" ]] || { echo "missing $ICON" >&2; exit 1; }
all="$(IFS=,; echo "${paths[*]}")"
card="$(IFS=,; echo "${paths[*]:0:3}")"

cat <<EOF
# Run from the root of the samuelfolledo.com repo, on a branch (git switch -c project/pathglance).
# --force replaces the card if it is already there; it also resets the page's body to a
# skeleton, so on an update keep the written copy (git diff) or edit the front matter by hand.
npm run add:project -- --slug pathglance --title "PathGlance" \\
  --tagline "Next PATH trains on your iPhone lock screen" \\
  --category ios-app --status $STATUS --repo SamuelFolledo/PathGlance \\
  --github https://github.com/SamuelFolledo/PathGlance \\$( [[ -n "$TESTFLIGHT" ]] && printf '\n  --testflight %s \\' "$TESTFLIGHT" )
  --icon "$ICON" \\
  --screenshots "$all" \\
  --card-from "$card" \\
  --tags Swift,SwiftUI,WidgetKit --force

# Then: replace the TODOs in src/content/projects/pathglance.md (copy comes from this repo's
# README.md and landing/index.html; invent nothing), npm run verify, and deploy the site.
EOF
