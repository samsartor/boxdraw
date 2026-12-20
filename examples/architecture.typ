// Architecture / dataflow diagram combining single, heavy, and double borders.

#import "../lib.typ": boxdraw

#set page(width: auto, height: auto, margin: 16pt, fill: white)
#set text(size: 10.5pt)

#show raw.where(lang: "boxdraw"): boxdraw.with(
  fill: rgb("#f6f9fc"),
  strokes: (
    T: (paint: rgb("#334155"), thickness: 1pt),
    R: (paint: rgb("#334155"), thickness: 1pt),
    L: (paint: rgb("#334155"), thickness: 1pt),
    B: (paint: rgb("#0f172a"), thickness: 2pt),
  ),
)

```boxdraw
                 ┌───────────────┐
                 │  .typ source  │
                 └───────┬───────┘
                         │
        ┌────────────────┼────────────────┐
        ▼                ▼                ▼
┌────────────────┐ ┏━━━━━━━━━━━┓ ┌────────────────┐
│ Pandoc/Typlite │ ┃  boxdraw  ┃ │  Plain editor  │
│   (raw text)   │ ┃  parser   ┃ │  (readable!)   │
└────────────────┘ ┗━━━━━┯━━━━━┛ └────────────────┘
                         │
               ┌─────────┴─────────┐
               ▼                   ▼
       ╔═══════════════╗   ╔═══════════════╗
       ║   PDF / PNG   ║   ║     HTML      ║
       ║ (CeTZ paths)  ║   ║ (<pre>+<svg>) ║
       ╚═══════════════╝   ╚═══════════════╝
```
