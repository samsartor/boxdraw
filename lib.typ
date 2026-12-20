// =========================================================
// BoxDraw — Seamless vector rendering for Unicode box-drawing diagrams
// https://github.com/samsartor/boxdraw
//
// Parsing algorithm adapted from https://github.com/MarkLodato/js-boxdrawing (MIT)
// =========================================================

#import "@preview/cetz:0.5.2"

/// Mapping from supported Unicode box-drawing characters (U+2500–U+256C) to
/// their four edge descriptors in Left, Up, Right, Down (LURD) order:
/// - `_` / `.`: long / short blank
/// - `t` / `T`: short / long light (regular)
/// - `b` / `B`: short / long heavy (bold)
/// - `d` / `D`: short / long double
/// - `l` / `L`: short / long left-side double line (used internally while consuming)
/// - `r` / `R`: short / long right-side double line (used internally while consuming)
#let CHARS = (
  " ": "____",
  "╴": "T___", "╸": "B___",
  "╵": "_T__", "╹": "_B__",
  "╶": "__T_", "╺": "__B_",
  "╷": "___T", "╻": "___B",
  "┘": "TT__", "┛": "BB__", "┙": "BT__", "┚": "TB__",
  "─": "T_T_", "━": "B_B_", "╾": "B_T_", "╼": "T_B_",
  "┐": "T__T", "┓": "B__B", "┑": "B__T", "┒": "T__B",
  "└": "_TT_", "┗": "_BB_", "┖": "_BT_", "┕": "_TB_",
  "│": "_T_T", "┃": "_B_B", "╿": "_B_T", "╽": "_T_B",
  "┌": "__TT", "┏": "__BB", "┍": "__BT", "┎": "__TB",
  "┴": "TTT_", "┻": "BBB_", "┵": "BTT_", "┸": "TBT_", "┶": "TTB_",
  "┺": "TBB_", "┷": "BTB_", "┹": "BBT_",
  "┤": "TT_T", "┫": "BB_B", "┥": "BT_T", "┦": "TB_T", "┧": "TT_B",
  "┨": "TB_B", "┪": "BT_B", "┩": "BB_T",
  "┬": "T_TT", "┳": "B_BB", "┭": "B_TT", "┮": "T_BT", "┰": "T_TB",
  "┲": "T_BB", "┱": "B_TB", "┯": "B_BT",
  "├": "_TTT", "┣": "_BBB", "┞": "_BTT", "┝": "_TBT", "┟": "_TTB",
  "┢": "_TBB", "┠": "_BTB", "┡": "_BBT",
  "┼": "TTTT", "╋": "BBBB", "┽": "BTTT", "╀": "TBTT", "┾": "TTBT", "╁": "TTTB",
  "╊": "TBBB", "╈": "BTBB", "╉": "BBTB", "╇": "BBBT",
  "╂": "TBTB", "┿": "BTBT", "╃": "BBTT", "╄": "TBBT", "╆": "TTBB", "╅": "BTTB",
  "═": "D.D.", "║": ".D.D",
  "╝": "dd..", "╚": ".dd.", "╔": "..dd", "╗": "d..d",
  "╜": "TD._", "╘": "_TD.", "╓": "._TD", "╕": "D._T",
  "╛": "DT_.", "╙": ".DT_", "╒": "_.DT", "╖": "T_.D",
  "╩": "ddd.", "╠": ".ddd", "╦": "d.dd", "╣": "dd.d",
  "╨": "TdT_", "╞": "_TdT", "╥": "T_Td", "╡": "dT_T",
  "╧": "dtd.", "╟": ".dtd", "╤": "d.dt", "╢": "td.d",
  "╬": "dddd", "╪": "dtdt", "╫": "tdtd",
)

/// Mapping from supported Unicode triangle and pointer arrowhead characters to
/// their direction (`"L"`, `"U"`, `"R"`, `"D"`), size (`"big"`, `"small"`),
/// and fill (`true` for black/filled, `false` for white/outlined).
#let ARROWS = (
  // Big filled (black) triangles
  "▲": (dir: "U", size: "big", filled: true),
  "▶": (dir: "R", size: "big", filled: true),
  "▼": (dir: "D", size: "big", filled: true),
  "◀": (dir: "L", size: "big", filled: true),
  // Big outlined (white) triangles
  "△": (dir: "U", size: "big", filled: false),
  "▷": (dir: "R", size: "big", filled: false),
  "▽": (dir: "D", size: "big", filled: false),
  "◁": (dir: "L", size: "big", filled: false),
  // Small filled (black) triangles
  "▴": (dir: "U", size: "small", filled: true),
  "▸": (dir: "R", size: "small", filled: true),
  "▾": (dir: "D", size: "small", filled: true),
  "◂": (dir: "L", size: "small", filled: true),
  // Small outlined (white) triangles
  "▵": (dir: "U", size: "small", filled: false),
  "▹": (dir: "R", size: "small", filled: false),
  "▿": (dir: "D", size: "small", filled: false),
  "◃": (dir: "L", size: "small", filled: false),
  // Left/right pointers (aliased to big triangles)
  "►": (dir: "R", size: "big", filled: true),
  "▻": (dir: "R", size: "big", filled: false),
  "◄": (dir: "L", size: "big", filled: true),
  "◅": (dir: "L", size: "big", filled: false),
)

