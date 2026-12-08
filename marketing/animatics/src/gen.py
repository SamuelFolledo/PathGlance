#!/usr/bin/env python3
"""Builds the 'Demo storyboards' section (CSS + HTML) for the PathGlance design page's Review page.
Writes sb.css and sb.html next to this file. The question block markup is filled in by q()."""
import base64, html, os
HERE = os.path.dirname(os.path.abspath(__file__))
ICON = "data:image/jpeg;base64," + base64.b64encode(open(os.path.join(HERE, "icon48.jpg"), "rb").read()).decode()
E = html.escape

CSS = r"""
/* Demo storyboards (Review page): frames are 9:16 drawings of each scene; colours fixed like the phone mocks. */
.sb{display:flex;flex-direction:column;gap:16px}
.sb .ideas{width:100%}
.sb .ideas td{vertical-align:top;font-size:.9rem}.sb .ideas td>b:first-child{display:block}.sb .ideas .pc{font-weight:700;display:inline-block;width:.9em}
.sb .ideas .id{font-family:var(--display);font-weight:700;white-space:nowrap;width:3.2em}
.ytag{display:inline-flex;gap:5px;align-items:center;background:#ffe066;color:#1a1a1a;border-radius:8px 8px 8px 0;padding:1px 7px;font:600 .72rem/1.4 var(--body);white-space:nowrap;box-shadow:0 1px 4px rgba(0,0,0,.35)}.ytag b{background:#1a1a1a;color:#ffe066;border-radius:4px;padding:0 4px}
.sb .ideas .id .ytag{display:flex;margin-top:4px;width:max-content}
.sb .ideas .sel{color:var(--accent);font-weight:600;white-space:nowrap}
.sb details.board{background:var(--surface);border:1px solid var(--line);border-radius:14px;padding:0}
.sb details.board>summary{cursor:pointer;padding:14px 16px;font-family:var(--display);font-weight:700;font-size:1.05rem;list-style-position:inside}
.sb details.board>summary small{display:block;font-family:var(--body);font-weight:400;color:var(--muted);font-size:.85rem;margin-top:2px;padding-left:1.2em}
.sb .brief{margin:0 16px 12px;color:var(--muted);font-size:.9rem;max-width:70ch}
.sb .scene{display:grid;grid-template-columns:136px minmax(0,1fr);gap:16px;padding:14px 16px;border-top:1px solid var(--line);position:relative}
.sb .scene.web{grid-template-columns:236px minmax(0,1fr)}
.sb .sh{font-family:var(--display);font-weight:700;margin:0 0 6px;display:flex;gap:8px;flex-wrap:wrap;align-items:baseline}
.sb .sh time{font-family:var(--body);font-weight:600;font-size:.8rem;color:var(--muted);font-variant-numeric:tabular-nums}
.sb dl{display:grid;grid-template-columns:7.5em minmax(0,1fr);gap:4px 10px;margin:0;font-size:.9rem}
.sb dt{color:var(--muted);font-weight:600}.sb dd{margin:0}
.sb dd q{font-style:italic}.sb dd q::before{content:"\201C"}.sb dd q::after{content:"\201D"}
@media (max-width:560px){.sb .ideas thead{display:none}.sb .ideas tr{display:grid;grid-template-columns:auto minmax(0,1fr);border-bottom:1px solid var(--line)}.sb .ideas td{border:0;padding:6px 10px}.sb .ideas td:nth-child(n+3){grid-column:1/-1}}
@media (max-width:560px){.sb .scene,.sb .scene.web{grid-template-columns:1fr}.sb dl{grid-template-columns:1fr}.sb dt{margin-top:4px}}
/* frames */
.sbf{box-sizing:border-box;width:120px;aspect-ratio:9/16;border-radius:12px;overflow:hidden;position:relative;color:#fff;font:600 7px/1.25 -apple-system,system-ui,sans-serif;background:#000;border:2px solid #2a2d36;display:flex;flex-direction:column}
.sbf.wide{width:220px;aspect-ratio:16/10;border-radius:8px;background:#0b0b0d}
.sbf.lockbg{background:linear-gradient(170deg,#8bbbe0,#6f9fcd 60%,#5e8cc0)}
.sbf .inl{text-align:center;padding:12px 4px 0;font-size:6.5px;white-space:nowrap;overflow:hidden}
.sbf .clk{text-align:center;font-size:38px;font-weight:700;line-height:1;color:#d9fbff;letter-spacing:-1px}
.sbf .wrow{display:flex;justify-content:space-between;align-items:center;padding:6px 7px 0;gap:4px}
.sbf .rect{font-size:5.6px;line-height:1.3;white-space:nowrap;min-width:0}.sbf .rect small{display:block;font-size:5.4px;font-weight:600;opacity:.9}.sbf .rect b{font-weight:800}
.sbf .rnd{width:30px;height:30px;border-radius:50%;background:rgba(255,255,255,.3);display:grid;place-items:center;text-align:center;font-size:5.2px;line-height:1.15;font-weight:700;flex:none}
.sbf .zoom{margin:10px 5px auto;background:rgba(0,0,0,.18);border-radius:8px;padding:7px 6px;font-size:8.5px;line-height:1.35;white-space:nowrap}.sbf .zoom small{display:block;font-size:8px;opacity:.9}
.sbf .drop{text-decoration:line-through;opacity:.45}
.sbf .hl{outline:1.5px solid #ffd60a;outline-offset:2px;border-radius:4px}
.sbf .app{flex:1;display:flex;flex-direction:column;padding:10px 6px 0;gap:3px}
.sbf .app .t{text-align:center;font-weight:800;font-size:7.5px}.sbf .app .t small{display:block;color:#0095d3;font-size:6px}
.sbf .ut{display:grid;grid-template-columns:1fr 1fr;text-align:center;font-size:6.5px;border-bottom:1px solid #3a3a3c}
.sbf .ut b,.sbf .ut span{padding:2px 0;border-bottom:1.5px solid transparent;margin-bottom:-1px;color:#8e8e93}.sbf .ut b{color:#fff;border-color:#0095d3}
.sbf .ut small{display:block;color:#30d158;font-weight:500}
.sbf .lst{background:#1c1c1e;border-radius:6px;padding:2px 5px;flex:1}
.sbf .lr{display:flex;justify-content:space-between;padding:3px 0;border-top:1px solid #2c2c2e;font-size:6.5px}.sbf .lr:first-child{border:0}
.sbf .lr span{color:#8e8e93;font-weight:500}.sbf .dot{display:inline-block;width:4px;height:4px;border-radius:50%;background:#30d158;margin-right:2px;vertical-align:1px}
.sbf .tabs{display:flex;justify-content:center;gap:5px;padding:4px 0 6px;font-size:5.5px;color:#c7c7cc}.sbf .tabs b{color:#0095d3}
.sbf .strip{display:flex;gap:4px;padding:4px 6px;overflow:hidden}.sbf .strip i{flex:0 0 46%;font-style:normal;background:linear-gradient(160deg,#16204a,#0b0f24);border-radius:5px;padding:4px;font-size:5.5px;line-height:1.3;white-space:nowrap;overflow:hidden}
.sbf .strip i.on{outline:1.5px solid #0095d3}.sbf .strip i.rd{flex:0 0 34px;height:34px;border-radius:50%;display:grid;place-items:center;text-align:center;padding:2px;white-space:normal;font-size:5px;line-height:1.15}
.sbf .rows{padding:2px 6px;display:flex;flex-direction:column;gap:2px;font-size:6px}.sbf .rows div{background:#1c1c1e;border-radius:4px;padding:3px 5px;display:flex;justify-content:space-between}.sbf .rows em{font-style:normal;color:#0095d3}
.sbf .save{position:absolute;left:0;right:0;bottom:8px;display:flex;justify-content:center;gap:5px;font-size:6.5px}.sbf .save span{background:rgba(70,70,82,.9);border-radius:99px;padding:3px 8px}.sbf .save b{background:#0a84ff;border-radius:99px;padding:3px 8px}
.sbf.cam{background:repeating-linear-gradient(45deg,#2b2f38 0 6px,#262a32 6px 12px);justify-content:center;align-items:center;text-align:center;padding:8px;color:#c7c7cc;font-weight:600;font-size:7px}
.sbf.cam::before{content:"LIVE SHOT";position:absolute;top:6px;left:6px;font-size:5.5px;letter-spacing:.08em;color:#ff453a}
.sbf.card{justify-content:center;align-items:center;text-align:center;gap:5px;padding:8px;background:#000}
.sbf.card .sbicon{width:30px;height:30px;border-radius:22%;background:url(ICONURL) center/cover}.sbf.card b{font-size:10px}.sbf.card small{font-size:5px;color:#8e8e93;font-weight:500}
.sbf .pill{background:#0a84ff;border-radius:99px;padding:3px 8px;font-size:6.5px}
.sbf .ov{position:absolute;left:8px;right:8px;top:30%;text-align:center;font-size:8px;font-weight:800;line-height:1.2;text-shadow:0 1px 3px rgba(0,0,0,.8)}
.sbf .ov span{background:rgba(0,0,0,.55);border-radius:4px;padding:1px 4px;box-decoration-break:clone;-webkit-box-decoration-break:clone}
.sbf .ov.low{top:auto;bottom:12%}
.sbf .nosig{position:absolute;top:4px;right:6px;font-size:5.5px;color:#fff;opacity:.9}
.sbf .iss{margin:2px 6px;background:#1c1c1e;border-radius:5px;padding:4px 5px;font-size:6px;display:grid;grid-template-columns:auto 1fr;gap:4px}.sbf .iss i{width:9px;height:9px;border-radius:3px;background:#4a3210;color:#ff9f0a;display:grid;place-items:center;font-style:normal;font-weight:800}
.sbf .iss small{display:block;color:#8e8e93;font-weight:500}
/* landing (browser) frames */
.sbf.wide .bar{height:9px;background:#1c1c1e;display:flex;gap:2px;align-items:center;padding:0 4px}.sbf.wide .bar i{width:3px;height:3px;border-radius:50%;background:#48484a}
.sbf.wide .pg{flex:1;display:grid;grid-template-columns:1fr 1.05fr;gap:6px;padding:8px 8px 4px;align-items:center}
.sbf.wide h6{margin:0;font-size:8px;line-height:1.15;font-weight:800}.sbf.wide h6 em{font-style:normal;color:#7fb7ff}
.sbf.wide .chips{display:flex;flex-wrap:wrap;gap:2px;margin-top:4px}.sbf.wide .chips span{background:#2c2c2e;border-radius:99px;padding:1px 3px;font-size:4.6px}.sbf.wide .chips .on{background:#0a84ff}
.sbf.wide .mini{border-radius:6px;background:linear-gradient(170deg,#8bbbe0,#5e8cc0);padding:4px;display:flex;flex-direction:column;gap:2px}
.sbf.wide .mini .clk{font-size:20px}.sbf.wide .mini .inl{padding:0;font-size:4.6px}.sbf.wide .mini .rect{font-size:4.8px}.sbf.wide .mini .rect small{font-size:4px}.sbf.wide .mini .rnd{width:20px;height:20px;font-size:3.8px}.sbf.wide .mini .wrow{padding:0 2px}
.sbf.wide .stabs{display:flex;gap:6px;font-size:5px;color:#8e8e93;margin-top:3px}.sbf.wide .stabs b{color:#fff;border-bottom:1px solid #0a84ff}
.sbf.wide .speed{font-size:4.8px;color:#c7c7cc;margin-top:3px}
.sbf.wide .cta{text-align:center;padding:4px 0 8px}
"""

