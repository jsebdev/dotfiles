---
name: mermaid-diagrams
description: Write Mermaid diagrams that render. Use when drawing a sequence diagram, flowchart, or any mermaid code block, or when a diagram shows "couldn't be drawn" and falls back to its source.
---

# Mermaid Diagrams

Never use a Mermaid keyword as a participant or node id. Give every id a compound name, such as `VendorLink` or `EndStep`, and put the readable text in the alias or label. Keywords are matched case-insensitively, so `Link` breaks just like `link`.

```
Bad:   participant Link as Link under row 0 vendor
       Link->>Form: click Apply

Good:  participant VendorLink as Link under row 0 vendor
       VendorLink->>Form: click Apply
```

Keywords to avoid as ids:

- Sequence diagrams: `link`, `links`, `properties`, `details`, `note`, `end`, `loop`, `alt`, `else`, `opt`, `par`, `and`, `rect`, `critical`, `break`, `box`, `activate`, `deactivate`, `title`, `autonumber`
- Flowcharts: `end`, `subgraph`, `graph`, `flowchart`, `style`, `class`, `classDef`, `click`, `linkStyle`