/// Default arrowhead configuration:
/// - `big`: `(length, width)` in character-width units for big triangles and pointers
/// - `small`: `(length, width)` in character-width units for small triangles
/// - `stroke`: CeTZ stroke override (`auto` inherits from the connected line's
///   `strokes` entry, falling back to `strokes.T` when standalone)
/// - `outline-fill`: optional fill applied inside outlined (white) triangles in CeTZ
#let DEFAULT_ARROWS = (
  big: (length: 1.0, width: 0.9),
  small: (length: 0.68, width: 0.62),
  stroke: auto,
  outline-fill: none,
)

// Direction vectors (di, dj, opposite-edge-index) in L, U, R, D order.
#let _DIRS = (
  (0, -1, 2),
  (-1, 0, 3),
  (0, 1, 0),
  (1, 0, 1),
)

#let _DIR_INDEX = (L: 0, U: 1, R: 2, D: 3)

#let _resolve-arrows(arrows) = {
  if arrows == false or arrows == none {
    none
  } else if arrows == true or arrows == auto {
    DEFAULT_ARROWS
  } else if type(arrows) == dictionary {
    let merged = DEFAULT_ARROWS + arrows
    if type(merged.big) == dictionary {
      merged.big = DEFAULT_ARROWS.big + merged.big
    }
    if type(merged.small) == dictionary {
      merged.small = DEFAULT_ARROWS.small + merged.small
    }
    merged
  } else {
    assert(false, message: "arrows expects a bool, none, auto, or dictionary, got " + str(type(arrows)))
  }
}

#let _orig-edge(orig, i, j, dir) = {
  if i < 0 or i >= orig.len() or j < 0 or j >= orig.at(i).len() {
    return none
  }
  let cell = orig.at(i).at(j)
  if cell == none {
    return none
  }
  let e = upper(cell.at(dir))
  if e == "_" or e == "." { none } else { e }
}

#let _WSREGEX = regex("^\s$")

#let _swaprl(style) = {
  if style == "R" { "L" }
  else if style == "L" { "R" }
  else { style }
}

#let _tryconsume(found, expected, inn) = {
  if found == none { return none }
  let long = found == upper(found)
  let rel-expected = if inn { _swaprl(expected) } else { expected }
  if upper(found) == "D" {
    let remaining = if rel-expected == "R" { "l" }
      else if rel-expected == "L" { "r" }
      else { return none }
    return if long { upper(remaining) } else { remaining }
  } else if upper(found) == rel-expected {
    "_"
  } else {
    none
  }
}

