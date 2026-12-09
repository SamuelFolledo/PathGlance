#!/usr/bin/env python3
"""Animatics for reels R1, R3, R5.

Each reel is a list of scenes. A scene is one layer of a 270x480 player, with CSS animations that the
player drives by time (every animation is paused and seeked), so the page player and the MP4 capture
show exactly the same frames.

Run:  python3 anim.py voices   -> makes voice clips with `say` (voice/<id>-<i>.aiff) and writes durations.json
      python3 anim.py voices kokoro [voice] [speed]
                               -> the same with Kokoro-82M (default af_heart, speed 1.0) into voice/<id>-<i>.wav;
                                  needs kokoro_tts.py's venv and models (see README; KOKORO_PY, KOKORO_MODELS)
      python3 anim.py build    -> writes anim.css, anim.js, section2.html, reel-<id>.html, timing.json
"""
import base64, html, json, os, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
VOICE = "Samantha"          # stand-in for the common text-to-speech voice
RATE = 182
ICON = "data:image/jpeg;base64," + base64.b64encode(open(os.path.join(HERE, "icon48.jpg"), "rb").read()).decode()

def A(name, dur, delay=0.0, ease="ease", extra=""):
    return f"animation:{name} {dur}s {ease} {delay}s both{(' ' + extra) if extra else ''}"

def st(*parts):
    return ' style="' + ";".join(p for p in parts if p) + '"'

# ───────────────────────── building blocks (270 x 480) ─────────────────────────
def cap(text, delay=0.15, y=286):
    return f'<div class="cap"{st(f"top:{y}px", A("pop", .35, delay))}><span>{text}</span></div>'

def sub(text, delay=0.1):
    return f'<div class="sub"{st(A("fadein", .3, delay))}><span>{text}</span></div>'

def note(text, x, y, delay=0.4, tail="l"):
    return f'<div class="nt t{tail}"{st(f"left:{x}px", f"top:{y}px", A("ntin", .45, delay))}>{text}</div>'

def tap(x, y, delay):
    return f'<i class="tap"{st(f"left:{x}px", f"top:{y}px", A("tap", .7, delay))}></i>'

def ring(x, y, w, h, delay, dur, label="", r=10):
    lab = f'<b>{label}</b>' if label else ""
    return f'<div class="ring"{st(f"left:{x}px", f"top:{y}px", f"width:{w}px", f"height:{h}px", f"border-radius:{r}px", A("ring", dur, delay))}>{lab}</div>'

def lockscreen(clock="7:05", inline="Sun 7&nbsp; JSQ → 33rd 7:16, 7:30", head="From J Sq: 7:05 AM ↻",
               l1="<b>33rd</b> 7:16, 7:30, 7:50", l2="<b>WTC</b> 7:08, 7:14, 7:20",
               rnd="JSQ<br><big>4 min</big><br>33rd", status="", extra="", wrap_style=""):
    return (f'<div class="bg lockbg"></div><div class="zw"{wrap_style}>'
            f'<div class="stat">{status}</div>'
            f'<div class="inl">{inline}</div><div class="clk">{clock}</div>'
            f'<div class="rect"><small>{head}</small><div>{l1}</div><div>{l2}</div></div>'
            f'<div class="rnd">{rnd}</div>{extra}</div>')

def tabbar(cur):
    items = "".join(f'<b>{t}</b>' if t == cur else f'<span>{t}</span>' for t in ("Trains", "Issues", "Widget"))
    return f'<div class="tbar"><i>JSQ</i><div>{items}</div></div>'

def trains_app(extra=""):
    rows = [("7:08 AM", "7:31 AM", True), ("7:14 AM", "7:37 AM", False), ("7:20 AM", "7:43 AM", False), ("7:26 AM", "7:49 AM", False),
            ("7:32 AM", "7:55 AM", False), ("7:38 AM", "8:01 AM", False), ("7:44 AM", "8:07 AM", False), ("7:50 AM", "8:13 AM", False)]
    lr = "".join(f'<div class="tr">{"<i class=live></i>" if live else ""}<b>{a}</b><span>{b}</span></div>' for a, b, live in rows)
    return (f'<div class="bg app"></div><div class="ahead"><b>From Journal Square ⌄</b><small>Today · Sun, Dec 7 ›</small></div>'
            f'<div class="utabs"><span>33rd<small>11 min</small></span><b>WTC<small>3 min</small></b></div>'
            f'<div class="list"><div class="lh"><span>J Sq</span><span>WTC</span></div>{lr}</div>{tabbar("Trains")}{extra}')

def preview_card(l1, l2, head="From J Sq: 7:05 AM ↻", cls=""):
    return f'<div class="pc {cls}"><small>{head}</small><div>{l1}</div><div>{l2}</div></div>'

def widget_app(strip, rows, shape="Rectangle", extra="", underline_anim=""):
    tabs = "".join(f'<span class="{"cur" if s == shape else ""}">{s}</span>' for s in ("Rectangle", "Round", "Inline"))
    return (f'<div class="bg app"></div><div class="whead"><span class="live">Live<i></i></span><b>Widget</b><span class="gear">⚙</span></div>'
            f'<div class="wtabs">{tabs}<u{underline_anim}></u></div>'
            f'<div class="stripw">{strip}</div>'
            f'<div class="fold">{rows}</div>{tabbar("Widget")}{extra}')

def radio_rows(title, opts):
    r = "".join(f'<div class="rr"><i class="{"on" if on else ""}"{anim}></i><span>{t}</span></div>' for t, on, anim in opts)
    return f'<div class="fc"><b>{title}</b>{r}</div>'

def issues_app(extra=""):
    return (f'<div class="bg app"></div><div class="ahead"><b>Issues</b><small>Example issues for the video</small></div>'
            f'<div class="utabs"><b>JSQ–33rd<small class="o">1 issue</small></b><span>HOB–WTC<small>Good</small></span></div>'
            f'<div class="isl"><div class="is"><i class="k w">!</i><div><b>Delays on JSQ–33rd</b><small>Example · trains running 10 min late</small></div></div>'
            f'<div class="is mut"><i class="k e">⇅</i><div><b>Elevator out at Grove St</b><small>Muted kind · 🔕 shown, not counted</small></div></div></div>'
            f'{tabbar("Issues")}{extra}')

def street(phone_inner, title="", hand=True, kb=True, extra=""):
    blds = "".join(f'<i{st(f"left:{x}px", f"width:{w}px", f"height:{h}px")}></i>' for x, w, h in [(0, 60, 210), (52, 46, 160), (96, 70, 250), (160, 40, 180), (196, 80, 230)])
    return (f'<div class="bg sky"{st(A("kb", 6, 0, "linear") if kb else "")}><div class="blds">{blds}</div><div class="stairs"></div></div>'
            f'<div class="hand"{st(A("rise", .9, 0, "cubic-bezier(.2,.8,.2,1)"))}><div class="ph">{phone_inner}</div>{"<div class=fing></div><div class=thumb></div>" if hand else ""}</div>'
            f'<div class="shot">LIVE SHOT{(": " + title) if title else ""}</div>{extra}')

def mini_lock(delay):
    return (f'<div class="mls"{st(A("wake", .3, delay))}><div class="mc">7:05</div><div class="mr"><small>From J Sq: 7:05 AM</small>'
            f'<b>33rd</b> 7:16, 7:30<br><b>WTC</b> 7:08, 7:14</div></div>')

def end_card(sub_text="Free beta · link in bio", question=""):
    q = f'<div class="endq"{st(A("pop", .4, 1.0))}>{question}</div>' if question else ""
    return (f'<div class="bg app"></div><div class="end"><i class="icon"{st(A("pop", .45, .05))}></i><b{st(A("fadein", .4, .3))}>PathGlance</b>'
            f'<span class="pill"{st(A("pop", .35, .55))}>{sub_text}</span>{q}'
            f'<small{st(A("fadein", .4, .7))}>Unofficial. Not affiliated with PATH or the Port Authority of NY &amp; NJ.</small></div>')

# ───────────────────────── the reels ─────────────────────────
# ───────────────────────── text kinds, camera, spotlight (v1, Dec 8) ─────────────────────────
# Three kinds of text, each with its own look (common short-form practice):
#   subtitles  – what the narrator says: 1–4 words at a time, heavy white with a black outline, no box,
#                the spoken word in yellow; lower third, inside the Reels/TikTok safe zone.
#   annotations – callouts on the UI: PATH-blue pill, white text, a thin line to a blue ring round the thing.
#   hook       – the opening headline: black on a white rounded box, top of the frame (Instagram "classic").
# Safe zone (1080 x 1920, so 270 x 480 here): no text in the bottom 105 units (420 px) or the right 37.5 (150 px).
SUB_TOP, SUB_BOTTOM, SAFE_RIGHT = 296, 375, 232
ACCENT = "#0095D3"
EXTRA_CSS = []          # per-scene camera keyframes, added to the CSS at build time
_kf = [0]

def hook(text, delay=-0.4):   # already up on the first frame (the cover)
    return f'<div class="hook"{st(A("hookin", .4, delay, "cubic-bezier(.2,1.4,.4,1)"))}><span>{text}</span></div>'

def _pill_w(text):
    return len(text) * 6.4 + 22

def _clip(px, py, pw, ph, x2, y2):
    """Where the line from the pill's centre to (x2, y2) leaves the pill."""
    cx, cy = px + pw / 2, py + ph / 2
    dx, dy = x2 - cx, y2 - cy
    if dx == 0 and dy == 0:
        return cx, cy
    t = min((pw / 2) / abs(dx) if dx else 9e9, (ph / 2) / abs(dy) if dy else 9e9)
    return cx + dx * t, cy + dy * t

def _edge(box, x1, y1, gap=3):
    """The point on the ring nearest to (x1, y1), just outside it."""
    x, y, w, h = box
    px = min(max(x1, x), x + w); py = min(max(y1, y), y + h)
    if x <= x1 <= x + w and y <= y1 <= y + h:
        return x + w / 2, y + h / 2
    dx, dy = px - x1, py - y1; n = max(1e-6, (dx * dx + dy * dy) ** .5)
    return px - dx / n * gap, py - dy / n * gap

