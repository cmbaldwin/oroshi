// 収入・計算 — revenue, expenses and profit per product / variation / order, plus daily costs.
#import "theme.typ": *
#let d = load-data()
#show: frame.with(meta: d.meta)

#let bad = rgb("#b3261e")
#let money(v) = if v == 0 { text(fill: faint)[–] } else if v < 0 { text(fill: bad, yen(v)) } else { yen(v) }
#let cost(v) = if v == 0 { text(fill: faint)[–] } else { text(fill: muted)[−#yen(v)] }

#summary-boxes((
  (lbl("income_subtotal", "収入小計"), yen(d.summary.income)),
  (lbl("expense_subtotal", "経費小計"), [−#yen(d.summary.expenses)]),
  (lbl("extra_subtotal", "別経費小計"), [−#yen(d.summary.extra)]),
  (lbl("grand_total", "総合計"), if d.summary.total < 0 { text(fill: bad, yen(d.summary.total)) } else { yen(d.summary.total) }),
))

#if d.products.len() == 0 {
  align(center, pad(top: 20mm, text(fill: muted, size: size-md, lbl("no_orders", "この日の注文はありません。"))))
}

#let cols = (1.3fr, 1.6fr, 14mm, 16mm, 1fr, 1fr, 1fr, 0.8fr, 1fr)
#let aligns = (left, left, right, right, right, right, right, right, right)

#for p in d.products {
  let rows = ()
  let rules = ()
  for v in p.variations {
    if rows.len() > 0 { rules.push(rows.len()) }
    for (i, r) in v.rows.enumerate() {
      rows.push((
        if i == 0 { text(weight: "bold", v.name) } else { [] },
        [#swatch(r.color) #h(2pt) #r.buyer],
        num(r.quantity),
        yen(r.price),
        yen(r.income),
        cost(r.materials),
        cost(r.shipping),
        if r.adjustment == 0 { text(fill: faint)[–] } else { [+#yen(r.adjustment)] },
        text(weight: "bold", money(r.profit)),
      ))
    }
    if v.rows.len() > 1 {
      let t = v.totals
      rows.push((
        table.cell(colspan: 2, align: right + horizon, text(size: size-xs, fill: muted, fmt("variation_subtotal", "%{name} 小計", name: v.name))),
        text(size: size-sm, num(t.quantity)), [],
        text(size: size-sm, yen(t.income)), text(size: size-sm, cost(t.materials)),
        text(size: size-sm, cost(t.shipping)), text(size: size-sm, if t.adjustment == 0 [] else [+#yen(t.adjustment)]),
        text(size: size-sm, weight: "bold", money(t.profit)),
      ))
    }
  }
  let t = p.totals
  block(breakable: true, {
    block-title(aside: [#lbl("profit", "利益") #yen(t.profit)], p.name)
    data-table(
      columns: cols,
      aligns: aligns,
      head: (lbl("variation", "規格"), lbl("buyer", "卸先"), lbl("quantity", "個数"), lbl("unit_price", "単価"),
             lbl("income", "収入"), lbl("materials", "材料費"), lbl("shipping", "送料"), lbl("adjustment", "調整"),
             lbl("profit", "利益")),
      rows: rows,
      zebra: false,
      group-rules: rules,
      foot: ((
        tt(colspan: 2, align: left, fmt("product_total", "%{name} 合計", name: p.name)),
        tt(num(t.quantity)), tt[],
        tt(yen(t.income)), tt(cost(t.materials)), tt(cost(t.shipping)),
        tt(if t.adjustment == 0 [] else [+#yen(t.adjustment)]),
        tt(text(fill: accent, money(t.profit))),
      ),),
    )
  })
}

// ── 別経費 ─────────────────────────────────────────────────────────────────
#let cost-table(title, items, total, with-color: false) = data-table(
  columns: (1fr, 30mm),
  aligns: (left, right),
  head: (title, lbl("daily_cost", "一日経費")),
  rows: items.map(i => (
    if with-color [#swatch(i.color) #h(2pt) #i.name] else { i.name },
    cost(i.cost),
  )),
  foot: ((tt(align: left, lbl("subtotal", "小計")), tt(cost(total))),),
)

#if d.buyer_costs.len() > 0 or d.method_costs.len() > 0 {
  block(breakable: false, {
    block-title(aside: [#lbl("total", "合計") −#yen(d.summary.extra)], lbl("extra_title", "卸先・出荷方法の別経費"))
    grid(columns: (1fr, 1fr), column-gutter: 10pt, align: top,
      if d.buyer_costs.len() > 0 { cost-table(lbl("buyer", "卸先"), d.buyer_costs, d.buyer_costs_total, with-color: true) },
      if d.method_costs.len() > 0 { cost-table(lbl("shipping_method", "出荷方法"), d.method_costs, d.method_costs_total) },
    )
  })
}
