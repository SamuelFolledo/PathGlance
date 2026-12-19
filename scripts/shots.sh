#!/bin/bash
# scripts/shots.sh — pictures of every screen worth showing, in demo mode.
#
# Why: the demo videos and pictures, and the before-and-after pictures of the move onto
# FolledoUI (docs/process/folledoui-migration.md, step P0), need every screen pictured the
# same way on every run. This builds a Debug app, installs it on a simulator of its own,
# and launches it once per scene with demo mode's launch arguments (a fixed clock, the
# offline sample feed; docs/process/demo.md) in light and dark, upright and on its side,
# taking a picture once the app has drawn and the screen has stopped changing. Nothing is tapped: every scene
# is reached by launch arguments. Debug builds only; never a release.
#
# Usage: scripts/shots.sh [output folder] [options]
#   output folder   default: ~/Library/Caches/PathGlance/shots/<date-time> (never the repo)
#   --phones LIST   comma-separated simulator device types, default "iPhone 17 Pro Max"
#                   (add "iPhone 17" for a 402-point phone)
#   --only LIST     comma-separated scene names (see SCENES below), default all
#   --appearances   "light,dark" (default) or one of them
#   --orientations  "portrait,landscape" (default) or one of them
#   --no-build      reuse the last build
#   --clock-runs    the clock moves on from the demo's moment (for a recording) instead
#                   of standing still
# Output: <folder>/<phone>/<appearance>-<orientation>/<scene>.png, full resolution.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT=""
PHONES="iPhone 17 Pro Max"
ONLY=""
APPEARANCES="light,dark"
ORIENTATIONS="portrait,landscape"
BUILD=1
CLOCK_RUNS=NO
while [ $# -gt 0 ]; do
    case "$1" in
        --phones) PHONES="$2"; shift 2 ;;
        --only) ONLY="$2"; shift 2 ;;
        --appearances) APPEARANCES="$2"; shift 2 ;;
        --orientations) ORIENTATIONS="$2"; shift 2 ;;
        --no-build) BUILD=0; shift ;;
        --clock-runs) CLOCK_RUNS=YES; shift ;;
        -h|--help) sed -n '2,24p' "$0"; exit 0 ;;
        *) OUT="$1"; shift ;;
    esac
done
OUT="${OUT:-$HOME/Library/Caches/PathGlance/shots/$(date +%Y-%m-%d-%H%M%S)}"
DERIVED="${SHOTS_DERIVED_DATA:-$HOME/Library/Caches/PathGlance/shots-build}"
BUNDLE=com.samuelfolledo.PathGlance
# The demo's moment (DemoMode.defaultMoment) is 8:14 AM: the status bar says the same.
STATUS_TIME="8:14"

# Every scene: a name, then its launch arguments. Every launch also gets COMMON.
COMMON=(-demo YES -clockRuns "$CLOCK_RUNS" -skipWelcome YES -forgetChoices YES -bannerDismissals none
    -textSizeOffset "<integer>0</integer>")
SETTINGS_FOLDED="(settings-preferences,settings-lines,settings-schedule,settings-text,settings-daytypes,settings-support,settings-debug-room,settings-about)"
SCENES=(
    "trains-default|-startTab trains -trainsLook plain"
    "trains-timeline|-startTab trains -trainsLook timeline"
    "trains-countdown|-startTab trains -trainsLook countdown"
    "trains-cards|-startTab trains -trainsLook cards"
    "trains-favorite|-startTab trains -trainsLook plain -demoFavorites christopherStreet"
    "trains-wtc-delay|-startTab trains -trainsLook plain -demoTarget worldTradeCenter"
    "trains-hoboken-suspended|-startTab trains -trainsLook plain -demoStation hoboken -demoTarget worldTradeCenter"
    "trains-stops|-startTab trains -trainsLook plain -demoOpen stops"
    "trains-date|-startTab trains -trainsLook plain -demoOpen date"
    "issues|-startTab issues -issuesAsList NO"
    "issues-list|-startTab issues -issuesAsList YES"
    "issue-delay|-startTab issues -demoOpen issue"
    "issue-suspended|-startTab issues -demoOpen suspension"
    "widget-rectangle|-startTab widget -demoShape rectangle -widgetPreviewLive YES -resetWidgetLooks YES"
    "widget-rectangle-sample|-startTab widget -demoShape rectangle -sampleWidgetData YES -resetWidgetLooks YES"
    "widget-round|-startTab widget -demoShape round -widgetPreviewLive YES -resetWidgetLooks YES"
    "widget-inline|-startTab widget -demoShape inline -widgetPreviewLive YES -resetWidgetLooks YES"
    "settings|-startTab widget -demoOpen settings -foldedSections (settings-lines)"
    "settings-header|-startTab widget -demoOpen settings -foldedSections $SETTINGS_FOLDED"
)

log() { printf '%s\n' "$*" >&2; }

# The newest iOS runtime installed.
RUNTIME="$(xcrun simctl list runtimes -j | python3 -c '
import json, sys
rs = [r for r in json.load(sys.stdin)["runtimes"] if r.get("isAvailable") and r["platform"] == "iOS"]
print(sorted(rs, key=lambda r: [int(x) for x in r["version"].split(".")])[-1]["identifier"])')"

