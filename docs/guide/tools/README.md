# User-guide video recorder

Records the tutorial videos in `docs/guide/assets/oroshi-guide/videos/<slug>.<locale>.mp4`
and their posters in `posters/<slug>.<locale>.webp` (see `docs/guide/STYLE.md` §6).
Each tour drives the real app in Chrome with Playwright while an overlay adds a
gliding cursor, click ripples, a spotlight on the current target, numbered captions in
the tour's language, and title/end cards. Every video is recorded once per UI language.

```
tools/
  record.mjs           CLI: sign in once, record tours × locales, encode MP4 + poster
  check.mjs            review helper: specs + contact sheet + full-size frames
  lib/overlay.js       in-page overlay (cursor, ripple, spotlight, captions, cards)
  lib/director.mjs     the API tours are written in (say/click/type/select/…)
  lib/capture.mjs      capture backends: CDP screencast (default) or Playwright video
  lib/encode.mjs       ffmpeg settings (H.264 High, yuv420p, faststart, no audio) + WebP posters
  tours/<slug>.mjs     one tour per video slug in docs/guide/guide.yml
  seeds/recording_data.rb   extra demo data + the recording account
  seeds/recording_reset.rb  undo earlier tour runs; one order sheet waiting for review
```

## 1. Set up a host app with demo data

Any app that mounts the engine works; the reference is **oroshi-moab** (engine at `/app`).

```bash
cd ../oroshi-moab                     # its Gemfile points at ../oroshi
bundle install
bin/rails db:prepare                  # creates the DBs and runs the demo seeds
bin/rails runner ../oroshi/docs/guide/tools/seeds/recording_data.rb
bin/rails runner ../oroshi/docs/guide/tools/seeds/recording_reset.rb
bin/rails server -p 3100
```

`recording_data.rb` is idempotent and date-relative (re-run it on recording day). It adds
priced orders from 14 days ago to 7 days ahead, two order templates, payment adjustment
types and payment receipts, and the **recording account** `guide@example.com` /
`guide-recording-1` (admin, onboarding completed). Use this account, not the
`demo_*@oroshi.local` users: demo accounts show the demo banner in every frame.
Override with `GUIDE_EMAIL`, `GUIDE_USERNAME`, `GUIDE_PASSWORD` (and pass the same
login/password to the recorder).

`recording_reset.rb` **deletes records** (demo data only): run it before every recording
pass. It removes what the tours added and re-creates the order sheets from the host's
`db/seeds/05_order_sheets.rb`, dated today and tomorrow.

`order-sheet-scanning` never uploads or confirms. If the host has order-sheet scanning
switched off, its first screen shows a "not available here" notice; switch scanning on
with a dummy `GEMINI_API_KEY` to record the upload box instead (nothing is sent).

## 2. Record

Requirements: Node ≥ 20, Google Chrome, `ffmpeg` (libx264) and `cwebp`.

```bash
cd docs/guide/tools
npm install
node record.mjs --base-url http://localhost:3100/app --locale all            # every tour, ja + en
node record.mjs --only tour,supplies --locale ja                              # a subset
node check.mjs --every 3 --at 8 supplies.ja                                   # review
```

Options: `--login/--password` (or `GUIDE_LOGIN`/`GUIDE_PASSWORD`), `--sign-in /users/sign_in`,
`--capture cdp|playwright`, `--crf 26`, `--fps 30`, `--keep-raw`, `--headed`.
Uses installed Chrome (`GUIDE_CHANNEL=chromium` to use Playwright's Chromium after
`npx playwright install chromium`). Each run prints duration, size and any console
errors or failed requests the app produced; failures leave `raw/<slug>.<locale>/failure.png`.
Captures are deterministic enough to re-run at will; the order tour adds one sample
order per run (on the day after tomorrow).

**Review every new video** before committing: `node check.mjs` writes a contact sheet
(`tmp/check/<name>.sheet.png`, one frame every N seconds;
`--dir DIR` checks a dry run made with `record.mjs --out DIR`) — look for error pages,
blank frames, the wrong language, captions covering the target, and the demo banner.

## 3. Write a tour

```js
// tours/payments.mjs
export default {
  slug: "payments",                       // must match a video: slug in guide.yml
  start: "/payment_receipts",             // path under --base-url (string or function)
  waitFor: "form",                        // selector that means "screen is ready"
  title: { ja: "入金を記録する", en: "Recording a payment" },
  subtitle: { ja: "…", en: "…" },
  async run(d) {
    const { page } = d;
    await d.say({ ja: "卸先を選びます。", en: "Choose the buyer." }, { target: page.locator("#buyer-list") });
    await d.click(page.locator("#buyer-list a").first());
    await d.type(page.locator('[name$="[total]"]'), "120000");
    await d.select(page.locator("select#buyer"), /築地/);   // value, label, or RegExp on the label
    await d.highlight(page.locator(".card").first(), { mode: "ring" });
    d.poster();                           // optional: use this moment as the poster
  }
};
```

Director API: `say(text, { target, position, hold, step })`, `click(locator, { offset })`,
`type(locator, text)`, `select(locator, option)`, `hover`, `highlight(locator, { mode: "dim"|"ring" })`,
`scrollTo`, `scrollBy`, `press(key)`, `pause(ms)`, `goto(path)`, `settle()`, `poster()`.
Text is a string or `{ ja, en }`. Guidelines:

- Find elements by ids, names (`[name$="[buyer_id]"]`), stable classes or position —
  never by translated text, so one tour serves both languages.
- Wait for real conditions (`locator.waitFor()`, `d.settle()`); only pacing uses pauses.
- Keep videos 20–60 s (overview ≤ 90 s): one idea per caption, ≤ ~45 Japanese characters.
- Records a tour creates must not break the next run or the other locale.

## 4. Re-record after UI changes

Re-seed (`recording_data.rb`, then `recording_reset.rb`), run `record.mjs --only <slugs>`, review with
`check.mjs`, and commit the changed `.mp4`/`.webp` files. If a selector broke, the run
fails with a screenshot of the screen it was on.

## Capture backend (why CDP)

`cdp` (default) streams compositor frames over the DevTools protocol
(`Page.startScreencast`, JPEG q95, with timestamps) and encodes them **once** with
x264, so 12–14 px UI text stays sharp. Playwright's `recordVideo` encodes VP8 at a
fixed low bitrate first; re-encoding that to H.264 visibly blurs small text and costs
more bytes for the same CRF. Settings: H.264 High, yuv420p (TV range), CRF 26,
`-tune animation`, 30 fps, `+faststart`, no audio. Mostly static UI keeps a 40–60 s
1440×900 video around 1–2 MB.

## Known app issues the recorder works around

- Engine JS fetches hard-coded `/oroshi/...` URLs (order form, payments dashboard). When
  the engine is mounted elsewhere the recorder rewrites those requests to the real mount
  and logs `↪ rewrote hard-coded engine path`.
- `tours/creating-orders.mjs` selects the product variation explicitly and types item and
  freight counts when automatic quantity linking does not fill them.
