// Oroshi document design system.
//
// Every document template imports this file, decodes its data from
// sys.inputs.data (JSON prepared by the Ruby document classes) and wraps its body in
// `frame`. Paper size and orientation come from sys.inputs.paper / .orientation.
// User data only ever arrives as JSON values, never as Typst source.

// ── Tokens ──────────────────────────────────────────────────────────────────
#let ink = rgb("#1b1f24")
#let muted = rgb("#5f6670")
#let faint = rgb("#8a9099")
#let accent = rgb("#1f4e79") // 藍 — the single accent; prints as a dark grey
#let accent-tint = rgb("#e9eff5")
#let zebra-fill = rgb("#f4f5f7")
#let total-fill = rgb("#e6e9ed")
#let hair = 0.35pt + rgb("#c9cdd3")
#let rule = 0.6pt + ink
#let strong-rule = 0.9pt + ink



#let size-xs = 6.5pt
#let size-sm = 7.5pt
#let size-base = 8.5pt
#let size-md = 10pt
#let size-lg = 13pt
#let size-xl = 18pt

// ── Inputs ──────────────────────────────────────────────────────────────────
#let load-data() = json(bytes(sys.inputs.at("data", default: "{}")))
// Localized static text from Oroshi::Documents::Base#document_labels; the fallback keeps
// a template renderable when a key is absent.
#let labels = load-data().at("labels", default: (:))
#let lbl(key, fallback) = labels.at(key, default: fallback)
// lbl() with %{name} placeholders filled from named arguments: fmt("count", "%{count} 件", count: 3)
#let fmt(key, fallback, ..args) = {
  let s = lbl(key, fallback)
  for (k, v) in args.named() { s = s.replace("%{" + k + "}", str(v)) }
  s
}
#let doc-lang = lbl("text_lang", "ja")
#let latin = doc-lang != "ja"
// Fonts. M+ 1p is bundled with a complete Latin set, so it serves both locales as the sans
// face. The Mincho faces' Latin glyphs are weak, so English documents set serif text in
// Typst's built-in Libertinus Serif and fall back to Mincho for Japanese data values.
#let sans = ("Mplus 1p",)
#let mincho = if latin {
  ("Libertinus Serif", "Sawarabi Mincho", "TakaoPMincho", "Mplus 1p")
} else {
  ("Sawarabi Mincho", "TakaoPMincho", "Mplus 1p")
}
#let paper = sys.inputs.at("paper", default: "a4")
#let landscape = sys.inputs.at("orientation", default: "portrait") == "landscape"
#let is-b4 = paper == "jis-b4"

// ── Number formatting ───────────────────────────────────────────────────────
#let group3(digits) = {
  let n = digits.len()
  let out = ""
  for (i, c) in digits.clusters().enumerate() {
    if i > 0 and calc.rem(n - i, 3) == 0 { out += "," }
    out += c
  }
  out
}

// 1234.5 -> "1,234.5"; whole numbers print without decimals; none/"" -> "".
#let num(v, precision: 2) = {
  if v == none or v == "" { return "" }
  if type(v) == str { return v }
  let neg = v < 0
  let a = calc.round(calc.abs(v), digits: precision)
  let whole = calc.floor(a)
  let frac = calc.round(a - whole, digits: precision)
  let s = group3(str(whole))
  if frac > 0 { s += str(frac).slice(1) }
  if neg { "−" + s } else { s }
}

#let yen(v) = if v == none { "" } else { "¥" + num(calc.round(v)) }
// Locale yen amount: "1,234円" (ja) or "¥1,234" (en).
#let en(v) = if v == none { "" } else { fmt("yen_format", "%{amount}円", amount: num(calc.round(v))) }

// ── Small pieces ────────────────────────────────────────────────────────────
#let swatch(color, size: 6.5pt) = {
  if color == none { return box(width: size) }
  box(width: size, height: size, radius: 1.2pt, fill: rgb(color),
      stroke: 0.4pt + ink.transparentize(40%), baseline: 0.5pt)
}

