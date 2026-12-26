// 注文票 — the hand-written order grid. One page: title band, notes band, grid.
// Row height comes from Oroshi::OrderSheets::LayoutGrid (CHROME_MM = 2×6mm margins
// + 12mm title band + 8mm notes band), so the grid always fits.
#import "theme.typ": *
#let d = load-data()

#set document(title: d.title)
#set page(paper: paper, flipped: landscape, margin: 6mm)
#set text(font: sans, size: size-md, lang: doc-lang, region: lbl("text_region", "JP"), fill: ink)
#set block(spacing: 0pt)
#set par(leading: 0.3em, spacing: 0pt)
// Names such as 大⃝東 use a combining circle the bundled fonts lack.
#show regex(".\u{20DD}"): it => circled(it.text.codepoints().first())

// Shrinks a label to the width it has, down to 5pt; anything longer is clipped by its cell.
#let fit(value, size, weight: "regular") = layout(available => {
  let width = measure(text(size: size, weight: weight, value)).width
  let scale = if width > available.width { available.width / width } else { 1 }
  text(size: calc.max(size * scale, 5pt), weight: weight, value)
})

#block(width: 100%, height: 12mm, {
  grid(
    columns: (1fr, auto, auto), column-gutter: 8mm, rows: 10mm, align: (left + horizon, left + horizon, right + horizon),
    block(width: 100%, height: 7mm, clip: true, align(horizon, fit(d.title, size-lg, weight: "bold"))),
    text(size: size-lg, lbl("date_line", "出荷日　　　月　　　日（　　）")),
    {
      if d.draft {
        box(stroke: 1.2pt + ink, inset: (x: 5pt, y: 3pt), text(size: 13pt, weight: "bold", lbl("draft", "下書き")))
        h(4mm)
      }
      text(size: 13pt, weight: "bold", d.stamp)
    },
  )
})

#block(width: 100%, height: 8mm, {
  box(width: 100%, height: 7mm, stroke: hair, inset: (x: 3pt, y: 2pt), text(size: size-xs, fill: muted, lbl("notes", "備考")))
})

#let height = d.row_height * 1mm
#let line = 0.5pt + ink
#let size = calc.min(10pt, height * 0.55)

#let box-cell(body, fill: none, align-to: left) = block(
  width: 100%, height: 100%, stroke: line, fill: fill, clip: true, inset: (x: 1.5pt),
  align(align-to + horizon, body),
)

#let cells = d.cells.map(c => {
  let x = (c.pair - 1) * 2
  let y = c.row - 1
  if c.type == "header" {
    (grid.cell(x: x, y: y, colspan: c.span * 2,
      box-cell(fit(c.label, size, weight: "bold"), fill: rgb("#d5dbe2"), align-to: center)),)
  } else {
    let value = if c.markers == "" { c.label } else { c.label + " " + c.markers }
    (
      grid.cell(x: x, y: y, box-cell(fit(value, size), fill: total-fill.lighten(50%))),
      grid.cell(x: x + 1, y: y, box-cell([])),
    )
  }
}).flatten()

#grid(
  columns: (2fr, 3fr) * d.pairs,
  rows: (height,) * d.rows,
  column-gutter: (0pt, 1.2mm) * d.pairs,
  ..cells,
)
