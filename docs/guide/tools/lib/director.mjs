// Director: the API tours are written against.
//
//   export default {
//     slug: "supplies",
//     async run(d) {
//       await d.goto("/supplies");
//       await d.title({ ja: "原料供給を記録する", en: "Recording supplies" }, { ja: "…", en: "…" });
//       await d.say({ ja: "カレンダーで日付を選びます。", en: "Pick a date on the calendar." });
//       await d.click(d.page.locator(".fc-day-today"));
//       await d.end();
//     }
//   }
//
// Text arguments are either a string or { ja, en }; the run's locale picks one.
// Every pointer action glides the overlay cursor to the target, spotlights it,
// then performs the REAL Playwright action at that point, so the app reacts exactly
// as it would for a user. Pacing constants are tuned for 20–60 s videos.

const clamp = (v, lo, hi) => Math.max(lo, Math.min(hi, v));
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

export const PACE = { afterAction: 650, beforeClick: 260, readPerChar: { ja: 95, en: 42 }, minRead: 1500, typeDelay: 75 };

export class Director {
  constructor(page, { locale, baseUrl, capture, log = () => {} }) {
    Object.assign(this, { page, locale, baseUrl, capture, log });
    this.step = 0;
    this.cursor = { x: 1180, y: 760 };
    this.caption = null;
    this.posterAt = null;
    this.marks = [];
  }

  t(text) {
    if (text == null || typeof text !== "object" || text instanceof RegExp) return text;
    return text[this.locale] ?? text.ja ?? text.en;
  }

  url(path) {
    const u = new URL(this.baseUrl.replace(/\/$/, "") + path);
    u.searchParams.set("locale", this.locale);
    return u.toString();
  }

  // --- overlay plumbing -----------------------------------------------------
  async sync() {
    await this.page.waitForFunction(() => window.__guide, null, { timeout: 15000 });
    await this.page.evaluate((s) => window.__guide.restore(s), { cursor: this.cursor, caption: this.caption });
  }

  async ov(fn, ...args) {
    await this.sync();
    return this.page.evaluate(({ fn, args }) => window.__guide[fn](...args), { fn, args });
  }

  /** Full page load (not recorded as a click), e.g. to start a tour on a screen. */
  async goto(path, { waitFor } = {}) {
    await this.page.goto(this.url(path), { waitUntil: "load" });
    if (waitFor) await this.page.locator(waitFor).first().waitFor({ state: "visible" });
    await this.settle();
    await this.sync();
  }

  /** Wait for network + Turbo frames to go quiet. */
  async settle(timeout = 8000) {
    await this.page.waitForLoadState("networkidle", { timeout }).catch(() => {});
    await this.page.waitForFunction(() => !document.querySelector("turbo-frame[busy], [aria-busy='true']"), null, { timeout })
      .catch(() => {});
  }

  // --- cards & captions -------------------------------------------------------
  async title(title, subtitle, ms = 2400) {
    await this.ov("titleCard", { brand: "OROSHI", title: this.t(title), subtitle: this.t(subtitle) });
    await sleep(ms);
    await this.ov("hideCard");
    await sleep(450);
  }

  async end(title = { ja: "以上です", en: "That's it" }, subtitle = { ja: "詳しくはユーザーガイドをご覧ください", en: "See the user guide for every option" }, ms = 1700) {
    await this.ov("spotlight", null);
    await this.ov("swapCaption", null);
    this.caption = null;
    await this.ov("endCard", { title: this.t(title), subtitle: this.t(subtitle) });
    await sleep(ms);
  }

  /**
   * Show a numbered caption. Options: { target: locator (caption avoids it),
   * step: false (no number), hold: ms (default from text length) }.
   */
  async say(text, { target, step = true, hold, position } = {}) {
    const str = this.t(text);
    if (step) this.step += 1;
    let pos = position || "bottom";
    if (!position && target) {
      const box = await target.boundingBox().catch(() => null);
      const vh = this.page.viewportSize().height;
      if (box && box.y + box.height > vh * 0.72) pos = "top";
    }
    this.caption = { step: step ? this.step : null, text: str, position: pos, lang: this.locale };
    await this.ov("swapCaption", this.caption);
    if (this.posterAt == null && this.capture) this.posterAt = this.capture.now() + 0.9;
    const read = hold ?? Math.max(PACE.minRead, str.length * (PACE.readPerChar[this.locale] || 60));
    await sleep(read);
  }

  /** Mark "now" as the poster frame (default: shortly after the first caption). */
  poster() { if (this.capture) this.posterAt = this.capture.now(); }

  async pause(ms = 800) { await sleep(ms); }

