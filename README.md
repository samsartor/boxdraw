# boxdraw

Render Unicode box-drawing diagrams inside Typst raw code blocks as continuous, gap-free vector graphics—in both **PDF** (via [CeTZ](https://typst.app/universe/package/cetz)) and **HTML** (via an aligned `<svg>` overlay).

![Comparison between raw monospace box-drawing characters and boxdraw vector output](assets/comparison.png)

## Why boxdraw?

`boxdraw` was originally inspired by [treet](https://typst.app/universe/package/treet) and [dtree](https://typst.app/universe/package/dtree), which make it easy to draw directory trees in Typst. Rather than inventing a custom syntax, `boxdraw` lets you keep standard Unicode box-drawing characters directly inside fenced raw code blocks:

- **Readable in source:** Your `.typ` files already show an accurate approximation of the final diagram in any editor or diff viewer.
- **Graceful fallback in Pandoc and Typlite:** Tools like [Pandoc](https://pandoc.org) and [Typlite](https://github.com/Myriad-Dreamin/tinymist/tree/main/crates/typlite) that pass raw code blocks through as Markdown keep the box-drawing art intact and readable.
- **Gap-free vector lines in PDF and HTML:** When compiled with Typst, `boxdraw` traces the box-drawing characters into continuous vector paths—eliminating the ugly vertical and horizontal line-height gaps of monospace glyphs.
- **Beyond trees:** Draw directory trees, architecture diagrams, nested panels, packet layouts, and mixed light/heavy/double line art.

## Quick Start

Import `boxdraw` and attach it as a show rule on whichever raw language tags you like:

````typst
#import "@preview/boxdraw:0.1.0": boxdraw

#show raw.where(lang: "boxdraw"): boxdraw
#show raw.where(lang: "tree"): boxdraw

```tree
my-site/
├─ content/
│  ├─ index.typ
│  ├─ about.typ
│  └─ posts/
│     ├─ hello-world.typ
│     └─ box-drawing.typ
├─ templates/
│  ├─ layout.typ
│  └─ components.typ
├─ styles/
│  └─ main.css
└─ typst.toml
```
````

<img src="assets/directory-tree.png" alt="Directory tree rendered with boxdraw" width="280">

You can also call `boxdraw` directly on a raw block or string:

````typst
#boxdraw(```
┌────────┐   ┌────────┐
│ Input  ├──▶│ Output │
└────────┘   └────────┘
```)
````

## Examples

All example sources live in [`examples/`](examples/).

### Architecture & Flow Diagrams

Combine light (`─`), heavy (`━`), and double (`═`) borders with custom strokes and fills for closed shapes:

````typst
#import "@preview/boxdraw:0.1.0": boxdraw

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
````

<img src="assets/architecture.png" alt="Architecture diagram rendered with boxdraw" width="520">

### Custom Strokes, Fills, and Double-Line Separation

Style light (`T`), heavy (`B`), and double (`L`, `R`) strokes independently, fill closed regions, and adjust double-line spacing with `sep`:

```typst
#boxdraw(
  diagram,
  sep: 2.5pt,
  fill: rgb("#eff6ff"),
  strokes: (
    T: (paint: rgb("#2563eb"), thickness: 1pt),
    R: (paint: rgb("#0f766e"), thickness: 1pt),
    L: (paint: rgb("#0f766e"), thickness: 1pt),
    B: (paint: rgb("#1e293b"), thickness: 2.2pt),
  ),
)
```

<img src="assets/styles-and-fills.png" alt="Default vs custom strokes, fills, and double-line separation" width="460">

### Arrowheads

Unicode triangles in four variants—big/small and filled/outlined (`▲ ▶ ▼ ◀`, `△ ▷ ▽ ◁`, `▴ ▸ ▾ ◂`, `▵ ▹ ▿ ◃`), plus left/right pointer aliases (`► ▻ ◄ ◅`)—are rendered as vector arrowheads that attach seamlessly to incoming lines, snap flush against adjacent box borders, and inherit the connected line's stroke style:

````typst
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
````

Pass `arrows: false` (or `none`) to leave triangle characters as raw monospace glyphs.

<img src="assets/arrowheads.png" alt="Default and customized vector arrowheads" width="460">

### Tables & Protocol Headers

Mixed single/double junctions (`╤`, `╟`, `┼`, `╧`, …) make structured layouts like packet headers and memory maps easy to author in plain text:

<img src="assets/table-and-memory.png" alt="IPv4 header diagram rendered with boxdraw" width="600">

### Mixed Junctions & Double-Line Tracing

`boxdraw` traces each strand of a double line (`L` and `R`) continuously around corners and crossings (colored red and blue below to show the individual paths):

<img src="assets/kitchen-sink.png" alt="Mixed light, heavy, and double box-drawing junctions" width="440">

## HTML Export

When compiling with Typst's HTML target (`typst compile --features html --format html`), `boxdraw` automatically switches from CeTZ to its HTML renderer (`with: "html"`).

Each diagram is emitted as a `<div class="boxdraw">` containing:

1. A `<pre><code>` block with box-drawing characters replaced by spaces so labels stay selectable, copyable, and searchable at their exact grid positions.
2. An `<svg class="boxdraw-svg" aria-hidden="true">` overlay whose strokes use `currentColor`, inheriting your page's text color and light/dark theme.

For standalone HTML documents, call `#boxdraw-style()` once to inject the minimal positioning CSS (it evaluates to `none` on paged targets, so it is safe to keep in multi-target documents):

```typst
#import "@preview/boxdraw:0.1.0": boxdraw, boxdraw-style

#boxdraw-style()
#show raw.where(lang: "boxdraw"): boxdraw
```

If you manage your own stylesheet, include the layout rules from `BOXDRAW_CSS` (or adapt the snippet below) and customize `--boxdraw-pad-x` / `--boxdraw-pad-y`, colors, and backgrounds:

```css
.boxdraw {
  --boxdraw-pad-y: 1rem;
  --boxdraw-pad-x: 1.15rem;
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
}
```

See [`examples/html-export.typ`](examples/html-export.typ) for a complete runnable HTML example.

## Reference

### `boxdraw`

```typst
#boxdraw(
  body,
  with: auto,
  line-height: 1.5,
  sep: auto,
  strokes: auto,
  html-strokes: DEFAULT_HTML_STROKES,
  fill: none,
  arrows: true,
)
```

| Parameter | Type | Default | Description |
| --- | --- | --- | --- |
| `body` | `str` \| `raw` | *(required)* | Input text or `raw` block containing Unicode box-drawing characters. |
| `with` | `auto` \| `"cetz"` \| `"html"` | `auto` | Backend renderer. `auto` selects `"html"` when `target() == "html"`, otherwise `"cetz"`. |
| `line-height` | `float` | `1.5` | Vertical row height as a multiple of the monospace font height. |
| `sep` | `auto` \| `length` \| `float` | `auto` | Spacing between parallel strands of double lines (`2pt` in CeTZ, `0.14` character units in HTML). |
| `strokes` | `auto` \| `dictionary` | `auto` | CeTZ strokes keyed by `"T"` (light), `"B"` (heavy), `"R"` and `"L"` (double-line strands). Defaults to `text.fill` (`1pt` light/double, `2pt` heavy). Partial dictionaries merge over defaults. |
| `html-strokes` | `dictionary` | `(T: 0.12, R: 0.12, L: 0.12, B: 0.24)` | SVG `stroke-width` values (in character units) keyed by `"T"`, `"R"`, `"L"`, `"B"`. |
| `fill` | `none` \| `color` \| `gradient` \| `tiling` | `none` | Fill applied to closed shapes when rendering with CeTZ. |
| `arrows` | `bool` \| `none` \| `auto` \| `dictionary` | `true` | Render Unicode triangle/pointer arrowheads as vectors. Pass `false` or `none` to leave them as raw text, or a dictionary overriding `DEFAULT_ARROWS` (`big`, `small`, and CeTZ-only `stroke`, `outline-fill`). |

### Additional Exports

- `boxdraw-style(extra: "")`: Emits `<style>` with `BOXDRAW_CSS` (plus optional `extra` CSS) when exporting to HTML; produces `none` on paged targets.
- `BOXDRAW_CSS`: Minimal CSS string required for aligning `.boxdraw-svg` over `<pre>`.
- `DEFAULT_STROKES`, `DEFAULT_HTML_STROKES`: Default stroke dictionaries.
- `DEFAULT_ARROWS`: Default arrowhead configuration `(big: (length: 1.0, width: 0.9), small: (length: 0.68, width: 0.62), stroke: auto, outline-fill: none)`.
- `boxdraw-parse(txt, sep, cellw, cellh, arrows: true)`: Low-level parser returning `(grid: array, draw: array, arrows: array)`.
- `boxdraw-cetz(parsed, cellw, cellh, strokes: DEFAULT_STROKES, fill: none, arrows: DEFAULT_ARROWS)`: Low-level CeTZ renderer.
- `boxdraw-html(text, parsed, line-height, strokes: DEFAULT_HTML_STROKES, arrows: true)`: Low-level HTML+SVG renderer.
- `CHARS`: Dictionary of supported Unicode box-drawing characters.
- `ARROWS`: Dictionary of supported Unicode triangle and pointer arrowhead characters.

A full reference manual is available in [`docs/manual.typ`](docs/manual.typ).

## Supported Characters

`boxdraw` traces all light, heavy, double, and mixed single/heavy and single/double characters from the Unicode Box Drawing block (`U+2500`–`U+256C`), plus big/small filled and outlined triangle arrowheads (and left/right pointer aliases) from Geometric Shapes (`U+25B2`–`U+25C5`):

- **Light:** `─ │ ┌ ┐ └ ┘ ├ ┤ ┬ ┴ ┼ ╴ ╵ ╶ ╷`
- **Heavy:** `━ ┃ ┏ ┓ ┗ ┛ ┣ ┫ ┳ ┻ ╋ ╸ ╹ ╺ ╻`
- **Light/Heavy:** `╾ ╼ ╿ ╽ ┍ ┎ ┑ ┒ ┕ ┖ ┙ ┚ ┝ ┞ ┟ ┠ ┡ ┢ ┥ ┦ ┧ ┨ ┩ ┪ ┭ ┮ ┯ ┰ ┱ ┲ ┵ ┶ ┷ ┸ ┹ ┺ ┽ ┾ ┿ ╀ ╁ ╂ ╃ ╄ ╅ ╆ ╇ ╈ ╉ ╊`
- **Double:** `═ ║ ╔ ╗ ╚ ╝ ╠ ╣ ╦ ╩ ╬`
- **Single/Double:** `╒ ╓ ╕ ╖ ╘ ╙ ╛ ╜ ╞ ╟ ╡ ╢ ╤ ╥ ╧ ╨ ╪ ╫`
- **Arrowheads (big filled):** `▲ ▶ ▼ ◀` (aliases: `► ◄`)
- **Arrowheads (big outlined):** `△ ▷ ▽ ◁` (aliases: `▻ ◅`)
- **Arrowheads (small filled):** `▴ ▸ ▾ ◂`
- **Arrowheads (small outlined):** `▵ ▹ ▿ ◃`

All other characters (text, symbols, etc.) are preserved as monospace text on the grid; pass `arrows: false` to keep arrowhead characters as raw monospace glyphs as well. Rounded corners (`╭ ╮ ╯ ╰`), dashed/dotted lines (`┄ ┆ ┈ ┊`), and diagonals (`╱ ╲ ╳`) are not currently traced as vector paths.

## Credits & License

- Line-tracing algorithm and character table adapted from [MarkLodato/js-boxdrawing](https://github.com/MarkLodato/js-boxdrawing) (MIT).
- Inspired by [treet](https://typst.app/universe/package/treet) and [dtree](https://typst.app/universe/package/dtree).
- Paged vector rendering powered by [CeTZ](https://typst.app/universe/package/cetz).

Licensed under the [MIT License](LICENSE).
