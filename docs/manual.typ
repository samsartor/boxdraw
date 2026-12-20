// BoxDraw Reference Manual
// Compile from the repository root with:
//   typst compile --root . docs/manual.typ docs/manual.pdf

#import "../lib.typ": *

#set document(
  title: "BoxDraw Manual",
  author: "Sam Sartor",
)
#set page(
  paper: "us-letter",
  margin: (x: 0.9in, y: 0.9in),
  numbering: "1 / 1",
)
#set text(size: 10.5pt)
#set heading(numbering: "1.1")
#show heading.where(level: 1): it => {
  v(14pt, weak: true)
  it
  v(6pt, weak: true)
}
#show heading.where(level: 2): it => {
  v(10pt, weak: true)
  it
  v(4pt, weak: true)
}
#show raw.where(block: true): it => {
  if it.lang in ("boxdraw", "tree", none) {
    it
  } else {
    block(
      width: 100%,
      inset: 9pt,
      radius: 4pt,
      fill: luma(96.5%),
      stroke: 0.5pt + luma(85%),
      it,
    )
  }
}

#let api-entry(sig, body) = {
  block(
    width: 100%,
    inset: (x: 10pt, y: 7pt),
    radius: 4pt,
    fill: rgb("#f5f8fc"),
    stroke: (left: 2.5pt + rgb("#2563eb")),
    raw(sig, lang: "typ"),
  )
  pad(left: 8pt, body)
  v(6pt)
}

// Title block
#align(center)[
  #text(size: 24pt, weight: "bold")[boxdraw]
  #v(2pt)
  #text(size: 11.5pt, fill: luma(40%))[
    Seamless vector rendering for Unicode box-drawing diagrams in Typst
  ]
  #v(4pt)
  #text(size: 9.5pt, fill: luma(50%))[
    Version `0.1.0` · MIT License · `https://github.com/samsartor/boxdraw`
  ]
]

#v(10pt)
#outline(indent: auto, depth: 2)
#v(8pt)

= Overview & Motivation

`boxdraw` parses plain Unicode box-drawing characters inside raw code blocks and
redraws them as continuous, gap-free vector graphics:

- *Paged targets (PDF, PNG, SVG):* rendered via CeTZ (`@preview/cetz:0.5.2`) as
  contiguous vector paths with baseline-aligned monospace labels.
- *HTML target:* rendered as an inline `<svg class="boxdraw-svg">` overlay
  aligned to a selectable `<pre><code>` text grid whose strokes follow
  `currentColor`.
- *Plain source, Pandoc, and Typlite:* because diagrams are authored as standard
  Typst raw blocks containing Unicode box-drawing characters, they remain
  legible approximations in plain text editors, Git diffs, and converters such
  as Pandoc or Typlite that emit raw blocks verbatim.

`boxdraw` was originally inspired by #link("https://typst.app/universe/package/treet")[`treet`]
and #link("https://typst.app/universe/package/dtree")[`dtree`], and extends that
idea to arbitrary box-drawing art: directory trees, architecture diagrams,
nested panels, packet layouts, and mixed light/heavy/double line drawings.

== Visual Comparison

#let sample = ```
╔══════════════════════╗
║   project/           ║
╠══════════════════════╣
║ ├─ src/              ║
║ │  ├─ lib.typ        ║
║ │  └─ parser.typ     ║
║ └─ README.md         ║
╚══════════════════════╝
```.text

#grid(
  columns: (1fr, 1fr),
  gutter: 14pt,
  block(
    width: 100%,
    inset: 10pt,
    radius: 5pt,
    stroke: 0.6pt + luma(82%),
    [
      *Plain raw block (with line-height gaps)*
      #v(4pt)
      #raw(sample, block: true)
    ],
  ),
  block(
    width: 100%,
    inset: 10pt,
    radius: 5pt,
    stroke: 0.6pt + luma(82%),
    [
      *Rendered by `boxdraw`*
      #v(4pt)
      #boxdraw(sample)
    ],
  ),
)

= Quick Start

Import `boxdraw` from Typst Universe and register a show rule on whichever raw
language tags you prefer (such as `boxdraw` or `tree`):

```typst
#import "@preview/boxdraw:0.1.0": boxdraw