def ann(text, box, pill, t, r=10, until=None, ring=True, aim=None, ring_until=None):
    """A callout: a ring round `box` (x, y, w, h), a pill at `pill` (x, y) saying `text`, a line between.
    Pops in at `t` (scene seconds); goes at `until`. `aim` overrides the point the line goes to."""
    out = ""
    if pill:
        pw, ph = _pill_w(text), 22
        px, py = pill
        assert px >= 8 and px + pw <= SAFE_RIGHT + 2, (text, px, pw)
        assert py + ph <= SUB_TOP or py >= SUB_BOTTOM, (text, py)
        tx, ty = aim if aim else _edge(box, px + pw / 2, py + ph / 2)
        x1, y1 = _clip(px, py, pw, ph, tx, ty)
        out += (f'<svg class="conn" viewBox="0 0 270 480"><line x1="{x1:.1f}" y1="{y1:.1f}" x2="{tx:.1f}" y2="{ty:.1f}" pathLength="1" class="h"{st(A("draw", .25, t + .08))}/>'
                f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{tx:.1f}" y2="{ty:.1f}" pathLength="1"{st(A("draw", .25, t + .08))}/>'
                f'<circle cx="{tx:.1f}" cy="{ty:.1f}" r="2.6"{st(A("fadein", .1, t + .3))}/></svg>'
                f'<div class="ann"{st(f"left:{px}px", f"top:{py}px", A("annpop", .42, t + .12, "linear"))}>{text}</div>')
    pill_html = ""
    if pill and ring_until is not None:      # the ring and the line go at ring_until; the pill stays
        k = out.index('<div class="ann"'); pill_html = out[k:]; out = out[:k]
    if ring:
        x, y, w, h = box
        out = f'<div class="aring"{st(f"left:{x}px", f"top:{y}px", f"width:{w}px", f"height:{h}px", f"border-radius:{r}px", A("ringpop", .35, t, "cubic-bezier(.2,1.4,.4,1)"))}></div>' + out
    if ring_until is not None:
        out = f'<div class="grp"{st(A("grpout", .25, ring_until, "ease", "").replace(" both", " forwards"))}>{out}</div>' + pill_html
    if until is not None:
        out = f'<div class="grp"{st(A("grpout", .25, until, "ease", "").replace(" both", " forwards"))}>{out}</div>'
    return out

def spot(box, t, r=14, until=None, dim=.62):
    """Dims everything but `box`, with a soft edge."""
    x, y, w, h = box
    s = st(f"left:{x}px", f"top:{y}px", f"width:{w}px", f"height:{h}px", f"border-radius:{r}px",
           f"box-shadow:0 0 0 999px rgba(0,0,0,{dim})", A("fadein", .35, t))
    out = f'<div class="spot"{s}></div>'
    if until is not None:
        out = f'<div class="grp"{st(A("grpout", .3, until, "ease", "").replace(" both", " forwards"))}>{out}</div>'
    return out

def cam(d, keys, inner):
    """A camera over `inner`: keys are (t, s, fx, fy, cx, cy): at time t, scale s with the content point
    (fx, fy) on the screen point (cx, cy). Eased between keys; holds before the first and after the last."""
    import hashlib
    def tf(s, fx, fy, cx, cy):
        return f"transform:translate({cx - s * fx:.2f}px,{cy - s * fy:.2f}px) scale({s})"
    frames = []
    for t, *k in keys:
        frames.append(f"{max(0, min(100, t / d * 100)):.3f}%{{{tf(*k)};animation-timing-function:cubic-bezier(.45,0,.2,1)}}")
    first, last = keys[0], keys[-1]
    if first[0] > 0:
        frames.insert(0, f"0%{{{tf(*first[1:])}}}")
    if last[0] < d:
        frames.append(f"100%{{{tf(*last[1:])}}}")
    name = "cam" + hashlib.md5("".join(frames).encode()).hexdigest()[:8]
    rule = f"@keyframes {name}{{{''.join(frames)}}}"
    if rule not in EXTRA_CSS:
        EXTRA_CSS.append(rule)
    return f'<div class="cam"{st(A(name, d, 0, "linear"))}>{inner}</div>'

def zm(s, fx, fy, cx, cy):
    """Maps a content point or box to the screen under a held camera."""
    def f(*v):
        if len(v) == 2:
            return (round(cx + s * (v[0] - fx), 1), round(cy + s * (v[1] - fy), 1))
        x, y, w, h = v
        return (round(cx + s * (x - fx), 1), round(cy + s * (y - fy), 1), round(w * s, 1), round(h * s, 1))
    return f

# The push in on the widgets used by R1, R3 and R5: 1.12x about the widget row, the most that keeps the
# whole lock screen in frame (the clock, the inline line and both widgets; nothing cut at an edge).
PUSH = (1.12, 137, 229, 135, 236)
ZP = zm(*PUSH)

# ───────────────────────── subtitles from the voice clips ─────────────────────────
import re as _re
WORDS = {}

def _speech(f, dur):
    out = subprocess.run(["ffmpeg", "-hide_banner", "-i", f, "-af", "silencedetect=noise=-38dB:d=0.12", "-f", "null", "-"],
                         capture_output=True, text=True).stderr
    ev = [(m.group(1), float(m.group(2))) for m in _re.finditer(r"silence_(start|end): ([0-9.]+)", out)]
    segs, cur = [], 0.0
    for k, v in ev:
        if k == "start":
            if v - cur > 0.04:
                segs.append([cur, v])
        else:
            cur = v
    if dur - cur > 0.08 and (not ev or ev[-1][0] == "end"):
        segs.append([cur, dur])
    return segs

def align(text, f, dur, lead=0.15):
    """Word start/end times (scene seconds; the clip starts `lead` in): phrases split at punctuation go to
    the speech stretches silencedetect finds (merging the closest when there are more stretches than
    phrases); within a phrase, words share the time by length."""
    words = text.split()
    phrases, cur = [], []
    for w in words:
        cur.append(w)
        if w[-1] in ",.:?!":
            phrases.append(cur); cur = []
    if cur:
        phrases.append(cur)
    segs = _speech(f, dur)
    while len(segs) > len(phrases):
        gi = min(range(len(segs) - 1), key=lambda i: segs[i + 1][0] - segs[i][1])
        segs[gi:gi + 2] = [[segs[gi][0], segs[gi + 1][1]]]
    if len(segs) < len(phrases):   # fall back: the whole speech, shared by length
        a, b = segs[0][0], segs[-1][1]
        tot = sum(len(" ".join(p)) for p in phrases); t = a; segs = []
        for p in phrases:
            dt = (b - a) * len(" ".join(p)) / tot; segs.append([t, t + dt]); t += dt
    res = []
    for p, (a, b) in zip(phrases, segs):
        weights = [len(w) + 1 for w in p]; tot = sum(weights); t = a
        for w, wt in zip(p, weights):
            dt = (b - a) * wt / tot
            res.append((w, round(t + lead, 3), round(t + dt + lead, 3))); t += dt
    return res

class Words:
    def __init__(self, ws):
        self.ws = ws
    def __call__(self, key, n=0, end=False):
        k = key.lower()
        hits = [w for w in self.ws if _re.sub(r"[^\w'-]", "", w[0].lower()) == k]
        assert len(hits) > n, (key, [w[0] for w in self.ws])
        return hits[n][2 if end else 1]

