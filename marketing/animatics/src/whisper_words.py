"""Word timestamps for every voice clip with faster-whisper (base.en): writes whisper.json
{clip: [[word, start, end], ...]}. Run with the whisper venv's python."""
import json, os, sys, glob, subprocess
import numpy as np
from faster_whisper import WhisperModel
here = os.path.dirname(os.path.abspath(__file__))
m = WhisperModel("base.en", device="cpu", compute_type="int8")
out = {}
for f in sorted(glob.glob(os.path.join(here, "voice", "*.wav"))):
    pcm = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", f, "-f", "s16le", "-ac", "1", "-ar", "16000", "-"], capture_output=True, check=True).stdout
    audio = np.frombuffer(pcm, np.int16).astype(np.float32) / 32768
    segs, _ = m.transcribe(audio, word_timestamps=True, language="en", beam_size=5, vad_filter=False)
    out[os.path.basename(f)[:-4]] = [[w.word.strip(), round(w.start, 3), round(w.end, 3)] for s in segs for w in s.words]
json.dump(out, open(os.path.join(here, "whisper.json"), "w"), indent=1)
print(len(out), "clips")
