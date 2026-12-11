// 荷物確認用出荷表 — buyers × products, freight quantities per product variation.
#import "theme.typ": *
#let d = load-data()
#show: frame.with(meta: d.meta)

#let qty-w = 2.1em
// Allow long variation handles to wrap after hyphens and underscores in narrow columns.
#let breakable(s) = s.replace("-", "-\u{200B}").replace("_", "_\u{200B}")
#let qty-cell(lines) = {
  if lines.len() == 0 { return [] }
  set par(leading: 0.2em)
  grid(columns: (qty-w, 1fr), column-gutter: 3pt, row-gutter: 2.5pt,
    align: (right + horizon, left + horizon),
    ..lines.map(l => (
      text(weight: "bold", size: size-md, num(l.quantity)),
      text(size: size-xs, fill: muted, if l.variation != none { breakable(l.variation) } else { "" }),
    )).flatten())
}

#let n = d.products.len()
#data-table(
  columns: (9pt, auto, ..((1fr,) * n), auto),
  aligns: (center, left, ..((left,) * n), right),
  inset: (x: 3.5pt, y: 3pt),
  head: (
    table.cell(colspan: 2, align: left + horizon, fill: accent-tint, text(size: size-sm, weight: "bold", d.buyer_label)),
    ..d.products,
    lbl("total", "合計"),
  ),
  rows: d.rows.map(r => (
    swatch(r.color),
    text(weight: "bold", r.handle),
    ..r.cells.map(qty-cell),
    text(weight: "bold", size: size-md, if r.total > 0 { num(r.total) } else { text(fill: faint)[–] }),
  )),
  foot: ((
    tt(colspan: 2, align: left, lbl("total", "合計")),
    ..d.totals.map(t => tt(align: left, box(width: qty-w, align(right, if t > 0 { num(t) } else { "" })))),
    tt(text(size: size-md, fill: accent, num(d.grand_total))),
  ),),
)
