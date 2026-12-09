# Reel animatics: sources

Drawn animatics of reels R1, R3 and R5 (storyboards on the design page's Review page, Dec 8, 2026).
Nothing here is shipped; these are for review and as a guide for the real edit.

- `anim.py voices kokoro [voice] [speed]` makes the narrator clips with Kokoro-82M (default `af_heart`,
  speed 1.0) into `voice/<id>-<i>.wav` and writes `durations.json`; each scene lasts as long as its line.
  All clips get one shared gain so the loudest peaks at -1 dBFS. This is the voice in the MP4s (Dec 8, 2026).
- `anim.py voices` (no engine) still makes them with macOS `say` (voice Samantha) into `.aiff`. Apple's voices
  are licensed for personal, non-commercial use only: review drafts, never an ad.
  Each engine removes the other's clip for the same scene, so only one is ever there.
- `anim.py build` writes `reel-<id>.html` (one page per reel, 1080 × 1920), the design page section's parts,
  and `timing.json`.
- `render.sh <r1|r3|r5>` captures every frame at 30 fps through headless Chrome (`capture.mjs`) and muxes the
  narrator clips (`.wav` if there, else `.aiff`) at each scene's start with ffmpeg into `animatic-<id>.mp4`.

Needs Google Chrome, Node 22+ and ffmpeg. The reels' end card uses `icon512.png` (the 1024 app icon, halved); `icon48.jpg` is the small one `gen.py` uses.
Run from this folder after copying it somewhere writable; outputs land beside the scripts.

## Kokoro (the narrator voice)

Kokoro-82M, Apache-2.0 weights, run locally through the `kokoro-onnx` package (onnxruntime, no torch, CPU).
Free, including for ads. `kokoro_tts.py` is the small wrapper `anim.py` calls.

    # Python 3.10–3.13 (kokoro-onnx has no 3.14/3.15 wheels yet); brew's python@3.13 works
    python3.13 -m venv kokoro/venv
    kokoro/venv/bin/pip install kokoro-onnx soundfile
    mkdir -p kokoro/models && cd kokoro/models
    curl -LO https://github.com/thewh1teagle/kokoro-onnx/releases/download/model-files-v1.1/kokoro-v1.0.onnx   # ~310 MB
    curl -LO https://github.com/thewh1teagle/kokoro-onnx/releases/download/model-files-v1.1/voices-v1.0.bin    # ~27 MB
    cd ../..
    python3 anim.py voices kokoro af_heart && python3 anim.py build && ./render.sh r1 && ./render.sh r3 && ./render.sh r5

`kokoro/` beside the scripts is the default; set `KOKORO_PY` (the venv's python) and `KOKORO_MODELS`
(the folder with both files) to use them from elsewhere. List the voices with
`kokoro/venv/bin/python kokoro_tts.py kokoro/models --list`; the American English ones start `af_` / `am_`.
Do not commit `kokoro/`: the model is too big for the repo.

## Text and camera (v1, Dec 8, 2026)

Three kinds of text, each with its own look, as short-form edits usually do (units are the 270 × 480
player; × 4 for the 1080 × 1920 video):

- **Subtitles** (what the narrator says): one line at a time, at most 4 words and about 20 characters,
  broken at the phrase; heavy white (900, 19 units = 76 px) with a black outline and a soft dark glow,
  no box; the word being said turns yellow `#FFD60A`. Behind the band, a soft dark scrim (transparent →
  55% black → transparent, full width, y 270–401) fades in and out with the subtitles, so they separate
  from busy UI. They sit in the lower third, in the band y 296–375
  (px 1184–1500), x 14–230: clear of the bottom 420 px and the right 150 px that Reels and TikTok cover.
  Timing comes from the voice clips themselves: `ffmpeg silencedetect` (-38 dB, 0.12 s) finds the
  stretches of speech, the phrases split at punctuation are laid on them (the closest stretches merged
  when there are more stretches than phrases), and inside a phrase the words share the time by length
  (`align`, written to `captions.json`). Chunks replace each other; nothing scrolls.
- **Callouts** (annotations on the UI): a PATH-blue `#0095D3` pill with white semibold text
  (11.5 units = 46 px) and a white edge, a thin blue line (white halo) drawn to a blue ring round the
  thing, with a dot where it lands. The ring snaps in, the line draws, the pill pops with an overshoot,
  on the word that names the thing. Pills never sit in the subtitle band or the right 150 px
  (`ann` asserts it). No yellow in callouts.
- **Hook** (the opening headline): black on white rounded boxes per line (Instagram's "classic"
  style), 15 units = 60 px, top of the frame (y 52 = 208 px); up on the very first frame, so it is the cover.

Camera (`cam`): no zoom may cut UI mid-glyph at the frame edge (the lock screen push is 1.12×, the most
that keeps the whole lock screen in), so carousels peeking past the edge are the only cut UI.
 an eased transform over the scene's layer, keyed by (time, scale, content point,
screen point); callouts and spotlights sit outside it, placed with `zm` for a held camera.
Spotlight (`spot`): everything dims to 62% black except a soft-edged rounded box.
Per reel:
- R1: a slow push in on the phone (0–2.9 s); a 1.12× push in on the widget row (3.2–4.4 s), held while a
  time drops off, framed so the whole lock screen (clock, inline line, both widgets) stays in frame;
  back to 1× (10.2–10.8 s); a spotlight on the live train (15.0 s).
- R3: a slow push on the Widget tab (0–2.2 s); a spotlight on the preset strip as it swipes (2.3 s);
  a spotlight on the preview as it turns to minutes (7.3 s); a spotlight on Save (11.4 s), then the
  same 1.12× push on the lock screen with the new look (12.2–13.1 s).
- R5: on "unlock" (≈0.9 s) the camera dives into the phone; the four steps are named one by one; in
  "So I fixed it" (5.9–8.9 s) they are struck through and fold into "Now: just look" while the lock
  screen zooms up from phone size; the same 1.12× push on the widget row (9.2–10.3 s); a spotlight on the muted
  elevator notice (20.9 s); a slight push on the "no catch" list.

`sheet.sh <id>` renders a 2 fps contact sheet (`sheet2-<id>.png`) to check a reel by eye.

## v3 (Dec 8, 2026, night): real widgets, yellow callouts, word timing from Whisper

- **Callouts are yellow** (`#FFD60A` pill, black bold text, yellow line and ring, a thin dark halo for
  light wallpapers): the app's own background is blue. **Subtitles have no yellow:** the word being said
  sits in a white rounded box with black text (the CapCut "box" highlight); the others stay white with
  the outline.
- **Exactly one word is lit while a subtitle is up:** the word being said, and in a pause the last one
  said (the first word before any is). Each word is lit from its start to the next word's start
  (`subtitles`). Every delay is in scene time, because the player seeks each animation by the scene's
  clock (v1 and v2 counted from the chunk's start, which is why the highlight came and went).
  `verify_hl.mjs reel-<id>.html` seeks every 0.1 s and counts the chunks up and the words lit.
- **Word times come from faster-whisper** (`whisper_words.py`, model `base.en`, `word_timestamps=True`,
  run in its own venv: `python3.13 -m venv whisper-venv && whisper-venv/bin/pip install faster-whisper`;
  the audio is decoded with ffmpeg and passed as samples). `align` matches Whisper's words onto the
  script's in order (difflib); a word heard differently takes the time of the word in its place, missed
  words share the gap by length. `align_estimate` (silencedetect) is the fallback when a clip has no
  Whisper result.
- **The widgets are the app's own views**, rendered to `real/*.png` at 6x by a temporary Swift Testing
  file (kept here as `MarketingRenders.swift.txt`; it was added to PathGlanceTests, run alone with
  `-only-testing`, and deleted): `BoardWidgetView` in 156 × 60 inside the 172 × 76 slot, `RoundWidgetView`
  in 60 inside 76, and the inline line (`InlineRoom.datePrefix` + `InlineWidgetView`, 22 pt, the
  440-point phone's line width), white on transparent, dark scheme. `s_*` use `SampleBoard` (9:16 AM,
  every built-in preset); `r<i>_*` use the real schedule from Journal Square at 10:47 PM + i minutes
  (Dec 8); `L_*` add PATH's live times at 11:01 PM.
- **The lock screen** is drawn on a 440-point phone (270 units = 440 points): wallpaper, big rounded
  clock, and the renders in the real slots (Rectangle in columns 1–2, Round in column 3, Inline above
  the clock, with iOS's 60-point dim circle drawn behind the Round). The clock and the widgets agree:
  R3 is the 9:16 AM sample throughout; R1 and R5 use the real schedule at the moment of the app
  screenshots (10:47 PM, 10:58–10:59 PM for the drop-off, 11:01 PM with live times next to the Trains
  screenshot), because the app's Trains and Issues screens can only show the real time.
- **App screens are simulator screenshots** (iPhone 17 Pro, dark, `real/trains1101.png`, `issues.png`,
  `widget.png`; launch arguments `-skipWelcome YES`, `-startTab issues|widget`, `-sampleBanners YES`,
  `-sampleWidgetData YES`, `-widgetLegendHidden YES`; the status bar pinned with `simctl status_bar`),
  fitted to the frame's height.
- **R5's trip planner is generic:** a neutral grey screen with iOS-style wheel pickers through PATH's
  stations; no other app's name, icon or colours.
- **No look is ever drawn over another** (v3.1): a widget's change of preset slides, as the app's
  preset strip does (the old look out to the left, the new in from the right, 0.25 s, clipped square to
  the widget as the app clips it; the Round's dim circle stays put), and a change of the whole lock
  screen is a cut on the spoken word. Zooms into a new screen are opaque from their first frame.
  `verify_ghost.mjs reel-<id>.html` seeks every 1/30 s and fails on two widget renders whose visible
  areas overlap, or a half-transparent image over another.


## v4 (Dec 9, 2026, morning): the real Widget tab, morning times, no disclaimer

- **Every layer hides all of itself when it is not showing** (`.L` has `opacity:0` as well as
  `visibility:hidden`): v3's zoomed-in lock screen (R5) and app (R1) were made visible by their own
  animations and stayed over every later scene, hiding R5's Issues tab, its "no catch" list and both end
  cards.
- **App screens fill the frame's width** (`ashot`, `uishot`: 402 points to 270 units, no bars at the sides;
  the bottom 107 units run off the frame unless a scene pans up to them).
- **The end card** has the 1024 app icon (`icon512.png`), "Free beta", the link
  `samuelfolledo.com/apps/pathglance` and "Developed by Samuel Folledo"; no "Unofficial…" line, so the
  reels need no change whatever PATH decides.
- **The lock screen's Rectangle is Default with the Condensed font** in every reel: three trains a line
  even with the filled warning sign on WTC (a big issue, set on the board in the render test).
- **R3 is the real Widget tab**: UI-test screenshots (`real/ui/w_*.png`, `MarketingShots.swift.txt`, dark,
  sample trains at 9:16, the status bar pinned to 9:16) with the frames of its parts (`real/ui/frames.json`).
  The preset strip slides from screenshot to screenshot (only the strip; the rest cuts), a white dot
  shows each swipe, a ripple each tap. Departure board is edited to one line (it runs on over both rows),
  Default to the Condensed font, both saved before the shots.
- **R1 and R5 are one morning**: `morning.py` took the Trains tab with PATH's live times each minute and
  rendered the widgets with the live times of that same minute (`L4_<time>`), then the Trains tab with live
  times off and no service and the Issues tab at one minute; `pick.py` picks a pair of minutes where a
  train drops off (R1) and writes `real/morning/pick.json`. The schedule-only renders (`m_<time>`) are
  R5's lock screen, and its old-way answer shows the same two trains.
- **R5's inline line** is Inline with the arrival on and three trains: "Wed 9 33rd 8:33 → 8:56, 8:37, 8:41".
- **"No Service"** is drawn into the status bar of R5's Trains screenshot (the simulator's status bar
  override can hide the bars but not write the words).
- **Picked (Dec 9):** R1 at 8:29 → 8:30 AM (the 8:29 train to 33rd drops off; the Trains tab at 8:30 has one
  live train, 8:33, so the ring is round that one), R5 at 8:38 AM (33rd 8:41 → 9:04, 8:45, 8:49; WTC 8:39,
  8:44, 8:49; the Issues tab's sample updates at 7:56–8:21 AM). R3 is the 9:16 AM sample throughout.
- Only the renders and screenshots v4 uses are kept in `real/`; `morning.py` and the two test copies make
  the rest again.
