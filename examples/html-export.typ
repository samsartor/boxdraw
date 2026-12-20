// Standalone HTML export example.
// Compile with:
//   typst compile --root . --features html --format html examples/html-export.typ examples/html-export.html

#import "../lib.typ": boxdraw, boxdraw-style

#show raw.where(lang: "tree"): boxdraw
#show raw.where(lang: "boxdraw"): boxdraw

#boxdraw-style(extra: "
  body {
    max-width: 44rem;
    margin: 2rem auto;
    padding: 0 1.25rem;
    font-family: system-ui, sans-serif;
    line-height: 1.6;
    color: #1f2328;
  }
  .boxdraw {
    --boxdraw-pad-y: 1rem;
    --boxdraw-pad-x: 1.15rem;
    background: #0e1111;
    color: #e8ece7;
    border-radius: 0.5rem;
    font-size: 0.92rem;
    margin: 1rem 0;
  }
")

= BoxDraw HTML Export

When compiling with `--features html --format html`, `boxdraw` automatically
renders diagrams as a selectable `<pre>` text layer paired with an aligned
`<svg>` overlay.

```tree
boxdraw/
├─ lib.typ
├─ typst.toml
├─ README.md
└─ examples/
   └─ html-export.typ
```

```boxdraw
┌───────────┐      ┌───────────┐
│  Editable │─────▶│ Selectable│
│  in .typ  │      │  in HTML  │
└───────────┘      └───────────┘
```