def lock(inline="Sun 7  JSQ → 33rd 7:16, 7:30", clock="7:05", head="From J Sq: 7:05 AM ↻",
         l1="<b>33rd</b> 7:16, 7:30, 7:50", l2="<b>WTC</b> 7:08, 7:14, 7:20", rnd="JSQ<br>4 min<br>33rd",
         hl=None, extra="", ov=""):
    h = lambda k: ' class="hl"' if hl == k else ""
    return (f'<div class="sbf lockbg">{extra}<div class="inl"><span{h("inl")}>{inline}</span></div><div class="clk">{clock}</div>'
            f'<div class="wrow"><div class="rect"><span{h("rect")} style="display:block"><small>{head}</small>{l1}<br>{l2}</span></div>'
            f'<div class="rnd{' hl' if hl == 'rnd' else ''}">{rnd}</div></div>{ov}</div>')

def ov(text, low=False):
    return f'<div class="ov{" low" if low else ""}"><span>{text}</span></div>'

def zoom(head, l1, l2, o=""):
    return f'<div class="sbf lockbg"><div class="clk" style="font-size:22px;padding-top:12px">7:08</div><div class="zoom"><small>{head}</small>{l1}<br>{l2}</div>{o}</div>'

def trains(o=""):
    rows = [("<i class='dot'></i>7:08 AM", "7:31"), ("7:14 AM", "7:37"), ("7:20 AM", "7:43"), ("7:26 AM", "7:49"), ("7:32 AM", "7:55"), ("7:38 AM", "8:01"), ("7:44 AM", "8:07")]
    lr = "".join(f'<div class="lr"><b>{a}</b><span>{b} AM</span></div>' for a, b in rows)
    return (f'<div class="sbf"><div class="app"><div class="t">From Journal Square<small>Today · Sun, Dec 7</small></div>'
            f'<div class="ut"><span>33rd<small>11 min</small></span><b>WTC<small>3 min</small></b></div><div class="lst">{lr}</div></div>'
            f'<div class="tabs"><span>JSQ</span><b>Trains</b><span>Issues</span><span>Widget</span></div>{o}</div>')

