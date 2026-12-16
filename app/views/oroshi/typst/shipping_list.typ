// まとめた出荷明細表 — every order of the shipping organization, grouped by buyer.
#import "theme.typ": *
#let d = load-data()
#show: frame.with(meta: d.meta)

// Show the buyer only on the first row of each buyer group and rule between groups.
#let rows = ()
#let group-rules = ()
#let prev = none
#for (i, r) in d.rows.enumerate() {
  let first = r.buyer != prev
  if first and i > 0 { group-rules.push(i) }
  rows.push((
    if first { swatch(r.color) } else { [] },
    if first { text(weight: "bold", r.buyer) } else { [] },
    r.product,
    text(fill: muted, if r.variation != none { r.variation } else { "" }),
    if r.shipping_method != none { r.shipping_method } else { "" },
    num(r.item_quantity),
    text(weight: "bold", num(r.freight_quantity)),
    text(size: size-sm, if r.note != none { r.note } else { "" }),
  ))
  prev = r.buyer
}

#data-table(
  columns: (9pt, auto, 1.3fr, 1.2fr, 1fr, 13mm, 13mm, 1.8fr),
  aligns: (center, left, left, left, left, right, right, left),
  head: (
    table.cell(colspan: 2, align: left + horizon, fill: accent-tint, text(size: size-sm, weight: "bold", lbl("buyer", "卸先"))),
    lbl("product", "商品"), lbl("variation", "規格"), lbl("shipping_method", "出荷方法"),
    lbl("item_quantity", "個数"), lbl("freight_quantity", "荷物数"), lbl("note", "備考"),
  ),
  rows: rows,
  group-rules: group-rules,
  zebra: false,
  foot: ((
    tt(colspan: 5, align: left)[#lbl("total", "合計")#h(1em)#text(weight: "regular", size: size-sm, fill: muted, fmt("count", "%{count} 件", count: d.rows.len()))],
    tt(num(d.totals.item_quantity)),
    tt(text(fill: accent, num(d.totals.freight_quantity))),
    tt[],
  ),),
)