#let _consumetoend(
  x,
  arrow-grid,
  i, j,
  style,
  out,
  sep,
  cellw, cellh,
  next,
) = {
  let (di, dj, inn) = _DIRS.at(out)

  let offset(out) = {
    let (di, dj, inn) = _DIRS.at(out)
    if style == "R" { (0.5 * dj * sep, -0.5 * di * sep) }
    else if style == "L" { (-0.5 * dj * sep, 0.5 * di * sep) }
    else { (0.0 * sep, 0.0 * sep) }
  }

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
    let in-bounds = i >= 0 and i < x.len() and j >= 0 and j < x.at(i).len()
    let inn-cell = if in-bounds {
      x.at(i).at(j)
    } else {
      none
    }
    let inn-style = if type(inn-cell) == array {
      inn-cell.at(inn)
    } else {
      none
    }

    // Try to consume the incoming edge
    let consumed = _tryconsume(inn-style, style, true)
    if consumed == none {
      let (oi, oj) = offset(out)
      let arrow = if arrow-grid != none and in-bounds {
        arrow-grid.at(i).at(j)
      } else {
        none
      }
      if arrow != none and out == arrow.dir-idx {
        // Entering an arrowhead from its tail: extend stem to the base.
        let overlap = if arrow.filled {
          if style == "R" or style == "L" {
            arrow.double-overlap
          } else {
            arrow.single-overlap
          }
        } else {
          0 * arrow.base-dist
        }
        let dist = arrow.base-dist + overlap
        let half-cell = if di != 0 { 0.5 * cellh } else { 0.5 * cellw }
        if dist >= -half-cell {
          nodes.push((i * cellh + di * dist + oi, j * cellw + dj * dist + oj))
        } else {
          nodes.push((i * cellh - 0.5 * di * cellh + oi, j * cellw - 0.5 * dj * cellw + oj))
        }
        return (x, nodes)
      } else if arrow != none and arrow.has-stem and not arrow.snapped and out == calc.rem(arrow.dir-idx + 2, 4) {
        // Mid-line arrow: line leaving from the tip side meets the tip.
        let (adi, adj, _) = _DIRS.at(arrow.dir-idx)
        let half-cell = if adi != 0 { 0.5 * cellh } else { 0.5 * cellw }
        if arrow.tip-dist <= half-cell {
          nodes.push((i * cellh + adi * arrow.tip-dist + oi, j * cellw + adj * arrow.tip-dist + oj))
        } else {
          nodes.push((i * cellh - 0.5 * di * cellh + oi, j * cellw - 0.5 * dj * cellw + oj))
        }
        return (x, nodes)
      }
      // Cannot connect to the incoming edge; end at the cell boundary.
      nodes.push((i * cellh - 0.5 * di * cellh + oi, j * cellw - 0.5 * dj * cellw + oj))
      return (x, nodes)
    } else {
      x.at(i).at(j).at(inn) = consumed
    }

    // Relative outgoing directions to try in priority order
    let rel-outs = if style == "R" { (1, 0, -1) }
      else if style == "L" { (-1, 0, 1) }
      else { (0, 1, -1) }

    // Try to consume an outgoing edge
    let consumed
    let out-style
    let next-out
    for rel-out in rel-outs {
      next-out = calc.rem-euclid(rel-out + out, 4)
      out-style = x.at(i).at(j).at(next-out)
      consumed = _tryconsume(out-style, style, false)
      if consumed != none {
        break
      }
    }

    if consumed == none {
      // No outgoing edge to connect to; end at the cell center (or short stop).
      let (oi, oj) = offset(out)
      if inn-style == upper(inn-style) {
        nodes.push((i * cellh + oi, j * cellw + oj))
      } else {
        nodes.push((i * cellh - 0.5 * di * sep + oi, j * cellw - 0.5 * dj * sep + oj))
      }
      return (x, nodes)
    }

    // Mark the outgoing edge as consumed
    x.at(i).at(j).at(next-out) = consumed

    // Record a corner node when direction changes
    if out != next-out {
      let (oi0, oj0) = offset(out)
      let (oi1, oj1) = offset(next-out)
      let oi = if calc.abs(oi0) > calc.abs(oi1) { oi0 } else { oi1 }
      let oj = if calc.abs(oj0) > calc.abs(oj1) { oj0 } else { oj1 }

      out = next-out
      (di, dj, inn) = _DIRS.at(out)

      nodes.push((i * cellh + oi, j * cellw + oj))
    }
  }
}

#let _consumeline(
  x,
  arrow-grid,
  w,
  i, j,
  sep,
  cellw, cellh,
) = {
  for d in range(4).rev() {
    let cell = x.at(i).at(j)
    if type(cell) != array {
      return (x, w)
    }
    let style = upper(cell.at(d))

    let styles = if style == "_" or style == "." {
      ()
    } else if style == "D" {
      ("R", "L")
    } else {
      (style,)
    }

    for style in styles {
      let tail
      let head
      (x, tail) = _consumetoend(x, arrow-grid, i, j, style, d, sep, cellw, cellh, true)
      (x, head) = _consumetoend(x, arrow-grid, i, j, _swaprl(style), calc.rem(d + 2, 4), sep, cellw, cellh, false)
      w.push((style, ..head.rev(), ..tail))
    }
  }
  return (x, w)
}

