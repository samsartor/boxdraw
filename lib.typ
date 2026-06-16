#import "@preview/cetz:0.5.2"

// Adapted from https://github.com/MarkLodato/js-boxdrawing
#let CHARS =  (
  // Left, Up, Right, Down
  // _ long blank
  // . short blank
  // t/T short/long regular
  // b/B short/long bold
  // d/D short/long double
  // l/L short/long left-side only
  // r/R short/long right-side only
  " ":"____",
  "╴":"T___", "╸":"B___",
  "╵":"_T__", "╹":"_B__",
  "╶":"__T_", "╺":"__B_",
  "╷":"___T", "╻":"___B",
  "┘":"TT__", "┛":"BB__", "┙":"BT__", "┚":"TB__",
  "─":"T_T_", "━":"B_B_", "╾":"B_T_", "╼":"T_B_",
  "┐":"T__T", "┓":"B__B", "┑":"B__T", "┒":"T__B",
  "└":"_TT_", "┗":"_BB_", "┖":"_BT_", "┕":"_TB_",
  "│":"_T_T", "┃":"_B_B", "╿":"_B_T", "╽":"_T_B",
  "┌":"__TT", "┏":"__BB", "┍":"__BT", "┎":"__TB",
  "┴":"TTT_", "┻":"BBB_", "┵":"BTT_", "┸":"TBT_", "┶":"TTB_",
  "┺":"TBB_", "┷":"BTB_", "┹":"BBT_",
  "┤":"TT_T", "┫":"BB_B", "┥":"BT_T", "┦":"TB_T", "┧":"TT_B",
  "┨":"TB_B", "┪":"BT_B", "┩":"BB_T",
  "┬":"T_TT", "┳":"B_BB", "┭":"B_TT", "┮":"T_BT", "┰":"T_TB",
  "┲":"T_BB", "┱":"B_TB", "┯":"B_BT",
  "├":"_TTT", "┣":"_BBB", "┞":"_BTT", "┝":"_TBT", "┟":"_TTB",
  "┢":"_TBB", "┠":"_BTB", "┡":"_BBT",
  "┼":"TTTT", "╋":"BBBB", "┽":"BTTT", "╀":"TBTT", "┾":"TTBT", "╁":"TTTB",
  "╊":"TBBB", "╈":"BTBB", "╉":"BBTB", "╇":"BBBT",
  "╂":"TBTB", "┿":"BTBT", "╃":"BBTT", "╄":"TBBT", "╆":"TTBB", "╅":"BTTB",
  "═":"D.D.", "║":".D.D",
  "╝":"dd..", "╚":".dd.", "╔":"..dd", "╗":"d..d",
  "╜":"TD._", "╘":"_TD.", "╓":"._TD", "╕":"D._T",
  "╛":"DT_.", "╙":".DT_", "╒":"_.DT", "╖":"T_.D",
  "╩":"ddd.", "╠":".ddd", "╦":"d.dd", "╣":"dd.d",
  "╨":"TdT_", "╞":"_TdT", "╥":"T_Td", "╡":"dT_T",
  "╧":"dtd.", "╟":".dtd", "╤":"d.dt", "╢":"td.d",
  "╬":"dddd", "╪":"dtdt", "╫":"tdtd"

)

#let DIRS = (
  ( 0, -1, 2),
  (-1,  0, 3),
  ( 0,  1, 0),
  ( 1, 0,  1),
)

#let WSREGEX = regex("^\s$")

#let _consumetoend(
  // The current grid
  x,
  // The current coordinate
  i, j,
  // The current line style
  style,
  // The direction to move in, index of LURD
  out,
  // How much space to leave when ending short
  sep,
  // Whether to start with the next cell, or at the current cell
  next,
) = {
  let (di, dj, inn) = DIRS.at(out)
  let nodes = ()
  while true {
    // Step forward
    if next {
      i += di
      j += dj
    } else {
      next = true
    }

    // Look at the incoming edge (if any)
    let inn_cell = if i < 0 or i >= x.len() or j < 0 or j >= x.at(i).len() {
      none
    } else {
      x.at(i).at(j)
    }
    let inn_style;
    let long = true;
    if inn_cell == none {
      none
    } else {
      inn_style = inn_cell.at(inn)
      long = upper(inn_style) == inn_style;
      inn_style = upper(inn_style);
    }

    // If we can't connect to the incoming edge, end at the halfway point.
    if inn_style != style {
      nodes.push((i - di*0.5, j - dj*0.5))
      return (x, nodes);
    }

    // Consume the incoming edge.
    x.at(i).at(j).at(inn) = if long { "_" } else { "." }

    // Look at the outgoing edge.
    let out_style = upper(x.at(i).at(j).at(out));

    // If we can't connect to the outgoing edge, end at the center.
    if out_style != style {
      if long {
        nodes.push((i, j))
      } else {
        nodes.push((i - di*sep, j - dj*sep))
      }
      return (x, nodes);
    }
    
    // Consume the outgoing edge.
    x.at(i).at(j).at(out) = if long { "_" } else { "." }
  }
}

