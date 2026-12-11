// 支払明細書 — supply payment statements.
//   layout "standard": daily breakdown with tax and per-item subtotals (標準版)
//   layout "simple":   qualified-invoice style with tax summary (簡易版)
// One section per receiver (organization or supplier); each restarts page numbering.
#import "theme.typ": *
#let d = load-data()
#show: frame.with(meta: d.meta)

#let company = d.meta.company
#let notice = lbl("notice", "※送付後一定期間内に連絡がない場合確認済とします")
#let rate = d.tax_rate_label

#let receiver-name(r, size: size-xl) = {
  set text(font: mincho)
  let n = if r.number != none { r.number + " " } else { "" }
  box(stroke: (bottom: 0.8pt + ink), inset: (bottom: 3pt), {
    text(size: size, n + r.name)
    if r.honorific not in (none, "") {
      h(6pt)
      text(size: size * 0.7, r.honorific)
    }
  })
}

#let qty(v, units) = [#num(v)#h(2pt)#text(size: size-xs, fill: muted, units)]

// ── Standard layout ─────────────────────────────────────────────────────────
#let standard-header(s) = {
  grid(columns: (1fr, 1fr), column-gutter: 20pt, align: (left + top, right + top),
    {
      label(lbl("payee", "支払先"))
      v(1pt)
      contact-block(d.organization)
    },
    {
      label(lbl("issuer", "発行元"))
      v(1pt)
      contact-block(company, align-to: right)
      v(1pt)
      text(size: size-xs, fill: muted, notice)
    },
  )
  v(8pt)
  align(center, {
    text(font: mincho, size: size-xl, s.title)
    h(8pt)
    text(font: mincho, size: size-lg, fill: muted, lbl("kind", "支払明細書"))
    linebreak()
    text(size: size-sm, fill: muted, d.meta.subtitle)
  })
  v(6pt)
  summary-boxes(((lbl("purchase_amount", "買上金額"), yen(s.subtotal)), (lbl("tax_amount", "消費税額"), yen(s.tax)),
                  (lbl("payment_amount", "今回支払金額"), yen(s.total))))
  v(6pt)
}