def widget(cards, rows, o="", save=False, shape="Rectangle"):
    tabs = "".join(f"<b>{s}</b>" if s == shape else f"<span>{s}</span>" for s in ("Rectangle", "Round", "Inline"))
    st = "".join(f'<i class="{"on" if on else ""}{" rd" if shape == "Round" else ""}">{c}</i>' for c, on in cards)
    rw = "".join(f"<div><span>{a}</span><em>{b}</em></div>" for a, b in rows)
    sv = '<div class="save"><span>Cancel</span><b>Save</b></div>' if save else ""
    return (f'<div class="sbf"><div class="app"><div class="t">Widget</div>'
            f'<div class="ut" style="grid-template-columns:1fr 1fr 1fr">{tabs.replace("<b>", "<b>").replace("<span>", "<span>")}</div></div>'
            f'<div class="strip">{st}</div><div class="rows">{rw}</div><div style="flex:1"></div>'
            f'<div class="tabs"><span>JSQ</span><span>Trains</span><span>Issues</span><b>Widget</b></div>{sv}{o}</div>')

def issues(o=""):
    return (f'<div class="sbf"><div class="app"><div class="t">Issues</div>'
            f'<div class="ut"><b>Current</b><span>Archive</span></div>'
            f'<div class="iss"><i>!</i><div>Delays on JSQ–33rd<small>Sample issue for the video</small></div></div>'
            f'<div class="iss"><i style="background:#0d3350;color:#0095d3">i</i><div>Elevator out of service<small>Muted kind, shown dimmed</small></div></div></div>'
            f'<div class="tabs"><span>JSQ</span><span>Trains</span><b>Issues</b><span>Widget</span></div>{o}</div>')

