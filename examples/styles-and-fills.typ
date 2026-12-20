// Custom strokes, fills, double-line separation, and per-strand styling.

#import "../lib.typ": boxdraw

#set page(width: auto, height: auto, margin: 16pt, fill: white)
#set text(size: 10.5pt)

#let showcase = ```
╔═════════════════════════════════════╗
║  Service Overview                   ║
╠══════════════════╦══════════════════╣
║  ┌────────────┐  ║  ┏━━━━━━━━━━━━┓  ║
║  │ API Server │  ║  ┃  Database  ┃  ║
║  └────────────┘  ║  ┗━━━━━━━━━━━━┛  ║
╚══════════════════╩══════════════════╝
```.text

#stack(
  spacing: 16pt,
  [
    #text(size: 9pt, weight: "bold", fill: luma(40%), [Default styling])
    #v(4pt)
    #boxdraw(showcase)
  ],
  [
    #text(size: 9pt, weight: "bold", fill: luma(40%), [Custom strokes, fill, and `sep: 2.5pt`])
    #v(4pt)
    #boxdraw(
      showcase,
      sep: 2.5pt,
      fill: rgb("#eff6ff"),
      strokes: (
        T: (paint: rgb("#2563eb"), thickness: 1pt),
        R: (paint: rgb("#0f766e"), thickness: 1pt),
        L: (paint: rgb("#0f766e"), thickness: 1pt),
        B: (paint: rgb("#1e293b"), thickness: 2.2pt),
      ),
    )
  ],
)
