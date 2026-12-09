#!/bin/bash
# sheet.sh <reel id>: 2 fps frames -> contact sheet check-<id>.png (scaled)
cd "$(dirname "$0")"; r=$1
T=$(python3 -c "import json;print(json.load(open('timing.json'))['$r']['T'])")
L=$(python3 -c "print(','.join(f'{i/2:.2f}' for i in range(int($T*2))))")
rm -rf "chk2-$r"; node capture.mjs "$PWD/reel-$r.html" "$PWD/chk2-$r" 2 "$L" >/dev/null
n=$(ls chk2-$r | wc -l | tr -d ' ')
ffmpeg -loglevel error -y -framerate 1 -i "chk2-$r/f%05d.png" -vf "scale=216:384,tile=10x$(( (n+9)/10 ))" -frames:v 1 "sheet2-$r.png"
echo "$r $n frames"
