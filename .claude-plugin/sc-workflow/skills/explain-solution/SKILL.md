---
name: explain-solution
description: Write a detailed, plain-language file that explains how a pull request, branch, stack of PRs, feature or flow works, with Mermaid flow diagrams, so a person can understand code they did not write. Runs only when the developer types /sc-workflow:explain-solution.
disable-model-invocation: true
---

# Explain a solution

The explanation lives in one local markdown file, never in the chat. The reader opens it in their
editor, reads it top to bottom, and ends up able to say how the solution works and where each thing
lives. In the chat, give the file path, and one line on what it covers.

## Where it goes and what it is read from

- Write `.branch-plans/<ticket-or-topic>/explanation-<what-it-explains>.md` at the repository root.
  If the file exists, update it.
- One file covers a whole stack of PRs, with one section per PR.
- Read the code as it is on the branch being explained, with `git show <ref>:<path>`. Never check
  out another branch to read it. Open the files instead of working from a diff or from memory, and
  say at the end of the chat message anything you did not verify.

## Rules

1. **Answer the reader's next question in the same sentence.** Every sentence with a verb like
   stores, sends, reads, validates or skips also says where (table and column, bucket, endpoint,
   file), when (which step, after what) and who (which user, which process). Reread each sentence
   asking "where?", "when?" and "who?". If the answer is not in the sentence or the next one, add it.

   ```
   Bad   The mixin validates the table and the list's own filters, then stores the request with its path.
   Good  The mixin checks `?table=` against the viewset's `csv_export_tables`, runs the list's filters
         once so a bad value fails now with a 400, then inserts one row in the `csv_export` table
         (`models/csv_export.py`). Its `request_path` column keeps the URL path of this endpoint.
   ```

2. **Show the data, not just the flow.** For each new or changed model, a table of its columns, what
   each one holds and an example value. Say what is empty until which step, and which rule keeps
   columns consistent.
3. **Say what a step skips and what that means.** A permission check, a validation or an ordering
   that is deliberately absent is the part readers misread. Name it, give the reason, and say what
   limits the behavior instead.
4. **Describe, never judge.** Findings, preferences and recommendations stay out. A short
   "Be aware" is allowed only for behavior a reader would otherwise get wrong, with no advice.
5. **Never restate the ticket.** Explain how the code does it, not what the user sees.
6. **Name things so the reader can reach them.** Paths are relative to a root stated once at the top.
   A symbol goes with its file. No line numbers, they rot. Plain words first, the code name second.
7. **Detailed and short at once.** Tables and numbered steps over paragraphs. One idea per paragraph.
   Cut a sentence when the reader would not miss it.

## Structure

In this order. Drop a section the solution has no part in.

1. Title, the PRs or branches covered, and the path root.
2. **The whole flow in one diagram**, then numbered steps if the diagram needs them.
3. **Where things are stored**, one subsection per model or store (rule 2), with an ER diagram.
4. **One section per stage of the flow, in flow order.** Each says what the stage does in numbered
   steps, what it skips (rule 3), and what it hands to the next stage.
5. **One section per PR** when PRs extend each other: what that PR adds on top of the earlier ones.
6. **Where to look when something is off**: a table from symptom to the place to look.
7. **Reading order for the code**: the files to open, first to last.

## Diagrams

Load `sc-workflow:mermaid-diagrams` first and follow it. Draw only the diagrams the solution
calls for.

## Before you finish

- Every table, endpoint and file the text names appears where the reader first meets it.
- Every arrow has a label and every fork says choice or join.
- Each sentence with a verb passes rule 1.
- The chat message holds only the path, one line on the coverage and what was not verified.