def cam(text, o=""):
    return f'<div class="sbf cam">{E(text)}{o}</div>'

def card(title, sub, o=""):
    return (f'<div class="sbf card"><i class="sbicon"></i><b>{title}</b><span class="pill">{sub}</span>'
            f'<small>Unofficial. Not affiliated with PATH or the Port Authority of NY &amp; NJ.</small>{o}</div>')

def web(station="Journal Square", chips_on="J Sq", shape="Rectangle", clock="7:05", l1="<b>33rd</b> 7:16, 7:30, 7:50", l2="<b>WTC</b> 7:08, 7:14, 7:20", head="From J Sq: 7:05 AM ↻", inline="JSQ → 33rd 7:16, 7:30", rnd="JSQ<br>4 min<br>33rd", hl="rect", speed=True, cta=False):
    chips = "".join(f'<span class="{"on" if c == chips_on else ""}">{c}</span>' for c in ["Newark", "Harrison", "J Sq", "Grove", "Exch Pl", "WTC", "Newport", "Hoboken", "Chris St", "9th", "14th", "23rd", "33rd"])
    tabs = "".join(f"<b>{s}</b>" if s == shape else f"<span>{s}</span>" for s in ("Rectangle", "Round", "Inline"))
    h = lambda k: ' class="hl"' if hl == k else ""
    mini = (f'<div class="mini"><div class="inl"><span{h("inl")}>{inline}</span></div><div class="clk">{clock}</div>'
            f'<div class="wrow"><div class="rect"><span{h("rect")} style="display:block"><small>{head}</small>{l1}<br>{l2}</span></div><div class="rnd{' hl' if hl == 'rnd' else ''}">{rnd}</div></div></div>')
    left = (f'<div><h6>Your next PATH train,<br><em>before you unlock.</em></h6><div class="chips">{chips}</div>'
            f'<div class="stabs">{tabs}</div>' + ('<div class="speed">▶ Watch 10 minutes in 10 seconds</div>' if speed else "") + '</div>')
    body = f'<div class="pg">{left}{mini}</div>'
    if cta:
        body += '<div class="cta"><span class="pill" style="font-size:5.5px;background:#0a84ff;border-radius:99px;padding:2px 6px">Join the TestFlight beta</span></div>'
    return f'<div class="sbf wide"><div class="bar"><i></i><i></i><i></i></div>{body}</div>'

