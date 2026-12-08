#!/usr/bin/env python3
"""Second version of the Review section: MK2 decided, MK8 added, R1/R3/R5 as animatics with frame strips.
Writes section2.html, and old_section.html cut from the live page copy (the text to replace)."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from assemble import q
P = lambda f: open(os.path.join(HERE, f)).read()

QS = "".join([
  q("MK1", "Which reel do we make first?", "Nine ideas are in the table; R1, R3 and R5 play below as animatics, and their MP4s are in the repo.", [
    ("R1 Don’t unlock (my pick).", "One idea anyone gets in two seconds, and it doubles as the landing page video (L3). Needs one clean lock screen shot."),
    ("R3 Make it yours.", "Screen recordings only, so it can be made tonight. Speaks to lock screen fans more than to riders."),
    ("R5 I built my own PATH app.", "The maker’s story, read by the narrator; the most likely to get comments. The longest to film and edit."),
    ("R4 It follows you.", "Shows station-following, the hardest thing to explain in words. Needs a real ride with Always location on."),
  ], "sb-idea-r1"),
  q("MK8", "Which common voice reads them?", "You chose a common narrator voice, not yours. The animatics use macOS’s Samantha only as a stand-in.", [
    ("CapCut’s text-to-speech, baked into the video (my pick).", "The voice people know from reels, free, and the same file works on Instagram and YouTube. Check its terms for promoting an app; many other reels use the same voice."),
    ("Instagram’s own text-to-speech, added in the app.", "No extra tool. Instagram only: the YouTube copy needs another voice."),
    ("A paid AI narrator (for example ElevenLabs).", "More natural, with a clear licence for ads. Costs money and sounds less like a typical reel."),
    ("Keep Samantha, as in the animatics.", "Done already and free. Sounds dated."),
  ], "sb-r1-1"),
  q("MK3", "How is the lock screen filmed?", "R1 and R5 lean on it; the widgets must look real and sharp.", [
    ("Real phone on camera for the hook, screen recordings for the close-ups (my pick).", "The hook looks real; the close-ups stay sharp. Two sources to match in colour."),
    ("Screen recordings only, set in a phone frame.", "Sharpest, no filming. Looks less like real life."),
    ("These drawn animatics, polished.", "Any time and station on demand, the same as the website. Clearly not a real phone."),
  ], "sb-r1-2"),
  q("MK4", "Where do we film the hands?", "R5 and R1’s hook are hands-only shots. Filming for promotion inside stations or on trains may need the Port Authority’s permission; I have not checked their rules.", [
    ("Street level outside the entrances, no PATH logo in focus (my pick).", "Nothing to ask permission for; still reads as a commute. Less dramatic than a platform."),
    ("Platforms and trains, after asking the Port Authority.", "The real scene, best for R2 and R4. A wait for an answer, and they may say no."),
    ("No location shots: the drawn street from the animatics.", "Nothing to arrange at all. Loses the sense of place."),
  ], "sb-r5-1"),
  q("MK5", "Which demo goes on the landing page?", "The site’s hero is a still picture of the lock screen today.", [
    ("L2 Try your station (my pick).", "Visitors see their own stop in all three shapes; no video to host. The most to build and keep in step with the app."),
    ("L1 Living lock screen.", "Small, always moving, quick to build. One station only."),
    ("L3 The R1 reel in a phone frame.", "Real footage, no second thing to build. A video to host and re-cut when the look changes."),
  ], "sb-idea-l2"),
  q("MK6", "What times does the landing demo show?", "The demo runs in the visitor’s browser, not on PATH’s data.", [
    ("Made-up times at each line’s usual spacing, labelled “Sample times” (my pick).", "Honest and never wrong-looking. Not useful for planning a trip."),
    ("The real timetable, copied into the page at each release.", "Looks like the real app. Can be stale between releases and might be read as official."),
    ("No times, only the lines and shapes.", "Can’t be wrong. Shows much less of what the app is for."),
  ], "sb-l2-1"),
  q("MK7", "What does R5’s Issues shot show?", "The animatic shows two made-up issues marked “Example”. The store screenshots use the app’s built-in sample, which the App Store notes say may need replacing.", [
    ("Wait and record a real PATH issue (my pick).", "True to life. Depends on when PATH posts one."),
    ("The made-up issues, with “Example” on screen, as in the animatic.", "Can be made any time. A labelled fake in an ad."),
    ("Cut the shot and say it in one line over the lock screen.", "A shorter reel. Loses the muted elevator notice."),
  ], "sb-r5-5"),
])

DONE = ('<div class="done"><p><strong>Decided Dec 8, MK2:</strong> a common text-to-speech narrator on every reel, never your voice. '
        'R5 now has the narrator tell the story as “I”, with hands only and nobody on camera; R3’s narrator reads its on-screen text. Which voice is MK8.</p></div>')

SECTION = (
  '<details class="box" open><summary>Demo storyboards: landing page and reels<span class="status hot">7 questions · 3 animatics · 1 storyboard</span></summary><div class="boxin">'
  f'<div class="qs"><h4>Questions in this section</h4>{QS}</div>{DONE}'
  '<style>' + P("anim.css") + '</style>'
  '<div class="sb">'
  '<p class="note">R1, R3 and R5 are animatics: each plays in its phone frame, shows every scene as a strip of frames beside it, and lights up the scene it is on in the list below. '
  'The same three, with the stand-in narrator, are MP4 files (1080 × 1920) in the repo at <code>marketing/animatics/</code>, not committed. L2, the landing page demo, is still a storyboard. Nothing here is filmed or built yet.</p>'
  '<h4>The ideas</h4>' + P("part-ideas.html") + P("part-rules.html") +
  '<h4>Animatics and storyboards</h4>' + P("board-r1.html") + P("board-r3.html") + P("board-r5.html") + P("part-L2.html") +
  '</div><script>' + P("anim.js") + '</script></div></details>')

if __name__ == "__main__":
    live = sys.argv[1]
    s = open(live).read()
    a = s.index('<details class="box" open><summary>Demo storyboards')
    b = s.index('<details class="box" open><summary>Loading screen')
    old = s[a:b]
    assert s.count(old) == 1
    open(os.path.join(HERE, "old_section.html"), "w").write(old)
    open(os.path.join(HERE, "section2.html"), "w").write(SECTION)
    # local preview of the whole page with the new section
    open(os.path.join(HERE, "preview2.html"), "w").write(s.replace(old, SECTION))
    print(len(old), len(SECTION))