/// Parse a string containing Unicode box-drawing characters into a text grid,
/// a list of contiguous vector polylines, and a list of vector arrowheads.
///
/// Returns a dictionary `(grid: array, draw: array, arrows: array)` where:
/// - `grid` is a 2D array of remaining text runs (`str`), `none`, or consumed
///   edge arrays.
/// - `draw` is an array of `(style, ..points)` tuples, where `style` is one of
///   `"T"` (light), `"B"` (heavy), `"L"` or `"R"` (the two parallel strokes of
///   a double line), and each point is `(y, x)` in the coordinate space defined
///   by `cellh` and `cellw`.
/// - `arrows` is an array of `(style, dir, size, filled, points)` dictionaries
///   where `points` is the 3 triangle vertices `((y0, x0), (y1, x1), (y2, x2))`
///   in the same `(y, x)` coordinate space as `draw`.
///
/// - txt (str): Input text containing Unicode box-drawing characters and labels.
/// - sep (length, float): Distance between the two parallel lines of a double stroke.
/// - cellw (length, float): Width of one monospace character cell.
/// - cellh (length, float): Height of one monospace character row.
/// - arrows (bool, none, auto, dictionary): Arrowhead parsing configuration.
///   Pass `false` or `none` to leave triangle characters as plain text.
/// -> dictionary
#let boxdraw-parse(
  txt,
  sep,
  cellw,
  cellh,
  arrows: true,
) = {
  let arrow-cfg = _resolve-arrows(arrows)
  let raw-lines = txt.split("\n").map(l => l.clusters())
  let orig = raw-lines.map(line => line.map(c => {
    let r = CHARS.at(c, default: none)
    if r == none { none } else { r.codepoints() }
  }))

  let ux = cellw
  let uy = if type(cellw) == length { cellw } else { cellw * 0.6 }

  let arrow-grid = if arrow-cfg == none {
    none
  } else {
    raw-lines.enumerate().map(((i, line)) => line.enumerate().map(((j, c)) => {
      let info = ARROWS.at(c, default: none)
      if info == none {
        return none
      }
      let dir-idx = _DIR_INDEX.at(info.dir)
      let (di, dj, opp) = _DIRS.at(dir-idx)
      let in-edge = _orig-edge(orig, i - di, j - dj, dir-idx)
      let has-stem = in-edge != none
      let style = if in-edge == "B" { "B" }
        else if in-edge == "D" { "R" }
        else { "T" }

      let front-back = _orig-edge(orig, i + di, j + dj, opp)
      let perp1 = calc.rem(dir-idx + 1, 4)
      let perp2 = calc.rem(dir-idx + 3, 4)
      let front-p1 = _orig-edge(orig, i + di, j + dj, perp1)
      let front-p2 = _orig-edge(orig, i + di, j + dj, perp2)
      let has-front-wall = front-back == none and (front-p1 != none or front-p2 != none)
      let front-wall-double = front-p1 == "D" or front-p2 == "D"
      let snapped = has-stem and has-front-wall

      let dims = arrow-cfg.at(info.size)
      let len-unit = if di != 0 { uy } else { ux }
      let wid-unit = if di != 0 { ux } else { uy }
      let len-axis = dims.length * len-unit
      let half-wid = 0.5 * dims.width * wid-unit
      if in-edge == "D" and half-wid < 0.5 * sep {
        half-wid = 0.5 * sep
      }

      let full-cell = if di != 0 { cellh } else { cellw }
      let tip-dist = if snapped {
        full-cell - (if front-wall-double { 0.5 * sep } else { 0 * sep })
      } else {
        0.5 * len-axis
      }
      let base-dist = tip-dist - len-axis

      let cy = i * cellh
      let cx = j * cellw
      let tip = (cy + di * tip-dist, cx + dj * tip-dist)
      let bcy = cy + di * base-dist
      let bcx = cx + dj * base-dist
      let base1 = (bcy - dj * half-wid, bcx + di * half-wid)
      let base2 = (bcy + dj * half-wid, bcx - di * half-wid)

      let single-overlap = 0.2 * len-axis
      let double-overlap = if in-edge == "D" and half-wid > 0 * sep {
        let ratio = 1 - (0.5 * sep) / half-wid
        if ratio > 0 { calc.min(0.15 * len-axis, 0.5 * ratio * len-axis) } else { 0 * len-axis }
      } else {
        0 * len-axis
      }

      (
        style: style,
        dir: info.dir,
        dir-idx: dir-idx,
        size: info.size,
        filled: info.filled,
        has-stem: has-stem,
        snapped: snapped,
        tip-dist: tip-dist,
        base-dist: base-dist,
        single-overlap: single-overlap,
        double-overlap: double-overlap,
        points: (tip, base1, base2),
      )
    }))
  }

  let x = raw-lines.enumerate().map(((i, line)) => {
    line.enumerate().map(((j, c)) => {
      if c.match(_WSREGEX) != none {
        return none
      }
      if arrow-grid != none and arrow-grid.at(i).at(j) != none {
        return none
      }
      let r = orig.at(i).at(j)
      if r == none {
        return c
      } else {
        return r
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
        (x, w) = _consumeline(x, arrow-grid, w, i, j, sep, cellw, cellh)
      } else if type(c) == str {
        let j-txt = j + 1
        while j-txt < x.at(i).len() {
          let next-txt = x.at(i).at(j-txt)
          if type(next-txt) == str {
            x.at(i).at(j) += next-txt
            x.at(i).at(j-txt) = none
          } else {
            break
          }
          j-txt += 1
        }
      }
      j += 1
    }
    i += 1
  }

  let parsed-arrows = ()
  if arrow-grid != none {
    for row in arrow-grid {
      for a in row {
        if a != none {
          parsed-arrows.push((
            style: a.style,
            dir: a.dir,
            size: a.size,
            filled: a.filled,
            points: a.points,
          ))
        }
      }
    }
  }

  return (grid: x, draw: w, arrows: parsed-arrows)
}

/// Default CeTZ stroke styles for each line kind:
/// - `T`: light (thin) single lines
/// - `B`: heavy (bold) single lines
/// - `R` / `L`: right-hand and left-hand strands of double lines
#let DEFAULT_STROKES = (
  T: (paint: black, thickness: 1pt),
  R: (paint: black, thickness: 1pt),
  L: (paint: black, thickness: 1pt),
  B: (paint: black, thickness: 2pt),
)

/// Default SVG `stroke-width` values (in character-cell user units) used during
/// HTML export for each line kind (`T`, `R`, `L`, `B`).
#let DEFAULT_HTML_STROKES = (
  T: 0.12,
  R: 0.12,
  L: 0.12,
  B: 0.24,
)

