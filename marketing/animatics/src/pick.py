#!/usr/bin/env python3
"""Picks the morning's minutes for R1 and R5 and writes real/morning/pick.json (see morning.py)."""
import datetime as dt, glob, json, os, re

HERE = os.path.dirname(os.path.abspath(__file__))
REAL = os.path.join(HERE, "real")
M = os.path.join(REAL, "morning")

def clock(t):
    d = dt.datetime.fromtimestamp(t)
    return f"{d.hour % 12 or 12}:{d.minute:02d}"

def rows(text):
    return [r.split()[0:1] + r.split()[1:] for r in text.split(" || ")[0].split(" | ")]

live = {}
for f in glob.glob(os.path.join(REAL, "L4_*.txt")):
    t = int(re.search(r"L4_(\d+)", f).group(1))
    live[t] = rows(open(f).read().strip())
shots = {os.path.basename(f)[7:11]: f for f in glob.glob(os.path.join(M, "trains_[0-9]*.png"))}

r1 = None
for a in sorted(live):
    b = a + 60
    hm = dt.datetime.fromtimestamp(b).strftime("%H%M")
    if b not in live or hm not in shots:
        continue
    for i, (ra, rb) in enumerate(zip(live[a], live[b])):
        if ra[0] == rb[0] and len(ra) > 2 and ra[1] not in rb[1:]:
            r1 = dict(a=f"L4_{a}", b=f"L4_{b}", ca=clock(a), cb=clock(b), trains=f"morning/trains_{hm}", row=i,
                      rows_a=live[a], rows_b=live[b])
            break
    if r1:
        break
assert r1, ("no minute pair with a drop", sorted(live), sorted(shots))
# the ring round the row that loses its train (RECT2 coordinates)
r1["dropbox"] = [36, 114, 170, 19] if r1["row"] == 0 else [36, 135, 170, 19]

off = sorted(glob.glob(os.path.join(M, "trains_off_*.png")))[-1]
hm = os.path.basename(off)[11:15]
iss = os.path.join(M, f"issues_{hm}.png")
assert os.path.exists(iss), iss
day = dt.datetime.now().replace(hour=int(hm[:2]), minute=int(hm[2:]), second=0, microsecond=0)
t = int(day.timestamp())
line = [l for l in open(os.path.join(REAL, "m_times.txt")) if l.startswith(f"m_{t} ")][0]
inline = line.split(" || inline ")[1].split(" | ")[0].split()
times = inline[1:inline.index("arr")]
arr = inline[inline.index("arr") + 1]
fmt = lambda s: dt.datetime.strptime(s, "%H:%M")
ride = fmt(arr) - fmt(times[0])
ampm = lambda d: f"{d.hour % 12 or 12}:{d.minute:02d} {'AM' if d.hour < 12 else 'PM'}"
result = [[ampm(fmt(x)), ampm(fmt(x) + ride)] for x in times[:2]]
r5 = dict(m=f"m_{t}", c=clock(t), off=f"morning/trains_off_{hm}", issues=f"morning/issues_{hm}", result=result, line=line.strip())
json.dump(dict(r1=r1, r5=r5), open(os.path.join(M, "pick.json"), "w"), indent=1)
print(json.dumps(dict(r1={k: v for k, v in r1.items() if not k.startswith("rows")}, r1rows=[r1["rows_a"], r1["rows_b"]], r5=r5), indent=1))
