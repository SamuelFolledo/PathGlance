#!/usr/bin/env python3
"""Assembles the Review-page section from gen.py's parts and writes section.html, plus a local preview page."""
import os
HERE = os.path.dirname(os.path.abspath(__file__))
P = lambda k: open(os.path.join(HERE, f"part-{k}.html")).read()

def q(id_, ask, lead, opts, to):
    li = "".join(f"<li><b>{a}</b> {b}</li>" for a, b in opts)
    return (f'<div class="q" id="q-{id_}"><p><mark class="ask">{id_}. {ask}</mark> {lead}</p><ol class="opts">{li}</ol>'
            f'<p class="see"><a class="jump" href="#" data-to="{to}">Show me where</a></p></div>')

QS = "".join([
  q("MK1", "Which reel do we make first?", "Nine ideas are in the table; three are storyboarded in full below.", [
    ("R1 Don’t unlock (my pick).", "One idea anyone gets in two seconds, and it doubles as the landing page video (L3). Needs one clean lock screen shot."),
    ("R3 Make it yours.", "Screen recordings only, so it can be made tonight. Speaks to lock screen fans more than to riders."),
    ("R5 I built my own PATH app.", "Your face and story; the most likely to get comments and follows. The longest to film and edit."),
    ("R4 It follows you.", "Shows the station-following, the hardest thing to explain in words. Needs a real ride with Always location on."),
  ], "sb-idea-r1"),
  q("MK2", "Your voice, or text and music only?", "Most reels are watched muted, so the text on screen has to carry each one either way.", [
    ("Text and music on R1 and R3, your voice on R5 (my pick).", "Short ones stay quick to remake when the app changes; the story one sounds like a person. Two styles to keep."),
    ("Your voice on all of them.", "Feels personal and consistent. Every change to the app means re-recording."),
    ("Text and music on all of them.", "Fastest and easiest to update. Can feel like an ad."),
  ], "sb-r1-1"),
  q("MK3", "How is the lock screen filmed?", "R1 and R5 lean on it; the widgets must look real and sharp.", [
    ("Real phone on camera for the hook, screen recordings for the close-ups (my pick).", "The hook looks real; the close-ups stay sharp. Two sources to match in colour."),
    ("Screen recordings only, set in a phone frame.", "Sharpest, no filming. Looks less like real life."),
    ("A drawn, animated lock screen (the L2 demo, recorded).", "Any time and station on demand, the same as the website. Clearly not a real phone."),
  ], "sb-r1-2"),
  q("MK4", "Where do we film?", "Filming for promotion inside stations or on trains may need the Port Authority’s permission; I have not checked their rules.", [
    ("Street level outside the entrances, no PATH logo in focus (my pick).", "Nothing to ask permission for; still reads as a commute. Less dramatic than a platform."),
    ("Platforms and trains, after asking the Port Authority.", "The real scene, best for R2 and R4. A wait for an answer, and they may say no."),
    ("No location shots: screen recordings and a plain background.", "Nothing to arrange at all. Loses the sense of place."),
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
  q("MK7", "What does R5’s Issues shot show?", "The store screenshots use the app’s built-in sample issue, which App Store notes say may need replacing.", [
    ("Wait and record a real PATH issue (my pick).", "True to life. Depends on when PATH posts one."),
    ("The built-in sample, with “Example” on screen.", "Can be made any time. A labelled fake in an ad."),
    ("Cut the shot and say it in one line over the lock screen.", "Shorter reel. Loses the muting moment."),
  ], "sb-r5-5"),
])

SECTION = (
  '<details class="box" open><summary>Demo storyboards: landing page and reels<span class="status hot">7 questions · 4 storyboards</span></summary><div class="boxin">'
  f'<div class="qs"><h4>Questions in this section</h4>{QS}</div>'
  '<div class="sb">'
  '<p class="note">Nine ideas, then four storyboards scene by scene: R1, R3 and R5 for Instagram Reels and YouTube Shorts (the same 9:16 cut serves both), and L2 for the landing page. Each scene gives the picture, what is said, the text on screen and the sound. Nothing here is built or filmed yet.</p>'
  '<h4>The ideas</h4>' + P("ideas") + P("rules") +
  '<h4>Storyboards</h4>' + P("R1") + P("R3") + P("R5") + P("L2") +
  '</div></div></details>')

if __name__ == "__main__":
    open(os.path.join(HERE, "section.html"), "w").write(SECTION)
    print(len(SECTION))
