// 製造依頼 — production requests per zone and product.
#import "theme.typ": *
#let d = load-data()
#show: frame.with(meta: d.meta)

#let opt(v) = if v == none { "" } else { v }
#let status-chip(key, label) = {
  let (fg, bg) = if key == "completed" { (muted, zebra-fill) }
    else if key == "in_progress" { (accent, accent-tint) }
    else { (white, accent) }
  box(inset: (x: 4pt, y: 1.5pt), radius: 2pt, fill: bg, text(size: size-xs, weight: "bold", fill: fg, label))
}

#summary-boxes((
  (lbl("request_count", "依頼件数"), num(d.summary.count)),
  (lbl("open", "未完了"), num(d.summary.open)),
  (lbl("requested_total", "依頼数 合計"), num(d.summary.requested)),
  (lbl("fulfilled_total", "完了数 合計"), num(d.summary.fulfilled)),
), emphasis: 1)

#if d.zones.len() == 0 {
  align(center, pad(top: 20mm, text(fill: muted, size: size-md, lbl("no_requests", "この期間の生産依頼はありません。"))))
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
        r.inventory,
        num(r.requested),
        num(r.fulfilled),
        if r.remaining > 0 { text(weight: "bold", size: size-md, num(r.remaining)) } else { text(fill: faint)[0] },
        status-chip(r.status_key, r.status),
        text(size: size-sm, opt(r.zone)),
        text(size: size-sm, fill: muted, opt(r.receptacle)),
      ))
      prev = r.variation
    }
    block(breakable: true, above: 6pt, {
      text(weight: "bold")[#p.name]
      h(4pt)
      text(size: size-xs, fill: muted, fmt("units", "（単位：%{units}）", units: opt(p.units)))
      v(-3pt)
      data-table(
        columns: (1.5fr, 1fr, 11mm, 11mm, 11mm, 14mm, 0.9fr, 1.4fr),
        aligns: (left, left, right, right, right, center, left, left),
        head: (lbl("variation", "商品変種"), lbl("inventory", "在庫"), lbl("requested", "依頼"), lbl("fulfilled", "完了"),
               lbl("remaining", "残"), lbl("status", "状態"), lbl("zone", "ゾーン"), lbl("receptacle", "容器")),
        rows: rows,
        zebra: false,
        group-rules: rules,
      )
    })
  }
}
