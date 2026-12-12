#!/usr/bin/env python3
"""Checks that what the docs name still exists in the code.

WHY: the docs quote the code by name (types, functions, files, tests, stored keys), and a
rename or a removal leaves the quote behind. This reads every Markdown file under docs/,
the README and every CLAUDE.md, takes what stands between backticks, and looks for it in
the sources. It cannot tell whether a sentence is still true; it tells which names are gone.

Usage:
    scripts/check_docs.py            # lists every name not found, by file; exit 1 if any
    scripts/check_docs.py --all      # also checks docs/decisions/ (history: names there may be gone on purpose)

What is checked, for each `backticked` span:
- a path (has a "/" and ends in a known extension or in "/"): must exist, from the repo's root,
  from the doc's own folder, from the folder beside the repo (the `usualspots` reference), or
  as the tail of some file's or folder's path (`Data/PathLine.swift`, `Features/`). A path
  with a placeholder (`<id>`) is not checked;
- an identifier (a Swift-looking name of two words or more, such as `TrainsBoard`,
  `pagerID`, `IssueEffect.answer(from:to:)`, `testHeadersLetContentShowThrough`): each of its
  dotted parts, without its argument list, must appear as a whole word somewhere in the
  Swift sources, the scripts or the project file, or be the name of a source file without
  its extension (`CorrectnessTests` for `CorrectnessTests.swift`).
A line that says the thing is gone ("no longer", "gone", "replaced", "removed", "renamed",
"until 20…", "is now", "it was", "turned down") is history and is not checked.
Skipped: single lowercase words, numbers, launch arguments, quoted UI strings, SF Symbol
names (dotted lowercase), URLs, shell commands, and anything listed in IGNORE below with
its reason.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCES = ("PathGlance", "Shared", "PathGlanceWidget", "PathGlanceTests", "PathGlanceUITests", "scripts", "PathGlance.xcodeproj")
EXTENSIONS = (".swift", ".md", ".py", ".sh", ".json", ".png", ".plist", ".pbxproj", ".storyboard", ".html", ".txt", ".csv", ".env")
# Names that are right although no source has them: other repos' types, Apple's API, words of the docs' own.
IGNORE = {
    "FolledoUI", "UsualSpots", "TabView", "NavigationStack", "ScrollView", "LazyHStack", "LazyVStack", "UserDefaults", "WidgetKit",
    "SwiftUI", "UIKit", "StoreKit", "CoreLocation", "AppStore", "TestFlight", "GitHub", "JSON", "GTFS", "VoiceOver", "DateInterval",
    "UIVisualEffectView", "UIViewPropertyAnimator", "UIBlurEffect", "CAGradientLayer", "NSRegularExpression", "DateComponents",
    "GeometryReader", "GlassEffectContainer", "AppIntents", "XCTest", "XCUIApplication", "TimelineProvider", "SBMainWorkspace",
    # Apple's API and keys the docs explain; other platforms' API in docs/port/platforms.md; PATH's own field names.
    "UILaunchStoryboardName", "contentMarginsDisabled", "widgetContentMargins", "scrollEdgeEffectStyle", "requestGeometryUpdate",
    "tertiarySystemGroupedBackground", "tertiaryLabel", "NSWidgetWantsLocation", "RemoteViews", "localStorage", "measureText",
    "Paint", "accordion_2", "route_id", "IMG_0831", "_v4",
}
HISTORY = re.compile(r"no longer|\bgone\b|replaced|removed|renamed|until 20\d\d|\bit was\b|turned down|is now\b", re.I)
# Paths on the web and in other repos, which this repo cannot check.
OUTSIDE = ("/apps/", "/projects/", "/bin/", "/Date(", "samuelfolledo.com", "fonts/", "screenshots/", "videos/", "timetables/", ")/",
           "docs/guides/", "docs/planning/", "docs/shared/ui/", "app/ios/UsualSpots", "Features/Tabs/Shared/", "v10/")
SPAN = re.compile(r"`([^`\n]+)`")
IDENT = re.compile(r"^[A-Za-z_][A-Za-z0-9_]*$")


def sources() -> str:
    text = []
    for folder in SOURCES:
        for path in (ROOT / folder).rglob("*"):
            if path.suffix in (".swift", ".py", ".sh", ".pbxproj", ".plist") and path.is_file():
                text.append(path.read_text(encoding="utf-8", errors="ignore"))
    return "\n".join(text)


def is_path(span: str) -> bool:
    return "/" in span and " " not in span and not span.startswith(("http", "-", "/tmp", "~", "$")) and (
        span.endswith(EXTENSIONS) or span.endswith("/"))


def names(span: str):
    """The identifiers a span names, or nothing when it is not code."""
    if " " in span or span.startswith(("-", ".", "#", "@", "<", "\"", "'", "/")) or "=" in span or "://" in span:
        return []
    span = re.sub(r"\([^)]*\)", "", span).rstrip("?!")       # argument lists
    span = re.sub(r"<[^>]*>", "", span)                       # generics
    parts = [p for p in span.split(".") if p]
    if not parts or not all(IDENT.match(p) for p in parts):
        return []
    # Two words or more in at least one part: camelCase, PascalCase with a hump, or snake_case.
    def humped(p: str) -> bool:
        return bool(re.search(r"[a-z0-9][A-Z]", p)) or "_" in p or (p[0].isupper() and len(p) > 3 and not p.isupper())
    if not any(humped(p) for p in parts):
        return []
    return [p for p in parts if humped(p) and p not in IGNORE]


def tree():
    """Every file and folder of the repo, as a path from its root, and the stems of its files."""
    paths, stems = [], set()
    for path in ROOT.rglob("*"):
        relative = str(path.relative_to(ROOT))
        if relative.startswith((".git/", "marketing/", "landing/", ".claude/")) or "/." in relative:
            continue
        paths.append(relative + ("/" if path.is_dir() else ""))
        if path.is_file():
            stems.add(path.stem)
    return paths, stems


def main() -> int:
    code = sources()
    paths, stems = tree()
    words = set(re.findall(r"[A-Za-z_][A-Za-z0-9_]*", code)) | stems
    docs = [ROOT / "README.md", ROOT / "CLAUDE.md"] + sorted((ROOT / "docs").rglob("*.md"))
    docs += [p for folder in SOURCES for p in (ROOT / folder).rglob("CLAUDE.md")]
    if "--all" not in sys.argv:
        docs = [d for d in docs if "docs/decisions" not in str(d)]
    missing = 0
    for doc in docs:
        if not doc.exists():
            continue
        found = []
        for number, line in enumerate(doc.read_text(encoding="utf-8").splitlines(), 1):
            if HISTORY.search(line):
                continue
            for span in SPAN.findall(line):
                if is_path(span):
                    if "<" in span or "*" in span or "…" in span or span.startswith(OUTSIDE) or any(o in span for o in OUTSIDE):
                        continue
                    tail = "/" + span.lstrip("/")
                    if not ((ROOT / span).exists() or (doc.parent / span).exists() or (ROOT.parent / span).exists()
                            or any(("/" + known).endswith(tail) for known in paths)):
                        found.append((number, span, "no such file"))
                    continue
                gone = [n for n in names(span) if n not in words]
                if gone:
                    found.append((number, span, "not in the code: " + ", ".join(gone)))
        if found:
            print(f"\n{doc.relative_to(ROOT)}")
            for number, span, why in found:
                print(f"  {number}: `{span}`  ({why})")
            missing += len(found)
    print(f"\n{missing} name(s) the code no longer has." if missing else "Every name the docs quote is in the code.")
    return 1 if missing else 0


if __name__ == "__main__":
    sys.exit(main())
