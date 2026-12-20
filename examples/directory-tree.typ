// Directory tree example using a `tree` show rule.

#import "../lib.typ": boxdraw

#set page(width: auto, height: auto, margin: 16pt, fill: white)
#set text(size: 11pt)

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
