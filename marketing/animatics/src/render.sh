#!/bin/bash
# render.sh <reel id>: frames at 30 fps, then the narrator clips placed at each scene's start, muxed to MP4.
set -e
cd "$(dirname "$0")"
r=$1
rm -rf "frames-$r"; node capture.mjs "$PWD/reel-$r.html" "$PWD/frames-$r" 30 >/dev/null
inputs=(); filt=""; n=0
for t0 in $(python3 -c "import json;print(' '.join(str(int(s['t0']*1000)+150) for s in json.load(open('timing.json'))['$r']['scenes']))"); do
  clip="voice/$r-$n.wav"; [ -f "$clip" ] || clip="voice/$r-$n.aiff"   # Kokoro .wav, else say's .aiff
  inputs+=(-i "$clip"); filt+="[$((n+1)):a]adelay=${t0}|${t0}[a$n];"; n=$((n+1)); done
mix=""; for i in $(seq 0 $((n-1))); do mix+="[a$i]"; done
T=$(python3 -c "import json;print(json.load(open('timing.json'))['$r']['T'])")
ffmpeg -y -loglevel error -framerate 30 -i "frames-$r/f%05d.png" "${inputs[@]}" \
  -filter_complex "${filt}${mix}amix=inputs=$n:normalize=0,apad,atrim=0:$T[a]" -map 0:v -map "[a]" \
  -c:v libx264 -pix_fmt yuv420p -crf 20 -preset medium -c:a aac -b:a 128k -t "$T" -movflags +faststart "animatic-$r.mp4"
echo "done $r $(du -h animatic-$r.mp4 | cut -f1)"
