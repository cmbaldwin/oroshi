#!/usr/bin/env node
// Records the user-guide tutorial videos.
//
//   node record.mjs --base-url http://localhost:3100/app --locale all --only tour,supplies
//
// Options
//   --base-url URL     where the Oroshi engine is mounted (default http://localhost:3100/app)
//   --sign-in PATH     Devise sign-in path on the same host (default /users/sign_in)
//   --login / --password   recording account (env GUIDE_LOGIN / GUIDE_PASSWORD;
//                      defaults match seeds/recording_data.rb)
//   --locale ja|en|all (default all)      --only slug,slug (default: every tour)
//   --capture cdp|playwright (default cdp; see lib/capture.mjs)
//   --crf N --fps N    encoder settings (default 26 / 30)
//   --out DIR          assets dir (default ../assets/oroshi-guide)
//   --keep-raw         keep raw frames in raw/ (re-encode later with transcode.mjs)
//   --headed           show the browser while recording
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { chromium } from "playwright";
import { Director } from "./lib/director.mjs";
import { CdpCapture, PlaywrightCapture } from "./lib/capture.mjs";
import { encode, poster, probe } from "./lib/encode.mjs";

const here = path.dirname(fileURLToPath(import.meta.url));
const argv = process.argv.slice(2);
const opt = (name, def) => { const i = argv.indexOf(`--${name}`); return i >= 0 ? argv[i + 1] : def; };
const flag = (name) => argv.includes(`--${name}`);

const baseUrl = opt("base-url", "http://localhost:3100/app").replace(/\/$/, "");
const origin = new URL(baseUrl).origin;
const mountPath = new URL(baseUrl).pathname;
const signIn = opt("sign-in", "/users/sign_in");
const login = opt("login", process.env.GUIDE_LOGIN || "guide@example.com");
const password = opt("password", process.env.GUIDE_PASSWORD || "guide-recording-1");
const locales = (opt("locale", "all") === "all" ? "ja,en" : opt("locale")).split(",");
const only = opt("only", "")?.split(",").filter(Boolean);
const captureKind = opt("capture", "cdp");
const outDir = path.resolve(here, opt("out", "../assets/oroshi-guide"));
const rawRoot = path.join(here, "raw");
const authFile = path.join(here, ".auth", "state.json");
const VIEWPORT = { width: 1440, height: 900 };
const encodeOpts = { crf: +opt("crf", 26), fps: +opt("fps", 30) };
const overlay = fs.readFileSync(path.join(here, "lib/overlay.js"), "utf8");

const tourFiles = fs.readdirSync(path.join(here, "tours")).filter((f) => f.endsWith(".mjs")).sort();
const tours = [];
for (const f of tourFiles) {
  const t = (await import(path.join(here, "tours", f))).default;
  if (!only.length || only.includes(t.slug)) tours.push(t);
}
if (!tours.length) { console.error(`No tours match --only ${only.join(",")}`); process.exit(1); }

const browser = await chromium.launch({ channel: process.env.GUIDE_CHANNEL || "chrome", headless: !flag("headed") });

// Some engine JS fetches hard-coded "/oroshi/..." URLs. When the engine is mounted
// elsewhere (oroshi-moab uses /app) those 404, so send them to the real mount.
async function routeMount(ctx) {
  if (mountPath === "/oroshi") return;
  await ctx.route(new RegExp(`^${origin.replace(/[.]/g, "\\.")}/oroshi/`), (route) => {
    const url = route.request().url().replace(`${origin}/oroshi/`, `${origin}${mountPath}/`);
    console.warn(`  ↪ rewrote hard-coded engine path → ${url}`);
    return route.continue({ url });
  });
}

async function signInOnce() {
  const ctx = await browser.newContext({ viewport: VIEWPORT });
  const page = await ctx.newPage();
  await page.goto(`${origin}${signIn}?locale=ja`);
  await page.locator("#user_login, #user_email").first().fill(login);
  await page.locator("#user_password").fill(password);
  await Promise.all([page.waitForLoadState("load"), page.locator("form [type=submit]").first().click()]);
  await page.goto(baseUrl);
  if (page.url().includes(signIn)) throw new Error(`Sign-in failed for ${login} (still on ${page.url()}). See README "Recording account".`);
  fs.mkdirSync(path.dirname(authFile), { recursive: true });
  await ctx.storageState({ path: authFile });
  await ctx.close();
}

