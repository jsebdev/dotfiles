---
name: pr-comments
description: Write and post comments on a GitHub pull request. Use when leaving feedback on a PR, putting the findings of a code review onto GitHub, staging review comments for the user to submit themselves, or replying to a reviewer. Covers the tag prefix every comment starts with, the length and plain-language limits, and posting comments as a pending review with gh api.
---

# PR Comments

A pull request comment is one tagged, line-anchored note. Three rules, all of them checkable:

1. It starts with a tag from the list below, with the `(ai)` decoration when it applies, followed
   by a colon.
2. It is **70 words or fewer**.
3. It makes **one** point, in language a reader outside this part of the codebase can follow.

Two points means two comments, or dropping the one that matters less.

## Tags

| Tag | Use it for |
| --- | --- |
| `issue:` | Something is wrong and should change before merge. |
| `suggestion:` | A concrete improvement the author may take or leave. |
| `question:` | You need an answer before you can judge the code. |
| `thought:` | An observation or context, with no action implied. |
| `nitpick:` | Trivial. The author is free to ignore it. |

Nothing outside this list. A comment that fits no tag is a comment that has not decided what it is
asking for, so decide first, then write it.

An `issue:` or a `suggestion:` carries its fix in the same comment. Naming a problem without a way
out makes the author do the work twice.

### Tag follows severity

This skill never decides how serious a finding is. When the comment comes from a review, the review
has already given each finding its severity, and the tag is a direct lookup:

| Severity | Tag |
| --- | --- |
| Critical | `issue:` |
| Important | `issue:` |
| Suggestion | `suggestion:` |
| Nitpick | `nitpick:` |
| Flagged **[Question]** | `question:` |

No exceptions. If a tag looks wrong for the finding, the severity is wrong, and it is fixed in the
review, not here. `thought:` is only for something that was never a finding.

### Decoration follows audience

A finding the review lists under **Auto-staged** carries `(ai)` between the tag and the colon,
because the reviewer staged it without reading it. A comment the reviewer read before submitting
has no decoration.

## Length and language

70 words is a hard ceiling, not a target. The comment is anchored to the line, so it does not
restate the code, quote the diff, or re-explain what the function does.

Lead with the consequence in ordinary words, then the mechanism. Use a technical term only when it
is the actual name of the thing being discussed, never as a shortcut for an explanation. If the
point only lands for someone who already knows the pattern by name, it has not landed.

```
Bad   issue: This violates Liskov substitution: the subtype narrows the precondition, so the
      call site's invariant no longer holds under polymorphic dispatch.

Good  issue: `PartialRefund` rejects amounts that `Refund` accepts, so anything holding a
      `Refund` breaks when it gets this one.

      Please accept the same range, or don't subclass it.
```

```
Bad   suggestion: Consider refactoring this for better maintainability and separation of
      concerns.

Good  suggestion: This parses the date the same way as the due-date helper in
      `billing/api/invoices.py`.

      You can pull both into one helper so a format change only has to be made once.
```

### Diagnosis, then the ask

A comment that names a problem and then asks for a change is **two paragraphs**, separated by a
blank line: what is wrong, then what to do about it. Run together, the ask hides inside the
diagnosis, and the ask is the part the author acts on.

Start the ask with **Please**. The code belongs to the author and the decision is theirs, so the
comment asks rather than orders. A comment with nothing to ask for stays one paragraph.

```
Bad   issue: This file is only deferred work and recommendations, which the documentation rule
      prohibits. Nothing here can ever be closed, so it will go stale. Turn each item into a
      ticket and delete the file.

Good  issue: This file is only deferred work and recommendations, which the documentation rule
      prohibits. Nothing here can ever be closed, so it will go stale.

      Please turn each item into a ticket and delete the file.
```

### Code fixes go in a suggestion block

When the fix replaces the lines the comment is anchored to, the ask is a GitHub `suggestion` block
instead of a "Please" paragraph.

- The block holds the full replacement for the anchored line or `start_line`–`line` range, with
  its original indentation. Anchor the comment to exactly the lines it rewrites.
- Code in the block does not count toward the 70 words.
- Only lines on the `RIGHT` side can take a suggestion. A fix that touches other lines, another
  file, or is only described stays a "Please" paragraph.