def scene(n, t, title, frame, screen, says, text, sound, wide=False, tag="", q=""):
    rows = [("Screen", screen), ("Says (voice)", says), ("On screen", text), ("Sound / motion", sound)]
    dl = "".join(f"<dt>{a}</dt><dd>{b}</dd>" for a, b in rows if b)
    return (f'<div class="scene{" web" if wide else ""}" id="{tag}">{frame}<div><p class="sh">{n} · {title} <time>{t}</time>{ytag(q)}</p><dl>{dl}</dl></div></div>')

QT = {"MK1":"which reel first","MK2":"voice or text","MK8":"which narrator voice","MK3":"how the lock screen is filmed","MK4":"where to film","MK5":"which landing demo","MK6":"sample or real times","MK7":"the issue shot"}
def ytag(q):
    return f' <span class="ytag"><b>{q}</b> {QT[q]}</span>' if q else ""

def board(id_, title, sub, brief, scenes, open_=False):
    return (f'<details class="board" id="{id_}"{" open" if open_ else ""}><summary>{title}<small>{sub}</small></summary>'
            f'<p class="brief">{brief}</p>{"".join(scenes)}</details>')

# ───────────────────────── R1 ─────────────────────────
R1 = board("sb-r1", "R1 · “Don’t unlock” — the hero reel", "Instagram Reel and YouTube Short · 9:16 · 18 seconds · on-screen text carries it, voice optional",
  "One idea: the train is already on your lock screen. Every claim is something the app does today. Times are the JSQ sample the app's previews use.", [
  scene(1, "0:00–0:02", "Hook", cam("Hand lifts the phone on the street outside a station; the screen wakes", ov("POV: you know your PATH train before you unlock")),
        "Live shot, close on the hand. The lock screen wakes as the phone tilts up; the widgets are already there.",
        "<q>Next PATH train? Don't open anything.</q>", "POV: you know your PATH train before you unlock", "One tap sound as the screen wakes; the beat starts on it.", tag="sb-r1-1", q="MK2"),
  scene(2, "0:02–0:05", "It's already there", zoom("From J Sq: 7:05 AM ↻", "<b>33rd</b> 7:16, 7:30, 7:50", "<b>WTC</b> 7:08, 7:14, 7:20", ov("Next trains from the station you're at", True)),
        "Screen recording of the lock screen, slow push in on the Rectangle widget until it fills the width.",
        "<q>It's already on your lock screen: the next trains from the nearest station.</q>", "Next trains from the station you're at", "Push in, 0.6 s ease.", tag="sb-r1-2", q="MK3"),
  scene(3, "0:05–0:08", "Times drop off on their own", zoom("From J Sq: 7:08 AM ↻", "<b>33rd</b> 7:16, 7:30, 7:50", '<b>WTC</b> <span class="drop">7:08</span> 7:14, 7:20', ov("Gone when it leaves. No refresh.", True)),
        "Same push-in. The clock ticks 7:07 → 7:08 and the 7:08 WTC train slides off; the next one moves up. (Sped up: a time-lapse or an edit cut.)",
        "<q>When a train leaves, it drops off. No refreshing.</q>", "Gone when it leaves. No refresh.", "Soft whoosh as the time slides off."),
  scene(4, "0:08–0:11", "Three shapes", lock(hl="rnd", ov=ov("Rectangle · Round · Inline", True)),
        "Pull back to the whole lock screen. Each widget gets a yellow ring in turn: the line above the clock, the rectangle, the circle.",
        "<q>Under the clock, in a circle, or one line above it.</q>", "Rectangle · Round · Inline", "Three ticks, one per ring."),
  scene(5, "0:11–0:14", "Live from PATH", trains(ov("Green dot = live from PATH", True)),
        "Tap the WTC line on the widget; the app opens on that line's list. Hold on the green dot.",
        "<q>The next train or two are live from PATH's own feed. The rest is the schedule.</q>", "Green dot = live from PATH", "Tap sound; the list scrolls a little."),
  scene(6, "0:14–0:18", "End card", card("PathGlance", "Free beta · link in bio"),
        "Icon, name, the call to action and the unofficial line, held for four seconds.",
        "<q>PathGlance. Free beta, link in bio.</q>", "PathGlance · Free beta · link in bio", "Beat resolves."),], open_=True)

