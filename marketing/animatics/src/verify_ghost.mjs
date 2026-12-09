// node verify_ghost.mjs <reel-html>: every 1/30 s, looks for two looks drawn over each other:
// two visible widget renders whose visible areas overlap, or a half-transparent image over another.
import { spawn } from "node:child_process";
import { setTimeout as wait } from "node:timers/promises";
const [file] = process.argv.slice(2);
const port = 9300 + Math.floor(Math.random() * 500);
const chrome = spawn("/Applications/Google Chrome.app/Contents/MacOS/Google Chrome", ["--headless=new", `--remote-debugging-port=${port}`, "--disable-gpu",
  `--user-data-dir=/private/tmp/claude-501/s/808945957843/scratchpad/marketing/.gprof${port}`, "--window-size=1080,1920", "about:blank"], { stdio: "ignore" });
let targets; for (let i = 0; i < 50; i++) { try { targets = await (await fetch(`http://127.0.0.1:${port}/json`)).json(); break; } catch { await wait(200); } }
const ws = new WebSocket(targets.find(t => t.type === "page").webSocketDebuggerUrl); await new Promise(r => ws.addEventListener("open", r));
let id = 0; const pend = new Map(); ws.addEventListener("message", e => { const m = JSON.parse(e.data); if (m.id && pend.has(m.id)) { pend.get(m.id)(m); pend.delete(m.id); } });
const send = (method, params = {}) => new Promise(r => { const i = ++id; pend.set(i, r); ws.send(JSON.stringify({ id: i, method, params })); });
await send("Page.enable"); await send("Page.navigate", { url: "file://" + file }); await wait(1500);
await send("Runtime.evaluate", { expression: `window.ghosts = function () {
  const L = document.querySelector('.ax-L.ax-on'), out = [];
  const vis = [...L.querySelectorAll('img')].filter(el => !el.closest('.ax-blurw') && el.checkVisibility({ visibilityProperty: true, opacityProperty: true })).map(el => {
    let op = 1; for (let e = el; e && e !== L; e = e.parentElement) op *= +getComputedStyle(e).opacity;
    let r = el.getBoundingClientRect(); let x0 = Math.max(r.left, 0), y0 = Math.max(r.top, 0), x1 = Math.min(r.right, 1080), y1 = Math.min(r.bottom, 1920);
    for (let e = el.parentElement; e && e !== L; e = e.parentElement) { const s = getComputedStyle(e); if (s.overflow === 'hidden') { const c = e.getBoundingClientRect(); x0 = Math.max(x0, c.left); y0 = Math.max(y0, c.top); x1 = Math.min(x1, c.right); y1 = Math.min(y1, c.bottom); } }
    return { src: el.getAttribute('src').replace('real/', ''), w: el.classList.contains('ax-wimg'), op, x0, y0, x1, y1 };
  }).filter(v => v.op > 0.02 && v.x1 > v.x0 && v.y1 > v.y0);
  for (let i = 0; i < vis.length; i++) for (let j = i + 1; j < vis.length; j++) {
    const a = vis[i], b = vis[j]; const ox = Math.min(a.x1, b.x1) - Math.max(a.x0, b.x0), oy = Math.min(a.y1, b.y1) - Math.max(a.y0, b.y0);
    if (ox > 4 && oy > 4 && ((a.w && b.w) || a.op < 0.95 || b.op < 0.95)) out.push(a.src + ' x ' + b.src + ' (' + a.op.toFixed(2) + '/' + b.op.toFixed(2) + ')');
  }
  return out; }` });
const T = (await send("Runtime.evaluate", { expression: "window.DUR", returnByValue: true })).result.result.value;
const bad = []; let n = 0;
for (let k = 0; k / 30 < T - 0.001; k++) {
  const t = k / 30;
  await send("Runtime.evaluate", { expression: `seek(${t.toFixed(4)})`, awaitPromise: true });
  const g = (await send("Runtime.evaluate", { expression: "ghosts()", returnByValue: true })).result.result.value;
  n++; if (g.length) bad.push({ t: +t.toFixed(3), g });
}
console.log(JSON.stringify({ frames: n, ghostFrames: bad.length, first: bad.slice(0, 8) }));
ws.close(); chrome.kill(); process.exit(0);
