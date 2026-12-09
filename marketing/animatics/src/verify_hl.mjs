// node verify_hl.mjs <reel-html>: every 0.1 s, how many subtitle chunks are up and how many words are lit.
import { spawn } from "node:child_process";
import { setTimeout as wait } from "node:timers/promises";
const [file] = process.argv.slice(2);
const port = 9300 + Math.floor(Math.random() * 500);
const chrome = spawn("/Applications/Google Chrome.app/Contents/MacOS/Google Chrome", ["--headless=new", `--remote-debugging-port=${port}`, "--disable-gpu",
  `--user-data-dir=/private/tmp/claude-501/s/808945957843/scratchpad/marketing/.vprof${port}`, "--window-size=1080,1920", "about:blank"], { stdio: "ignore" });
let targets; for (let i = 0; i < 50; i++) { try { targets = await (await fetch(`http://127.0.0.1:${port}/json`)).json(); break; } catch { await wait(200); } }
const ws = new WebSocket(targets.find(t => t.type === "page").webSocketDebuggerUrl); await new Promise(r => ws.addEventListener("open", r));
let id = 0; const pend = new Map(); ws.addEventListener("message", e => { const m = JSON.parse(e.data); if (m.id && pend.has(m.id)) { pend.get(m.id)(m); pend.delete(m.id); } });
const send = (method, params = {}) => new Promise(r => { const i = ++id; pend.set(i, r); ws.send(JSON.stringify({ id: i, method, params })); });
await send("Page.enable"); await send("Page.navigate", { url: "file://" + file }); await wait(1500);
const T = (await send("Runtime.evaluate", { expression: "window.DUR", returnByValue: true })).result.result.value;
const bad = []; let n = 0, lit1 = 0;
for (let t = 0; t < T - 0.001; t += 0.1) {
  await send("Runtime.evaluate", { expression: `seek(${t.toFixed(2)})`, awaitPromise: true });
  const r = (await send("Runtime.evaluate", { returnByValue: true, expression: `(() => {
    const L = document.querySelector('.ax-L.ax-on'); const out = [];
    L.querySelectorAll('.ax-sc').forEach(sc => { const o = +getComputedStyle(sc).opacity; if (o > 0.5) {
      const lit = [...sc.querySelectorAll('span')].filter(s => { const c = getComputedStyle(s).backgroundColor; const m = c.match(/[\\d.]+/g); return m && +m[0] > 200 && (m.length < 4 || +m[3] > 0.5); }).map(s => s.textContent);
      out.push({ text: sc.textContent, lit }); } });
    return out; })()` })).result.result.value;
  n++;
  if (r.length > 1 || (r.length === 1 && r[0].lit.length !== 1)) bad.push({ t: +t.toFixed(2), r });
  else if (r.length === 1) lit1++;
}
console.log(JSON.stringify({ samples: n, withSubtitle: lit1 + bad.length, exactlyOne: lit1, violations: bad.slice(0, 12), count: bad.length }));
ws.close(); chrome.kill(); process.exit(0);