def chunks(ws, maxw=4, maxc=20):
    """One line each (at most 4 words, about 20 characters), broken at the phrases where it can be:
    a phrase that fits is kept whole, short ones are joined, a long one is split evenly."""
    phrases, cur = [], []
    for w in ws:
        cur.append(w)
        if w[0][-1] in ",.:?!":
            phrases.append(cur); cur = []
    if cur:
        phrases.append(cur)
    L = lambda c: len(" ".join(x[0] for x in c))
    pieces = []
    for p in phrases:
        if L(p) <= maxc and len(p) <= maxw:
            pieces.append(p); continue
        n = 2
        while True:
            size = -(-len(p) // n); parts = [p[k:k + size] for k in range(0, len(p), size)]
            if all(L(q) <= maxc and len(q) <= maxw for q in parts) or n >= len(p):
                break
            n += 1
        pieces += parts
    out = []
    for q in pieces:
        if out and out[-1][-1][0][-1] not in ".:?!" and L(out[-1] + q) <= maxc and len(out[-1] + q) <= maxw:
            out[-1] = out[-1] + q
        else:
            out.append(q)
    return out

def subtitles(ws, d):
    cs = chunks(ws); html_ = ""
    for i, c in enumerate(cs):
        a = c[0][1] - 0.04
        b = (cs[i + 1][0][1] - 0.04) if i + 1 < len(cs) else min(d - 0.05, c[-1][2] + 0.45)
        words = " ".join(f'<span{st(f"animation:whl {max(.05, w[2] - w[1]):.3f}s linear {w[1] - a:.3f}s forwards")}>{html.escape(w[0])}</span>' for w in c)
        html_ += f'<div class="sc"{st(f"animation:cshow {b - a:.3f}s linear {a:.3f}s both")}><p>{words}</p></div>'
    a0 = cs[0][0][1] - 0.12; b0 = min(d - 0.02, cs[-1][-1][2] + 0.55)
    scrim = f'<div class="scrim"{st(f"animation:scrim {b0 - a0:.3f}s linear {a0:.3f}s both")}></div>'
    return f'{scrim}<div class="subs">{html_}</div>'

def mini_lock(delay):
    return (f'<div class="mls"{st(A("wake", .3, delay))}><div class="mc">7:05</div><div class="mr"><small>From J Sq: 7:05 AM</small>'
            f'<b>33rd</b> 7:16, 7:30<br><b>WTC</b> 7:08, 7:14</div></div>')

def end_card(sub_text="Free beta · link in bio", question=""):
    q = f'<div class="endq"{st(A("pop", .4, 1.0))}>{question}</div>' if question else ""
    return (f'<div class="bg app"></div><div class="end"><i class="icon"{st(A("pop", .45, .05))}></i><b{st(A("fadein", .4, .3))}>PathGlance</b>'
            f'<span class="pill"{st(A("pop", .35, .55))}>{sub_text}</span>{q}'
            f'<small{st(A("fadein", .4, .7))}>Unofficial. Not affiliated with PATH or the Port Authority of NY &amp; NJ.</small></div>')

# ───────────────────────── the reels ─────────────────────────
# Each layer is called with (d, w): the scene's length, and w("word") -> when that word is said (scene seconds).
PHONE = (138, 270)   # the phone's screen centre in the street shot

def R1():
    s = []
    s.append(dict(title="Hook", min=2.2,
        voice="Next PATH train? Don't open anything.",
        cap="POV: you know your PATH train before you unlock",
        screen="Live shot outside a station: the phone comes up in the hand and the lock screen wakes, widgets already there. The camera eases in on the phone.",
        sound="A tap as the screen wakes; the beat starts on it.",
        layer=lambda d, w: cam(d, [(0, 1, 135, 240, 135, 240), (d, 1.14, *PHONE, 135, 262)], street(mini_lock(.55), "phone rises, screen wakes"))
              + hook("POV: you know your PATH train before you unlock")
              + note("Screen wakes on the beat", 150, 150, .6)))
    s.append(dict(title="It's already there", min=3,
        voice="It's already on your lock screen, from the station you're nearest.",
        cap="Callout: Your nearest station",
        screen="Screen recording of the lock screen; the camera pushes in on the Rectangle widget, then a callout names the station.",
        sound="Push in, 1.2 s.",
        layer=lambda d, w: cam(d, [(.25, 1, 135, 240, 135, 240), (1.45, *PUSH)], lockscreen())
              + ann("Your nearest station", ZP(18.5, 196, 155, 17), (24, 166), max(1.5, w("station") - .1))))
    s.append(dict(title="Times drop off on their own", min=3,
        voice="When a train leaves, it drops off. No refreshing.",
        cap="Callout: Departed trains drop off",
        screen="Still pushed in. The clock turns 7:07 → 7:08, the 7:08 WTC train slides off and the next moves up.",
        sound="A soft whoosh as the time slides off.",
        layer=lambda d, w: cam(d, [(0, *PUSH)], lockscreen(clock=f'<span class="flip"><span{st(A("flipout", .35, w("leaves") - .15))}>7:07</span><span{st(A("flipin", .35, w("leaves") - .15))}>7:08</span></span>',
              head="From J Sq: 7:08 AM ↻",
              l2=f'<b>WTC</b> <span class="dt"{st(A("drop", .8, w("drops") - .1))}>7:08,&nbsp;</span>7:14, 7:20<span class="dt"{st(A("grow", .6, w("drops") + .5))}>, 7:26</span>'))
              + ann("Departed trains drop off", ZP(20, 229, 154, 19), (16, 274), w("drops"))))
    s.append(dict(title="Three shapes", min=3.2,
        voice="Under the clock, in a circle, or one line above it.",
        cap="Callouts: Rectangle · Round · Inline",
        screen="The camera pulls back to the whole lock screen; a callout lands on each widget as it is named.",
        sound="Three ticks, one per callout.",
        layer=lambda d, w: cam(d, [(0, *PUSH), (.55, 1, 135, 240, 135, 240)], lockscreen())
              + ann("Rectangle", (14, 193, 164, 60), (16, 266), w("clock"))
              + ann("Round", (184, 194, 72, 72), (176, 272), w("circle"), r=40)
              + ann("Inline", (30, 45, 210, 22), (16, 14), w("line"), r=8)))
    s.append(dict(title="Live from PATH", min=3,
        voice="The next train or two are live, from PATH's own feed.",
        cap="Callout: Live from PATH's feed",
        screen="Tap the WTC line on the widget; the app opens on that line. A spotlight on the first train and its green dot.",
        sound="A tap; the list settles.",
        layer=lambda d, w: lockscreen() + tap(60, 236, .1)
              + f'<div class="cutin"{st(A("on", .01, .65))}>{trains_app()}</div>'
              + spot((12, 151, 246, 38), w("live") - .2, r=12)
              + ann("Live from PATH's feed", (12, 160, 16, 20), (40, 210), w("live"), ring=False, aim=(19, 172))))
    s.append(dict(title="End card", min=2.6,
        voice="PathGlance. Free beta. Link in bio.",
        cap="PathGlance · Free beta · link in bio",
        screen="Icon, name, the call to action and the unofficial line.",
        sound="Beat resolves.",
        layer=lambda d, w: end_card(), nosub=True))
    return s

def R3():
    cards1 = [("<b>33rd</b> 7:16, 7:30", "<b>WTC</b> 7:08, 7:14", "Default"), ("<b>33rd</b> 4, 14 min", "<b>WTC</b> 3, 9 min", "Minutes"),
              ("<b>33rd</b> 7:16 :30 :50", "<b>WTC</b> 7:08 :14 :20", "Packed"), ("<b>33rd</b> 4m→27m", "<b>WTC</b> 3m→26m", "Arrival"),
              ("<b>33rd</b> 7:16", "<b>WTC</b> 7:08", "Big")]
    def strip(anim=""):
        cs = "".join(f'<div class="wc{" on" if i == 0 else ""}">{preview_card(a, b)}<em>{n}</em></div>' for i, (a, b, n) in enumerate(cards1))
        dots = "".join(f'<i class="{"on" if i == 0 else ""}"></i>' for i in range(5))
        return f'<div class="track"{anim}>{cs}</div><div class="dots">{dots}<i class="dm"{anim.replace("swipe", "dotswipe")}></i></div>'
    rows_clock = radio_rows("Time Format", [("Clock times", True, ""), ("Minutes left", False, "")])
    SW = (1.3, 135, 160, 135, 172)     # zoomed on the preset strip
    s = []
    s.append(dict(title="Hook", min=2,
        voice="Rate my PATH lock screen.",
        cap="Hook: Rate my PATH lock screen",
        screen="Widget tab, Rectangle page, Default chosen; Live off so the sample trains show. A slow push in.",
        sound="Music starts.",
        layer=lambda d, w: cam(d, [(0, 1, 135, 200, 135, 200), (d, 1.06, 135, 200, 135, 200)], widget_app(strip(), rows_clock))
              + hook("Rate my PATH lock screen")))
    s.append(dict(title="Swipe the looks", min=3.4,
        voice="Swipe through ready-made looks.",
        cap="Callout: 5 ready-made looks",
        screen="A spotlight on the preset strip; the strip swipes, each card snaps and the dots follow.",
        sound="A click per snap, on the beat.",
        layer=lambda d, w: widget_app(strip(st(A("swipe", 3.0, .4, "ease-in-out"))), "") + f'<i class="drag"{st(A("drag", 3.0, .4, "ease-in-out"))}></i>'
              + spot((4, 98, 262, 124), .1, r=16)
              + ann("5 ready-made looks", (108, 207, 54, 14), (24, 240), max(.7, w("ready-made")), r=9)))
    s.append(dict(title="Clock times or minutes", min=3,
        voice="Clock times, or minutes left.",
        cap="Callout: Now in minutes",
        screen="Under Time Format tap Minutes left: a ring on the row, then a spotlight on the preview as it turns red and the new times come in green.",
        sound="A tap.",
        layer=lambda d, w: (lambda tm: widget_app(
            f'<div class="track"><div class="wc on"><div class="pc"><small>From J Sq: 7:05 AM ↻</small>'
            f'<div class="sw"><span{st(A("redout", .4, tm + .3))}><b>33rd</b> 7:16, 7:30</span><span{st(A("greenin", .8, tm + .7))}><b>33rd</b> 11, 25 min</span></div>'
            f'<div class="sw"><span{st(A("redout", .4, tm + .3))}><b>WTC</b> 7:08, 7:14</span><span{st(A("greenin", .8, tm + .7))}><b>WTC</b> 3, 9 min</span></div></div><em>Default · Edited</em></div></div>',
            radio_rows("Time Format", [("Clock times", True, st(A("radioff", .2, tm + .2))), ("Minutes left", False, st(A("radion", .2, tm + .2)))]))
            + tap(31, 307, tm) + ann("", (16, 293, 238, 30), None, tm - .05, r=10, until=tm + .9)
            + spot((10, 102, 158, 66), tm + .7, r=16) + ann("Now in minutes", (14, 106, 150, 58), (24, 196), tm + .9, r=14, ring=False))(w("minutes"))))
    s.append(dict(title="The circle", min=2.6,
        voice="Or a circle for one line.",
        cap="Callout: One line, in a circle",
        screen="Tap Round; the round presets come in; a callout on the chosen circle.",
        sound="Snap clicks.",
        layer=lambda d, w: (lambda tc: widget_app(
            "".join(f'<div class="wcr{" on" if i == 1 else ""}"{st(A("pop", .3, tc + .35 + i * .12))}><div class="rc">{t}</div><em>{n}</em></div>'
                    for i, (t, n) in enumerate([("JSQ<br><big>4 min</big><br>33rd", "Default"), ("JSQ<br><big>9:20</big><br>33rd", "Clock"),
                                                ("33rd 4m<br>WTC 7m", "Two lines")])),
            radio_rows("Line Format", [("33rd", True, ""), ("WTC", False, "")]), shape="Round",
            underline_anim=st(A("tabmove", .35, tc + .1))) + tap(135, 76, tc)
            + ann("One line, in a circle", (86, 106, 64, 64), (52, 200), max(tc + .8, w("one")), r=32))(max(.05, w("circle") - .3))))
    s.append(dict(title="Save", min=3,
        voice="Save. Done.",
        cap="Callout: Your new look",
        screen="Cancel and Save slide up; a spotlight on Save; tap; cut to the lock screen with the new look and push in on it.",
        sound="A click on Save.",
        layer=lambda d, w: (lambda ts, tcut: widget_app(f'<div class="track"><div class="wc on">{preview_card("<b>33rd</b> 11, 25 min", "<b>WTC</b> 3, 9 min")}<em>Default · Edited</em></div></div>', rows_clock.replace('class="on"', 'class=""', 1))
              + f'<div class="savebar"{st(A("slideup", .35, .05))}><span>Cancel</span><b>Save</b></div>'
              + spot((141, 378, 78, 38), .2, r=19, until=tcut - .05) + tap(180, 396, ts)
              + f'<div class="cutin"{st(A("on", .01, tcut))}>{cam(d, [(tcut + .1, 1, 135, 240, 135, 240), (tcut + 1.0, *PUSH)], lockscreen(l1="<b>33rd</b> 11, 25 min", l2="<b>WTC</b> 3, 9 min"))}</div>'
              + f'<div class="cutin"{st("z-index:8", A("on", .01, tcut))}>{ann("Your new look", ZP(20, 210, 150, 38), (24, 166), tcut + 1.05)}</div>')(w("save"), w("done") - .05)))
    s.append(dict(title="End card", min=2.4, voice="PathGlance. Free beta. Link in bio.", cap="PathGlance · Free beta · link in bio",
        screen="Same end card as R1.", sound="Music out.", layer=lambda d, w: end_card(), nosub=True))
    return s

# R5's ritual, drawn as the phone's screen filling the frame, with room on the left for the step callouts.
STEPS = [("Unlock", "unlock", (138, 133, 102, 20)), ("Open an app", "open", (164, 136, 40, 40)),
         ("Wait", "wait", (150, 122, 52, 52)), ("Scroll", "scroll", (120, 92, 140, 198))]
STEP_Y = [112, 142, 172, 202]

def ritual_screen(kind, t=0.0):
    if kind == "unlock":
        dots = "".join(f'<i{st(A("dotfill", .08, t + .1 + i * .07))}></i>' for i in range(6))
        return f'<div class="rs"><div class="rpass"><b>Enter Passcode</b><span>{dots}</span></div></div>'
    if kind == "open":
        return '<div class="rs"><div class="rgrid">' + "".join(f'<i class="{"hot" if i == 4 else ""}"></i>' for i in range(9)) + "</div></div>"
    if kind == "wait":
        return '<div class="rs"><div class="rspin"><i></i></div></div>'
    return f'<div class="rs"><div class="rscroll"><div{st(A("scrollup", 1.6, t, "linear"))}>' + "<i></i>" * 12 + "</div></div></div>"

def R5():
    s = []
    def hook_scene(d, w):
        tz = w("unlock") - .2                        # the camera dives into the phone on "unlock"
        street_ = cam(d, [(0, 1, *PHONE, *PHONE), (tz, 1.08, *PHONE, *PHONE), (tz + .45, 2.6, *PHONE, 135, 240)],
                      street(f'<div class="pass"{st(A("fadein", .2, .3))}>Enter Passcode<br><span>● ● ● ○ ○ ○</span></div>', "hands only, thumb on the phone"))
        screens = ""
        for i, (label, key, box) in enumerate(STEPS):
            a = w(key) - .08 if i else tz + .3
            b = (w(STEPS[i + 1][1]) - .08) if i < 3 else d + 1
            screens += f'<div class="ow"{st(A("show", b - a, a, "linear"))}>{ritual_screen(key, a)}</div>'
        pills = "".join(ann(label, box, (14, STEP_Y[i]), max(tz + .45, w(key)), r=10 if i != 2 else 26,
                            ring_until=(w(STEPS[i + 1][1]) - .12) if i < 3 else None) for i, (label, key, box) in enumerate(STEPS))
        return street_ + f'<div class="cutin" style="z-index:3">{screens}</div>' + pills + hook("I got tired of this, so I built an app")
    s.append(dict(title="Hook: the old way", min=3,
        voice="Every morning: unlock, open an app, wait, scroll. Just to see the next PATH train.",
        cap="Hook: I got tired of this, so I built an app · callouts: Unlock, Open an app, Wait, Scroll",
        screen="Live shot, hands only (no face). On “unlock” the camera dives into the phone: passcode, a grid of apps, a spinner, a scrolling list, each named by a callout as it is said. All drawn, never another company's app.",
        sound="Street sound under the voice; a tick per step.",
        layer=hook_scene))
    def fixed(d, w):
        tf = w("fixed")
        out = f'<div class="ow">{ritual_screen("scroll", -1.6)}</div>'
        pills = ""
        for i, (label, key, box) in enumerate(STEPS):
            pw = _pill_w(label); dx = 135 - (14 + pw / 2); dy = 160 - (STEP_Y[i] + 11)
            pills += (f'<div class="ann st"{st(f"left:14px", f"top:{STEP_Y[i]}px", f"--dx:{dx:.1f}px", f"--dy:{dy:.1f}px", A("collapse", .45, tf + .2 + i * .06, "cubic-bezier(.5,0,.75,0)"))}>'
                      f'{label}<s{st(A("strike", .18, .12 + i * .09, "ease-out"))}></s></div>')
        lock = (f'<div class="zphone"{st(A("phonein", .85, tf + .35, "cubic-bezier(.2,.8,.2,1)"))}>{lockscreen()}</div>')
        return out + lock + pills + ann("Now: just look", (16, 192, 164, 60), (80, 164), tf + 1.1)
    s.append(dict(title="So I fixed it", min=3,
        voice="So I fixed it.",
        cap="Callouts: the four steps struck out → Now: just look",
        screen="The four step callouts are struck through and fold into one, “Now: just look”, as the lock screen, trains on it, zooms up to fill the frame.",
        sound="A whoosh as the steps fold.",
        layer=fixed))
    s.append(dict(title="Now: just look", min=3.4,
        voice="Now the next trains are right on my lock screen, from whichever station I'm nearest.",
        cap="Callouts: Next trains · Nearest station",
        screen="Screen recording of the lock screen; push in on the Rectangle widget; callouts on the trains, then on the station.",
        sound="Music lifts.",
        layer=lambda d, w: cam(d, [(.3, 1, 135, 240, 135, 240), (1.4, *PUSH)], lockscreen())
              + ann("Next trains", ZP(20, 211, 154, 37), (24, 274), max(1.5, w("trains")), until=w("whichever") - .1)
              + ann("Nearest station", ZP(18.5, 196, 155, 17), (24, 166), w("nearest") - .1)))
    s.append(dict(title="No signal", min=3.4,
        voice="The schedule is saved on the phone, so it still works underground.",
        cap="Callouts: Saved on the phone · No signal",
        screen="On the platform or train, no bars: the widget still lists the scheduled times.",
        sound="Train rumble.",
        layer=lambda d, w: lockscreen(status='<span class="nos">No Service</span>', head="From J Sq: 7:05 AM")
              + f'<div class="tunnel"{st(A("fadein", .5, 0))}></div>'
              + ann("Saved on the phone", (14, 193, 164, 60), (24, 268), w("saved"))
              + ann("No signal", (185, 9, 72, 22), (60, 14), w("underground") - .1, r=9)))
    s.append(dict(title="Issues, without the noise", min=3.6,
        voice="Service issues get their own tab. Elevator notices stay muted unless you want them.",
        cap="Callout: Muted: shown, not counted",
        screen="Issues tab, by line: a delay, and an elevator notice shown with the struck bell because that kind starts muted. A ring on the Issues tab, then a spotlight on the muted notice.",
        sound="",
        layer=lambda d, w: issues_app() + ann("", (128, 431, 64, 34), None, w("tab") - .1, r=17, until=w("elevator") - .2)
              + spot((8, 187, 254, 58), w("elevator") - .1, r=16)
              + ann("Muted: shown, not counted", (12, 191, 246, 50), (24, 256), w("muted") - .05, r=14, ring=False)))
    s.append(dict(title="No catch", min=3,
        voice="No account. No ads. Nothing tracked. And it's free.",
        cap="Each line ticks in as it is said",
        screen="Four lines tick in on a plain card, each on its word.",
        sound="Four ticks.",
        layer=lambda d, w: '<div class="bg app"></div>' + cam(d, [(0, 1, 135, 200, 135, 200), (d, 1.05, 135, 200, 135, 200)], '<div class="ticks">' + "".join(
            f'<div{st(A("pop", .3, w(k) - .12, "cubic-bezier(.2,1.4,.4,1)"))}><i>✓</i>{t}</div>' for t, k in [("No account", "account"), ("No ads", "ads"), ("Nothing tracked", "nothing"), ("Free", "free")]) + "</div>")))
    s.append(dict(title="End card and question", min=3.4,
        voice="It's in beta. Link in bio. Which station do you ride from?",
        cap="Which station do you ride from? ↓",
        screen="End card; the question stays on screen for the comments.",
        sound="Music out.",
        layer=lambda d, w: end_card(question="Which station do you ride from? ↓"), nosub=True))
    return s


REELS = [("r1", "R1 · “Don’t unlock”", R1), ("r3", "R3 · “Make it yours”", R3), ("r5", "R5 · “I built my own PATH app”", R5)]

# ───────────────────────── CSS / JS ─────────────────────────
CSS = r"""
/* Animatics (Review page): a 270x480 player; every animation is paused and driven by time from the script. */
.pvbox{display:grid;grid-template-columns:auto minmax(0,1fr);gap:18px;padding:4px 16px 16px;align-items:start}
@media (max-width:640px){.pvbox{grid-template-columns:1fr}}
.pvside{display:flex;flex-direction:column;gap:10px}
.pvctl{display:flex;flex-wrap:wrap;gap:8px;align-items:center;margin-top:8px;font-size:.85rem;width:270px}
.pvctl button{font:600 .85rem var(--body);background:var(--accent);color:#fff;border:0;border-radius:99px;padding:6px 14px;cursor:pointer;min-width:74px}
.pvctl label{display:flex;gap:4px;align-items:center;color:var(--muted);cursor:pointer}
.pvctl .tm{margin-left:auto;color:var(--muted);font-variant-numeric:tabular-nums}
.pvbar{position:relative;height:16px;width:270px;cursor:pointer;margin-top:6px}
.pvbar::before{content:"";position:absolute;left:0;right:0;top:6px;height:4px;border-radius:2px;background:var(--line)}
.pvbar .fill{position:absolute;left:0;top:6px;height:4px;border-radius:2px;background:var(--accent);width:0}
.pvbar .tk{position:absolute;top:2px;width:2px;height:12px;background:var(--muted);border-radius:1px}
.fs{display:flex;flex-wrap:wrap;gap:10px}
.fs .fcell{display:flex;flex-direction:column;gap:4px;cursor:pointer;border-radius:12px;padding:3px}
.fs .fcell.cur{outline:2px solid #ffe066}
.fs .fcell span{font-size:.72rem;color:var(--muted);font-variant-numeric:tabular-nums;max-width:108px;line-height:1.25}
.fs .fcell span b{color:var(--fg);display:block}
.th{width:108px;height:192px;border-radius:12px;overflow:hidden;position:relative;background:#000;flex:none}
.th>.pv{transform:scale(.4);transform-origin:0 0;border-radius:0}
.sb .s-scene.cur{background:color-mix(in srgb,#ffe066 14%,transparent)}
.sb .s-scene .th{border:2px solid #2a2d36}
.pvdone{margin:0}
.pv{width:270px;height:480px;position:relative;overflow:hidden;border-radius:28px;background:#000;color:#fff;font:600 12px/1.25 -apple-system,BlinkMacSystemFont,"SF Pro Text",system-ui,sans-serif;flex:none;border:3px solid #2a2d36;box-sizing:content-box}
.pv *{box-sizing:border-box;animation-play-state:paused!important}
.pv .L{position:absolute;inset:0;visibility:hidden;overflow:hidden}.pv .L.on{visibility:visible}
.pv .bg{position:absolute;inset:0}
.pv .lockbg{background:linear-gradient(170deg,#8bbbe0,#6f9fcd 55%,#5a88bd)}
.pv .app{background:#000}
.pv .zw{position:absolute;inset:0}
.pv .stat{position:absolute;right:18px;top:14px;font-size:10px}.pv .nos{background:rgba(0,0,0,.35);border-radius:6px;padding:1px 6px}
.pv .inl{position:absolute;left:0;right:0;top:50px;text-align:center;font-size:12px;font-weight:600;white-space:nowrap}
.pv .clk{position:absolute;left:0;right:0;top:62px;text-align:center;font:700 92px/1 ui-rounded,"SF Pro Rounded",-apple-system,system-ui,sans-serif;color:#dffbff;letter-spacing:-2px;text-shadow:0 1px 2px rgba(0,60,120,.25)}
.pv .flip{display:inline-grid}.pv .flip>span{grid-area:1/1}
.pv .rect{position:absolute;left:22px;top:198px;font-size:13.5px;line-height:1.3;white-space:nowrap}.pv .rect small{display:block;font-size:10.5px;font-weight:600;opacity:.92;margin-bottom:1px}.pv .rect b{font-weight:800}
.pv .dt{display:inline-block;overflow:hidden;vertical-align:bottom;white-space:nowrap;max-width:60px}
.pv .rnd{position:absolute;left:188px;top:198px;width:64px;height:64px;border-radius:50%;background:rgba(255,255,255,.28);display:grid;place-items:center;text-align:center;font-size:10px;line-height:1.1;font-weight:700}.pv .rnd big{font-size:14px;font-weight:800}
.pv .cap{position:absolute;left:16px;right:16px;text-align:center;font-size:17px;font-weight:800;line-height:1.25;z-index:5}
.pv .cap>span,.pv .cap.words>span{background:rgba(0,0,0,.62);border-radius:6px;padding:2px 7px;box-decoration-break:clone;-webkit-box-decoration-break:clone}
.pv .cap.words>span{display:inline-block;margin:2px}
.pv .sub{position:absolute;left:22px;right:22px;top:352px;text-align:center;font-size:12px;font-weight:600;color:#fff;z-index:5}
.pv .sub>span{background:rgba(0,0,0,.5);border-radius:5px;padding:1px 5px;box-decoration-break:clone;-webkit-box-decoration-break:clone}
.pv .nt{position:absolute;z-index:8;background:#ffe066;color:#1a1a1a;font:700 10.5px/1.25 var(--body,system-ui);padding:3px 8px;border-radius:8px;box-shadow:0 2px 6px rgba(0,0,0,.5);max-width:150px;display:none}
.pv.notes .nt{display:block}
.pv .nt::after{content:"";position:absolute;border:6px solid transparent}
.pv .nt.tl::after{left:-11px;top:6px;border-right-color:#ffe066}.pv .nt.tt::after{left:12px;top:-11px;border-bottom-color:#ffe066}.pv .nt.tb::after{left:12px;bottom:-11px;border-top-color:#ffe066}
.pv .shot{position:absolute;left:12px;top:14px;font-size:9px;letter-spacing:.06em;color:#ff6b5e;font-weight:800;display:none;z-index:6}.pv.notes .shot{display:block}
.pv .tap{position:absolute;width:30px;height:30px;margin:-15px 0 0 -15px;border-radius:50%;background:rgba(255,255,255,.45);border:2px solid #fff;z-index:9}
.pv .ring{position:absolute;border:3px solid #ffd60a;z-index:4;box-shadow:0 0 0 3px rgba(255,214,10,.25)}
.pv .ring b{position:absolute;left:50%;top:-24px;transform:translateX(-50%);background:#ffd60a;color:#1a1a1a;font-size:11px;padding:1px 7px;border-radius:6px;white-space:nowrap}
.pv .cutin{position:absolute;inset:0;z-index:6}.pv .cap{z-index:7}
/* street */
.pv .sky{background:linear-gradient(#1d2b52,#5b5a8a 45%,#e69a6b 80%,#f2c38b);transform-origin:50% 80%}
.pv .blds i{position:absolute;bottom:120px;background:#141826;border-radius:2px 2px 0 0}
.pv .blds i::after{content:"";position:absolute;inset:10px 8px;background:repeating-linear-gradient(#141826 0 8px,#f3d17a33 8px 11px)}
.pv .stairs{position:absolute;left:0;right:0;bottom:0;height:124px;background:repeating-linear-gradient(#2a2a30 0 10px,#1c1c22 10px 14px)}
.pv .hand{position:absolute;left:68px;top:150px;width:150px;height:330px;z-index:2}
.pv .ph{position:absolute;left:10px;top:0;width:120px;height:240px;border-radius:20px;background:#05070c;border:3px solid #3a3d46;overflow:hidden}
.pv .fing{position:absolute;left:-8px;top:150px;width:150px;height:140px;border-radius:40px 60px 30px 30px;background:#c98f6b;z-index:-1}
.pv .thumb{position:absolute;left:104px;top:150px;width:34px;height:80px;border-radius:18px;background:#d9a07a;transform:rotate(-24deg)}
.pv .mls{position:absolute;inset:0;background:linear-gradient(170deg,#8bbbe0,#5a88bd);padding:26px 8px}
.pv .mls .mc{text-align:center;font:700 40px/1 ui-rounded,-apple-system,sans-serif;color:#dffbff}
.pv .mls .mr{font-size:8.5px;line-height:1.3;margin-top:10px}.pv .mls .mr small{display:block;font-size:7px}
.pv .pass{position:absolute;inset:0;display:grid;place-content:center;text-align:center;font-size:12px;gap:8px;color:#fff;background:#0b0d14}.pv .pass span{letter-spacing:2px;white-space:nowrap}
/* app */
.pv .ahead{position:absolute;left:0;right:0;top:30px;text-align:center}.pv .ahead b{font-size:15px;display:block}.pv .ahead small{color:#0a9fe0;font-size:11px;font-weight:700}
.pv .utabs{position:absolute;left:12px;right:12px;top:76px;display:grid;grid-template-columns:1fr 1fr;text-align:center;border-bottom:1px solid #3a3a3c}
.pv .utabs b,.pv .utabs span{padding:3px 0 5px;font-size:14px;color:#8e8e93;border-bottom:3px solid transparent;margin-bottom:-1px}.pv .utabs b{color:#fff;border-color:#0a9fe0}
.pv .utabs small{display:block;font-size:10.5px;color:#30d158;font-weight:500}.pv .utabs small.o{color:#ff9f0a}
.pv .list{position:absolute;left:12px;right:12px;top:128px;bottom:0;background:#1c1c1e;border-radius:14px 14px 0 0;padding:4px 12px}
.pv .lh{display:flex;justify-content:space-between;color:#8e8e93;font-size:10.5px;padding:4px 0}
.pv .tr{display:flex;align-items:center;gap:6px;border-top:1px solid #2c2c2e;padding:8px 0;font-size:13.5px}.pv .tr span{margin-left:auto;color:#8e8e93;font-weight:500}
.pv .live{width:7px;height:7px;border-radius:50%;background:#30d158;margin-left:-9px;animation:pulse 1.1s ease-in-out 0s infinite both}
.pv .tbar{position:absolute;left:10px;right:10px;bottom:12px;display:flex;gap:8px;align-items:center;z-index:2}
.pv .tbar>i{font-style:normal;width:40px;height:40px;border-radius:50%;background:#2c2c2e;border:1px solid #48484a;display:grid;place-items:center;font-size:11px;font-weight:800}
.pv .tbar>div{flex:1;display:flex;justify-content:space-around;background:rgba(44,44,46,.92);border:1px solid #48484a;border-radius:99px;padding:11px 6px;font-size:11px;color:#d1d1d6}.pv .tbar b{color:#0a9fe0}
/* widget tab */
.pv .whead{position:absolute;left:14px;right:14px;top:28px;display:flex;justify-content:space-between;align-items:center}.pv .whead b{font-size:14px}
.pv .whead .live{width:auto;height:auto;background:none;margin:0;font-size:9px;color:#c7c7cc;display:flex;flex-direction:column;align-items:center;animation:none}.pv .whead .live i{width:22px;height:12px;border-radius:7px;background:#3a3a3c;margin-top:2px}
.pv .gear{width:28px;height:28px;border-radius:50%;background:#2c2c2e;display:grid;place-items:center;font-size:15px}
.pv .wtabs{position:absolute;left:12px;right:12px;top:66px;display:grid;grid-template-columns:repeat(3,1fr);text-align:center;font-size:12px;color:#8e8e93;border-bottom:1px solid #3a3a3c;padding-bottom:6px}
.pv .wtabs .cur{color:#fff}.pv .wtabs u{position:absolute;left:0;bottom:-1px;width:33.3%;height:3px;background:#0a9fe0}
.pv .stripw{position:absolute;left:0;right:0;top:100px;height:120px;overflow:hidden}
.pv .track{position:absolute;left:14px;top:6px;display:flex;gap:10px}
.pv .wc{width:150px;flex:none;display:flex;flex-direction:column;gap:5px;align-items:center}.pv .wc em,.pv .wcr em{font-style:normal;font-size:10.5px;color:#c7c7cc}
.pv .pc{width:150px;background:linear-gradient(160deg,#1c2a5c,#0b0f24);border-radius:14px;padding:10px 11px;font-size:12px;line-height:1.35;white-space:nowrap;border:2px solid transparent}
.pv .wc.on .pc{border-color:#0a9fe0}.pv .pc small{display:block;font-size:9.5px;font-weight:600}
.pv .sw{display:grid}.pv .sw>span{grid-area:1/1}
.pv .stripw .wcr{display:inline-flex;flex-direction:column;align-items:center;gap:5px;margin:8px 0 0 14px;vertical-align:top}
.pv .rc{width:60px;height:60px;border-radius:50%;background:linear-gradient(160deg,#1c2a5c,#0b0f24);display:grid;place-items:center;text-align:center;font-size:9px;line-height:1.1;border:2px solid transparent}.pv .wcr.on .rc{border-color:#0a9fe0}.pv .rc big{font-size:13px;font-weight:800}
.pv .dots{position:absolute;left:0;right:0;bottom:2px;display:flex;justify-content:center;gap:6px}.pv .dots i{width:6px;height:6px;border-radius:50%;background:#48484a}.pv .dots i.on{background:#48484a}
.pv .dots .dm{position:absolute;left:calc(50% - 33px);background:#fff!important}
.pv .fold{position:absolute;left:12px;right:12px;top:232px}
.pv .fc{background:#1c1c1e;border-radius:14px;padding:10px 12px}.pv .fc>b{display:block;font-size:13px;margin-bottom:4px}
.pv .rr{display:flex;gap:9px;align-items:center;padding:7px 0;border-top:1px solid #2c2c2e;font-size:12.5px;font-weight:500}.pv .rr i{width:15px;height:15px;border-radius:50%;border:2px solid #636366}.pv .rr i.on{border:5px solid #0a9fe0}
.pv .savebar{position:absolute;left:0;right:0;bottom:66px;display:flex;justify-content:center;gap:10px;z-index:4}.pv .savebar span,.pv .savebar b{border-radius:99px;padding:9px 20px;font-size:12.5px}.pv .savebar span{background:rgba(70,70,82,.92)}.pv .savebar b{background:#0a84ff}
.pv .drag{position:absolute;left:200px;top:150px;width:28px;height:28px;margin:-14px;border-radius:50%;background:rgba(255,255,255,.45);border:2px solid #fff;z-index:9}
/* issues */
.pv .isl{position:absolute;left:12px;right:12px;top:130px;display:flex;flex-direction:column;gap:10px}
.pv .is{background:#1c1c1e;border-radius:14px;padding:11px;display:grid;grid-template-columns:auto 1fr;gap:10px;align-items:start}.pv .is b{display:block;font-size:12.5px}.pv .is small{display:block;color:#8e8e93;font-weight:500;font-size:10.5px;margin-top:2px}
.pv .k{font-style:normal;width:24px;height:24px;border-radius:7px;display:grid;place-items:center;font-weight:800}.pv .k.w{background:#4a3210;color:#ff9f0a}.pv .k.e{background:#0d3350;color:#0a9fe0}
.pv .is.mut{opacity:.7}
.pv .tunnel{position:absolute;inset:0;background:radial-gradient(ellipse at 50% 45%,transparent 45%,rgba(0,0,0,.75));z-index:1;pointer-events:none}
/* old way */
.pv .ow{position:absolute;inset:0}
.pv .grid{position:absolute;inset:60px 22px;display:grid;grid-template-columns:repeat(4,1fr);gap:16px;align-content:start}.pv .grid i{aspect-ratio:1;border-radius:12px;background:linear-gradient(140deg,#3a3f55,#23263a)}
.pv .spin{position:absolute;inset:0;display:grid;place-items:center}.pv .spin i{width:40px;height:40px;border-radius:50%;border:4px solid #333;border-top-color:#fff;animation:spin .8s linear 0s infinite both}
.pv .scroll{position:absolute;left:16px;right:16px;top:40px;display:flex;flex-direction:column;gap:10px;animation:scrollup 1.2s linear 0s both}.pv .scroll i{height:28px;border-radius:8px;background:#1c1c1e}
.pv .ticks{position:absolute;left:40px;right:30px;top:110px;display:flex;flex-direction:column;gap:18px;font-size:20px;font-weight:800}.pv .ticks i{font-style:normal;color:#30d158;margin-right:10px}
/* end */
.pv .end{position:absolute;inset:0;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:10px;text-align:center;padding:30px}
.pv .end .icon{width:76px;height:76px;border-radius:22%;background:url(ICONURL) center/cover}.pv .end b{font-size:24px}
.pv .end .pill{background:#0a84ff;border-radius:99px;padding:7px 16px;font-size:13px}.pv .end small{color:#8e8e93;font-size:9.5px;font-weight:500;max-width:200px}
.pv .endq{font-size:15px;font-weight:800;margin-top:8px}
@keyframes pop{0%{opacity:0;transform:scale(.85)}100%{opacity:1;transform:none}}
@keyframes fadein{0%{opacity:0}100%{opacity:1}}
@keyframes ntin{0%{opacity:0;transform:translateY(6px)}100%{opacity:1;transform:none}}
@keyframes on{0%{opacity:0}100%{opacity:1}}
@keyframes show{0%{opacity:0}1%{opacity:1}99%{opacity:1}100%{opacity:0}}
@keyframes rise{0%{transform:translateY(200px)}100%{transform:none}}
@keyframes wake{0%{opacity:0}100%{opacity:1}}
@keyframes kb{0%{transform:scale(1)}100%{transform:scale(1.08)}}
@keyframes push{0%{transform:none}100%{transform:scale(1.5)}}
@keyframes flipout{0%{opacity:1;transform:none}100%{opacity:0;transform:translateY(-14px)}}
@keyframes flipin{0%{opacity:0;transform:translateY(14px)}100%{opacity:1;transform:none}}
@keyframes drop{0%{max-width:60px;opacity:1;transform:none}45%{max-width:60px;opacity:0;transform:translateY(-6px)}100%{max-width:0;opacity:0}}
@keyframes grow{0%{max-width:0;opacity:0}100%{max-width:60px;opacity:1}}
@keyframes ring{0%{opacity:0;transform:scale(1.15)}15%{opacity:1;transform:none}85%{opacity:1}100%{opacity:0}}
@keyframes tap{0%{opacity:0;transform:scale(.4)}25%{opacity:1;transform:scale(1)}100%{opacity:0;transform:scale(1.8)}}
@keyframes pulse{0%,100%{transform:scale(1)}50%{transform:scale(1.6)}}
@keyframes swipe{0%,12%{transform:none}30%,42%{transform:translateX(-160px)}60%,72%{transform:translateX(-320px)}90%,100%{transform:translateX(-480px)}}
@keyframes dotswipe{0%,12%{transform:none}30%,42%{transform:translateX(12px)}60%,72%{transform:translateX(24px)}90%,100%{transform:translateX(36px)}}
@keyframes drag{0%,2%{opacity:0;transform:none}6%{opacity:1}22%{opacity:1;transform:translateX(-110px)}26%{opacity:0;transform:translateX(-110px)}32%{opacity:0;transform:none}36%{opacity:1}52%{opacity:1;transform:translateX(-110px)}56%{opacity:0;transform:translateX(-110px)}62%{opacity:0;transform:none}66%{opacity:1}82%{opacity:1;transform:translateX(-110px)}86%,100%{opacity:0;transform:translateX(-110px)}}
@keyframes redout{0%{opacity:1;color:#fff}40%{opacity:1;color:#ff453a}100%{opacity:0;color:#ff453a}}
@keyframes greenin{0%{opacity:0;color:#30d158}35%{opacity:1;color:#30d158}100%{opacity:1;color:#fff}}
@keyframes radioff{0%{border-width:5px;border-color:#0a9fe0}100%{border-width:2px;border-color:#636366}}
@keyframes radion{0%{border-width:2px;border-color:#636366}100%{border-width:5px;border-color:#0a9fe0}}
@keyframes tabmove{0%{transform:none}100%{transform:translateX(100%)}}
@keyframes slideup{0%{opacity:0;transform:translateY(30px)}100%{opacity:1;transform:none}}
@keyframes spin{0%{transform:none}100%{transform:rotate(360deg)}}
@keyframes scrollup{0%{transform:none}100%{transform:translateY(-140px)}}

/* v1: three kinds of text, the camera and the spotlight */
.pv .hook{position:absolute;left:16px;right:40px;top:52px;text-align:center;z-index:20;line-height:1.42}
.pv .hook>span{background:#fff;color:#000;font:800 15px/1.42 -apple-system,BlinkMacSystemFont,"SF Pro Display",system-ui,sans-serif;padding:3px 8px;border-radius:7px;box-decoration-break:clone;-webkit-box-decoration-break:clone}
.pv .subs{position:absolute;left:14px;right:40px;top:296px;height:79px;z-index:20;pointer-events:none}
.pv .scrim{position:absolute;left:0;right:0;top:270px;height:131px;z-index:12;pointer-events:none;background:linear-gradient(rgba(0,0,0,0),rgba(0,0,0,.55) 32%,rgba(0,0,0,.55) 68%,rgba(0,0,0,0))}
.pv .sc{position:absolute;inset:0;display:flex;align-items:center;justify-content:center;text-align:center}
.pv .sc p{margin:0;font:900 19px/1.14 -apple-system,BlinkMacSystemFont,"SF Pro Display",system-ui,sans-serif;color:#fff;letter-spacing:-.2px;
 text-shadow:1.3px 0 0 #000,-1.3px 0 0 #000,0 1.3px 0 #000,0 -1.3px 0 #000,.95px .95px 0 #000,-.95px .95px 0 #000,.95px -.95px 0 #000,-.95px -.95px 0 #000,1.2px .5px 0 #000,-1.2px .5px 0 #000,1.2px -.5px 0 #000,-1.2px -.5px 0 #000,.5px 1.2px 0 #000,-.5px 1.2px 0 #000,.5px -1.2px 0 #000,-.5px -1.2px 0 #000,0 2px 6px rgba(0,0,0,.6),0 0 16px rgba(0,0,0,.75)}
.pv .ann{position:absolute;z-index:14;background:#0095D3;color:#fff;font:650 11.5px/22px -apple-system,BlinkMacSystemFont,"SF Pro Text",system-ui,sans-serif;height:22px;padding:0 11px;border-radius:11px;white-space:nowrap;box-shadow:0 0 0 1.5px #fff,0 3px 10px rgba(0,0,0,.45);transform-origin:50% 50%}
.pv .ann s{position:absolute;left:7px;right:7px;top:10px;height:2px;background:#fff;border-radius:1px;transform-origin:0 50%}
.pv .aring{position:absolute;z-index:13;border:2.5px solid #0095D3;box-shadow:0 0 0 1.5px #fff,0 0 12px 1px rgba(0,149,211,.65)}
.pv .conn{position:absolute;left:0;top:0;width:270px;height:480px;z-index:13;overflow:visible}
.pv .conn line{stroke:#0095D3;stroke-width:2;stroke-linecap:round;stroke-dasharray:1 1;stroke-dashoffset:1;fill:none}
.pv .conn line.h{stroke:#fff;stroke-width:4.2}
.pv .conn circle{fill:#0095D3;stroke:#fff;stroke-width:1.2}
.pv .grp{position:absolute;inset:0;z-index:13;pointer-events:none}
.pv .spot{position:absolute;z-index:11;filter:blur(6px);pointer-events:none}
.pv .cam{position:absolute;inset:0;transform-origin:0 0;overflow:visible}
.pv .rs{position:absolute;inset:0;background:#07090f}
.pv .rpass{position:absolute;left:118px;right:10px;top:110px;display:flex;flex-direction:column;align-items:center;gap:10px}.pv .rpass b{font-size:14px;font-weight:600}
.pv .rpass span{display:flex;gap:7px}.pv .rpass i{width:9px;height:9px;border-radius:50%;border:1.5px solid #fff}
.pv .rgrid{position:absolute;left:124px;top:96px;display:grid;grid-template-columns:repeat(3,32px);gap:12px}.pv .rgrid i{width:32px;height:32px;border-radius:9px;background:linear-gradient(140deg,#3a3f55,#23263a)}.pv .rgrid i.hot{background:linear-gradient(140deg,#6a74a0,#3d4366)}
.pv .rspin{position:absolute;left:154px;top:126px;width:44px;height:44px;display:grid;place-items:center}.pv .rspin i{width:36px;height:36px;border-radius:50%;border:4px solid #333;border-top-color:#fff;animation:spin .8s linear 0s infinite both}
.pv .rscroll{position:absolute;left:124px;right:14px;top:96px;height:190px;overflow:hidden}.pv .rscroll>div{display:flex;flex-direction:column;gap:9px}.pv .rscroll i{height:26px;border-radius:8px;background:#1c1c1e;flex:none}
.pv .zphone{position:absolute;inset:0;overflow:hidden;z-index:5;transform-origin:50% 45%}
@keyframes hookin{0%{opacity:0;transform:translateY(-8px) scale(.9)}100%{opacity:1;transform:none}}
@keyframes cshow{0%{opacity:0;transform:scale(.88)}4%{opacity:1;transform:scale(1.05)}9%{transform:none}99.5%{opacity:1}100%{opacity:0}}
@keyframes scrim{0%{opacity:0}8%{opacity:1}92%{opacity:1}100%{opacity:0}}
@keyframes whl{0%{color:#FFD60A}99.9%{color:#FFD60A}100%{color:#fff}}
@keyframes annpop{0%{opacity:0;transform:scale(.3)}55%{opacity:1;transform:scale(1.12)}78%{transform:scale(.96)}100%{opacity:1;transform:none}}
@keyframes ringpop{0%{opacity:0;transform:scale(1.25)}100%{opacity:1;transform:none}}
@keyframes draw{0%{stroke-dashoffset:1}100%{stroke-dashoffset:0}}
@keyframes grpout{0%{opacity:1}100%{opacity:0}}
@keyframes fadeout{0%{opacity:1}100%{opacity:0}}
@keyframes dotfill{0%{background:transparent}100%{background:#fff}}
@keyframes strike{0%{transform:scaleX(0)}100%{transform:none}}
@keyframes collapse{0%{transform:none;opacity:1}100%{transform:translate(var(--dx),var(--dy)) scale(.3);opacity:0}}
@keyframes phonein{0%{opacity:0;transform:scale(.42);border-radius:44px}20%{opacity:1}100%{opacity:1;transform:none;border-radius:0}}
"""

JS = r"""
{
const PV=window.PVengine=window.PVengine||{};
PV.seekL=function(el,loc){el.getAnimations({subtree:true}).forEach(function(a){try{a.pause();a.currentTime=Math.max(0,loc)*1000}catch(e){}})};
PV.init=function(pv){var Ls=[].slice.call(pv.querySelectorAll(':scope>.L')),st=[],T=0;Ls.forEach(function(l){st.push(T);T+=+l.dataset.d});
 pv._Ls=Ls;pv._st=st;pv._T=T;pv._t=0;pv._i=-1;
 pv.seek=function(t){t=((t%T)+T)%T;var cur=0;Ls.forEach(function(l,i){var loc=t-st[i],on=loc>=0&&loc<+l.dataset.d;l.classList.toggle('on',on);if(on){cur=i;PV.seekL(l,loc)}});pv._t=t;pv._i=cur;return t};
 pv.seek(0);return pv};
}
"""

PAGE_JS = r"""
{
const PV=window.PVengine,RM=matchMedia('(prefers-reduced-motion: reduce)').matches;
function fmt(t){t=Math.floor(t);return Math.floor(t/60)+':'+('0'+t%60).slice(-2)}
function thumbs(scope){scope.querySelectorAll('.th[data-r]').forEach(function(th){var pv=document.getElementById('pv-'+th.dataset.r);if(!pv)return;var L=pv.querySelectorAll(':scope>.L')[+th.dataset.i];if(!L)return;
 if(!th.firstChild){var w=document.createElement('div');w.className='pv';var c=L.cloneNode(true);c.classList.add('on');w.appendChild(c);th.appendChild(w)}
 var c2=th.querySelector('.L');if(c2&&c2.offsetParent!==null)PV.seekL(c2,(+L.dataset.d)*0.86)})}
var voices=[];function pickVoice(){try{voices=speechSynthesis.getVoices()}catch(e){}}
try{pickVoice();speechSynthesis.onvoiceschanged=pickVoice}catch(e){}
function speak(text){try{speechSynthesis.cancel();var u=new SpeechSynthesisUtterance(text);var v=voices.find(function(v){return /Samantha/.test(v.name)})||voices.find(function(v){return /^en(-|_)US/.test(v.lang)});if(v)u.voice=v;u.rate=1.05;speechSynthesis.speak(u)}catch(e){}}
document.querySelectorAll('.pvbox').forEach(function(box){
 var pv=PV.init(box.querySelector('.pv')),r=pv.id.slice(3),T=pv._T,fill=box.querySelector('.fill'),bar=box.querySelector('.pvbar'),btn=box.querySelector('button'),tm=box.querySelector('.tm'),nb=box.querySelector('.nb'),vb=box.querySelector('.vb');
 pv._st.forEach(function(s){var k=document.createElement('i');k.className='tk';k.style.left=(s/T*100)+'%';bar.appendChild(k)});
 var playing=false,last=0,shown=-1,seen=false;
 function set(t){t=pv.seek(t);fill.style.width=(t/T*100)+'%';tm.textContent=fmt(t)+' / '+fmt(T);
  if(pv._i!==shown){shown=pv._i;document.querySelectorAll('[data-r="'+r+'"][data-i]').forEach(function(e){if(!e.classList.contains('th'))e.classList.toggle('cur',+e.dataset.i===shown)});
   if(playing&&vb.checked)speak(pv._Ls[shown].dataset.v||'')}}
 function frame(ts){if(!playing)return;var dt=Math.min(.1,(ts-last)/1000);last=ts;set(pv._t+dt);requestAnimationFrame(frame)}
 function play(){if(playing)return;playing=true;btn.textContent='Pause';last=performance.now();shown=-1;requestAnimationFrame(frame)}
 function stop(){playing=false;btn.textContent='Play';try{speechSynthesis.cancel()}catch(e){}}
 btn.addEventListener('click',function(){playing?stop():play()});
 bar.addEventListener('click',function(e){var b=bar.getBoundingClientRect();shown=-1;set((e.clientX-b.left)/b.width*T)});
 nb.addEventListener('change',function(){pv.classList.toggle('notes',nb.checked)});
 vb.addEventListener('change',function(){if(!vb.checked)try{speechSynthesis.cancel()}catch(e){}});
 document.querySelectorAll('.fs [data-r="'+r+'"]').forEach(function(c){c.addEventListener('click',function(){shown=-1;set(pv._st[+c.dataset.i]+.01);if(!playing)set(pv._st[+c.dataset.i]+(+pv._Ls[+c.dataset.i].dataset.d)*.6)})});
 set(RM?pv._st[0]+1.5:0);
 if('IntersectionObserver' in window){var io=new IntersectionObserver(function(es){es.forEach(function(e){if(e.isIntersecting){if(!RM&&!seen){seen=true;play()}}else if(playing)stop()})},{threshold:.5});io.observe(pv)}
});
thumbs(document);
document.querySelectorAll('details').forEach(function(d){d.addEventListener('toggle',function(){if(d.open)thumbs(d)})});
}
"""

# ───────────────────────── prefixing ─────────────────────────
import re
CLS = set("""L bg lockbg app zw stat nos inl clk flip rect dt rnd cap words sub nt tl tt tb shot tap ring cutin sky blds stairs hand ph fing thumb
mls mc mr pass ahead utabs o list lh tr live tbar whead gear wtabs cur stripw track wc on pc sw wcr rc dots dm fold fc rr savebar drag isl is k w e
mut tunnel ow grid spin scroll ticks end icon pill endq notes pv pvbox pvside pvctl tm nb vb pvbar fill tk fs fcell th pvdone
hook subs scrim sc ann aring conn h grp spot cam rs rpass rgrid hot rspin rscroll st zphone""".split())
KEYS = set(re.findall(r"@keyframes ([\w-]+)", CSS))
def px_css(c):
    KEYS.update(re.findall(r"@keyframes ([\w-]+)", c))
    c = re.sub(r"@keyframes ([\w-]+)", r"@keyframes ax-\1", c)
    c = re.sub(r"animation:([\w-]+)", lambda m: "animation:" + ("ax-" + m.group(1) if m.group(1) in KEYS else m.group(1)), c)
    return re.sub(r"\.([A-Za-z][\w-]*)(?![\w-])", lambda m: "." + ("ax-" + m.group(1) if m.group(1) in CLS else m.group(1)), c)
def px_html(h):
    h = re.sub(r'class="([^"]*)"', lambda m: 'class="' + " ".join("ax-" + c if c in CLS else c for c in m.group(1).split()) + '"', h)
    h = re.sub(r"class=([a-z]+)(?=[ >])", lambda m: 'class="' + ("ax-" + m.group(1) if m.group(1) in CLS else m.group(1)) + '"', h)
    return re.sub(r"animation:([\w-]+)", lambda m: "animation:" + ("ax-" + m.group(1) if m.group(1) in KEYS else m.group(1)), h)
def px_js(j, strict=True):
    for a, b in [("':scope>.L'", "':scope>.ax-L'"), ("classList.toggle('on'", "classList.toggle('ax-on'"), ("classList.add('on')", "classList.add('ax-on')"),
                 ("'.th[data-r]'", "'.ax-th[data-r]'"), ("className='pv'", "className='ax-pv'"), ("querySelector('.L')", "querySelector('.ax-L')"),
                 ("'.pvbox'", "'.ax-pvbox'"), ("'.pv'", "'.ax-pv'"), ("'.fill'", "'.ax-fill'"), ("'.pvbar'", "'.ax-pvbar'"), ("'.tm'", "'.ax-tm'"),
                 ("'.nb'", "'.ax-nb'"), ("'.vb'", "'.ax-vb'"), ("className='tk'", "className='ax-tk'"), ("contains('th')", "contains('ax-th')"),
                 ("toggle('cur'", "toggle('ax-cur'"), ("'.fs [data-r=\"'", "'.ax-fs [data-r=\"'"), ("toggle('notes'", "toggle('ax-notes'")]:
        assert a in j or not strict, a
        j = j.replace(a, b)
    return j

# ───────────────────────── build ─────────────────────────
def esc(s):
    return html.escape(s, quote=True)

KOKORO_PY = os.environ.get("KOKORO_PY", os.path.join(HERE, "kokoro", "venv", "bin", "python"))
KOKORO_MODELS = os.environ.get("KOKORO_MODELS", os.path.join(HERE, "kokoro", "models"))

def voices(engine="say", kvoice="af_heart", speed=1.0):
    """One clip per scene. engine "say" (macOS, voice VOICE; personal use only) writes .aiff;
    engine "kokoro" (Kokoro-82M, Apache-2.0, free for ads) writes .wav with one shared gain.
    The other engine's clip for the same scene is removed, so render.sh finds exactly one."""
    out, jobs = {}, []
    vdir = os.path.join(HERE, "voice")
    os.makedirs(vdir, exist_ok=True)
    ext, other = (".wav", ".aiff") if engine == "kokoro" else (".aiff", ".wav")
    for rid, _, fn in REELS:
        for i, sc in enumerate(fn()):
            f = os.path.join(vdir, f"{rid}-{i}{ext}")
            if os.path.exists(f[: -len(ext)] + other):
                os.remove(f[: -len(ext)] + other)
            if engine == "kokoro":
                jobs.append(dict(voice=kvoice, speed=speed, text=sc["voice"], out=f))
            else:
                subprocess.run(["say", "-v", VOICE, "-r", str(RATE), "-o", f, sc["voice"]], check=True)
            out[f"{rid}-{i}"] = f
    if jobs:
        jf = os.path.join(vdir, "kokoro-jobs.json")
        json.dump(jobs, open(jf, "w"), indent=1)
        subprocess.run([KOKORO_PY, "-I", os.path.join(HERE, "kokoro_tts.py"), KOKORO_MODELS, jf, "--peak-db", "-1"], check=True)
        os.remove(jf)
    for key, f in out.items():
        out[key] = float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", f], capture_output=True, text=True).stdout)
    json.dump(out, open(os.path.join(HERE, "durations.json"), "w"), indent=1)
    print(engine, kvoice if engine == "kokoro" else VOICE, out)

def scenes_with_times():
    vd = json.load(open(os.path.join(HERE, "durations.json")))
    res, caps = {}, {}
    for rid, name, fn in REELS:
        t, lst = 0.0, []
        for i, sc in enumerate(fn()):
            d = round(max(sc["min"], vd[f"{rid}-{i}"] + 0.45), 2)
            clip = os.path.join(HERE, "voice", f"{rid}-{i}.wav")
            ws = align(sc["voice"], clip, vd[f"{rid}-{i}"]) if os.path.exists(clip) else []
            caps[f"{rid}-{i}"] = ws
            lst.append(dict(sc, i=i, d=d, t0=round(t, 2), ws=ws, W=Words(ws)))
            t += d
        res[rid] = (name, lst, round(t, 2))
    json.dump(caps, open(os.path.join(HERE, "captions.json"), "w"), indent=1)
    return res

def player(rid, lst):
    layers = "".join(f'<div class="L" data-d="{s["d"]}" data-v="{esc(s["voice"])}">{s["layer"](s["d"], s["W"])}{"" if s.get("nosub") else subtitles(s["ws"], s["d"])}</div>' for s in lst)
    return f'<div class="pv notes" id="pv-{rid}" role="img" aria-label="Animatic">{layers}</div>'

def fmt(t):
    t = round(t, 1); m = int(t // 60); s = t - m * 60
    return f"{m}:{s:04.1f}"

def board(rid, name, sub_title, brief, lst, T, q_tags, open_=False):
    from gen import ytag  # reuse the yellow tag
    strip = "".join(f'<div class="fcell" data-r="{rid}" data-i="{s["i"]}"><div class="th" data-r="{rid}" data-i="{s["i"]}"></div><span><b>{s["i"]+1} · {esc(s["title"])}</b>{fmt(s["t0"])}–{fmt(s["t0"]+s["d"])}</span></div>' for s in lst)
    box = (f'<div class="pvbox"><div>{player(rid, lst)}<div class="pvbar"><i class="fill"></i></div>'
           f'<div class="pvctl"><button type="button">Play</button><label><input class="nb" type="checkbox" checked> Notes</label>'
           f'<label><input class="vb" type="checkbox"> Voice</label><span class="tm">0:00</span></div></div>'
           f'<div class="pvside"><div class="fs">{strip}</div>'
           f'<p class="note pvdone">Plays by itself when it comes on screen. Notes shows the yellow review notes and the live-shot labels; they are not part of the video. Voice reads each line in your browser\'s own voice, close to the one in the MP4.</p></div></div>')
    rows = ""
    for s in lst:
        q = q_tags.get(s["i"], "")
        dl = "".join(f"<dt>{a}</dt><dd>{b}</dd>" for a, b in [("Screen", esc(s["screen"])), ("Narrator", f'<q>{esc(s["voice"])}</q>'), ("On screen", esc(s["cap"])), ("Sound / motion", esc(s["sound"]))] if b and b != "<q></q>")
        tag_id = f' id="sb-{rid}-{s["i"]+1}"' if q else ""
        rows += (f'<div class="s-scene" data-r="{rid}" data-i="{s["i"]}"{tag_id}><div class="th" data-r="{rid}" data-i="{s["i"]}"></div>'
                 f'<div><p class="s-sh">{s["i"]+1} · {esc(s["title"])} <time>{fmt(s["t0"])}–{fmt(s["t0"]+s["d"])}</time>{ytag(q) if q else ""}</p><dl>{dl}</dl></div></div>')
    return (f'<details class="s-board" id="sb-{rid}"{" open" if open_ else ""}><summary>{name}<small>{sub_title} · {fmt(T)[:-2]}</small></summary>'
            f'<p class="s-brief">{brief}</p>{box}{rows}</details>')

def standalone(rid, lst):
    raw = player(rid, lst).replace('class="pv notes"', 'class="pv"')
    css = px_css(CSS + "\n".join(EXTRA_CSS) + ".pv{zoom:4;border:0;border-radius:0}").replace("ICONURL", ICON)
    body = px_html(raw)   # after px_css, so every keyframe name is known
    return ("<!DOCTYPE html><html><head><meta charset=utf-8><style>html,body{margin:0;background:#000}" + css + "</style></head><body>"
            + body + "<script>" + px_js(JS, False)
            + "window.P=PVengine.init(document.querySelector('.ax-pv'));window.DUR=P._T;window.seek=function(t){P.seek(t);return new Promise(function(r){requestAnimationFrame(function(){requestAnimationFrame(r)})})};</script></body></html>")

if __name__ == "__main__":
    if sys.argv[1] == "voices":
        a = sys.argv[2:]
        if a and a[0] == "kokoro":
            voices("kokoro", a[1] if len(a) > 1 else "af_heart", float(a[2]) if len(a) > 2 else 1.0)
        else:
            voices()
        sys.exit()
    res = scenes_with_times()
    sys.path.insert(0, HERE)
    timing = {}
    for rid, (name, lst, T) in res.items():
        open(os.path.join(HERE, f"reel-{rid}.html"), "w").write(standalone(rid, lst))
        timing[rid] = dict(T=T, scenes=[dict(i=s["i"], t0=s["t0"], d=s["d"], voice=s["voice"]) for s in lst])
    json.dump(timing, open(os.path.join(HERE, "timing.json"), "w"), indent=1)
    open(os.path.join(HERE, "anim.css"), "w").write(px_css(CSS + "\n".join(EXTRA_CSS)).replace("ICONURL", ICON))
    boards = {
        "r1": board("r1", res["r1"][0] + " — the hero reel", "Instagram Reel and YouTube Short · 9:16 · narrator voice",
                    "One idea: the train is already on your lock screen. Every claim is something the app does today; the times are the app's own sample trains.", res["r1"][1], res["r1"][2], {0: "MK8", 1: "MK3"}, True),
        "r3": board("r3", res["r3"][0] + " — the satisfying-UI reel", "Instagram Reel and YouTube Short · 9:16 · narrator reads the text",
                    "For people who like setting up their lock screen. Screen recordings of the Widget tab with Live off, so each preset shows what it was made to show.", res["r3"][1], res["r3"][2], {}),
        "r5": board("r5", res["r5"][0] + " — the maker's story", "YouTube Short first, also a Reel · 9:16 · narrator in the first person, hands only, nobody on camera",
                    "The story of why the app exists, read by the narrator as “I”. Ends with a question so people answer with their station.", res["r5"][1], res["r5"][2], {0: "MK4", 4: "MK7"}),
    }
    for k, v in boards.items():
        open(os.path.join(HERE, f"board-{k}.html"), "w").write(px_html(v))
    open(os.path.join(HERE, "anim.js"), "w").write(px_js(JS + PAGE_JS))
    print({k: (v[2], [s["d"] for s in v[1]]) for k, v in res.items()})
