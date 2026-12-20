// Line-weight and junction stress test: light, heavy, double, and mixed corners.
// Colors `R` and `L` double-line strands separately to illustrate how boxdraw
// traces continuous outer and inner paths around corners and crossings.

#import "../lib.typ": boxdraw

#set page(width: auto, height: auto, margin: 16pt, fill: white)
#set text(size: 14pt)

#show raw.where(lang: "boxdraw"): boxdraw.with(
  fill: luma(94%),
  strokes: (
    T: (paint: luma(20%), thickness: 1pt),
    R: (paint: rgb("#dc2626"), thickness: 1pt),
    L: (paint: rgb("#2563eb"), thickness: 1pt),
    B: (paint: luma(10%), thickness: 2.2pt),
  ),
)

```boxdraw
══┐┏━━┓╠═╗  ┌───────┐  abcd
  ╽┃┏┓║║ ║  │ Hello │  e╬╬f
┏━╋┻┫┃┃║ ║  └───────┘  g╬╬h
╿ ┗┳╋┻┛║ ║             ijkl
├┐ ┞┸─╖╠═╣  ┌──┰──┬──┐
╵└─┘══╝╚═╝  ┝━━╋━━┿━━┥
            └──┸──┴──┘
```
