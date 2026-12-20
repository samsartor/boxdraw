// Protocol packet header & table layout with mixed double and single lines.

#import "../lib.typ": boxdraw

#set page(width: auto, height: auto, margin: 16pt, fill: white)
#set text(size: 10.5pt)

#show raw.where(lang: "boxdraw"): boxdraw.with(line-height: 1.45)

```boxdraw
 0               8              16              24              32
╔═══════╤═══════╤═══════════════╤═══════════════════════════════╗
║  Ver  │  IHL  │  DSCP / ECN   │         Total Length          ║
╟───────┴───────┴───────────────┼───────┬───────────────────────╢
║        Identification         │ Flags │    Fragment Offset    ║
╟───────────────┬───────────────┼───────┴───────────────────────╢
║      TTL      │   Protocol    │        Header Checksum        ║
╠═══════════════╧═══════════════╧═══════════════════════════════╣
║                        Source Address                         ║
╟───────────────────────────────────────────────────────────────╢
║                      Destination Address                      ║
╚═══════════════════════════════════════════════════════════════╝
```
