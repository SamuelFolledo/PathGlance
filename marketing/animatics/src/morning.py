#!/usr/bin/env python3
"""Morning capture for reels R1 and R5 (Dec 9, 2026): the app's real screens and the widget renders at the
same minutes, so every clock, widget and screen in a reel agrees.

R1: for each minute in the live window: the Trains tab (PATH's live times on) screenshot, then the widgets
rendered with PATH's live times for that minute (L4_<epoch>). R5: at one minute, the Trains tab with live
times off and no service, and the Issues tab with the sample issues. Before all that, the widgets from the
schedule alone for every minute of the morning (m_<epoch>, m_times.txt)."""
import datetime as dt, os, subprocess, sys, time

S = "5FFB9417-1F00-4D0C-A821-D4A1405DA1A8"
B = "com.samuelfolledo.PathGlance"
REPO = "/Users/samuelfolledo/Desktop/StreamCodes/PathSchedule"
DD = "/private/tmp/claude-501/s/808945957843/scratchpad/reels-dd"
REAL = "/private/tmp/claude-501/s/808945957843/scratchpad/marketing/real/"
OUT = REAL + "morning/"
START = (8, 29)          # the first live minute
LIVE_MINUTES = 9
os.makedirs(OUT, exist_ok=True)
LOG = open(OUT + "log.txt", "a")

def log(*a):
    print(dt.datetime.now().strftime("%H:%M:%S"), *a, file=LOG, flush=True)

def sh(*cmd, check=False, timeout=None):
    r = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
    if r.returncode and check:
        log("FAILED", cmd, r.stdout[-400:], r.stderr[-400:])
    return r

def group_plist():
    g = sh("xcrun", "simctl", "get_app_container", S, B, "groups").stdout
    path = [l.split(None, 1)[1].strip() for l in g.splitlines() if "PathGlance" in l][0]
    return path + "/Library/Preferences/group.com.samuelfolledo.PathGlance.plist"

def realtime(on):
    sh("xcrun", "simctl", "terminate", S, B)
    sh("plutil", "-replace", "useRealtime", "-bool", "YES" if on else "NO", group_plist(), check=True)
    sh("xcrun", "simctl", "shutdown", S); sh("xcrun", "simctl", "boot", S, check=True)
    sh("xcrun", "simctl", "ui", S, "appearance", "dark")
    time.sleep(8)

def bar(h, m, service=True):
    sh("xcrun", "simctl", "status_bar", S, "clear")
    args = ["--time", f"{h}:{m:02d}", "--batteryState", "charged", "--batteryLevel", "100"]
    args += (["--cellularMode", "active", "--cellularBars", "4", "--wifiMode", "active", "--wifiBars", "3"] if service
             else ["--cellularMode", "notSupported", "--wifiMode", "failed", "--wifiBars", "0"])
    sh("xcrun", "simctl", "status_bar", S, "override", *args, check=True)

def launch(*args):
    sh("xcrun", "simctl", "launch", "--terminate-running-process", S, B, "-skipWelcome", "YES", *args, check=True)

def shot(name):
    sh("xcrun", "simctl", "io", S, "screenshot", OUT + name + ".png", check=True)

def test(name):
    r = sh("xcodebuild", "test-without-building", "-project", REPO + "/PathGlance.xcodeproj", "-scheme", "PathGlance",
           "-destination", f"id={S}", "-derivedDataPath", DD, f"-only-testing:PathGlanceTests/ZZMarketingRendersTemp/{name}()", timeout=300)
    ok = "passed after" in r.stdout and "✘" not in r.stdout
    log("test", name, "ok" if ok else "FAILED " + r.stdout[-600:])
    return ok

def wait_until(t):
    while dt.datetime.now() < t:
        time.sleep(min(20, max(0.05, (t - dt.datetime.now()).total_seconds())))

def at(h, m, s=0):
    n = dt.datetime.now()
    return n.replace(hour=h, minute=m, second=s, microsecond=0)

# Schedule renders for the whole morning, minute by minute.
wait_until(at(8, 5))
log("start")
realtime(True)
first = at(8, 15)
open(REAL + "t0.txt", "w").write("\n".join(str(int((first + dt.timedelta(minutes=k)).timestamp())) for k in range(50)))
test("renderRealBoards")

# R1: the live window.
for k in range(LIVE_MINUTES):
    t = at(*START) + dt.timedelta(minutes=k)
    if dt.datetime.now() > t + dt.timedelta(seconds=20):
        log("skip", t); continue
    wait_until(t + dt.timedelta(seconds=1))
    bar(t.hour, t.minute)
    launch("-startTab", "trains", "-trainsLook", "standard")
    time.sleep(7)
    if dt.datetime.now().minute != t.minute:
        log("late screenshot", t)
    shot(f"trains_{t:%H%M}")
    open(REAL + "tl.txt", "w").write(str(int(t.timestamp())))
    test("renderLiveBoard")

# R5: no service, live times off; then the Issues tab, in the same minute.
realtime(False)
now = dt.datetime.now()
t = (now + dt.timedelta(minutes=1)).replace(second=0, microsecond=0)
wait_until(t + dt.timedelta(seconds=1))
bar(t.hour, t.minute, service=False)
launch("-startTab", "trains", "-trainsLook", "standard")
time.sleep(7)
shot(f"trains_off_{t:%H%M}")
bar(t.hour, t.minute)
launch("-startTab", "issues", "-sampleBanners", "YES")
time.sleep(6)
shot(f"issues_{t:%H%M}")
if dt.datetime.now().minute != t.minute:
    log("R5 shots ran past their minute", t)
realtime(True)
sh("xcrun", "simctl", "status_bar", S, "clear")
log("done", f"R5 minute {t:%H%M}")
