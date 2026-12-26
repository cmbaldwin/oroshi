#!/usr/bin/env node
// Review helper: for each video, print its specs and write a contact sheet
// (one frame every N seconds, tiled) plus full-size frames at chosen times.
//   node check.mjs [--every 3] [--at 4,12] [--dir ASSETS] [slug.locale ...]   (--dir = record.mjs --out)
import { execFileSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { probe } from "./lib/encode.mjs";

const here = path.dirname(fileURLToPath(import.meta.url));
const argv = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(`--${n}`); return i >= 0 ? argv.splice(i, 2)[1] : d; };
const every = +opt("every", 3);
const at = opt("at", "")?.split(",").filter(Boolean).map(Number);
const videos = path.join(path.resolve(opt("dir", path.join(here, "../assets/oroshi-guide"))), "videos");
const names = argv.length ? argv : fs.readdirSync(videos).filter((f) => f.endsWith(".mp4")).map((f) => f.replace(/\.mp4$/, ""));
const out = path.join(here, "tmp", "check");
fs.mkdirSync(out, { recursive: true });
const ff = (args) => execFileSync("ffmpeg", ["-hide_banner", "-loglevel", "error", "-y", ...args]);
for (const name of names) {
  const mp4 = path.join(videos, `${name}.mp4`);
  if (!fs.existsSync(mp4)) { console.warn(`missing ${mp4}`); continue; }
  const info = probe(mp4);
  const n = Math.ceil(info.duration / every);
  const cols = 4, rows = Math.ceil(n / cols);
  ff(["-i", mp4, "-vf", `fps=1/${every},scale=480:-1,drawbox=c=white@0:t=0,tile=${cols}x${rows}:padding=6:color=white`, "-frames:v", "1", path.join(out, `${name}.sheet.png`)]);
  for (const t of at) ff(["-ss", String(t), "-i", mp4, "-frames:v", "1", path.join(out, `${name}.t${t}.png`)]);
  console.log(name, JSON.stringify(info), "→", path.join(out, `${name}.sheet.png`));
}