/// Minimal layout CSS required for HTML export so `.boxdraw-svg` aligns cleanly
/// over the underlying `<pre>` block.
///
/// Customize padding via `--boxdraw-pad-x` and `--boxdraw-pad-y`, and add your
/// own colors, borders, or background to `.boxdraw`.
#let BOXDRAW_CSS = ".boxdraw {
  --boxdraw-pad-y: 0px;
  --boxdraw-pad-x: 0px;
  position: relative;
  display: block;
  max-width: 100%;
  overflow-x: auto;
  font-family: ui-monospace, monospace;
  padding: var(--boxdraw-pad-y) var(--boxdraw-pad-x);
  line-height: var(--boxdraw-line-height);
}
.boxdraw pre {
  margin: 0;
  padding: 0;
  background: transparent;
  color: inherit;
  border-radius: 0;
  overflow: visible;
  line-height: inherit;
  font-size: inherit;
  font-family: inherit;
}
.boxdraw code {
  color: inherit;
  background: none;
  padding: 0;
  font: inherit;
}
.boxdraw-svg {
  position: absolute;
  left: var(--boxdraw-pad-x);
  top: var(--boxdraw-pad-y);
  width: calc(var(--boxdraw-cols) * 1ch);
  height: calc(var(--boxdraw-rows) * var(--boxdraw-line-height) * 1em);
  overflow: visible;
  pointer-events: none;
}"

/// Emit an inline `<style>` element containing `BOXDRAW_CSS` when exporting to
/// HTML. Evaluates to `none` on paged targets (PDF, PNG, SVG), so it is safe to
/// include unconditionally in multi-target documents.
///
/// - extra (str): Optional additional CSS appended after `BOXDRAW_CSS`.
/// -> content
#let boxdraw-style(extra: "") = context {
  if target() == "html" {
    let css = if extra == "" { BOXDRAW_CSS } else { BOXDRAW_CSS + "\n" + extra }
    html.elem("style", css)
  }
}

#let _to-num(v) = {
  if type(v) == length {
    if v.em != 0 { v.to-absolute().pt() } else { v.pt() }
  } else {
    v
  }
}

