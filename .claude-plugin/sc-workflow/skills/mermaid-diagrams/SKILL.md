---
name: mermaid-diagrams
description: Write Mermaid diagrams that render and read at a glance. Use when drawing a sequence diagram, flowchart, ER or state diagram, or any mermaid code block, or when a diagram shows "couldn't be drawn" and falls back to its source.
---

# Mermaid Diagrams

## One question per diagram

Draw only the diagrams the reader needs:

- **Who calls what, in order**: a sequence diagram. A changed flow gets a before and an after diagram. Dashed arrows for returns and work queued for later.
- **A step with branches, loops or retries**: a flowchart.
- **Models and their relations**: an ER diagram.
- **Transitions of a status field**: a state diagram.

A flowchart has at most 10 nodes and a sequence diagram at most 15 messages. Split a bigger one by question.

## Every arrow carries a label

The label says what travels along the arrow or why the next step follows: the message, the column it reads, the condition. When two arrows leave a node and meet again, label each with what that branch produces, and write under the diagram whether it is a choice (only one branch runs) or a join (both must finish first).

```
Bad   StoredRow --> ResolvePath
      StoredRow --> BuildRequest
      ResolvePath --> MakeViewset
      BuildRequest --> MakeViewset

Good  StoredRow -->|request_path column| ResolvePath
      StoredRow -->|filters and requested_by columns| BuildRequest
      ResolvePath -->|the class to instantiate| MakeViewset
      BuildRequest -->|the request it will serve| MakeViewset
      Under it: "Not a choice. Both are needed to create the viewset, so the arrows meet there."
```

## Ids that render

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

Never claim a diagram renders unless you rendered it.
