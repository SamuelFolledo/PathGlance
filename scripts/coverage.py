#!/usr/bin/env python3
"""Prints PathGlance's line coverage, file by file, from a unit-test result bundle.

WHY: the app's rule is that a view file only draws and everything that decides, counts
or words something is a plain type in a file of its own (docs/process/testing.md). This
script is how that rule is checked: it sorts every source file into "logic" or "view" by
what the file declares, prints both tables, and fails when the logic falls under the floor
(85% for every logic file; a file named in HIGHER_FLOORS has its own, higher one).

Usage:
    xcodebuild test -scheme PathGlance -destination '<simulator>' \
        -only-testing:PathGlanceTests -enableCodeCoverage YES -resultBundlePath /tmp/pg.xcresult
    scripts/coverage.py /tmp/pg.xcresult            # tables, exit 1 under the floor
    scripts/coverage.py /tmp/pg.xcresult --before old.json   # adds a "before" column
    scripts/coverage.py /tmp/pg.xcresult --json out.json     # keeps the numbers for next time

A file is a VIEW file when it declares something SwiftUI, UIKit or WidgetKit draws with
(a View, ViewModifier, Layout, GeometryEffect, UIView, UIViewRepresentable, App, Widget
or an extension of View). Every other file is LOGIC. The widget extension's own file is
listed apart: the unit tests run inside the app, so nothing loads it; what it decides
lives in Shared/ and is counted there.
"""
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FLOOR = 85.0
SOURCE_FOLDERS = ("PathGlance/", "Shared/", "PathGlanceWidget/")
# Never run by a unit test, whatever is in them; listed, not counted against the floor.
NOT_LOADED = ("PathGlanceWidget/",)
# Files held to a higher floor than the rest, by name: what reads PATH's free text for
# every screen and widget (the owner, 2026-12-11: "Add 100% coverage in these").
HIGHER_FLOORS = {
    "Shared/IssueEffect.swift": 100.0,
    "Shared/IssueMatch.swift": 100.0,
    "Shared/ClosureDates.swift": 100.0,
}
# Logic files allowed under the floor, each with the reason (docs/todos.md has the same list).
ALLOWED_UNDER = {}

# What a declaration conforms to or inherits from when it draws.
DRAWS = {"View", "ViewModifier", "UIViewRepresentable", "Layout", "GeometryEffect", "UIView", "UIVisualEffectView",
         "App", "Widget", "WidgetBundle", "ButtonStyle", "Shape"}
DECLARATION = re.compile(
    r"^[ \t]*(?:@\w+\s+)*(?:(?:private|fileprivate|public|internal|final)\s+)*(?:struct|class|enum|extension)\s+[\w.]+(?:<[^>{\n]*>)?"
    r"\s*:\s*([^{\n]*)", re.M)
OTHER_MARKS = re.compile(r"^[ \t]*(?:private\s+|fileprivate\s+)?extension\s+View\b|\bsome\s+View\b", re.M)


def kind(path: str) -> str:
    if path.startswith(NOT_LOADED):
        return "not loaded"
    text = (ROOT / path).read_text(encoding="utf-8")
    # Comments say "some View" too; only code counts.
    text = re.sub(r"//[^\n]*", "", text)
    if OTHER_MARKS.search(text):
        return "view"
    for inherited in DECLARATION.findall(text):
        if DRAWS & set(re.findall(r"\w+", inherited.split(" where ")[0])):
            return "view"
    return "logic"


def report(bundle: str) -> dict:
    raw = subprocess.run(["xcrun", "xccov", "view", "--report", "--json", bundle],
                         check=True, capture_output=True, text=True).stdout
    files = {}
    for target in json.loads(raw)["targets"]:
        if target["name"] not in ("PathGlance.app", "PathGlanceWidget.appex"):
            continue
        for entry in target["files"]:
            path = entry["path"].split(str(ROOT) + "/")[-1]
            if not path.startswith(SOURCE_FOLDERS) or not (ROOT / path).exists():
                continue
            # Shared/ is built into both targets; the app's copy is the one the tests run.
            if path in files and target["name"] != "PathGlance.app":
                continue
            files[path] = {"covered": entry["coveredLines"], "lines": entry["executableLines"], "kind": kind(path)}
    return files


def percent(covered: int, lines: int) -> float:
    return 100.0 * covered / lines if lines else 100.0


def total(files: dict, kinds: tuple) -> tuple:
    chosen = [f for f in files.values() if f["kind"] in kinds]
    return sum(f["covered"] for f in chosen), sum(f["lines"] for f in chosen)


def main() -> int:
    args = sys.argv[1:]
    if not args:
        print(__doc__)
        return 2
    files = report(args[0])
    before = json.loads(Path(args[args.index("--before") + 1]).read_text()) if "--before" in args else {}
    if "--json" in args:
        Path(args[args.index("--json") + 1]).write_text(json.dumps(files, indent=1, sort_keys=True))

    def was(path: str) -> str:
        old = before.get(path)
        return "%5.1f%%" % percent(old["covered"], old["lines"]) if old else "   new"

    under = []
    for title, wanted in (("LOGIC", "logic"), ("VIEW", "view"), ("NOT LOADED BY THE UNIT TESTS", "not loaded")):
        print(f"\n{title}")
        for path in sorted(p for p, f in files.items() if f["kind"] == wanted):
            f = files[path]
            now = percent(f["covered"], f["lines"])
            mark = ""
            floor = HIGHER_FLOORS.get(path, FLOOR)
            if wanted == "logic" and now < floor:
                mark = "  (allowed: %s)" % ALLOWED_UNDER[path] if path in ALLOWED_UNDER else "  UNDER %d%%" % floor
                if path not in ALLOWED_UNDER:
                    under.append(path)
            line = "  %-58s %5d/%5d %5.1f%%" % (path, f["covered"], f["lines"], now)
            if before:
                line += "  was " + was(path)
            print(line + mark)

    print()
    rows = (("Logic files", ("logic",)), ("View files", ("view",)), ("App and Shared, all files", ("logic", "view")),
            ("With the widget extension's file", ("logic", "view", "not loaded")))
    for name, kinds in rows:
        covered, lines = total(files, kinds)
        line = "%-34s %6d/%6d %5.1f%%" % (name, covered, lines, percent(covered, lines))
        if before:
            old = [f for f in before.values() if f["kind"] in kinds]
            line += "  was %5.1f%%" % percent(sum(f["covered"] for f in old), sum(f["lines"] for f in old))
        print(line)

    logic_covered, logic_lines = total(files, ("logic",))
    if under or percent(logic_covered, logic_lines) < FLOOR:
        print("\nUnder its floor (%d%%, or the file's own in HIGHER_FLOORS): %s" % (FLOOR, ", ".join(under) or "the logic files together"))
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
