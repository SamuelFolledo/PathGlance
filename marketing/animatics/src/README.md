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