// Inset the slanted sides and tip of an outlined triangle by half its stroke
// thickness so the outer miter tip lands cleanly at the nominal tip vertex
// while the base centerline stays aligned with any incoming stem.
// Returns `(points, effective-thickness)` where `effective-thickness` is
// optionally clamped (when `clamp-thickness` is true) so heavy stems do not
// collapse the hollow interior of small outlined triangles.
#let _inset-triangle(points, thickness, clamp-thickness: false) = {
  let (tip, base1, base2) = points
  let unit = if type(thickness) == length { 1pt } else { 1 }
  let t = _to-num(thickness)
  if t <= 0 {
    return (points, thickness)
  }
  let ty = _to-num(tip.at(0))
  let tx = _to-num(tip.at(1))
  let b1y = _to-num(base1.at(0))
  let b1x = _to-num(base1.at(1))
  let b2y = _to-num(base2.at(0))
  let b2x = _to-num(base2.at(1))

  let bcy = 0.5 * (b1y + b2y)
  let bcx = 0.5 * (b1x + b2x)
  let ay = ty - bcy
  let ax = tx - bcx
  let L = calc.sqrt(ay * ay + ax * ax)
  let py = b1y - bcy
  let px = b1x - bcx
  let hw = calc.sqrt(py * py + px * px)
  if L <= 0 or hw <= 0 {
    return (points, thickness)
  }

  let s = calc.sqrt(L * L + hw * hw)
  let sin-theta = hw / s
  if clamp-thickness {
    let max-t = 0.68 * L / (0.5 + 1 / sin-theta)
    if t > max-t {
      t = max-t
    }
  }
  let dt = calc.min(0.5 * t / sin-theta, 0.75 * L)
  let scale = (L - dt) / L
  let uay = ay / L
  let uax = ax / L
  let hw-in = hw * scale
  let upy = py / hw
  let upx = px / hw

  (
    (
      ((ty - dt * uay) * unit, (tx - dt * uax) * unit),
      ((bcy + hw-in * upy) * unit, (bcx + hw-in * upx) * unit),
      ((bcy - hw-in * upy) * unit, (bcx - hw-in * upx) * unit),
    ),
    t * unit,
  )
}

#let _resolve-cetz-arrow-stroke(strokes, arrow-style, override) = {
  let base = stroke(strokes.at(arrow-style))
  let paint = if base.paint == auto { black } else { base.paint }
  let thickness = if base.thickness == auto { 1pt } else { base.thickness }
  if override == auto {
    stroke(
      paint: paint,
      thickness: thickness,
      cap: base.cap,
      join: if base.join == auto { "miter" } else { base.join },
      dash: base.dash,
      miter-limit: base.miter-limit,
    )
  } else {
    let ov = stroke(override)
    stroke(
      paint: if ov.paint == auto { paint } else { ov.paint },
      thickness: if ov.thickness == auto { thickness } else { ov.thickness },
      cap: ov.cap,
      join: if ov.join == auto { "miter" } else { ov.join },
      dash: ov.dash,
      miter-limit: ov.miter-limit,
    )
  }
}

/// Render a parsed diagram (as returned by `boxdraw-parse`) onto a CeTZ canvas.
///
/// - parsed (dictionary): Dictionary `(grid: ..., draw: ..., arrows: ...)` from `boxdraw-parse`.
/// - cellw (length): Width of one monospace character cell.
/// - cellh (length): Height of one monospace character row.
/// - strokes (dictionary): Stroke definitions keyed by `"T"`, `"R"`, `"L"`, `"B"`.
///   Missing keys fall back to `DEFAULT_STROKES`.
/// - fill (none, color, gradient, tiling): Optional fill applied to closed shapes.
/// - arrows (bool, none, auto, dictionary): Arrowhead styling configuration
///   (uses `stroke` and `outline-fill` from `DEFAULT_ARROWS`; pass `false` or
///   `none` to skip rendering `parsed.arrows`).
/// -> content
#let boxdraw-cetz(
  parsed,
  cellw,
  cellh,
  strokes: DEFAULT_STROKES,
  fill: none,
  arrows: DEFAULT_ARROWS,
) = {
  let (grid: x, draw: w) = parsed
  let parsed-arrows = parsed.at("arrows", default: ())
  let arrow-cfg = _resolve-arrows(arrows)
  let strokes = DEFAULT_STROKES + strokes
  cetz.canvas({
    for (style, ..points) in w {
      let stroke = strokes.at(style)
      let closed = points.last() == points.first()
      cetz.draw.line(
        ..points.map(((i, j)) => (j, -i)),
        stroke: stroke,
        close: closed,
        fill: if closed { fill } else { none },
      )
    }

    if arrow-cfg != none {
      for arrow in parsed-arrows {
        let resolved = _resolve-cetz-arrow-stroke(strokes, arrow.style, arrow-cfg.stroke)
        if arrow.filled {
          cetz.draw.line(
            ..arrow.points.map(((i, j)) => (j, -i)),
            stroke: none,
            close: true,
            fill: resolved.paint,
          )
        } else {
          let clamp = arrow-cfg.stroke == auto or stroke(arrow-cfg.stroke).thickness == auto
          let (pts, eff-t) = _inset-triangle(arrow.points, resolved.thickness, clamp-thickness: clamp)
          let outline-stroke = stroke(
            paint: resolved.paint,
            thickness: eff-t,
            cap: resolved.cap,
            join: resolved.join,
            dash: resolved.dash,
            miter-limit: resolved.miter-limit,
          )
          cetz.draw.line(
            ..pts.map(((i, j)) => (j, -i)),
            stroke: outline-stroke,
            close: true,
            fill: arrow-cfg.outline-fill,
          )
        }
      }
    }

    for (i, l) in x.enumerate() {
      for (j, c) in l.enumerate() {
        if type(c) == str {
          cetz.draw.content(
            ((j - 0.5) * cellw, -i * cellh),
            text(top-edge: "cap-height", bottom-edge: "baseline", raw(c)),
            anchor: "west",
          )
        }
      }
    }
  })
}