async function recordOne(tour, locale) {
  const name = `${tour.slug}.${locale}`;
  const rawDir = path.join(rawRoot, name);
  fs.rmSync(rawDir, { recursive: true, force: true });
  fs.mkdirSync(rawDir, { recursive: true });
  const ctx = await browser.newContext({
    viewport: VIEWPORT, deviceScaleFactor: 1, storageState: authFile,
    locale: locale === "ja" ? "ja-JP" : "en-US", timezoneId: "Asia/Tokyo",
    ...(captureKind === "playwright" ? PlaywrightCapture.contextOptions(rawDir, VIEWPORT) : {})
  });
  await routeMount(ctx);
  await ctx.addInitScript(overlay);
  const page = await ctx.newPage();
  page.__createdAt = Date.now() / 1000;
  const problems = [];
  page.on("console", (m) => { if (m.type() === "error") problems.push(`console: ${m.text()} @ ${page.url()}`); });
  page.on("pageerror", (e) => problems.push(`pageerror: ${e.message} @ ${page.url()}`));
  page.on("response", (r) => { if (r.status() >= 400) problems.push(`HTTP ${r.status()} ${r.request().method()} ${r.url()}`); });
  page.on("dialog", (dlg) => dlg.accept()); // confirm() prompts in tours

  const capture = captureKind === "playwright" ? new PlaywrightCapture(page) : new CdpCapture(page, rawDir, VIEWPORT);
  const d = new Director(page, { locale, baseUrl, capture });
  const started = Date.now();
  let result;
  try {
    // Load the first screen, cover it with the title card, then start capturing so
    // the video opens on a finished title card (no blank or half-loaded frames).
    await d.goto((typeof tour.start === "function" ? tour.start() : tour.start) || "/", { waitFor: tour.waitFor });
    if (tour.prepare) await tour.prepare(d);
    await d.ov("titleCard", { brand: "OROSHI", title: d.t(tour.title), subtitle: d.t(tour.subtitle) });
    await d.pause(900);
    await capture.start();
    await d.pause(tour.titleMs || 2300);
    await d.ov("hideCard");
    await d.pause(500);
    await tour.run(d);
    await d.end(tour.endTitle, tour.endSubtitle);
    result = await capture.stop();
  } catch (e) {
    await page.screenshot({ path: path.join(rawDir, "failure.png") }).catch(() => {});
    console.error(`✗ ${name}: ${e.message}\n  screenshot: ${path.join(rawDir, "failure.png")}`);
    if (problems.length) console.error("  " + problems.slice(-8).join("\n  "));
    await ctx.close().catch(() => {});
    return { name, ok: false, error: e.message, problems };
  }
  if (captureKind !== "playwright") await ctx.close();

  const mp4 = path.join(outDir, "videos", `${name}.mp4`);
  const webp = path.join(outDir, "posters", `${name}.webp`);
  encode(result, mp4, encodeOpts);
  const posterAt = d.posterAt ?? 3.5;
  if (result.kind === "cdp") poster({ image: capture.frameAt(posterAt) }, webp);
  else poster({ video: mp4, t: posterAt }, webp);
  fs.writeFileSync(path.join(rawDir, "meta.json"), JSON.stringify({ name, posterAt, result, problems }, null, 2));
  if (result.kind === "cdp" && !flag("keep-raw")) {
    for (const f of fs.readdirSync(rawDir)) if (f.endsWith(".jpg") && f !== path.basename(capture.frameAt(posterAt))) fs.rmSync(path.join(rawDir, f));
  }
  const info = probe(mp4);
  const posterKB = Math.round(fs.statSync(webp).size / 1024);
  console.log(`✓ ${name}: ${info.duration}s ${info.sizeMB} MB ${info.width}x${info.height} (${info.codec}), poster ${posterKB} KB ` +
              `[${((Date.now() - started) / 1000).toFixed(0)}s]`);
  if (problems.length) console.warn(`  ${problems.length} page problem(s):\n  ` + [...new Set(problems)].slice(0, 12).join("\n  "));
  return { name, ok: true, ...info, posterKB, problems: [...new Set(problems)] };
}

await signInOnce();
const results = [];
for (const tour of tours) for (const locale of locales) results.push(await recordOne(tour, locale));
await browser.close();
fs.mkdirSync(rawRoot, { recursive: true });
fs.writeFileSync(path.join(rawRoot, "last-run.json"), JSON.stringify(results, null, 2));
const ok = results.filter((r) => r.ok);
if (ok.length) {
  const avg = ok.reduce((s, r) => s + r.sizeMB, 0) / ok.length;
  console.log(`\n${ok.length}/${results.length} videos, average ${avg.toFixed(2)} MB → ${outDir}`);
}
process.exit(results.every((r) => r.ok) ? 0 : 1);
