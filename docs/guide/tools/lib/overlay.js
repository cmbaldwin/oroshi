// Recording overlay, injected into every page with page.addInitScript().
//
// Draws the tutorial chrome on top of the real app: an animated cursor, click
// ripples, a spotlight on the current target, a lower-third caption and the
// title/end cards. Everything lives in ONE element attached to <html> (not
// <body>), so Turbo Drive body swaps do not remove it, and that element is a
// manual popover so it sits in the browser's top layer — above Bootstrap
// modals and native <dialog>s. raise() re-shows it after a dialog opens.
// The Node side (lib/director.mjs) drives it through window.__guide.
(() => {
  if (window.__guide) return;

  // Mirrors app/assets/stylesheets/oroshi/theme/_palette.scss (the roles in _tokens.scss).
  const PALETTE = {
    ink: "#0f172a", inkSoft: "#334155", border: "#cbd5e1", accent: "#2563eb",
    accentBorder: "#93c5fd", aqua: "#8fd5da", success: "#059669"
  };
  const EASE = "cubic-bezier(.65,0,.35,1)";
  const FONT = '"Hiragino Sans", "Hiragino Kaku Gothic ProN", "Noto Sans JP", system-ui, sans-serif';

  const CSS = `
  #guide-overlay{position:fixed;inset:0;width:100vw;height:100vh;max-width:none;max-height:none;margin:0;padding:0;border:0;
    background:transparent;overflow:visible;pointer-events:none;z-index:2147483647;font-family:${FONT};color:#fff;}
  #guide-overlay::backdrop{display:none}
  #guide-overlay *{box-sizing:border-box}
  .g-cursor{position:absolute;left:0;top:0;width:34px;height:34px;transform:translate(-200px,-200px);
    transition-property:transform;transition-timing-function:${EASE};will-change:transform;z-index:5;
    filter:drop-shadow(0 3px 5px rgba(0,0,0,.35))}
  .g-cursor svg{width:34px;height:34px;display:block;transition:transform .12s ease}
  .g-cursor.down svg{transform:scale(.86)}
  .g-ripple{position:absolute;width:18px;height:18px;margin:-9px 0 0 -9px;border-radius:50%;
    border:3px solid ${PALETTE.accent};background:rgba(37,99,235,.22);animation:g-ripple .65s ease-out forwards;z-index:4}
  @keyframes g-ripple{from{transform:scale(.4);opacity:1}to{transform:scale(3.4);opacity:0}}
  .g-spot{position:absolute;border-radius:12px;opacity:0;z-index:2;
    box-shadow:0 0 0 3px rgba(37,99,235,.95),0 0 22px 6px rgba(37,99,235,.4),0 0 0 200vmax rgba(15,23,42,.34);
    transition:left .45s ${EASE},top .45s ${EASE},width .45s ${EASE},height .45s ${EASE},opacity .35s ease}
  .g-spot.on{opacity:1}
  .g-spot.ring{box-shadow:0 0 0 3px rgba(37,99,235,.95),0 0 22px 6px rgba(37,99,235,.4)}
  .g-cap{position:absolute;left:0;right:0;margin:0 auto;width:fit-content;bottom:40px;transform:translateY(12px);opacity:0;z-index:3;
    display:flex;align-items:center;gap:16px;max-width:min(1100px,86vw);padding:16px 28px 16px 16px;border-radius:18px;
    background:rgba(15,23,42,.94);box-shadow:0 12px 32px rgba(0,0,0,.28);border:1px solid rgba(203,213,225,.25);
    transition:opacity .35s ease,transform .35s ${EASE},top .35s ${EASE},bottom .35s ${EASE}}
  .g-cap.on{opacity:1;transform:none}
  .g-cap.top{bottom:auto;top:14px}
  .g-chip{flex:none;min-width:44px;height:44px;padding:0 10px;border-radius:12px;background:${PALETTE.accent};
    color:#fff;font-weight:800;font-size:22px;display:flex;align-items:center;justify-content:center;letter-spacing:.02em}
  .g-text{font-size:26px;line-height:1.38;font-weight:600;letter-spacing:.01em;text-wrap:balance;word-break:auto-phrase}
  .g-card{position:absolute;inset:0;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:18px;
    background:radial-gradient(1200px 700px at 30% 20%, ${PALETTE.inkSoft} 0%, ${PALETTE.ink} 62%, #0b1120 100%);
    opacity:0;transition:opacity .45s ease;z-index:10;text-align:center}
  .g-card.on{opacity:1}
  .g-brand{display:flex;align-items:center;gap:14px;font-size:30px;font-weight:800;letter-spacing:.32em;color:${PALETTE.border}}
  .g-mark{width:58px;height:58px;border-radius:14px;background:${PALETTE.accent};color:#fff;display:flex;align-items:center;
    justify-content:center;font-size:34px;font-weight:900;letter-spacing:0;box-shadow:0 8px 24px rgba(37,99,235,.35)}
  .g-title{font-size:64px;font-weight:800;line-height:1.2;max-width:80vw;color:#fff}
  .g-sub{font-size:28px;font-weight:500;color:#e2e8f0;max-width:72vw;line-height:1.5}
  .g-bar{width:0;height:6px;border-radius:3px;background:linear-gradient(90deg,${PALETTE.aqua},${PALETTE.accentBorder},${PALETTE.accent});
    transition:width 1.4s ${EASE} .2s}
  .g-card.on .g-bar{width:min(520px,40vw)}
  .g-card .g-in{opacity:0;transform:translateY(16px);transition:opacity .6s ease,transform .6s ${EASE}}
  .g-card.on .g-in{opacity:1;transform:none}
  .g-card.on .g-in.d1{transition-delay:.15s}.g-card.on .g-in.d2{transition-delay:.35s}.g-card.on .g-in.d3{transition-delay:.55s}
  .g-check{width:96px;height:96px;border-radius:50%;background:${PALETTE.success};display:flex;align-items:center;justify-content:center}
  .g-check svg{width:56px;height:56px}
  .g-check path{stroke-dasharray:80;stroke-dashoffset:80;transition:stroke-dashoffset .7s ease .35s}
  .g-card.on .g-check path{stroke-dashoffset:0}
  `;

  const CURSOR_SVG = `<svg viewBox="0 0 34 34" xmlns="http://www.w3.org/2000/svg">
    <path d="M7 3.5 L7 27 L12.6 21.6 L16.4 30.2 L20.6 28.4 L16.9 20 L24.6 19.6 Z"
      fill="#ffffff" stroke="${PALETTE.ink}" stroke-width="2.2" stroke-linejoin="round"/></svg>`;

  const state = { cursor: { x: -200, y: -200 }, caption: null };
  let root, cursor, spot, cap, chip, text, card;

  const el = (tag, cls, html) => { const e = document.createElement(tag); if (cls) e.className = cls; if (html) e.innerHTML = html; return e; };
  const esc = (s) => String(s ?? "").replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));

  function mount() {
    if (root && root.isConnected) return;
    if (!document.documentElement) return;
    root = document.getElementById("guide-overlay") || el("div");
    root.id = "guide-overlay";
    root.setAttribute("popover", "manual");
    root.innerHTML = "";
    const style = el("style"); style.textContent = CSS; root.appendChild(style);
    spot = el("div", "g-spot"); root.appendChild(spot);
    cap = el("div", "g-cap"); chip = el("div", "g-chip"); text = el("div", "g-text");
    cap.append(chip, text); root.appendChild(cap);
    cursor = el("div", "g-cursor", CURSOR_SVG); root.appendChild(cursor);
    card = el("div", "g-card"); root.appendChild(card);
    document.documentElement.appendChild(root);
    raise();
    setCursor(state.cursor.x, state.cursor.y, 0);
    if (state.caption) showCaption(state.caption, true);
  }

  function raise() {
    if (!root) return;
    try { if (root.matches(":popover-open")) root.hidePopover(); root.showPopover(); } catch (_) { /* not connected yet */ }
  }

  function setCursor(x, y, ms) {
    state.cursor = { x, y };
    cursor.style.transitionDuration = `${ms}ms`;
    cursor.style.transform = `translate(${x - 7}px, ${y - 3}px)`; // arrow tip at (x, y)
    return new Promise((r) => setTimeout(r, ms));
  }

  function ripple(x, y) {
    cursor.classList.add("down");
    const r = el("div", "g-ripple"); r.style.left = `${x}px`; r.style.top = `${y}px`;
    root.appendChild(r);
    setTimeout(() => cursor.classList.remove("down"), 160);
    setTimeout(() => r.remove(), 700);
  }

  function spotlight(rect, mode = "dim") {
    if (!rect) { spot.classList.remove("on"); return; }
    const pad = 8;
    spot.classList.toggle("ring", mode === "ring");
    Object.assign(spot.style, {
      left: `${rect.x - pad}px`, top: `${rect.y - pad}px`,
      width: `${rect.width + pad * 2}px`, height: `${rect.height + pad * 2}px`
    });
    spot.classList.add("on");
  }

  function showCaption(c, instant = false) {
    state.caption = c;
    if (!c) { cap.classList.remove("on"); return; }
    chip.textContent = c.step ?? "";
    chip.style.display = c.step ? "" : "none";
    text.textContent = c.text;
    text.lang = c.lang || document.documentElement.lang || "ja";
    cap.classList.toggle("top", c.position === "top");
    if (instant) { cap.style.transition = "none"; cap.classList.add("on"); cap.offsetHeight; cap.style.transition = ""; }
    else cap.classList.add("on");
  }

  async function swapCaption(c) {
    if (cap.classList.contains("on") && state.caption) {
      cap.classList.remove("on");
      await new Promise((r) => setTimeout(r, 300));
    }
    showCaption(c);
  }

  function titleCard({ brand, title, subtitle }) {
    card.innerHTML = `
      <div class="g-brand g-in"><div class="g-mark">卸</div>${esc(brand || "OROSHI")}</div>
      <div class="g-title g-in d1">${esc(title)}</div>
      <div class="g-bar"></div>
      <div class="g-sub g-in d2">${esc(subtitle)}</div>`;
    card.offsetHeight; card.classList.add("on");
  }

  function endCard({ title, subtitle }) {
    card.innerHTML = `
      <div class="g-check g-in"><svg viewBox="0 0 56 56"><path d="M14 29 L24 39 L43 18" fill="none" stroke="#fff" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"/></svg></div>
      <div class="g-title g-in d1" style="font-size:52px">${esc(title)}</div>
      <div class="g-sub g-in d2">${esc(subtitle)}</div>
      <div class="g-brand g-in d3" style="font-size:22px;margin-top:10px"><div class="g-mark" style="width:40px;height:40px;font-size:24px">卸</div>OROSHI</div>`;
    card.offsetHeight; card.classList.add("on");
  }

  function hideCard() { card.classList.remove("on"); }

  // Keep the overlay above any <dialog> opened by the app.
  const watchDialogs = () => {
    new MutationObserver((records) => {
      if (records.some((r) => r.target.tagName === "DIALOG" && r.target.open)) setTimeout(raise, 0);
    }).observe(document.documentElement, { attributes: true, attributeFilter: ["open"], subtree: true });
  };

  window.__guide = {
    mount, raise, setCursor, ripple, spotlight, swapCaption, showCaption, titleCard, endCard, hideCard,
    state: () => ({ ...state }),
    restore(s) { if (s?.cursor) state.cursor = s.cursor; state.caption = s?.caption ?? null; mount(); }
  };

  const boot = () => { mount(); watchDialogs(); };
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", boot, { once: true });
  else boot();
  document.addEventListener("turbo:load", mount);
  document.addEventListener("turbo:render", mount);
})();