# ───────────────────────── R3 ─────────────────────────
R3 = board("sb-r3", "R3 · “Make it yours” — the satisfying-UI reel", "Instagram Reel and YouTube Short · 9:16 · 15 seconds · no voice, music and text only",
  "For people who like setting up their lock screen. Pure screen recording of the Widget tab with Live off (the sample trains), so every preset shows what it was made to show.", [
  scene(1, "0:00–0:02", "Hook", widget([("<b>33rd</b> 7:16, 7:30<br><b>WTC</b> 7:08, 7:14", True), ("<b>33rd</b> 4, 14 min<br><b>WTC</b> 3, 9", False)], [("Font", "Rounded"), ("Time Format", "Clock")], ov("Rate my PATH lock screen", True)),
        "Widget tab, Rectangle page, Default chosen.", "", "Rate my PATH lock screen", "Music starts.", tag="sb-r3-1"),
  scene(2, "0:02–0:06", "Swipe the looks", widget([("<b>33rd</b> 7:16, 7:30<br><b>WTC</b> 7:08, 7:14", False), ("<b>33rd</b> 4, 14 min<br><b>WTC</b> 3, 9", True)], [("Font", "Rounded"), ("Time Format", "Minutes")], ov("Swipe through ready-made looks", True)),
        "Swipe the preset strip three or four cards; each snaps, the dots follow.", "", "Swipe through ready-made looks", "One click per snap, on the beat."),
  scene(3, "0:06–0:09", "Clock times or minutes", widget([("<b>33rd</b> 4 min, 14<br><b>WTC</b> 3 min, 9", True), ("…", False)], [("Time Format", "Minutes"), ("Units", "min")], ov("Clock times or minutes left", True)),
        "Open Time Format and tap Minutes: the preview changes in place (the red-out, green-in swap).", "", "Clock times or minutes left", "Tap sound with each change."),
  scene(4, "0:09–0:11", "The circle", widget([("JSQ<br>4 min<br>33rd", True), ("33rd 4m<br>WTC 7m", False)], [("Line Format", "33rd"), ("Font Size", "Large")], ov("A circle for one line", True), shape="Round"),
        "Tap Round; swipe two round presets.", "", "A circle for one line", "Snap clicks."),
  scene(5, "0:11–0:13", "Save", widget([("<b>33rd</b> 4 min, 14<br><b>WTC</b> 3 min, 9", True), ("…", False)], [("Time Format", "Minutes")], ov("Save. Done.", True), save=True),
        "Cancel and Save slide up; tap Save. Hard cut to the real lock screen showing the new look.", "", "Save. Done.", "A satisfying click on Save."),
  scene(6, "0:13–0:15", "End card", card("PathGlance", "Free beta · link in bio"), "Same end card as R1.", "", "PathGlance · Free beta · link in bio", "Music out."),
])

# ───────────────────────── R5 ─────────────────────────
R5 = board("sb-r5", "R5 · “I built my own PATH app” — the maker's story", "YouTube Short first (also a Reel) · 9:16 · 40 seconds · your face and voice",
  "The one that can carry a comment thread. You on camera outside a station, cut with screen recordings. Ends with a question so people answer with their station.", [
  scene(1, "0:00–0:03", "Hook", cam("You to camera, street level outside a PATH entrance", ov("I got tired of this, so I built an app")),
        "Face to camera, phone in hand.", "<q>Every morning: unlock, open an app, wait, scroll, just to see the next PATH train.</q>", "I got tired of this, so I built an app", "Street sound under the voice.", tag="sb-r5-1", q="MK4"),
  scene(2, "0:03–0:09", "The old way", cam("Fast cuts: thumb unlocking, a spinner, scrolling (no other company's app on screen)", ov("unlock → open → wait → scroll", True)),
        "Four half-second cuts of a generic unlock, a loading spinner and a scroll. Do not show another company's app.", "(voice continues)", "unlock → open → wait → scroll", "Each cut on a beat; it speeds up."),
  scene(3, "0:09–0:16", "Now it's on the lock screen", lock(hl="rect", ov=ov("Now: just look", True)),
        "Screen recording of the lock screen with all three widgets.", "<q>So I put the next trains right on the lock screen, from whichever station I'm closest to.</q>", "Now: just look", "Music lifts here."),
  scene(4, "0:16–0:23", "No signal", lock(extra='<div class="nosig">No Service</div>', ov=ov("No signal? The schedule still shows", True)),
        "Phone on the platform or train with no bars; the widget still lists times. (Live times can't update without signal: say \"the schedule\", not \"live\".)",
        "<q>The schedule is saved on the phone, so it still works underground.</q>", "No signal? The schedule still shows", ""),
  scene(5, "0:23–0:30", "Issues, without the noise", issues(ov("Service issues in one tab. Mute the ones you don't need.", True)),
        "Issues tab. Press and hold to show muting; elevator notices muted. Use the built-in sample issue only if it is labelled as an example on screen, or wait for a real one.",
        "<q>PATH's service issues get their own tab, and you can mute the ones you don't care about.</q>", "Service issues in one tab. Mute the rest.", "", tag="sb-r5-5", q="MK7"),
  scene(6, "0:30–0:35", "No catch", cam("Back to you, walking", ov("No account · No ads · No tracking", True)),
        "Face to camera, walking toward the entrance.", "<q>No account, no ads, nothing tracked. It's free.</q>", "No account · No ads · No tracking", ""),
  scene(7, "0:35–0:40", "End card and question", card("PathGlance", "Free beta · link in bio"),
        "End card; the question stays on screen.", "<q>It's in beta, link in my bio. Which station are you riding from?</q>", "Which station are you riding from? ↓", "Music out."),
])

