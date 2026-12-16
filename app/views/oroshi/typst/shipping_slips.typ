// 卸先用出荷表 — one page (or more) per buyer.
#import "theme.typ": *
#let d = load-data()
#let honorific = lbl("honorific", "様")
#show: frame.with(meta: d.meta)

#if d.slips.len() == 0 [
  #align(center, muted-text(lbl("no_shipments", "該当する出荷はありません")))
]

#for (i, s) in d.slips.enumerate() {
  if i > 0 { pagebreak() }
  section(none, subtitle: if honorific == "" { s.name } else { s.name + " " + honorific })
  grid(
    columns: (1fr, auto), column-gutter: 16pt, align: (left + bottom, right + bottom),
    {
      text(size: size-xs, fill: muted, lbl("deliver_to", "お届け先"))
      linebreak()
      box(swatch(s.color, size: 9pt)); h(5pt)
      text(size: size-xl, weight: "bold", s.name)
      if honorific != "" { h(4pt); text(size: size-lg, honorific) }
    },
    contact-block(d.meta.company, align-to: right),
  )
  v(2pt)
  line(length: 100%, stroke: hair)
  grid(columns: (auto, auto, 1fr), column-gutter: 18pt,
    [#label(lbl("shipping_date", "出荷日")) #h(3pt) #text(weight: "bold", d.meta.date)],
    if d.shipping_organization != none [#label(lbl("shipped_from", "出荷元")) #h(3pt) #text(weight: "bold", d.shipping_organization)],
    [],
  )
  v(6pt)
  data-table(
    columns: (auto, 2fr, 1.4fr, auto, auto),
    aligns: (right, left, left, right, right),
    inset: (x: 6pt, y: 4.5pt),
    head: (lbl("number", "No."), lbl("product", "商品"), lbl("variation", "規格"), lbl("item_quantity", "個数"),
           lbl("freight_quantity", "荷物数")),
    rows: s.rows.enumerate().map(((j, r)) => (
      text(fill: faint, size: size-sm, str(j + 1)),
      text(weight: "bold", r.product),
      text(fill: muted, if r.variation != none { r.variation } else { "" }),
      num(r.item_quantity),
      text(weight: "bold", num(r.freight_quantity)),
    )),
    foot: ((
      tt(colspan: 3, align: left, lbl("total", "合計")),
      tt(num(s.totals.item_quantity)),
      tt(text(size: size-md, fill: accent, num(s.totals.freight_quantity))),
    ),),
  )
  v(14pt)
  grid(columns: (1fr, auto), align: (left + top, right + top), column-gutter: 12pt,
    text(size: size-sm, fill: muted, lbl("closing", "上記の通り出荷いたしました。ご確認をお願いいたします。")),
    table(columns: (16mm, 16mm), inset: 3pt, stroke: 0.5pt + muted, align: center,
      text(size: size-xs, fill: muted, lbl("shipped", "出荷")), text(size: size-xs, fill: muted, lbl("inspected", "検品")),
      box(height: 13mm), box(height: 13mm)),
  )
}
