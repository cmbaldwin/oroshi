// 単価記載 — every buyer's orders with unit prices and subtotals.
#import "theme.typ": *
#let d = load-data()
#show: frame.with(meta: d.meta)

#let bad = rgb("#b3261e")

#summary-boxes((
  (lbl("buyers", "卸先"), num(d.buyers.len())),
  (lbl("order_count", "注文件数"), num(d.totals.count)),
  (lbl("unpriced", "単価未設定"), if d.totals.unpriced > 0 { text(fill: bad, num(d.totals.unpriced)) } else { "0" }),
  (lbl("revenue_total", "売上合計"), yen(d.totals.revenue)),
))

#if d.buyers.len() == 0 {
  align(center, pad(top: 20mm, text(fill: muted, size: size-md)[#lbl("no_orders", "この日の注文はありません。")]))
}

#for b in d.buyers {
  block(breakable: true, above: 9pt, {
    grid(columns: (auto, auto, 1fr, auto), column-gutter: 5pt, align: horizon,
      swatch(b.color, size: 8pt),
      text(size: size-md, weight: "bold", b.handle),
      text(size: size-sm, fill: muted, b.name),
      text(size: size-md, weight: "bold", fill: accent, yen(b.revenue)))
    v(-3pt)
    data-table(
      columns: (1.4fr, 1.6fr, 20mm, 22mm, 26mm),
      aligns: (left, left, right, right, right),
      head: (lbl("product", "商品"), lbl("variation", "規格"), lbl("quantity", "個数"), lbl("unit_price", "単価"), lbl("subtotal", "小計")),
      rows: b.rows.map(r => (
        r.product,
        text(fill: muted, r.variation),
        [#num(r.quantity) #text(size: size-xs, fill: muted, if r.units != none { r.units })],
        if r.unpriced { text(fill: bad, weight: "bold", size: size-sm)[#lbl("not_set", "未設定")] } else { yen(r.price) },
        text(weight: "bold", yen(r.revenue)),
      )),
      foot: ((
        tt(colspan: 2, align: left)[#lbl("subtotal", "小計")#h(1em)#text(weight: "regular", size: size-sm, fill: muted)[#b.rows.len() #lbl("items_suffix", "件")]],
        tt(num(b.quantity)),
        tt[],
        tt(text(fill: accent, yen(b.revenue))),
      ),),
    )
  })
}
