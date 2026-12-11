// 供給・受入チェック表 — intake inspection form. One page per subregion × reception time.
#import "theme.typ": *
#let d = load-data()
#show: frame.with(meta: d.meta)

#let grid-line = 0.45pt + rgb("#7d838c")
#let off-fill = rgb("#dcdfe3") // supplier without supply: nothing to inspect

#let form-header(p) = {
  grid(
    columns: (1fr, auto, auto), column-gutter: 8pt, align: (left + bottom, left + bottom, right + bottom),
    {
      label(lbl("region", "地域"))
      linebreak()
      text(size: size-xl, weight: "bold", if p.subregion != "" { p.subregion } else { "—" })
      linebreak()
      v(2pt)
      box(fill: accent, inset: (x: 6pt, y: 3pt), radius: 1.5pt,
        text(fill: white, weight: "bold", size: size-md, d.meta.date))
      h(4pt)
      box(stroke: 0.8pt + accent, inset: (x: 6pt, y: 2.6pt), radius: 1.5pt,
        text(fill: accent, weight: "bold", size: size-md, p.time))
    },
    box(stroke: grid-line, inset: 6pt, width: 52mm, {
      set text(size: size-sm)
      set par(leading: 0.4em)
      [*#lbl("ok_mark", "〇")*#lbl("equals", "＝")#lbl("ok", "適切")#lbl("gap", "　")*×*#lbl("equals", "＝")#lbl("ng", "不適切") \ #lbl("ng_instructions", "不適切な場合は備考欄に日付と説明を書いてください。")]
    }),
    table(
      columns: (17mm, 17mm), inset: 3pt, stroke: grid-line, align: center + horizon,
      table.cell(colspan: 2, align: left, text(size: size-xs, fill: muted)[#lbl("date", "日付")]),
      text(size: size-xs, lbl("president", "社長")), text(size: size-xs, lbl("quality_control", "品管")),
      box(height: 12mm), box(height: 12mm),
    ),
  )
  v(5pt)
}

#let vertical(s) = stack(spacing: 1pt, ..s.clusters().map(c => text(size: 14pt, weight: "bold", c)))

#let org-label(o) = {
  set align(center)
  vertical(o.micro_region)
  if o.totals.len() > 0 {
    v(5pt)
    set par(leading: 0.3em)
    for t in o.totals {
      block(spacing: 4pt, {
        text(size: 5.5pt, fill: muted, t.variation)
        linebreak()
        text(size: size-sm, weight: "bold", num(t.quantity))
        text(size: size-xs, fill: muted, t.units)
      })
    }
  }
}

#let check-cell(s, hint: none) = {
  if s.no_liquid and hint != none {
    table.cell(fill: if s.inactive { off-fill } else { off-fill.lighten(45%) },
      align: center + horizon, text(size: 13pt, fill: muted)[/])
  } else {
    table.cell(fill: if s.inactive { off-fill }, align: right + bottom,
      text(size: size-xs, fill: muted, if hint != none { hint } else { "" }))
  }
}

#let body-rows(o) = {
  let n = o.suppliers.len()
  let cells = ()
  for (i, s) in o.suppliers.enumerate() {
    if i == 0 {
      cells.push(table.cell(rowspan: n * 2, align: center + top, inset: (x: 2pt, y: 6pt), org-label(o)))
    }
    cells.push(table.cell(rowspan: 2, align: center + horizon, fill: if s.inactive { off-fill }, {
      text(font: mincho, size: 15pt, s.number)
      linebreak()
      text(size: size-sm, s.short_name)
    }))
    cells.push(table.cell(fill: if s.inactive { off-fill }, box(height: 6.5mm)))
    cells.push(check-cell(s, hint: "℃"))
    cells.push(check-cell(s, hint: ""))
    cells.push(check-cell(s, hint: "%"))
    cells.push(table.cell(fill: if s.inactive { off-fill }, []))
    if i == 0 { cells.push(table.cell(rowspan: n * 2, [])) }
    cells.push(table.cell(colspan: 5, fill: if s.inactive { off-fill }, inset: (x: 5pt, y: 3.5pt), {
      set text(size: size-sm, weight: "light")
      if s.buckets.len() == 0 { box(height: 3.2mm) }
      s.buckets.map(b => [#text(weight: "regular", b.variation)#h(3pt)#b.quantities.map(q => num(q)).join(h(5pt))]).join([#h(5pt)#lbl("list_separator", "・")#h(5pt)])
    }))
  }
  cells
}

#let guidelines() = {
  set text(size: size-xs)
  set par(leading: 0.42em)
  table(columns: (1fr, 1fr), stroke: grid-line, inset: 6pt,
    [
      *● #lbl("criteria_title", "判定基準")* \
      #lbl("criteria_sensory", "官能検査：見た目で異常がなく、異臭等が無いこと。") \
      #lbl("criteria_ranges", "品温：0〜20℃ ・ pH：6.0〜8.0 ・ 塩分：0.5%以上") \
      #lbl("criteria_final", "最終判定：上記項目およびその他に異常がなく、原料として受け入れられるもの。") \
      #lbl("criteria_tag", "漁獲場所、むき身の量、生産者の名前または記録番号を記載するタグを確認する。")
    ],
    [
      *● #lbl("frequency_title", "記録の頻度")*#lbl("colon", "：")#lbl("frequency_body", "入荷ごとに海域および生産者別に行う。") \
      *● #lbl("remarks_title", "備考欄")*#lbl("colon", "：")#lbl("remarks_body", "生産者の原料の質・状態についての一言を記入する、または最終判定が×の場合、その理由と措置を記入する。")
    ],
  )
}

#if d.pages.len() == 0 [
  #align(center + horizon, muted-text(lbl("no_supply", "この日の供給はありません")))
]

#for (i, p) in d.pages.enumerate() {
  if i > 0 { pagebreak() }
  section(none, subtitle: p.subregion + lbl("contact_separator", "　") + p.time)
  form-header(p)
  table(
    columns: (15mm, 20mm, 1fr, 1fr, 1fr, 1fr, 1fr, 1.25fr),
    stroke: grid-line,
    inset: (x: 3pt, y: 3pt),
    rows: auto,
    table.header(..(lbl("area", "海域"), lbl("supplier", "生産者"), lbl("sensory", "官能検査"), lbl("temperature", "温度 (℃)"), "pH", lbl("salinity", "塩分 (%)"), lbl("final_judgement", "最終判定"), lbl("time_signature", "時間・署名"))
      .map(h => table.cell(fill: accent-tint, align: center + horizon, inset: 4pt, text(size: size-sm, weight: "bold", h)))),
    ..p.organizations.filter(o => o.suppliers.len() > 0).map(body-rows).flatten(),
  )
  v(6pt)
  guidelines()
}