#let standard-table(s) = {
  let rows = ()
  let group-rules = ()
  for day in s.days {
    let n = day.lines.len()
    for (i, l) in day.lines.enumerate() {
      rows.push((
        if i == 0 { text(weight: "bold", day.date) + text(size: size-xs, fill: muted)[ (#day.weekday)] } else { [] },
        l.variation,
        num(l.volume),
        text(fill: muted, l.units),
        num(l.price),
        num(l.amount),
        if i == n - 1 { text(weight: "bold", yen(day.total)) } else { [] },
      ))
    }
    rows.push(([], [], [], [], [],
      text(size: size-sm, fill: muted)[#lbl("consumption_tax", "消費税") (#rate)], text(size: size-sm, yen(day.tax))))
    for st in day.subtotals {
      rows.push(([],
        text(size: size-sm, fill: muted, fmt("variation_subtotal", "― %{name} 小計 ―", name: st.variation)),
        text(size: size-sm, num(st.volume)),
        text(size: size-sm, fill: muted, st.units),
        [], text(size: size-sm, num(st.amount)), []))
    }
    group-rules.push(rows.len())
  }
  let _ = group-rules.pop()
  data-table(
    columns: (auto, 1fr, auto, auto, auto, auto, auto),
    aligns: (left, left, right, left, right, right, right),
    head: (lbl("date", "月日"), lbl("item", "商品名"), lbl("quantity", "数量"), lbl("unit", "単位"),
           lbl("unit_price", "単価"), lbl("amount", "金額"), lbl("daily_total", "日計")),
    rows: rows,
    group-rules: group-rules,
    zebra: false,
    foot: s.variation_totals.map(t => (
      tt[], tt(align: left, fmt("variation_total", "― %{name} 合計 ―", name: t.variation)), tt(num(t.volume)),
      tt(align: left, text(weight: "regular", fill: muted, t.units)), tt[], tt(num(t.amount)), tt[],
    )),
  )
}

#let year-to-date(y) = {
  v(10pt)
  block(breakable: false, {
    block-title(lbl("ytd_title", "年初来集計"), aside: y.period)
    data-table(
      columns: (1fr, auto, auto, auto, auto, auto, auto),
      aligns: (left, right, right, right, right, right, right),
      head: (lbl("ytd_item", "品目"), lbl("quantity", "数量"), lbl("prior_year", "前年"), lbl("average_price", "平均単価"),
             lbl("prior_year", "前年"), lbl("amount", "金額"), lbl("prior_year", "前年")),
      rows: y.rows.map(r => (
        r.variation,
        text(weight: "bold", qty(r.volume, r.units)), text(fill: muted, qty(r.prior_volume, r.units)),
        yen(r.average_price), text(fill: muted, yen(r.prior_average_price)),
        text(weight: "bold", yen(r.amount)), text(fill: muted, yen(r.prior_amount)),
      )),
    )
    text(size: size-xs, fill: muted, fmt("ytd_note", "前年：%{period}　平均単価は数量加重平均", period: y.prior_period))
  })
}

// ── Simple layout ───────────────────────────────────────────────────────────
#let simple-header(s) = {
  align(center, {
    text(font: mincho, size: 22pt, tracking: if latin { 0.02em } else { 0.3em }, lbl("kind", "支払明細書"))
    linebreak()
    v(2pt)
    text(size: size-md, d.meta.subtitle)
  })
  v(10pt)
  grid(columns: (1.15fr, 1fr), column-gutter: 24pt, align: (left + bottom, right + top),
    {
      receiver-name(s.receiver)
      v(4pt)
      if s.receiver.invoice_number not in (none, "") {
        text(size: size-sm, lbl("registration_prefix", "登録番号：") + s.receiver.invoice_number)
      }
      v(14pt)
      box(fill: accent-tint, inset: (x: 10pt, y: 7pt), stroke: (left: 2.4pt + accent), {
        text(size: size-sm, weight: "bold", lbl("total_payment", "支払金額合計"))
        h(14pt)
        text(size: 16pt, weight: "bold", en(s.total))
        h(4pt)
        text(size: size-xs, fill: muted, lbl("tax_included", "（税込）"))
      })
    },
    {
      text(font: mincho, size: size-md, d.meta.date)
      v(6pt)
      contact-block(company, align-to: right)
      v(2pt)
      text(size: size-xs, fill: muted, notice)
    },
  )
  v(10pt)
}

#let simple-table(s) = {
  data-table(
    columns: (auto, 1fr, auto, auto, auto),
    aligns: (left, left, right, right, right),
    inset: (x: 5pt, y: 3.2pt),
    head: (lbl("date", "月日"), lbl("item", "商品名"), lbl("quantity", "数量"), lbl("unit_price", "単価"), lbl("amount", "金額")),
    rows: s.rows.map(r => (
      r.date,
      [#r.variation #text(fill: muted, lbl("reduced_mark", "※"))],
      qty(r.volume, r.units),
      num(r.price),
      en(r.amount),
    )),
  )
  v(8pt)
  align(right, box(width: 62%, table(
    columns: (1fr, 1fr, 1fr),
    inset: (x: 6pt, y: 4pt),
    align: (center + horizon, right + horizon, right + horizon),
    stroke: (x, y) => (top: if y == 0 { strong-rule } else if y == 1 { rule } else { hair },
                       bottom: if y == 2 { strong-rule }),
    th(lbl("total", "合計")), th(align: right, lbl("purchases", "仕入額")), th(align: right, lbl("tax_amount_etc", "消費税額等")),
    [#fmt("rate_target", "%{rate} 対象", rate: rate) #lbl("reduced_mark", "※")], text(weight: "bold", en(s.subtotal)), text(weight: "bold", en(s.tax)),
    fmt("rate_target", "%{rate} 対象", rate: "10%"), en(0), en(0),
  )))
  v(3pt)
  align(right, text(size: size-sm, fill: muted, lbl("reduced_note", "※ 軽減税率対象")))
}

// ── Document ────────────────────────────────────────────────────────────────
#if d.sections.len() == 0 [
  #align(center + horizon, muted-text(lbl("no_payments", "この期間の支払いはありません")))
]

#for (i, s) in d.sections.enumerate() {
  if i > 0 { pagebreak() }
  section(s.title, subtitle: d.meta.subtitle)
  if d.layout == "standard" {
    standard-header(s)
    standard-table(s)
    if s.at("year_to_date", default: none) != none { year-to-date(s.year_to_date) }
  } else {
    simple-header(s)
    simple-table(s)
  }
}