#let _boxdraw-html-text(text, arrows: true) = text.split("\n").map(line => {
  line.clusters().map(c => {
    if CHARS.at(c, default: none) != none {
      " "
    } else if arrows and ARROWS.at(c, default: none) != none {
      " "
    } else {
      c
    }
  }).join("")
}).join("\n")

#let _boxdraw-svg-num(n) = {
  // Typst formats negative numbers with a typographic minus (U+2212),
  // whereas SVG path data and viewBox attributes require ASCII hyphens.
  if n < 0 { "-" + str(-n) } else { str(n) }
}

#let _boxdraw-svg-path(points, closed: false) = {
  let d = points.enumerate().map(((idx, point)) => {
    let (i, j) = point
    (if idx == 0 { "M " } else { "L " }) + _boxdraw-svg-num(j) + " " + _boxdraw-svg-num(i)
  }).join(" ")
  if closed { d + " Z" } else { d }
}

/// Render a parsed diagram as an HTML `<div class="boxdraw">` combining a
/// selectable `<pre><code>` text layer (with box-drawing characters replaced by
/// spaces) and an aligned `<svg class="boxdraw-svg">` vector overlay.
///
/// The wrapper sets `--boxdraw-cols`, `--boxdraw-rows`, and
/// `--boxdraw-line-height` CSS custom properties, and SVG paths use
/// `stroke="currentColor"` so lines inherit the surrounding text color.
///
/// - text (str): Original source text.
/// - parsed (dictionary): Dictionary `(grid: ..., draw: ..., arrows: ...)` from `boxdraw-parse`.
/// - line-height (float): CSS line-height multiplier for the grid.
/// - strokes (dictionary): SVG `stroke-width` values keyed by `"T"`, `"R"`, `"L"`, `"B"`.
///   Missing keys fall back to `DEFAULT_HTML_STROKES`.
/// - arrows (bool, none, auto, dictionary): Whether to render arrowheads as SVG paths
///   and blank them in the underlying `<pre>` layer.
/// -> content
#let boxdraw-html(
  text,
  parsed,
  line-height,
  strokes: DEFAULT_HTML_STROKES,
  arrows: true,
) = {
  let (grid: x, draw: w) = parsed
  let parsed-arrows = parsed.at("arrows", default: ())
  let arrows-enabled = _resolve-arrows(arrows) != none
  let strokes = DEFAULT_HTML_STROKES + strokes
  let rows = x.len()
  let cols = if rows == 0 { 0 } else { x.map(l => l.len()).fold(0, calc.max) }
  let paths = {
    for (style, ..points) in w {
      let closed = points.last() == points.first()
      html.elem("path", attrs: (
        d: _boxdraw-svg-path(points, closed: closed),
        fill: "none",
        stroke: "currentColor",
        "stroke-width": _boxdraw-svg-num(strokes.at(style, default: 0.12)),
        "stroke-linecap": "butt",
        "stroke-linejoin": "miter",
      ))
    }
    if arrows-enabled {
      for arrow in parsed-arrows {
        if arrow.filled {
          html.elem("path", attrs: (
            d: _boxdraw-svg-path(arrow.points, closed: true),
            fill: "currentColor",
            stroke: "none",
          ))
        } else {
          let sw = strokes.at(arrow.style, default: 0.12)
          let (pts, eff-sw) = _inset-triangle(arrow.points, sw, clamp-thickness: true)
          html.elem("path", attrs: (
            d: _boxdraw-svg-path(pts, closed: true),
            fill: "none",
            stroke: "currentColor",
            "stroke-width": _boxdraw-svg-num(eff-sw),
            "stroke-linejoin": "miter",
          ))
        }
      }
    }
  }

  html.elem("div", attrs: (
    class: "boxdraw",
    style: "--boxdraw-cols: " + str(cols) + "; --boxdraw-rows: " + str(rows) + "; --boxdraw-line-height: " + str(line-height) + ";",
  ), {
    raw(_boxdraw-html-text(text, arrows: arrows-enabled), block: true)
    html.elem("svg", attrs: (
      class: "boxdraw-svg",
      xmlns: "http://www.w3.org/2000/svg",
      viewBox: _boxdraw-svg-num(-0.5) + " " + _boxdraw-svg-num(-0.5 * line-height) + " " + str(cols) + " " + _boxdraw-svg-num(rows * line-height),
      preserveAspectRatio: "none",
      "aria-hidden": "true",
      focusable: "false",
    ), paths)
  })
}