# A simulator of our own for a device type, made once and kept: "PathGlance Shots <type>".
simulator_for() {
    local type="$1" name="PathGlance Shots $1" udid
    udid="$(xcrun simctl list devices -j | python3 -c '
import json, sys
name = sys.argv[1]
for devices in json.load(sys.stdin)["devices"].values():
    for d in devices:
        if d["name"] == name and d.get("isAvailable"):
            print(d["udid"]); sys.exit()' "$name")"
    if [ -z "$udid" ]; then
        local type_id
        type_id="$(xcrun simctl list devicetypes -j | python3 -c '
import json, sys
for t in json.load(sys.stdin)["devicetypes"]:
    if t["name"] == sys.argv[1]:
        print(t["identifier"]); break' "$type")"
        [ -n "$type_id" ] || { log "No simulator device type named \"$type\""; exit 1; }
        udid="$(xcrun simctl create "$name" "$type_id" "$RUNTIME")"
    fi
    echo "$udid"
}

# Whether a picture is still the launch screen, which stands until the app has drawn (it
# can take seconds on a busy Mac): its top corner is the app's blue, where every screen of
# the app has a light or dark header. Reads only the PNG's first rows, no image library.
is_launch_screen() {
    python3 -I -c '
import struct, sys, zlib
data = open(sys.argv[1], "rb").read()
pos, idat, width, channels = 8, b"", 0, 4
while pos < len(data):
    length, kind = struct.unpack(">I4s", data[pos:pos + 8])
    chunk = data[pos + 8:pos + 8 + length]
    if kind == b"IHDR":
        width, _, depth, color = struct.unpack(">IIBB", chunk[:10])
        channels = {2: 3, 6: 4}.get(color, 4)
    elif kind == b"IDAT":
        idat += chunk
    pos += 12 + length
stride, previous = width * channels, bytearray(width * channels)
raw = zlib.decompressobj().decompress(idat, (stride + 1) * 8)
for y in range(8):
    line = raw[y * (stride + 1):(y + 1) * (stride + 1)]
    kind, row = line[0], bytearray(line[1:])
    for i in range(stride):
        a = row[i - channels] if i >= channels else 0
        b, c = previous[i], (previous[i - channels] if i >= channels else 0)
        if kind == 1: row[i] = (row[i] + a) & 255
        elif kind == 2: row[i] = (row[i] + b) & 255
        elif kind == 3: row[i] = (row[i] + (a + b) // 2) & 255
        elif kind == 4:
            p = a + b - c
            pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
            row[i] = (row[i] + (a if pa <= pb and pa <= pc else b if pb <= pc else c)) & 255
    previous = row
r, g, b = previous[12 * channels:12 * channels + 3]
sys.exit(0 if b > 120 and b > r + 60 else 1)
' "$1"
}

# Waits until the app has drawn and two pictures a second apart are the same (at most
# 25 s), and keeps the last.
shoot() {
    local udid="$1" file="$2" previous="" current tries=0
    local tmp="${file%.png}.tmp.png"
    sleep 2
    while [ $tries -lt 25 ]; do
        xcrun simctl io "$udid" screenshot --type=png "$tmp" >/dev/null 2>&1
        current="$(md5 -q "$tmp")"
        if is_launch_screen "$tmp"; then
            current=""
        elif [ "$current" = "$previous" ]; then
            break
        fi
        previous="$current"
        tries=$((tries + 1))
        sleep 1
    done
    mv "$tmp" "$file"
    [ $tries -lt 25 ] || log "  (still changing, or never past the launch screen, after 25 s: $file)"
}

wanted() { [ -z "$ONLY" ] || [[ ",$ONLY," == *",$1,"* ]]; }

if [ $BUILD -eq 1 ]; then
    log "Building a Debug app for the simulator into $DERIVED"
    xcodebuild build -project "$ROOT/PathGlance.xcodeproj" -scheme PathGlance -configuration Debug \
        -destination 'generic/platform=iOS Simulator' -derivedDataPath "$DERIVED" -quiet
fi
APP="$DERIVED/Build/Products/Debug-iphonesimulator/PathGlance.app"
[ -d "$APP" ] || { log "No build at $APP: run without --no-build"; exit 1; }

IFS=',' read -r -a PHONE_LIST <<< "$PHONES"
IFS=',' read -r -a APPEARANCE_LIST <<< "$APPEARANCES"
IFS=',' read -r -a ORIENTATION_LIST <<< "$ORIENTATIONS"
for phone in "${PHONE_LIST[@]}"; do
    udid="$(simulator_for "$phone")"
    log "$phone ($udid)"
    xcrun simctl boot "$udid" 2>/dev/null || true
    xcrun simctl bootstatus "$udid" -b >/dev/null
    xcrun simctl install "$udid" "$APP"
    xcrun simctl status_bar "$udid" override --time "$STATUS_TIME" --dataNetwork wifi --wifiBars 3 \
        --cellularBars 4 --cellularMode active --batteryState charged --batteryLevel 100
    for appearance in "${APPEARANCE_LIST[@]}"; do
        xcrun simctl ui "$udid" appearance "$appearance"
        for orientation in "${ORIENTATION_LIST[@]}"; do
            folder="$OUT/${phone// /-}/$appearance-$orientation"
            mkdir -p "$folder"
            turn=()
            [ "$orientation" = landscape ] && turn=(-forceLandscape YES)
            for scene in "${SCENES[@]}"; do
                name="${scene%%|*}"
                wanted "$name" || continue
                read -r -a args <<< "${scene#*|}"
                xcrun simctl terminate "$udid" "$BUNDLE" 2>/dev/null || true
                xcrun simctl launch "$udid" "$BUNDLE" "${COMMON[@]}" "${args[@]}" ${turn[@]+"${turn[@]}"} >/dev/null
                shoot "$udid" "$folder/$name.png"
                log "  $appearance $orientation $name"
            done
        done
    done
    xcrun simctl terminate "$udid" "$BUNDLE" 2>/dev/null || true
    xcrun simctl status_bar "$udid" clear
done
log "Pictures in $OUT"
