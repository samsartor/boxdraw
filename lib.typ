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

// Direction vectors (di, dj, opposite-edge-index) in L, U, R, D order.
#let _DIRS = (
  (0, -1, 2),
  (-1, 0, 3),
  (0, 1, 0),
  (1, 0, 1),
)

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
    let inn-cell = if i < 0 or i >= x.len() or j < 0 or j >= x.at(i).len() {
      none
    } else {
      x.at(i).at(j)
    }
    let inn-style = if type(inn-cell) == array {
      inn-cell.at(inn)
    } else {
      none
    }

    // Try to consume the incoming edge
    let consumed = _tryconsume(inn-style, style, true)
    if consumed == none {
      // Cannot connect to the incoming edge; end at the cell boundary.
      let (oi, oj) = offset(out)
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
      (x, tail) = _consumetoend(x, i, j, style, d, sep, cellw, cellh, true)
      (x, head) = _consumetoend(x, i, j, _swaprl(style), calc.rem(d + 2, 4), sep, cellw, cellh, false)
      w.push((style, ..head.rev(), ..tail))
    }
  }
  return (x, w)
}

/// Parse a string containing Unicode box-drawing characters into a text grid
/// and a list of contiguous vector polylines.
///
/// Returns a dictionary `(grid: array, draw: array)` where:
/// - `grid` is a 2D array of remaining text runs (`str`), `none`, or consumed
///   edge arrays.
/// - `draw` is an array of `(style, ..points)` tuples, where `style` is one of
///   `"T"` (light), `"B"` (heavy), `"L"` or `"R"` (the two parallel strokes of
///   a double line), and each point is `(y, x)` in the coordinate space defined
///   by `cellh` and `cellw`.
///
/// - txt (str): Input text containing Unicode box-drawing characters and labels.
/// - sep (length, float): Distance between the two parallel lines of a double stroke.
/// - cellw (length, float): Width of one monospace character cell.
/// - cellh (length, float): Height of one monospace character row.
/// -> dictionary
#let boxdraw-parse(
  txt,
  sep,
  cellw,
  cellh,
) = {
  let x = txt.split("\n").map(l => {
    l.clusters().map(c => {
      if c.match(_WSREGEX) != none {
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

  return (grid: x, draw: w)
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

/// Render a parsed diagram (as returned by `boxdraw-parse`) onto a CeTZ canvas.
///
/// - parsed (dictionary): Dictionary `(grid: ..., draw: ...)` from `boxdraw-parse`.
/// - cellw (length): Width of one monospace character cell.
/// - cellh (length): Height of one monospace character row.
/// - strokes (dictionary): Stroke definitions keyed by `"T"`, `"R"`, `"L"`, `"B"`.
///   Missing keys fall back to `DEFAULT_STROKES`.
/// - fill (none, color, gradient, tiling): Optional fill applied to closed shapes.
/// -> content
#let boxdraw-cetz(
  parsed,
  cellw,
  cellh,
  strokes: DEFAULT_STROKES,
  fill: none,
) = {
  let (grid: x, draw: w) = parsed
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

#let _boxdraw-html-text(text) = text.split("\n").map(line => {
  line.clusters().map(c => {
    if CHARS.at(c, default: none) == none { c } else { " " }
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
/// - parsed (dictionary): Dictionary `(grid: ..., draw: ...)` from `boxdraw-parse`.
/// - line-height (float): CSS line-height multiplier for the grid.
/// - strokes (dictionary): SVG `stroke-width` values keyed by `"T"`, `"R"`, `"L"`, `"B"`.
///   Missing keys fall back to `DEFAULT_HTML_STROKES`.
/// -> content
#let boxdraw-html(
  text,
  parsed,
  line-height,
  strokes: DEFAULT_HTML_STROKES,
) = {
  let (grid: x, draw: w) = parsed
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
  }

  html.elem("div", attrs: (
    class: "boxdraw",
    style: "--boxdraw-cols: " + str(cols) + "; --boxdraw-rows: " + str(rows) + "; --boxdraw-line-height: " + str(line-height) + ";",
  ), {
    raw(_boxdraw-html-text(text), block: true)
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
/// -> content
#let boxdraw(
  body,
  with: auto,
  line-height: 1.5,
  sep: auto,
  strokes: auto,
  html-strokes: DEFAULT_HTML_STROKES,
  fill: none,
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
    )
  } else if with == "html" {
    let cellw = 1
    let cellh = line-height
    let html-sep = if sep == auto { 0.14 } else { sep }
    let parsed = boxdraw-parse(src, html-sep, cellw, cellh)
    boxdraw-html(src, parsed, line-height, strokes: html-strokes)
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
      let parsed = boxdraw-parse(src, cetz-sep, cellw, cellh)
      boxdraw-cetz(parsed, cellw, cellh, strokes: resolved-strokes, fill: fill)
    }
  } else {
    assert(false, message: "Unknown drawing option: " + repr(with))
  }
}
