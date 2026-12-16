// 在庫表 — product inventories manufactured in the window.
#import "theme.typ": *
#let d = load-data()
#show: frame.with(meta: d.meta)

#let good = rgb("#2e7d4f")
#let bad = rgb("#b3261e")
#let signed(v) = {
  if v == 0 { text(fill: faint)[±0] }
  else if v > 0 { text(fill: good, weight: "bold")[+#num(v)] }
  else { text(fill: bad, weight: "bold", num(v)) }
}

#if d.zones.len() == 0 {
  align(center, pad(top: 30mm, text(fill: muted, size: size-md, lbl("no_inventory", "この期間の在庫はありません。"))))
}

#for zone in d.zones {
  block-title(zone.name)
  for p in zone.products {
    let rules = ()
    let prev = none
    let rows = ()
    for (i, r) in p.rows.enumerate() {
      let first = r.variation != prev
      if first and i > 0 { rules.push(i) }
      rows.push((
        if first { text(weight: "bold", r.variation) } else { [] },
        r.manufacture,
        [#r.expiration #text(size: size-xs, fill: muted, r.shelf)],
        text(weight: "bold", num(r.quantity)),
        num(r.freight),
        num(r.ordered),
        signed(r.balance),
        if r.requested != none { text(fill: accent, weight: "bold", num(r.requested)) } else { text(fill: faint)[–] },
      ))
      prev = r.variation
    }
    block(breakable: true, above: 6pt, {
      text(weight: "bold")[#p.name]
      h(4pt)
      text(size: size-xs, fill: muted, fmt("units", "（単位：%{units}）", units: if p.units != none { p.units } else { "" }))
      v(-3pt)
      data-table(
        columns: (1.7fr, 1fr, 1.3fr, 14mm, 12mm, 14mm, 14mm, 14mm),
        aligns: (left, left, left, right, right, right, right, right),
        head: (lbl("variation", "商品変種"), lbl("manufacture_date", "製造日"), lbl("expiration_date", "賞味期限"),
               lbl("quantity", "在庫数"), lbl("freight_quantity", "荷物数"), lbl("ordered", "注文数"), lbl("balance", "差"),
               lbl("open_requests", "依頼残")),
        rows: rows,
        zebra: false,
        group-rules: rules,
      )
    })
  }
}