  // --- pointer actions -------------------------------------------------------
  async moveTo(locator, { spotlight = "dim", offset } = {}) {
    await locator.waitFor({ state: "visible", timeout: 15000 });
    await this.ensureInView(locator);
    const box = await locator.boundingBox();
    if (!box) throw new Error(`No bounding box for ${locator}`);
    const x = Math.round(box.x + (offset?.x ?? box.width / 2));
    const y = Math.round(box.y + (offset?.y ?? box.height / 2));
    const dist = Math.hypot(x - this.cursor.x, y - this.cursor.y);
    const ms = Math.round(clamp(380 + dist * 0.55, 450, 1150));
    if (spotlight) await this.ov("spotlight", { x: box.x, y: box.y, width: box.width, height: box.height }, spotlight);
    await this.ov("setCursor", x, y, ms);
    this.cursor = { x, y };
    return { x, y, box };
  }

  async ensureInView(locator) {
    const vp = this.page.viewportSize();
    const box = await locator.boundingBox();
    if (box && box.y >= 70 && box.y + box.height <= vp.height - 20) {
      // In the window but clipped by a scrolling dialog: a click there would hit the backdrop.
      const hit = await locator.evaluate((el) => {
        const r = el.getBoundingClientRect();
        return el.contains(document.elementFromPoint(r.x + r.width / 2, r.y + r.height / 2));
      });
      if (hit) return;
    }
    await locator.evaluate((el) => el.scrollIntoView({ behavior: "smooth", block: "center" }));
    await sleep(700);
  }

  async scrollTo(locator, { block = "center" } = {}) {
    await locator.waitFor({ state: "visible", timeout: 15000 });
    await locator.evaluate((el, block) => el.scrollIntoView({ behavior: "smooth", block }), block);
    await sleep(900);
  }

  async scrollBy(dy) {
    await this.page.evaluate((dy) => window.scrollBy({ top: dy, behavior: "smooth" }), dy);
    await sleep(900);
  }

  async hover(locator, { hold = 900, spotlight = "ring" } = {}) {
    await this.moveTo(locator, { spotlight });
    await this.page.mouse.move(this.cursor.x, this.cursor.y);
    await sleep(hold);
    await this.ov("spotlight", null);
  }

  /** Spotlight an area without clicking (e.g. "these are today's figures"). */
  async highlight(locator, { hold = 1400, mode = "dim", cursor = true } = {}) {
    await locator.waitFor({ state: "visible", timeout: 15000 });
    await this.ensureInView(locator);
    const box = await locator.boundingBox();
    await this.ov("spotlight", { x: box.x, y: box.y, width: box.width, height: box.height }, mode);
    if (cursor) {
      const x = Math.round(box.x + Math.min(box.width - 10, Math.max(20, box.width * 0.85)));
      const y = Math.round(box.y + Math.min(box.height - 8, 24));
      const dist = Math.hypot(x - this.cursor.x, y - this.cursor.y);
      await this.ov("setCursor", x, y, Math.round(clamp(380 + dist * 0.5, 450, 1000)));
      this.cursor = { x, y };
    }
    await sleep(hold);
    await this.ov("spotlight", null);
  }

  async click(locator, { spotlight = "dim", wait = true, offset, after = PACE.afterAction } = {}) {
    const { x, y } = await this.moveTo(locator, { spotlight, offset });
    await sleep(PACE.beforeClick);
    await this.ov("ripple", x, y);
    await this.ov("spotlight", null); // fade out as we click, so it never lingers over the next screen
    await this.page.mouse.click(x, y);
    await sleep(180);
    if (wait) await this.settle();
    await this.sync().catch(() => {});
    await sleep(after);
  }

  async type(locator, text, { clear = true, delay = PACE.typeDelay, after = 400 } = {}) {
    await this.click(locator, { wait: false, after: 150 });
    if (clear) await locator.fill("");
    await this.ov("spotlight", null);
    await this.page.keyboard.type(String(this.t(text)), { delay });
    await sleep(after);
  }

  /** Native <select>: show the click, then pick the option (by label or value). */
  async select(locator, option, { after = 500 } = {}) {
    await this.click(locator, { wait: false, after: 200 });
    // A string matches an option's value or its label; a RegExp matches the label text
    let opt = this.t(option);
    if (opt instanceof RegExp) {
      const value = await locator.evaluate((sel, src) => {
        const re = new RegExp(src.source, src.flags);
        return [...sel.options].find((o) => !o.disabled && re.test(o.textContent.trim()))?.value;
      }, { source: opt.source, flags: opt.flags });
      if (value == null) throw new Error(`No option matching ${opt} in ${locator}`);
      opt = value;
    }
    await locator.selectOption(opt);
    await this.settle(4000);
    await sleep(after);
  }

  async press(key, { after = 400 } = {}) { await this.page.keyboard.press(key); await sleep(after); }
}
