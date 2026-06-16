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

#let _swaprl(style) = {
  if style == "R" { "L" }
  else if style == "L" { "R" }
  else { style }
}

#let _tryconsume(found, expected, inn) = {
  if found == none { return none }
  let long = found == upper(found)
  let rel_expected = if inn { _swaprl(expected) } else { expected }
  if upper(found) == "D" {
    let remaining = if rel_expected == "R" { "l" } 
      else if rel_expected == "L" { "r" }
      else { return none }
    return if long { upper(remaining) } else { remaining }
  } else if upper(found) == rel_expected {
    "_"
  } else {
    none
  }
}

#let _consumetoend(
  // The current grid
  x,
  // The current coordinate
  i, j,
  // The current line style
  style,
  // The direction to move in, index of LURD
  out,
  // How much space between double lines
  sep,
  // The grid cell sizes
  cellw, cellh,
  // Whether to start with the next cell, or at the current cell
  next,
) = {
  let (di, dj, inn) = DIRS.at(out)
  let (oi, oj) = if style == "R" { (0.5*dj*sep, -0.5*di*sep) }
    else if style == "L" { (-0.5*dj*sep, 0.5*di*sep) }
    else { (0pt, 0pt) }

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
    if inn_cell == none {
      none
    } else {
      inn_style = inn_cell.at(inn)
    }

    // Try to consume the incoming edge
    let consumed = _tryconsume(inn_style, style, true)
    if consumed == none {
      // We can't connect to the incoming edge, end at the halfway point.
      nodes.push((i*cellh - 0.5*di*cellh + oi, j*cellw - 0.5*dj*cellw + oj))
      return (x, nodes);
    } else {
      x.at(i).at(j).at(inn) = consumed
    }

    // Look at the outgoing edge.
    let out_style = x.at(i).at(j).at(out);

    // Try to consume the incoming edge
    let consumed = _tryconsume(out_style, style, false)
    if consumed == none {
      // We can't connect to the outgoing edge, end at the center.
      if inn_style == upper(inn_style) {
        nodes.push((i*cellh + oi, j*cellw + oj))
      } else {
        // Short edge, don't connect all the way
        nodes.push((i*cellh - 0.5*di*sep + oi, j*cellw - 0.5*dj*sep + oj))
      }
      return (x, nodes);
    } else {
      x.at(i).at(j).at(out) = consumed
    }
  }
}

#let _consumeline(
  // The current grid
  x,
  // The current draw instructions
  w, 
  // The current coordinate
  i, j,
  // How much space between double lines
  sep,
  // The grid cell sizes
  cellw, cellh,
) = {
  for d in range(4).rev() {
    // Load the current cell
    let cell = x.at(i).at(j)
    if type(cell) != array {
      return (x, w)
    }
    let style = upper(cell.at(d))
    
    // Check if there is a line to make in this direction.
    let styles = if style == "_" or style == "." {
      ()
    } else if style == "D" {
      ("R", "L")
    } else {
      (style,)
    }
    
    // Produce and store contiguous lines
    for style in styles {
      let tail
      let head
      (x, tail) = _consumetoend(x, i, j, style, d, sep, cellw, cellh, true)
      (x, head) = _consumetoend(x, i, j, _swaprl(style), calc.rem(d + 2, 4), sep, cellw, cellh, false)
      w.push((style, ..head.rev(), ..tail))
    }
  }
  return (x, w)
}
  
#let boxdraw-parse(
  // The text to parse
  txt,
  // How much space between double lines
  sep,
  // The grid cell sizes
  cellw, cellh,
) = {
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
          (x, w) = _consumeline(x, w, i, j, sep, cellw, cellh)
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

#let DEFAULT_STROKES = (
  T: (paint: black, thickness: 1pt),
  R: (paint: red, thickness: 1pt),
  L: (paint: blue, thickness: 1pt),
  B: (paint: black, thickness: 2pt),
)

#let boxdraw-cetz(
  // The parsed data to draw
  (grid: x, draw: w),
  // The grid cell sizes
  cellw, cellh,
  // Styling for each line type
  strokes: DEFAULT_STROKES,
) = cetz.canvas({
  import cetz.draw: *

  for (style, ..points) in w {
    let stroke = strokes.at(style)
    line(
      ..points.map(((i, j)) => (j, -i)),
      stroke: stroke,
    )
  }
  
  for (i, l) in x.enumerate() {
    for (j, c) in l.enumerate() {
      if type(c) == str {
        content(
          ((j - 0.5)*cellw, -i*cellh),
          raw(c),
          anchor: "west",
        )
      }
    }
  }
})

#let boxdraw(
  text,
  with: "cetz",
  line-height: 1.5,
  sep: 2pt,
  strokes: DEFAULT_STROKES,
) = {
  let measured = measure(raw("oheartns"))
  let cellw = measured.width / 8
  let cellh = measured.height * line-height
  let parsed = boxdraw-parse(text, sep, cellw, cellh)
  if with == "cetz" {
    boxdraw-cetz(parsed, cellw, cellh, strokes: strokes)
  } else {
    assert(false, "Unknown drawing option: " + with)
  }
}

#show raw.where(lang: "boxdraw"): it => boxdraw(it.text)
#set text(size: 15pt)

```boxdraw
═════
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