#let _default-cetz-strokes(paint) = (
  T: (paint: paint, thickness: 1pt),
  R: (paint: paint, thickness: 1pt),
  L: (paint: paint, thickness: 1pt),
  B: (paint: paint, thickness: 2pt),
)

/// Render a Unicode box-drawing diagram as seamless vector graphics.
///
/// Accepts either a plain `str` or a `raw` block, making it convenient both for
/// direct calls (`#boxdraw(```...```)`) and as a show rule:
/// ```typst
/// #show raw.where(lang: "boxdraw"): boxdraw
/// #show raw.where(lang: "tree"): boxdraw
/// ```
///
/// - body (str, content): Source string or `raw` element containing Unicode
///   box-drawing characters and optional text labels.
/// - with (auto, str): Backend renderer:
///   - `auto`: chooses `"html"` when `target() == "html"`, otherwise `"cetz"`.
///   - `"cetz"`: draws vector lines and monospace text onto a CeTZ canvas.
///   - `"html"`: emits a `<div class="boxdraw">` with `<pre>` + `<svg>`.
/// - line-height (float): Vertical spacing of each character row as a multiple
///   of the font height (`1.5` by default).
/// - sep (auto, length, float): Spacing between the two parallel lines of a
///   double stroke (`2pt` for `"cetz"`, `0.14` character units for `"html"`).
/// - strokes (auto, dictionary): Stroke styles for `"cetz"` rendering, keyed by
///   `"T"` (light), `"B"` (heavy), `"R"` and `"L"` (double-line strands). When
///   `auto`, uses the current `text.fill` color (`1pt` for light/double, `2pt`
///   for heavy). Partial dictionaries are merged over the defaults.
/// - html-strokes (dictionary): SVG `stroke-width` values (in character units)
///   for `"html"` rendering, keyed by `"T"`, `"R"`, `"L"`, `"B"`. Partial
///   dictionaries are merged over `DEFAULT_HTML_STROKES`.
/// - fill (none, color, gradient, tiling): Fill applied to closed shapes in
///   `"cetz"` rendering.
/// - arrows (bool, none, auto, dictionary): Render Unicode triangle/pointer
///   arrowheads (`▲▶▼◀ △▷▽◁ ▴▸▾◂ ▵▹▿◃ ►▻◄◅`) as vectors. Pass `false` or `none`
///   to leave them as raw monospace text, or a dictionary overriding
///   `DEFAULT_ARROWS` (`big`, `small`, and CeTZ-only `stroke`, `outline-fill`).
/// -> content
#let boxdraw(
  body,
  with: auto,
  line-height: 1.5,
  sep: auto,
  strokes: auto,
  html-strokes: DEFAULT_HTML_STROKES,
  fill: none,
  arrows: true,
) = {
  let src = if type(body) == content and body.func() == raw {
    body.text
  } else {
    assert(
      type(body) == str,
      message: "boxdraw expects a string or raw block, got " + str(type(body)),
    )
    body
  }

  if with == auto {
    return context boxdraw(
      src,
      with: if target() == "html" { "html" } else { "cetz" },
      line-height: line-height,
      sep: sep,
      strokes: strokes,
      html-strokes: html-strokes,
      fill: fill,
      arrows: arrows,
    )
  } else if with == "html" {
    let cellw = 1
    let cellh = line-height
    let html-sep = if sep == auto { 0.14 } else { sep }
    let parsed = boxdraw-parse(src, html-sep, cellw, cellh, arrows: arrows)
    boxdraw-html(src, parsed, line-height, strokes: html-strokes, arrows: arrows)
  } else if with == "cetz" {
    context {
      let measured = measure(raw("oheartns"))
      let cellw = measured.width / 8
      let cellh = measured.height * line-height
      let cetz-sep = if sep == auto { 2pt } else { sep }
      let base-strokes = _default-cetz-strokes(text.fill)
      let resolved-strokes = if strokes == auto {
        base-strokes
      } else {
        base-strokes + strokes
      }
      let parsed = boxdraw-parse(src, cetz-sep, cellw, cellh, arrows: arrows)
      boxdraw-cetz(parsed, cellw, cellh, strokes: resolved-strokes, fill: fill, arrows: arrows)
    }
  } else {
    assert(false, message: "Unknown drawing option: " + repr(with))
  }
}
