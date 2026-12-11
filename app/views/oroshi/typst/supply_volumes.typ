// 供給量 — supply volume per region / product / variation, and ordered vs. stock per variation.
#import "theme.typ": *
#let d = load-data()
#show: frame.with(meta: d.meta)

#let good = rgb("#2e7d4f")
#let bad = rgb("#b3261e")
#let opt(v) = if v == none { "" } else { v }
#let signed(v) = {
  if v == 0 { text(fill: faint)[±0] }
  else if v > 0 { text(fill: good, weight: "bold")[+#num(v)] }
  else { text(fill: bad, weight: "bold", num(v)) }
}

#if d.regions.len() == 0 and d.inventories.len() == 0 {
  align(center, pad(top: 30mm, text(fill: muted, size: size-md, lbl("no_orders", "この日の注文はありません。"))))
}

// ── 供給変種量 ──────────────────────────────────────────────────────────────
#if d.regions.len() > 0 {
  block-title(lbl("variation_volumes", "供給変種量"))
  for region in d.regions {
    let rows = ()
    let rules = ()
    for p in region.products {
      if rows.len() > 0 { rules.push(rows.len()) }
      rows.push((
        table.cell(colspan: 2, fill: zebra-fill, {
          text(weight: "bold", p.name)
          if p.supply_type != none { h(5pt); text(size: size-sm, fill: muted, p.supply_type) }
        }),
        table.cell(fill: zebra-fill, text(weight: "bold", size: size-md, fill: accent, num(p.total))),
        table.cell(fill: zebra-fill, text(size: size-sm, fill: muted, opt(p.units))),
      ))
      for v in p.variations {
        rows.push((
          pad(left: 6pt, v.name),
          text(size: size-sm, fill: muted, v.supply_variations.join(" / ")),
          num(v.volume),
          text(size: size-sm, fill: muted, opt(p.units)),
        ))
      }
    }
    block(breakable: true, above: 6pt, {
      text(size: size-sm, weight: "bold", fill: accent, tracking: 0.04em, region.name)
      v(-3pt)
      data-table(
        columns: (1.3fr, 1.7fr, 18mm, 10mm),
        aligns: (left, left, right, left),
        head: (lbl("product_variation", "商品変種"), lbl("supply_variation", "供給変種"), table.cell(colspan: 2, align: center + horizon, fill: accent-tint,
               text(size: size-sm, weight: "bold", lbl("volume", "供給量")))),
        rows: rows,
        zebra: false,
        group-rules: rules,
      )
    })
  }
}

// ── 商品変種在庫 ──────────────────────────────────────────────────────────
#if d.inventories.len() > 0 {
  block-title(aside: lbl("balance_note", "差 = 在庫数 − 注文数"), lbl("stock_title", "商品変種在庫"))
  let rows = ()
  let rules = ()
  for p in d.inventories {
    if rows.len() > 0 { rules.push(rows.len()) }
    for (i, r) in p.rows.enumerate() {
      rows.push((
        if i == 0 { text(weight: "bold", p.name) } else { [] },
        {
          r.name
          if r.region != none { h(4pt); text(size: size-xs, fill: muted, r.region) }
        },
        [#num(r.ordered) #text(size: size-xs, fill: muted, opt(p.units))],
        [#num(r.stock) #text(size: size-xs, fill: muted, opt(p.units))],
        signed(r.balance),
      ))
    }
  }
  data-table(
    columns: (1.2fr, 1.8fr, 20mm, 20mm, 18mm),
    aligns: (left, left, right, right, right),
    head: (lbl("product", "商品"), lbl("product_variation", "商品変種"), lbl("ordered", "注文数"), lbl("stock", "在庫数"),
           lbl("balance", "差")),
    rows: rows,
    zebra: false,
    group-rules: rules,
  )
}
