#!/usr/bin/env python3
"""kokoro_tts.py <models dir> <jobs.json | --list> [--peak-db -1]

Text to speech with Kokoro-82M (Apache-2.0) through kokoro-onnx; no torch, runs on the CPU.
jobs.json: [{"voice": "af_heart", "speed": 1.0, "text": "...", "out": "/abs/file.wav"}, ...]
Writes 24 kHz mono 16-bit WAVs and prints {out: seconds}. With --peak-db, every clip gets the same gain,
chosen so the loudest clip of the batch peaks at that level (scenes stay level with each other).
The models dir holds kokoro-v1.0.onnx and voices-v1.0.bin."""
import json, os, sys
import numpy as np
import soundfile as sf
from kokoro_onnx import Kokoro

mdir, src = sys.argv[1], sys.argv[2]
peak_db = float(sys.argv[sys.argv.index("--peak-db") + 1]) if "--peak-db" in sys.argv else None
k = Kokoro(os.path.join(mdir, "kokoro-v1.0.onnx"), os.path.join(mdir, "voices-v1.0.bin"))
if src == "--list":
    print(" ".join(sorted(k.get_voices()))); sys.exit()
made = []
for j in json.load(open(src)):
    samples, sr = k.create(j["text"], voice=j["voice"], speed=j.get("speed", 1.0), lang=j.get("lang", "en-us"))
    made.append((j["out"], np.asarray(samples, dtype=np.float32), sr))
gain = 1.0
if peak_db is not None and made:
    top = max(float(np.max(np.abs(s))) for _, s, _ in made)
    gain = (10 ** (peak_db / 20)) / top if top > 0 else 1.0
res = {}
for out, s, sr in made:
    sf.write(out, np.clip(s * gain, -1, 1), sr, subtype="PCM_16")
    res[out] = round(len(s) / sr, 6)
print(json.dumps(res))
