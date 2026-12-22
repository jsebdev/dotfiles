---
name: design-doc
description: What goes in a ticket's design.md and how it is laid out. Loaded by the sc-plan skill, which writes it before any code, and by the planner agent, which updates it during the build.
user-invocable: false
---

# Design document

`specs/<ticket>/design.md` describes what is built, before the code is written. A reviewer reads it in a few minutes, then reads the code as an implementation of it. `decisions.md`, next to it, holds what is not built and why, so the design never repeats a discarded option.

## Parts and contracts, never internals

The design names the parts of the solution and the contracts between them. What a developer could change inside one part without another part noticing stays out: it belongs in the PR plan files.

- In: the components and what each owns, who calls whom and in what order, the data model, status transitions, the contract at each boundary (endpoints and payloads, public signatures, tables and columns), and which PR delivers which part.
- Out: helpers, function bodies, file-by-file changes.

```
Bad   `ExportMixin.list` calls `_validate_table`, then `_build_filters`, then saves the row.
Good  POST `/projects/{id}/export?table=` answers 202 with the export id. A bad table or filter
      answers 400 before any row is stored in `csv_export`.
```

## Diagrams first

Load `sc-workflow:mermaid-diagrams` and follow it. Each section opens with a diagram. Text says only what the diagram cannot: a rule, a limit, the reason for a shape. A table beats a paragraph.

## Layout

Drop a section the ticket has no part in. A bug fix can be one diagram and three lines.

1. Title, ticket link, and one sentence on what the solution does.
2. An overview diagram: one box per part and what passes between them. When it outgrows the diagram limits, group parts into fewer boxes, never split it: their detail goes in Flows.
3. Data: an ER diagram, then one table per new or changed model: column, what it holds, an example.
4. Contracts: one table per boundary.
5. Flows: one diagram per flow, and one per stage with branches or retries.
6. Delivery: one line per PR, with the parts it delivers and any effect it has outside the ticket, such as a defect it also repairs.
