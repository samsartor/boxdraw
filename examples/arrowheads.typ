// Vector arrowheads: big/small and filled/outlined Unicode triangles,
// automatic border snapping, style inheritance, and custom `arrows` overrides.

#import "../lib.typ": boxdraw

#set page(width: auto, height: auto, margin: 16pt, fill: white)
#set text(size: 10.5pt)

#let diagram = ```
┌────────┐   ┌─────────┐   ┌──────────┐
│ Source ├──▶│ Process ├──▷│ Observer │
└────────┘   └────┬────┘   └──────────┘
                  │
                  ▾
            ┏━━━━━━━━━━┓   ╔══════════╗
            ┃  Worker  ┣━━▸║ Archive  ║
            ┗━━━━━━━━━━┛   ╚══════════╝
                  ▲             ▲
                  └─────────────┘
```.text

#stack(
  spacing: 16pt,
  [
    #text(size: 9pt, weight: "bold", fill: luma(40%), [Default arrowheads (inherit line styles)])
    #v(4pt)
    #boxdraw(
      diagram,
      fill: rgb("#f6f9fc"),
      strokes: (
        T: 1pt + rgb("#334155"),
        R: 1pt + rgb("#0f766e"),
        L: 1pt + rgb("#0f766e"),
        B: 2pt + rgb("#0f172a"),
      ),
    )
  ],
  [
    #text(size: 9pt, weight: "bold", fill: luma(40%), [Custom `arrows` sizing, stroke, and `outline-fill`])
    #v(4pt)
    #boxdraw(
      ```
      ┌────────┐   ┌─────────┐   ┌──────────┐
      │ Input  ├──▶│ Filter  ├──▷│  Cache   │
      └────────┘   │  (in)   │◁──┤  (hit)   │
                   └────┬────┘   └──────────┘
                        │
                        ▿
                  ┌───────────┐
                  │  Output   │
                  └───────────┘
      ```,
      fill: rgb("#eff6ff"),
      strokes: (T: 1pt + rgb("#2563eb")),
      arrows: (
        big: (length: 1.15, width: 1.0),
        small: (length: 0.75, width: 0.7),
        stroke: rgb("#dc2626"),
        outline-fill: white,
      ),
    )
  ],
)