#show raw.where(lang: "boxdraw"): boxdraw
#show raw.where(lang: "tree"): boxdraw
```

Then write diagrams directly as fenced code blocks:

````typst
```tree
project/
├─ src/
│  ├─ lib.typ
│  └─ utils.typ
├─ typst.toml
└─ README.md
```
````

#boxdraw("project/
├─ src/
│  ├─ lib.typ
│  └─ utils.typ
├─ typst.toml
└─ README.md")

You can also invoke `boxdraw` directly on a raw block or string:

````typst
#boxdraw(```
┌────────┐   ┌────────┐
│ Input  ├──▶│ Output │
└────────┘   └────────┘
```)
````

#boxdraw("┌────────┐   ┌────────┐
│ Input  ├──▶│ Output │
└────────┘   └────────┘")

= Styling & Customization

== Line Styles (`T`, `B`, `R`, `L`)

`boxdraw` classifies every traced path into one of four style keys:

#table(
  columns: (auto, 1fr, auto, auto),
  inset: 7pt,
  stroke: 0.5pt + luma(82%),
  fill: (_, y) => if y == 0 { luma(94%) },
  [*Key*], [*Meaning*], [*Default CeTZ stroke*], [*Default HTML width*],
  [`"T"`], [Light (thin) single lines (`─`, `│`, `┌`, `├`, …)], [`1pt` + `text.fill`], [`0.12`],
  [`"B"`], [Heavy (bold) single lines (`━`, `┃`, `┏`, `┣`, …)], [`2pt` + `text.fill`], [`0.24`],
  [`"R"`], [Right-hand strand of double lines (`═`, `║`, `╔`, …)], [`1pt` + `text.fill`], [`0.12`],
  [`"L"`], [Left-hand strand of double lines (`═`, `║`, `╔`, …)], [`1pt` + `text.fill`], [`0.12`],
)

Partial dictionaries passed to `strokes` or `html-strokes` are merged on top of
the defaults, so you only need to specify the keys you want to override.

== Strokes, Fills, and Separation

Closed loops (such as rectangles and nested double-line frames) can be filled
with the `fill` parameter when rendering with CeTZ. Double-line spacing is
controlled with `sep`, and vertical row spacing with `line-height`.

````typst
#boxdraw(
  ```
  ╔═══════════════════════════╗
  ║ ┌─────────┐   ┏━━━━━━━━━┓ ║
  ║ │  Light  ├───┨  Heavy  ┃ ║
  ║ └─────────┘   ┗━━━━━━━━━┛ ║
  ╚═══════════════════════════╝
  ```,
  sep: 2.5pt,
  fill: rgb("#eff6ff"),
  strokes: (
    T: 1pt + rgb("#2563eb"),
    B: 2pt + rgb("#0f172a"),
    R: 1pt + rgb("#0f766e"),
    L: 1pt + rgb("#0f766e"),
  ),
)
````

#boxdraw(
  "╔═══════════════════════════╗
║ ┌─────────┐   ┏━━━━━━━━━┓ ║
║ │  Light  ├───┨  Heavy  ┃ ║
║ └─────────┘   ┗━━━━━━━━━┛ ║
╚═══════════════════════════╝",
  sep: 2.5pt,
  fill: rgb("#eff6ff"),
  strokes: (
    T: 1pt + rgb("#2563eb"),
    B: 2pt + rgb("#0f172a"),
    R: 1pt + rgb("#0f766e"),
    L: 1pt + rgb("#0f766e"),
  ),
)

== Arrowheads

Unicode triangles in four variants---big/small and filled/outlined (`▲ ▶ ▼ ◀`,
`△ ▷ ▽ ◁`, `▴ ▸ ▾ ◂`, `▵ ▹ ▿ ◃`), along with left/right pointer aliases
(`► ▻ ◄ ◅`)---are drawn as vector arrowheads. Incoming lines connect seamlessly
to the triangle's base, stem-attached arrowheads snap flush against adjacent
perpendicular box borders, and each arrowhead inherits the stroke style of its
incoming stem (falling back to `"T"` when standalone).

Customize arrowhead geometry and CeTZ styling with the `arrows` dictionary, or
pass `arrows: false` to keep triangle glyphs as raw monospace text:

````typst
#boxdraw(
  ```
  ┌────────┐   ┌─────────┐   ┌──────────┐
  │ Source ├──▶│ Process ├──▷│ Observer │
  └────────┘   └────┬────┘   └──────────┘
                    │
                    ▿
              ┏━━━━━━━━━━┓
              ┃  Output  ┃
              ┗━━━━━━━━━━┛
  ```,
  fill: rgb("#eff6ff"),
  strokes: (T: 1pt + rgb("#2563eb"), B: 2pt + rgb("#0f172a")),
  arrows: (
    big: (length: 1.15, width: 1.0),
    small: (length: 0.75, width: 0.7),
    stroke: rgb("#dc2626"),
    outline-fill: white,
  ),
)
````

#boxdraw(
  "┌────────┐   ┌─────────┐   ┌──────────┐
│ Source ├──▶│ Process ├──▷│ Observer │
└────────┘   └────┬────┘   └──────────┘
                  │
                  ▿
            ┏━━━━━━━━━━┓
            ┃  Output  ┃
            ┗━━━━━━━━━━┛",
  fill: rgb("#eff6ff"),
  strokes: (T: 1pt + rgb("#2563eb"), B: 2pt + rgb("#0f172a")),
  arrows: (
    big: (length: 1.15, width: 1.0),
    small: (length: 0.75, width: 0.7),
    stroke: rgb("#dc2626"),
    outline-fill: white,
  ),
)

= HTML Export

When compiling with Typst's HTML target (`typst compile --features html --format html`),
`boxdraw` automatically switches to `with: "html"`.

For each diagram it emits a `<div class="boxdraw">` containing:
1. A `<pre><code>` block where box-drawing characters are replaced with spaces
   so labels keep their exact grid coordinates and stay selectable/searchable.
2. An `<svg class="boxdraw-svg" aria-hidden="true">` element whose `viewBox`
   matches the character grid (`cols` × `rows * line-height`).

The wrapper sets three CSS custom properties:
- `--boxdraw-cols`: maximum column width of the diagram.
- `--boxdraw-rows`: number of lines in the diagram.
- `--boxdraw-line-height`: the `line-height` multiplier passed to `boxdraw`.

== Including the Stylesheet

For standalone HTML documents, call `#boxdraw-style()` once in your document (it
produces `none` on paged targets, so it is safe in multi-target documents):