#let label(body) = text(size: size-xs, fill: muted, tracking: 0.04em, body)

#let muted-text(body) = text(fill: muted, body)

// A small heading bar used to start a block inside a page.
#let block-title(body, aside: none) = block(below: 4pt, above: 8pt, {
  grid(columns: (auto, 1fr, auto), column-gutter: 5pt, align: horizon,
    box(width: 2.4pt, height: 9pt, fill: accent),
    text(size: size-md, weight: "bold", body),
    if aside != none { text(size: size-sm, fill: muted, aside) })
})

// Address/contact block for a company or counterparty.
#let contact-block(c, align-to: left, size: size-sm) = {
  if c == none { return }
  set text(size: size)
  set par(leading: 0.42em)
  align(align-to, {
    if c.at("name", default: none) != none { text(weight: "bold", size: size + 1pt, c.name); linebreak() }
    if c.at("postal_code", default: none) not in (none, "") { [#lbl("postal_mark", "〒")#c.postal_code ] }
    if c.at("address", default: none) not in (none, "") { c.address }
    let tel = ()
    if c.at("phone", default: none) not in (none, "") { tel.push("TEL " + c.phone) }
    if c.at("fax", default: none) not in (none, "") { tel.push("FAX " + c.fax) }
    if tel.len() > 0 { linebreak(); tel.join(lbl("contact_separator", "　")) }
    if c.at("mail", default: none) not in (none, "") { linebreak(); c.mail }
    if c.at("invoice_number", default: none) not in (none, "") {
      linebreak(); text(fill: muted)[#lbl("registration_number", "登録番号") ] + c.invoice_number
    }
  })
}

// ── Sections (per buyer / per supplier page groups) ─────────────────────────
// Placing a section marker restarts the "page x / y" count and replaces the title in
// the running header for the following pages.
#let section(title, subtitle: none) = [#metadata((title: title, subtitle: subtitle)) <oroshi-section>]

#let current-section() = {
  let p = here().page()
  let secs = query(<oroshi-section>).filter(m => m.location().page() <= p)
  if secs.len() > 0 { secs.last() } else { none }
}

#let page-of() = {
  let p = here().page()
  let total = counter(page).final().first()
  let starts = query(<oroshi-section>).map(m => m.location().page()).dedup()
  let before = starts.filter(s => s <= p)
  if before.len() == 0 { return (p, total) }
  let start = before.last()
  let after = starts.filter(s => s > p)
  let end = if after.len() > 0 { after.first() - 1 } else { total }
  (p - start + 1, end - start + 1)
}

// ── Page frame ──────────────────────────────────────────────────────────────
// meta: (kind, title, subtitle, date, company: (name, ...), generated_at)
// A character inside a circle.
#let circled(character) = box(inset: (x: 0.14em), {
  place(center + horizon, circle(radius: 0.62em, stroke: 0.05em))
  character
})

