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

Needs Google Chrome, Node 22+ and ffmpeg. The app icon is `icon48.jpg` (from `landing/icon.png`).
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