# ───────────────────────── L2 ─────────────────────────
L2 = board("sb-l2", "L2 · “Try your station” — the landing page demo", "Replaces the still lock screen picture in the hero of /apps/pathglance/ · works with a mouse, a finger and the keyboard",
  "A drawn lock screen that behaves like the real one: pick any of the 13 stations and the widgets show that station's lines; the clock runs; trains drop off. Sample times, said so under it. No video to load.", [
  scene(1, "on load", "Journal Square, running", web(),
        "The hero's left half keeps its title and button. The right half is the drawn lock screen at the visitor's own clock time, for Journal Square, the Rectangle ringed.",
        "", "Under the picture, small: <q>Sample times, not today's schedule.</q>", "The clock ticks each minute; a train slides off when its minute passes.", wide=True, tag="sb-l2-1", q="MK6"),
  scene(2, "tap a station", "Hoboken", web(chips_on="Hoboken", head="From Hoboken: 7:05 AM ↻", l1="<b>33rd</b> 7:11, 7:21, 7:31", l2="<b>WTC</b> 7:09, 7:19, 7:29", inline="HOB → 33rd 7:11, 7:21", rnd="HOB<br>6 min<br>33rd"),
        "The 13 stations as chips, in line order. Tapping one redraws all three widgets with that station's lines, from the README's table (Hoboken: 33rd and WTC; WTC: NWK).",
        "", "", "The old times slide out, the new in (same swap as the app's preview).", wide=True),
  scene(3, "tap a shape", "Round ringed", web(chips_on="Hoboken", shape="Round", hl="rnd", head="From Hoboken: 7:05 AM ↻", l1="<b>33rd</b> 7:11, 7:21, 7:31", l2="<b>WTC</b> 7:09, 7:19, 7:29", inline="HOB → 33rd 7:11, 7:21", rnd="HOB<br>6 min<br>33rd"),
        "Rectangle · Round · Inline tabs move the yellow ring and show one sentence about that shape (where it goes, what it shows).", "", "Round: <q>A circle under the clock for one line.</q>", "Ring moves, 0.25 s.", wide=True),
  scene(4, "tap ▶", "Ten minutes in ten seconds", web(chips_on="Hoboken", clock="7:15", head="From Hoboken: 7:15 AM ↻", l1="<b>33rd</b> 7:21, 7:31, 7:41", l2="<b>WTC</b> 7:19, 7:29, 7:39", inline="HOB → 33rd 7:21, 7:31", rnd="HOB<br>6 min<br>33rd"),
        "The clock runs fast for ten seconds and each train leaves as its minute passes, then the clock returns to now.", "", "<q>Trains drop off as they leave. Nothing to refresh.</q>", "Off under Reduce Motion: the button then shows the before and after side by side.", wide=True),
  scene(5, "scroll on", "Call to action", web(chips_on="Hoboken", speed=False, cta=True, head="From Hoboken: 7:05 AM ↻", l1="<b>33rd</b> 7:11, 7:21, 7:31", l2="<b>WTC</b> 7:09, 7:19, 7:29", inline="HOB → 33rd 7:11, 7:21", rnd="HOB<br>6 min<br>33rd"),
        "Under the demo, the existing Join the TestFlight beta button. On a phone it all stacks: title, demo, stations, button.", "", "", "", wide=True),
])

