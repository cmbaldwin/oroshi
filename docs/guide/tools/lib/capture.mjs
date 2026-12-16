// Screen capture backends.
//
//  cdp (default)  Chrome DevTools Page.startScreencast: lossless-ish JPEG frames with
//                 compositor timestamps, written to raw/<run>/frames and turned into a
//                 constant-frame-rate H.264 by ffmpeg (concat demuxer + per-frame durations).
//                 Text stays crisp because we encode once, from near-lossless frames.
//  playwright     Playwright's built-in recordVideo (VP8 WebM, ~1 Mbit/s) re-encoded to
//                 H.264. Kept for comparison: small UI text comes out visibly softer
//                 because the frames are compressed twice.
import fs from "node:fs";
import path from "node:path";

export class CdpCapture {
  constructor(page, dir, { quality = 95, width = 1440, height = 900 } = {}) {
    Object.assign(this, { page, dir, quality, width, height });
    this.frames = []; // { file, ts }
    this.pending = [];
  }

  async start() {
    fs.mkdirSync(this.dir, { recursive: true });
    this.client = await this.page.context().newCDPSession(this.page);
    this.client.on("Page.screencastFrame", ({ data, metadata, sessionId }) => {
      const file = path.join(this.dir, `f${String(this.frames.length).padStart(5, "0")}.jpg`);
      this.frames.push({ file, ts: metadata.timestamp });
      this.pending.push(fs.promises.writeFile(file, Buffer.from(data, "base64")));
      this.client.send("Page.screencastFrameAck", { sessionId }).catch(() => {});
    });
    await this.client.send("Page.startScreencast", {
      format: "jpeg", quality: this.quality, maxWidth: this.width, maxHeight: this.height, everyNthFrame: 1
    });
    this.t0 = Date.now() / 1000;
    // Force a first frame even if nothing animates yet
    await this.page.evaluate(() => document.documentElement.style.setProperty("--guide-tick", Date.now()));
  }

  /** Seconds since start (wall clock, same base as frame timestamps). */
  now() { return Date.now() / 1000 - this.t0; }

  async stop() {
    this.t1 = Date.now() / 1000;
    await this.client.send("Page.stopScreencast").catch(() => {});
    await Promise.all(this.pending);
    await this.client.detach().catch(() => {});
    return this.writeConcat();
  }

  // ffconcat list: every frame lasts until the next one; the last until stop().
  writeConcat() {
    const list = path.join(this.dir, "frames.ffconcat");
    const lines = ["ffconcat version 1.0"];
    const first = this.frames[0]?.ts ?? this.t0;
    this.offset = first - this.t0; // capture-clock time of frame 0
    this.frames.forEach((f, i) => {
      const next = this.frames[i + 1]?.ts ?? this.t1;
      lines.push(`file '${path.basename(f.file)}'`, `duration ${Math.max(next - f.ts, 0.001).toFixed(4)}`);
    });
    if (this.frames.length) lines.push(`file '${path.basename(this.frames.at(-1).file)}'`);
    fs.writeFileSync(list, lines.join("\n") + "\n");
    return { kind: "cdp", list, frames: this.frames.length, duration: this.t1 - first };
  }

  /** Raw frame shown at capture time t (seconds since start). */
  frameAt(t) {
    const target = this.t0 + t;
    let best = this.frames[0];
    for (const f of this.frames) { if (f.ts <= target) best = f; else break; }
    return best?.file;
  }
}

export class PlaywrightCapture {
  // recordVideo must be set when the context is created; see contextOptions().
  static contextOptions(dir, size) { return { recordVideo: { dir, size } }; }

  constructor(page) { this.page = page; }
  async start() { this.t0 = Date.now() / 1000; this.offset = (this.t0 - this.page.__createdAt) || 0; }
  now() { return Date.now() / 1000 - this.t0; }
  async stop() {
    this.t1 = Date.now() / 1000;
    const video = this.page.video();
    await this.page.context().close();
    return { kind: "playwright", file: await video.path(), trimStart: this.offset, duration: this.t1 - this.t0 };
  }
}