````
Bad   suggestion: On a write ...

      Please use `copy(self.instance) if self.instance else StatementOfLoss()`.

Good   suggestion: On a write ...

      ```suggestion
              statement_of_loss = copy(self.instance) if self.instance else StatementOfLoss()
      ```
````

### Pointing at other code

**Every file or symbol a comment mentions is named together with its file.** Any reader must reach what a comment points at without
searching.

- A file goes by its **bare filename when no other file in the repository shares it**, and by its
  path when one does. Check before writing it.
- A symbol from another file goes with that file's
  name: `` `latest_note` in `project_document.py` ``. A description ("the modal spec", "the task
  query-count test") is never a substitute for the name.
- Say in words which part of the file you mean. Never give a line number: it is wrong as soon as the
  next commit shifts it, and it sends the reader somewhere unrelated with no hint that it moved.

```
Bad   suggestion: These tests repeat what the modal spec already proves.

Good  suggestion: These tests repeat what `adjusterNotesModal.spec.tsx` already proves through the
      rendered modal.

Bad   issue: Same off-by-one as `serializers.py:212`.
      (the repository holds several `serializers.py`)

Good  issue: The window here ends one day early, the same way the date range in
      `reporting/exports/serializers.py` does, in the serializer that builds the monthly CSV.

      Please make the end date inclusive in both.
```

## Posting

Post the comments as a **pending review**: a private draft only the author of the review can see.
The user reads it in the GitHub UI, writes their own summary message, and submits it themselves.

Never submit the review, and never post the comments individually. Both take the summary message
and the approve-or-request-changes decision away from the user.

Build the payload as a file, because comment bodies contain characters a shell command line
mangles, then post it in one call. `<scratchpad>` is the session's scratchpad directory when Claude Code lists one, and otherwise a
directory outside the repository created with `mktemp -d`.

```
gh api repos/<owner>/<repo>/pulls/<pr>/reviews --input <scratchpad>/review-comments.json
```

```json
{
  "commit_id": "<head sha>",
  "comments": [
    { "path": "api/billing.py", "line": 42, "side": "RIGHT", "body": "issue: ..." }
  ]
}
```

- **Omit `event`.** Including it submits the review immediately and there is no draft left to edit.
- A paragraph break inside a body is `\n\n`, which the JSON file carries literally. A suggestion
  block ends the body: a blank line, the opening fence with `suggestion`, the replacement lines and
  the closing fence, each line ending in `\n`.
- `line` must be a line this PR's diff actually touches. Use `"side": "LEFT"` to comment on a
  deleted line, and `start_line` with `line` for a range.
- A point about the file as a whole is anchored to the nearest line the PR changed in that file.
- A rejected line fails the whole call. Fix the anchor and retry. Never drop the comment instead.
- GitHub allows **one pending review per user per PR**. If the call fails because one exists
  already, fetch it with `gh api repos/<owner>/<repo>/pulls/<pr>/reviews`, tell the user what is in
  it, and ask before deleting it. Never delete a pending review on your own.
- Finish by telling the user how many comments were staged and that they are waiting in the Files
  changed tab of the PR.

### Revising a staged review

**A staged review is the user's draft from the moment it exists, including one you staged minutes
ago.** Between your write and your next one they may have reworded a comment, replied in a thread,
or added comments of their own, and none of that is in the payload you posted.

- Revise **in place, one comment at a time**. Never delete the review and repost it, and never
  rebuild it from a snapshot of its comments — a rebuild drops comment ranges and reply threads,
  and loses anything edited since you fetched. Refetching first does not make it safe.
- `PATCH /repos/<owner>/<repo>/pulls/comments/<id>` returns 404 for a comment inside a pending
  review, so in-place editing is usually unavailable. When it is, **give the user the replacement
  text and let them paste it.** One comment they retype costs less than one change of theirs you
  overwrite.
- The same holds for anything else the user can write to while you hold a copy: an issue body, a
  shared document, a branch they may have pushed to.

## Out of scope

What to look for in a pull request, and how to structure a review in the session, belong to
`sc-workflow:pr-review`. This skill only governs how a comment is written and how it reaches GitHub.