```typst
#import "@preview/boxdraw:0.1.0": boxdraw, boxdraw-style

#boxdraw-style()
#show raw.where(lang: "boxdraw"): boxdraw
```

If you maintain your own CSS or Sass stylesheet, include the rules from
`BOXDRAW_CSS` (and override `--boxdraw-pad-x` / `--boxdraw-pad-y`, `background`,
and `color` to match your site's theme). Because SVG strokes use
`currentColor`, lines automatically follow light/dark color schemes.

= API Reference

#api-entry(
  "boxdraw(body, with: auto, line-height: 1.5, sep: auto, strokes: auto, html-strokes: DEFAULT_HTML_STROKES, fill: none, arrows: true) -> content",
)[
  High-level entrypoint that parses `body` (`str` or `raw` element) and renders
  it using the appropriate backend.
  - `with`: `auto` (default, dispatches via `target()`), `"cetz"`, or `"html"`.
  - `line-height`: row height multiplier (default `1.5`).
  - `sep`: double-line separation (`2pt` for CeTZ, `0.14` character units for HTML).
  - `strokes`: CeTZ stroke dictionary for `"T"`, `"B"`, `"R"`, `"L"`; `auto` uses `text.fill`.
  - `html-strokes`: SVG `stroke-width` dictionary in character units.
  - `fill`: fill for closed shapes in CeTZ rendering (default `none`).
  - `arrows`: `true` (default) / `auto` enables vector arrowheads, `false` /
    `none` leaves them as raw text, or a dictionary overriding `DEFAULT_ARROWS`
    (`big`, `small`, and CeTZ-only `stroke`, `outline-fill`).
]

#api-entry("boxdraw-style(extra: \"\") -> content")[
  Emits `<style>…</style>` containing `BOXDRAW_CSS` (plus optional `extra` CSS)
  when targeting HTML; evaluates to `none` on paged targets.
]

#api-entry("BOXDRAW_CSS: str")[
  Minimal layout CSS string positioning `.boxdraw-svg` over `.boxdraw pre`.
]

#api-entry("DEFAULT_STROKES: dictionary")[
  Default CeTZ stroke dictionary (`T`, `R`, `L`: `1pt` black; `B`: `2pt` black).
]