#let _consumeline(x, w, i, j, sep) = {
  let d = 0
  while d < 4 {
    // Load the current cell
    let cell = x.at(i).at(j)
    if type(cell) != array {
      return (x, w)
    }
    let style = upper(cell.at(d))
    
    // Check if there is a line to make in this direction.
    if style == "_" or style == "." {
      // No, try again in another direction.
      d += 1
      continue
    }
    
    // Produce and store a contiguous line
    let tail
    let head
    (x, tail) = _consumetoend(x, i, j, style, d, sep, true)
    (x, head) = _consumetoend(x, i, j, style, calc.rem(d + 2, 4), sep, false)
    w.push((style, ..head.rev(), ..tail))
  }
  return (x, w)
}
  
#let boxdraw-parse(txt, sep: 0.1) = {
  let x = txt.split("\n").map(l => { 
    l.clusters().map(c => {
      if c.match(WSREGEX) != none {
        return none
      }
      let r = CHARS.at(c, default: none)
      if r == none {
        return c
      } else {
        return r.codepoints()
      }
    })
  })
  let w = ()

  let i = 0
  while i < x.len() {
    let j = 0
    while j < x.at(i).len() {
      let c = x.at(i).at(j)
      if type(c) == array {
          (x, w) = _consumeline(x, w, i, j, sep)
      } else if type(c) == str {
        let j_txt = j + 1
        while j_txt < x.at(i).len() {
          let next_txt = x.at(i).at(j_txt)
          if type(next_txt) == str {
            x.at(i).at(j) += next_txt
            x.at(i).at(j_txt) = none
          } else {
            break
          }
          j_txt += 1
        }
      }
      j += 1
    }
    i += 1
  }

  return (grid: x, draw: w)
}

#let boxdraw-cetz(
  (grid: x, draw: w),
  line_height: 1.5,
  strokes: (
    T: (paint: black, thickness: 1pt),
    B: (paint: black, thickness: 2pt),
    D: (paint: black, thickness: 1pt, double: 1pt),
  )
) = cetz.canvas({
  import cetz.draw: *
  let measured = measure(raw("oheartns"))
  let dx = measured.width / 8
  let dy = measured.height * line_height

  for (style, (i0, j0), (i1, j1)) in w {
    let stroke = strokes.at(style)
    let double = stroke.remove("double", default: none)
    if double == none {
      line(
        (j0 * dx, -i0 * dy),
        (j1 * dx, -i1 * dy),
        stroke: stroke,
      )
    } else {
      let (tx, ty) = if j1 != j0 {
        (0pt, double)
      } else {
        (double, 0pt)
      }
      line(
        (j0 * dx + tx, -i0 * dy + ty),
        (j1 * dx + tx, -i1 * dy + ty),
        stroke: stroke,
      )
      line(
        (j0 * dx - tx, -i0 * dy - ty),
        (j1 * dx - tx, -i1 * dy - ty),
        stroke: stroke,
      )
    }
  }
  
  for (i, l) in x.enumerate() {
    for (j, c) in l.enumerate() {
      if type(c) == str {
        content(
          ((j - 0.5) * dx, -i * dy),
          raw(c),
          anchor: "west",
        )
      }
    }
  }
})

#let boxdraw(text, with: "cetz", ..args) = {
  let parsed = boxdraw-parse(text)
  if with == "cetz" {
    boxdraw-cetz(parsed, ..args)
  } else {
    assert(false, "Unknown drawing option: " + with)
  }
}

#show raw.where(lang: "boxdraw"): it => boxdraw(it.text)
#set text(size: 15pt)

```boxdraw
════════
```

```boxdraw
┌───────┐
│ Hello │
└───────┘
```

```boxdraw
══┐┏━━┓╠═╗
  ╽┃┏┓║║ ║
┏━╋┻┫┃┃║ ║
╿ ┗┳╋┻┛║ ║
├┐ ┞┸─╖╠═╣
╵└─┘══╝╚═╝
```

```boxdraw
┌───────────────────────────────────────┐
│hoearsothoear    asnheoanrshensaheanhea│
└───────────────────────────────────────┘
```