IDEAS = [
  ("L1", "Living lock screen", "Landing page", "The hero picture becomes a drawn lock screen whose clock runs and whose trains drop off. Nothing to tap.", "Cheapest; always moving; no video weight", "Shows one station only"),
  ("L2", "Try your station", "Landing page", "L1 plus the 13 stations to pick, the three shapes, and a ten-minutes-in-ten-seconds button. Storyboarded below.", "Visitors see their own stop; shows every shape", "Most to build; sample times must be labelled"),
  ("L3", "Reel in a phone", "Landing page", "R1 as a muted looping video in a phone frame, in place of or beside the hero picture.", "Reuses the reel; real footage", "A video to host and keep current; heavier page"),
  ("R1", "Don't unlock", "Reel / Short, 21 s", "The train is already on the lock screen; three shapes; live dot. Animated below.", "Clear, broad, one idea", "Needs a good real lock screen shot"),
  ("R2", "Underground", "Reel / Short, 10 s", "In the tunnel with no signal, the widget still shows the schedule.", "Very relatable for PATH riders", "Filming on a train; must not overclaim live times"),
  ("R3", "Make it yours", "Reel / Short, 17 s", "Swiping presets and saving; the narrator reads the text. Animated below.", "Screen recording only, no filming", "Speaks to lock-screen fans more than commuters"),
  ("R4", "It follows you", "Reel / Short, 20 s", "Ride JSQ → 33rd; at each stop the lock screen has moved to the new station.", "Shows station-following in action", "Needs Always location and filming on a real ride"),
  ("R5", "I built my own PATH app", "Short / Reel, 32 s", "The narrator tells the maker's story as “I”, hands only: the problem, the fix, no catch, which station are you? Animated below.", "Personal; gets comments; good for YouTube", "The longest to film and edit"),
  ("R6", "Is my train late?", "Reel / Short, 12 s", "A late mark and an open issue on the widget, then the Issues tab.", "Strong when there is a real delay", "Needs a real delay on camera, or a sample labelled as one"),
]

def ideas_table():
    tq = {"R1": "MK1", "L2": "MK5"}
    rows = "".join(f'<tr id="sb-idea-{i.lower()}"><td class="id">{i}{ytag(tq.get(i, ""))}</td><td><b>{n}</b>{w}</td><td>{d}</td><td><span class="pc">+</span> {p}<br><span class="pc">−</span> {c}</td></tr>' for i, n, w, d, p, c in IDEAS)
    return f'<table class="ideas"><thead><tr><th></th><th>Idea</th><th>What it is</th><th>For and against</th></tr></thead><tbody>{rows}</tbody></table>'

RULES = """<div class="rec"><b>The rules every reel follows (mine, for you to change)</b><ul style="margin:6px 0 0;padding-left:1.2em">
<li>9:16, 1080 × 1920. Text stays out of the bottom fifth and the right edge, where Instagram and YouTube put their buttons.</li>
<li>The narrator is a common text-to-speech voice, never the owner's (decided Dec 8). Captions on screen for every spoken line: most people watch muted.</li>
<li>Only claims the app makes today: no notifications, home screen widgets or Watch app.</li>
<li>The unofficial line on every end card and in every caption: not affiliated with PATH or the Port Authority. No PATH logo as our branding.</li>
<li>Times are the app's sample trains (Journal Square, 4, 14 and 24 minutes away) unless filmed live.</li>
</ul></div>"""

import re
NAMES = "rd inl clk wrow rect rnd zoom drop hl app t ut lst lr dot tabs strip rows save cam card pill ov low nosig iss wide bar pg chips on mini stabs speed cta scene sh brief board ideas id sel pc web sbicon lockbg".split()
def px_html(h):
    return re.sub(r'class="([^"]*)"', lambda m: 'class="' + " ".join("s-" + c if c in NAMES else c for c in m.group(1).split()) + '"', h)
def px_css(c):
    return re.sub(r"\.(" + "|".join(NAMES) + r")(?![\w-])", r".s-\1", c)

if __name__ == "__main__":
    open(os.path.join(HERE, "sb.css"), "w").write(px_css(CSS).replace("ICONURL", ICON))
    parts = {"ideas": ideas_table(), "rules": RULES, "R1": R1, "R3": R3, "R5": R5, "L2": L2}
    for k, v in parts.items():
        open(os.path.join(HERE, f"part-{k}.html"), "w").write(px_html(v))
    print({k: len(v) for k, v in parts.items()})