#api-entry("DEFAULT_HTML_STROKES: dictionary")[
  Default SVG stroke-width dictionary (`T`, `R`, `L`: `0.12`; `B`: `0.24`).
]

#api-entry("DEFAULT_ARROWS: dictionary")[
  Default arrowhead configuration: `big: (length: 1.0, width: 0.9)`,
  `small: (length: 0.68, width: 0.62)`, `stroke: auto`, `outline-fill: none`.
]

#api-entry("boxdraw-parse(txt, sep, cellw, cellh, arrows: true) -> dictionary")[
  Low-level parser returning `(grid: array, draw: array, arrows: array)`. Useful
  if you want to build a custom renderer on top of BoxDraw's line-tracing and
  arrowhead geometry algorithm.
]

#api-entry("boxdraw-cetz(parsed, cellw, cellh, strokes: DEFAULT_STROKES, fill: none, arrows: DEFAULT_ARROWS) -> content")[
  Low-level CeTZ renderer consuming the output of `boxdraw-parse`.
]

#api-entry("boxdraw-html(text, parsed, line-height, strokes: DEFAULT_HTML_STROKES, arrows: true) -> content")[
  Low-level HTML+SVG renderer consuming the original text and `boxdraw-parse` output.
]

#api-entry("CHARS: dictionary")[
  Mapping of all supported Unicode box-drawing characters to their LURD edge descriptors.
]

#api-entry("ARROWS: dictionary")[
  Mapping of all supported Unicode triangle and pointer arrowhead characters to
  `(dir, size, filled)` descriptors.
]

= Supported Characters

`boxdraw` supports all light, heavy, double, and mixed single/heavy and
single/double box-drawing characters from the Unicode Box Drawing block
(`U+2500`–`U+256C`), as well as big/small filled and outlined triangle
arrowheads (and left/right pointer aliases) from Geometric Shapes
(`U+25B2`–`U+25C5`). Any other character (letters, punctuation, emojis, etc.)
is preserved as text in the monospace grid; pass `arrows: false` to keep
arrowhead characters as raw text too.

#let groups = (
  ("Light", "─ │ ┌ ┐ └ ┘ ├ ┤ ┬ ┴ ┼ ╴ ╵ ╶ ╷"),
  ("Heavy", "━ ┃ ┏ ┓ ┗ ┛ ┣ ┫ ┳ ┻ ╋ ╸ ╹ ╺ ╻"),
  ("Light / Heavy", "╾ ╼ ╿ ╽ ┍ ┎ ┑ ┒ ┕ ┖ ┙ ┚ ┝ ┞ ┟ ┠ ┡ ┢ ┥ ┦ ┧ ┨ ┩ ┪ ┭ ┮ ┯ ┰ ┱ ┲ ┵ ┶ ┷ ┸ ┹ ┺ ┽ ┾ ┿ ╀ ╁ ╂ ╃ ╄ ╅ ╆ ╇ ╈ ╉ ╊"),
  ("Double", "═ ║ ╔ ╗ ╚ ╝ ╠ ╣ ╦ ╩ ╬"),
  ("Single / Double", "╒ ╓ ╕ ╖ ╘ ╙ ╛ ╜ ╞ ╟ ╡ ╢ ╤ ╥ ╧ ╨ ╪ ╫"),
  ("Arrowheads (big filled)", "▲ ▶ ▼ ◀  (aliases: ► ◄)"),
  ("Arrowheads (big outlined)", "△ ▷ ▽ ◁  (aliases: ▻ ◅)"),
  ("Arrowheads (small filled)", "▴ ▸ ▾ ◂"),
  ("Arrowheads (small outlined)", "▵ ▹ ▿ ◃"),
)

#table(
  columns: (auto, 1fr),
  inset: 7pt,
  stroke: 0.5pt + luma(82%),
  fill: (_, y) => if y == 0 { luma(94%) },
  [*Group*], [*Characters*],
  ..groups.map(((name, chars)) => (
    [*#name*],
    raw(chars),
  )).flatten(),
)

#text(size: 9.5pt, fill: luma(35%))[
  _Note:_ Rounded corners (`╭ ╮ ╯ ╰`), dashed/dotted strokes (`┄ ┆ ┈ ┊`), and
  diagonals (`╱ ╲ ╳`) are not currently traced as vector paths and are passed
  through as ordinary text characters.
]
