// Side-by-side comparison: raw monospace box-drawing vs. boxdraw vector output.

#import "../lib.typ": boxdraw

#set page(width: auto, height: auto, margin: 16pt, fill: white)
#set text(size: 10.5pt)

#let diagram = ```
╔══════════════════════╗
║   project/           ║
╠══════════════════════╣
║ ├─ src/              ║
║ │  ├─ lib.typ        ║
║ │  └─ parser.typ     ║
║ ├─ examples/         ║
║ │  └─ demo.typ       ║
║ └─ README.md         ║
╚══════════════════════╝
```.text

#let left-body = {
  set par(leading: 0.55em)
  raw(diagram, block: true)
}
#let right-body = boxdraw(diagram)

#let panel(title, body, min-h) = block(
  inset: 12pt,
  radius: 6pt,
  stroke: 0.75pt + luma(82%),
  fill: luma(98.5%),
  {
    text(size: 8.5pt, weight: "bold", fill: luma(40%), title)
    v(8pt)
    box(height: min-h, align(horizon, body))
  },
)

#context {
  let h = calc.max(measure(left-body).height, measure(right-body).height)
  grid(
    columns: 2,
    gutter: 16pt,
    panel("Raw monospace (source / Pandoc / Typlite)", left-body, h),
    panel("Rendered with boxdraw", right-body, h),
  )
}
