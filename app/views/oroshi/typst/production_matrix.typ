// 製造日表 / 出荷日表 — per product: date × product variation freight quantities (net of
// inventory) and the supply volume still to be produced.
#import "theme.typ": *
#let d = load-data()
#show: frame.with(meta: d.meta)

#let breakable(s) = s.replace("-", "-\u{200B}").replace("_", "_\u{200B}")

#let qty-cell(c) = {
  if c.lines.len() == 0 {
    if c.stock != none { return text(size: size-xs, fill: faint, c.stock) }
    return text(fill: faint)[·]
  }
  set par(leading: 0.25em)
  stack(spacing: 2.5pt, ..c.lines.map(l => {
    let main = if l.net != none { l.net } else { l.freight }
    grid(columns: (1fr, auto), column-gutter: 3pt, align: (left + horizon, right + horizon),
      text(size: size-xs, fill: muted, l.label),
      text(size: size-md, weight: "bold", num(main)))
    if l.stock != none {
      align(right, text(size: size-xs, fill: muted)[#num(l.freight) − #lbl("in_stock", "在庫") #num(l.stock)])
    }
  }))
}

#let totals-box(totals) = {
  if totals.len() == 0 { return [] }
  block(width: 100%, inset: (x: 6pt, y: 5pt), fill: zebra-fill, stroke: (top: rule), {
    text(size: size-xs, fill: muted, tracking: 0.04em, lbl("required_supply", "必要供給量"))
    v(-2pt)
    for t in totals {
      grid(columns: (1fr, auto), column-gutter: 6pt, align: (left + bottom, right + bottom),
        text(size: size-sm, t.name),
        text(weight: "bold", size: size-md)[#num(t.volume) #text(size: size-xs, weight: "regular", fill: muted, t.units)])
    }
  })
}

#let product-table(p) = {
  let n = p.variations.len()
  table(
    columns: (auto, ..((1fr,) * n)),
    inset: (x: 3.5pt, y: 3pt),
    align: (x, y) => if x == 0 { left + horizon } else { left + horizon },
    stroke: (x, y) => (
      left: if x > 0 { hair },
      bottom: if y > 1 { hair },
    ),
    table.hline(stroke: strong-rule),
    table.header(
      table.cell(rowspan: 2, fill: accent-tint, align: left + horizon,
        text(size: size-sm, weight: "bold", d.date_label)),
      ..p.regions.map(r => table.cell(colspan: r.span, fill: accent-tint, align: center,
        text(size: size-xs, fill: muted, weight: "bold", if r.name != none { r.name }))),
      ..p.variations.map(v => table.cell(fill: accent-tint, align: center + horizon,
        text(size: size-sm, weight: "bold", breakable(v.handle)))),
    ),
    table.hline(stroke: rule),
    ..p.rows.enumerate().map(((i, r)) => (
      table.cell(fill: if calc.odd(i) { zebra-fill }, text(weight: "bold", d.dates.at(i))),
      ..r.cells.map(c => table.cell(fill: if calc.odd(i) { zebra-fill }, qty-cell(c))),
    )).flatten(),
    table.hline(stroke: strong-rule),
  )
}

#if d.zones.len() == 0 {
  align(center, pad(top: 30mm, text(fill: muted, size: size-md, lbl("no_data", "この期間の注文・在庫はありません。"))))
}

#for zone in d.zones {
  block-title(zone.name)
  for p in zone.products {
    block(breakable: false, above: 7pt, below: 7pt, {
      text(size: size-md, weight: "bold", p.name)
      v(-4pt)
      if p.totals.len() > 0 {
        grid(columns: (1fr, 58mm), column-gutter: 6pt, align: top, product-table(p), totals-box(p.totals))
      } else {
        product-table(p)
      }
    })
  }
}

#if d.totals.len() > 0 {
  block(breakable: false, {
    block-title(lbl("required_supply_total", "必要供給量 合計"))
    data-table(
      columns: (1fr, 30mm, 14mm),
      aligns: (left, right, left),
      head: (lbl("supply", "供給"), lbl("volume", "量"), lbl("unit", "単位")),
      rows: d.totals.map(t => (t.name, text(weight: "bold", size: size-md, num(t.volume)), text(fill: muted, t.units))),
    )
  })
}
