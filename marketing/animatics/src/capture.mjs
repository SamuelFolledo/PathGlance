// node capture.mjs <reel-html> <outdir> <fps> [t1,t2,...]
// Opens the page in headless Chrome at 1080x1920, seeks the player to each time and saves PNGs.
import { spawn } from "node:child_process";
import { mkdirSync, writeFileSync } from "node:fs";
import { setTimeout as wait } from "node:timers/promises";

const [file, outdir, fpsArg, list] = process.argv.slice(2);
mkdirSync(outdir, { recursive: true });
const port = 9300 + Math.floor(Math.random() * 500);
const chrome = spawn("/Applications/Google Chrome.app/Contents/MacOS/Google Chrome", [
  "--headless=new", `--remote-debugging-port=${port}`, "--disable-gpu", "--hide-scrollbars", "--mute-audio",
  `--user-data-dir=${outdir}/.prof`, "--window-size=1080,1920", "about:blank"], { stdio: "ignore" });

let targets;
for (let i = 0; i < 50; i++) { try { targets = await (await fetch(`http://127.0.0.1:${port}/json`)).json(); break; } catch { await wait(200); } }
const page = targets.find(t => t.type === "page");
const ws = new WebSocket(page.webSocketDebuggerUrl);
await new Promise(r => ws.addEventListener("open", r));
let id = 0; const pending = new Map();
ws.addEventListener("message", e => { const m = JSON.parse(e.data); if (m.id && pending.has(m.id)) { pending.get(m.id)(m); pending.delete(m.id); } });
const send = (method, params = {}) => new Promise(r => { const i = ++id; pending.set(i, r); ws.send(JSON.stringify({ id: i, method, params })); });

await send("Emulation.setDeviceMetricsOverride", { width: 1080, height: 1920, deviceScaleFactor: 1, mobile: false });
await send("Page.enable");
await send("Page.navigate", { url: "file://" + file });
await wait(1500);
const dur = (await send("Runtime.evaluate", { expression: "window.DUR", returnByValue: true })).result.result.value;
const fps = +fpsArg;
const times = list ? list.split(",").map(Number) : Array.from({ length: Math.round(dur * fps) }, (_, i) => i / fps);
let n = 0;
for (const t of times) {
  await send("Runtime.evaluate", { expression: `seek(${t})`, awaitPromise: true });
  const shot = await send("Page.captureScreenshot", { format: "png", clip: { x: 0, y: 0, width: 1080, height: 1920, scale: 1 } });
  writeFileSync(`${outdir}/f${String(n++).padStart(5, "0")}.png`, Buffer.from(shot.result.data, "base64"));
}
console.log(JSON.stringify({ dur, frames: n }));
ws.close(); chrome.kill();
process.exit(0);