#let frame(meta: (:), margin: auto, body) = {
  let kind = meta.at("kind", default: "")
  let title = meta.at("title", default: "")
  let subtitle = meta.at("subtitle", default: none)
  let date = meta.at("date", default: none)
  let company = meta.at("company", default: none)
  let company-name = if company != none { company.at("name", default: none) } else { none }
  let generated = meta.at("generated_at", default: none)

  // Names such as 大⃝東 use a combining circle that the bundled fonts lack; without this
  // the whole character disappears.
  show regex(".\u{20DD}"): it => circled(it.text.codepoints().first())
  set document(title: title)
  set page(
    paper: paper,
    flipped: landscape,
    margin: if margin == auto { (x: 11mm, top: 19mm, bottom: 13mm) } else { margin },
    header-ascent: 28%,
    footer-descent: 30%,
    header: context {
      let sec = current-section()
      let t = if sec != none and sec.value.title != none { sec.value.title } else { title }
      let st = if sec != none and sec.value.subtitle != none { sec.value.subtitle } else { subtitle }
      set text(size: size-sm)
      grid(
        columns: (1fr, auto),
        align: (left + bottom, right + bottom),
        {
          text(size: size-xs, fill: accent, weight: "bold", tracking: 0.08em, kind)
          if st != none and st != "" { h(7pt); text(size: size-xs, fill: muted, st) }
          linebreak()
          text(size: size-lg, weight: "bold", t)
        },
        {
          if date != none { text(size: size-md, weight: "bold", date); linebreak() }
          if company-name != none { text(fill: muted, company-name) }
        },
      )
      v(-1pt)
      line(length: 100%, stroke: 1.1pt + accent)
    },
    footer: context {
      set text(size: size-xs, fill: faint)
      line(length: 100%, stroke: hair)
      v(-4pt)
      let (p, total) = page-of()
      grid(columns: (1fr, auto), align: (left, right),
        if generated != none [#lbl("generated", "作成") #generated] else [],
        text(fill: muted, weight: "bold")[#p / #total])
    },
  )
  set text(font: sans, size: size-base, lang: doc-lang, region: lbl("text_region", "JP"), fill: ink,
           number-width: "tabular")
  set par(leading: 0.45em, spacing: 0.7em)
  set table(stroke: none)
  body
}

// ── Tables ──────────────────────────────────────────────────────────────────
#let th(body, align: center) = table.cell(align: align + horizon, fill: accent-tint,
  text(size: size-sm, weight: "bold", body))

// A total row cell (bold, shaded).
#let tt(body, align: right, colspan: 1) = table.cell(colspan: colspan, align: align + horizon,
  fill: total-fill, text(weight: "bold", body))

// Standard data table: hairline row rules, zebra striping, repeating header,
// strong rules above the header and the totals.
//   columns: track sizes; aligns: per-column alignment
//   head: header cells (strings or content); rows: array of row arrays (cells)
//   foot: optional array of totals rows (use `tt`)
#let data-table(columns: (), aligns: (), head: (), rows: (), foot: (), zebra: true,
                inset: (x: 4pt, y: 2.8pt), group-rules: ()) = {
  let n = columns.len()
  let body-rows = rows.len()
  table(
    columns: columns,
    inset: inset,
    align: (x, y) => aligns.at(x, default: left) + horizon,
    fill: (x, y) => if zebra and y > 0 and y <= body-rows and calc.even(y) { zebra-fill },
    stroke: (x, y) => (
      bottom: if y > 0 and y < body-rows { if y in group-rules { 0.6pt + muted } else { hair } },
    ),
    table.hline(stroke: strong-rule),
    table.header(repeat: true, ..{
      let x = 0
      let cells = ()
      for h in head {
        if type(h) == content and h.func() == table.cell {
          cells.push(h)
          x += h.fields().at("colspan", default: 1)
        } else {
          cells.push(th(h, align: aligns.at(x, default: left)))
          x += 1
        }
      }
      cells
    }),
    table.hline(stroke: rule),
    ..rows.flatten(),
    ..if foot.len() > 0 {
      (table.hline(stroke: rule), ..foot.flatten(), table.hline(stroke: strong-rule))
    } else {
      (table.hline(stroke: strong-rule),)
    },
  )
}

// Key/value summary boxes, e.g. invoice totals.
#let summary-boxes(items, emphasis: -1) = {
  let n = items.len()
  table(
    columns: (1fr,) * n,
    inset: (x: 8pt, y: 5pt),
    stroke: (x, y) => (top: if y == 0 { strong-rule }, bottom: strong-rule,
                       left: if x > 0 { hair }),
    align: center + horizon,
    ..items.map(((k, _)) => table.cell(fill: accent-tint, text(size: size-sm, weight: "bold", k))),
    ..items.enumerate().map(((i, (_, v))) => {
      let em = i == calc.rem(emphasis + n, n)
      text(size: if em { size-lg } else { size-md }, weight: "bold",
           fill: if em { accent } else { ink }, v)
    }),
  )
}
