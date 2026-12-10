---
name: pr-review
description: Review a pull request against its base branch and return severity-grouped, actionable feedback following the project's conventions. Use when the user invokes /sc-workflow:pr-review, asks for a PR review, asks for feedback on changes they just finished, or asks to review only part of a PR such as certain files, directories, or concerns. Covers ticket resolution, target resolution, scoping the review, the review checklist, the output format, and staging the feedback as comments on the PR.
---

# PR Review

`<scratchpad>` is the session's scratchpad directory when Claude Code lists one, and otherwise a
directory outside the repository created with `mktemp -d`.

Review a pull request against its base branch and return prioritized, actionable feedback.

Run this review **inline, in the current session** by default. The point of doing it inline is that
every command and every file examined stays visible, so follow-up questions about how the review was
conducted can be answered. Delegate to the `sc-workflow:code-reviewer` agent only when the diff is large enough
to crowd out the rest of the session (roughly 40+ changed files or several thousand changed lines).
A scope narrow enough to fit comfortably in the session is reviewed inline even when the full PR is
large.

Inline and delegated are exclusive. When delegating, do not run a second review pass yourself;
verify the agent's findings after its report is complete, and do it silently. Read
`delegating.md`, next to this file, before delegating.

## Scope

The user asks for the review in plain language. Read what they asked for and take from it whichever
of these apply:

- **Which PR**, given as a number, a URL, or a branch name.
- **Which ticket**, given as a ticket key, which skips ticket detection.
- **A path scope**, for example "only the migration files" or "just the API directory": review only
  the changed files matching it.
- **A focus scope**, for example "just look at error handling" or "security only": apply only the
  parts of the review checklist that speak to it.

### Scope rules

- With nothing narrowing the review, review every changed file against the whole checklist.
- A path scope narrows which changed files are reviewed. A focus scope narrows which checklist
  sections are applied. They combine, so "the API changes, security only" reviews the files under
  the API path for security alone.
- Resolving and reading the ticket is never skipped, whatever the scope, unless a plan path stands in for it. The ticket is what tells you
  whether the code in scope implements the agreed behavior.
- The ticket context checks still run under a path scope, but assess only the acceptance criteria the
  files in scope are responsible for, and say which criteria you did not assess.
- If a path scope matches no changed file, say so, list the changed files, and stop. Do not silently
  widen the review.
- Findings outside the requested scope are not reported, with one exception: a Critical finding, which
  you report under its normal group with the note that it falls outside the requested scope.
- State the scope you applied at the top of the review, next to the ticket key.

### Planning artifacts are inputs, not review targets

Spec, design, user-story and plan files committed in the PR, such as
`.branch-plans/<branch-name>.md`, are read for intent and never reviewed. Report no finding on them and stage
no comment on them, even when they have drifted from the code. They record intent at the moment
the work was planned, so drift in them misleads no one who is reading the code. A comment on one
is noise the author has to dismiss.

This covers planning artifacts only. Documentation that describes shipped behavior to its next
reader, such as a README, `docs/` or a CLAUDE.md, is still reviewed.

```
Bad   design.md still passes `open` to the modal, but the prop was removed. Drop it.
Good  (no finding: the spec is only an input, and the code is what gets reviewed)
```

## Steps

1. **Resolve the target PR**
   - A PR number the user named wins.
   - A branch name they named resolves with `gh pr view <branch> --json number,title,baseRefName`.
   - Otherwise resolve the PR for the current branch with `gh pr view --json number,title,baseRefName`.
   - If no PR is found, ask the user for the PR number and stop.
2. **Resolve and read the ticket, before reading a single line of the diff.**
   - When the prompt gives a plan path, skip this step: take the ticket, its acceptance criteria and
     the decisions from the plan file, and fetch nothing from the ticket tracker or the design tool.
   - A ticket key the user gave wins. Otherwise extract it from the branch name, the PR title,
     the PR body, or the commits on the branch: `gh pr view <number> --json title,body,headRefName`
     and `git log --oneline <base>..HEAD`.
   - Read the ticket **together with its comments** through the Jira MCP server for this
     repository's site — `getJiraIssue` with `comment` in `fields` and
     `responseContentFormat: "markdown"`, passing the site hostname as `cloudId`. A repository may
     have several Jira servers configured; pick the one whose site matches the ticket link in the
     PR body.
   - Never review from the description alone. The comments are where the team asks the open
     questions and where product answers them. Read every comment, oldest to newest, and note
     which question each one answers.
   - **If the ticket cannot be resolved or cannot be read, stop and do not review.** That covers:
     no ticket key found anywhere, no Jira MCP server for the site, permission denied, or a failing
     fetch. Warn the user, say what you tried and how it failed, and ask them for the ticket key or
     for a paste of the ticket with its comments. Resume only once you have it. Reviewing without
     ticket context is how a rejected option ships as if it were the agreed one.
3. **Read the PR's existing discussion, also before the diff.** A PR that has already been reviewed
   carries agreements the diff cannot show you. Fetch all three sources, with `--paginate`:
   - inline review threads: `gh api repos/<owner>/<repo>/pulls/<pr>/comments`
   - review summaries: `gh api repos/<owner>/<repo>/pulls/<pr>/reviews`
   - the conversation tab: `gh api repos/<owner>/<repo>/issues/<pr>/comments`

   Group the inline comments into threads by `in_reply_to_id`. Read every thread oldest to newest
   and sort each one into one of these:
   - **Unanswered.** Still open. Do not stage it again. If it still applies, the review points to
     that thread instead of raising a new finding.
   - **Author says it is done.** Check the claim against the current code. A claim the code does
     not back up is a finding, and the finding quotes the reply.
   - **Author declined or pushed back.** This includes "kept on purpose", "won't do", "out of
     scope", or doing something other than what was asked. It goes in the **Author pushback**
     section of the review, never back in as a new finding. The reviewer decides whether to accept
     it, and they decide that from the ticket.

   Apply the same checks to the author's summary comment on the conversation tab: every claim it
   makes about the code must hold in the current diff. If the discussion cannot be fetched, stop,
   say why, and ask the user how to proceed. A review that ignores the earlier rounds repeats
   settled points and misses the ones the author declined.
4. **Fetch the changes** against the base branch with `gh pr diff` and `gh pr view`. Review only what
   this PR introduced, never pre-existing code on the base branch.
5. **Apply the scope.** List the changed files with `gh pr diff <number> --name-only`, then reduce
   that list to the files a path scope selects. Reduce the checklist to the sections a focus scope
   selects. Confirm both in one line before reviewing, for example "Reviewing 4 of 23 changed files
   under `api/`, security checks only."
6. **Load the rules before reading the code.** Call the Skill tool for `sc-workflow:software-designer-mindset`
   and `sc-workflow:logging`, and for test files in scope, the testing skills and any project
   test-placement skill. Load any other skill the checklist names for the files in scope, and
   read every `CLAUDE.md` on the path from the repository root to each changed file. A checklist
   item that names a skill counts as not applied until that skill is loaded in this session, and
   the review says so under "Files examined". Reading a rule from memory is how a whole category of
   findings goes missing without anyone noticing.
7. **Review every file in scope systematically** using the checklist below. Read surrounding context
   in the files themselves when the diff alone is not enough to judge a change. Test files are
   reviewed in their own right, one test at a time. Reading them only to see what they cover is not
   a review of them.
8. **Compile the feedback** in the order the Output Format gives, written to
   `<scratchpad>/review-<pr>.md`. That file is the single source the review is published from. It
   holds the full Auto-staged list.
9. **Publish the review exactly once**, as a single message carrying every section, with the
   Auto-staged section reduced to its count line. Never relay a partial review: when findings
   arrive in pieces, accumulate them silently and publish when complete.
10. **Stage the findings on the PR**, following the `sc-workflow:pr-comments` skill for how each comment is
   written and posted. Rethink decisions and For you findings are staged plain. Auto-staged
   findings carry the `(ai)` decoration. Drop the `[file:line]` prefix on the way across: the comment is anchored to
   that line already, and a line number written into a comment body rots on the next commit. A
   finding that names no file and line stays in the session review only, and you say which ones
   those were. Never stage a finding an existing thread already raises, answered or not. Point to
   that thread in the session review instead.

## Review Checklist

Never report what GitHub or CI already shows the author, such as a merge conflict or a failing
check. They have to fix it to merge anyway, so a comment on it only adds noise.

### Ticket context

- Every acceptance criterion, marked covered, partially covered, or missing, naming the file that
  covers it.
- Judge each criterion against the ticket's own sentence, never a restatement of it. A spec, plan
  or PR description that rewords a criterion often settles something the ticket left open. Put the
  two side by side. Every claim the restatement adds is an interpretation, so test it against the
  criterion's stated reason (its "because" or "so that") and the story's goal. If the reason
  contradicts the interpretation, that is an **Important** finding. If the ticket supports an
  alternative reading just as well, raise a **[Question]** that names both readings.

  ```
  Bad   AC 4 covered: the audit signal fills the four columns from the allocation account.
        (judged against the spec, which added "filled from the allocation account")
  Good  AC 4 keeps the audit columns "because they are historical snapshots rather than live
        values". The spec adds that new audits fill them from the account, which writes live
        values into new snapshots. [Question] Should new audits leave them null?
  ```
- Every answer recorded in the ticket comments. A comment speaks only to the behavior it was asked
  about, never to how the code is built, and its author can be as wrong as the developer. Code that
  contradicts an answer is an **Important** finding that quotes the comment. An answer that looks
  wrong, or rests on a premise the codebase contradicts, is a **[Question]** that names the
  conflict, to be settled on the ticket.
- Behavior the PR description, a ticket comment, or an author reply on the PR claims that the code
  does not actually do.
  Documentation misstating shipped behavior is a finding in its own right, because it is what the
  next reader will trust. Planning artifacts are excluded (see above).
- Scope: work the ticket never asked for, and acceptance criteria deferred without saying so.

### Design and conventions

- The rules loaded in step 6 and the `sc-workflow:software-designer-mindset` skill are this checklist. Hold every
  identifier and every file the PR adds or changes against them, tests included. Skimming the rules
  once and then reading the diff for bugs is how a misleading name gets through.
- Before asking to fix a piece of code (rename it, test it, document it), ask whether a simpler
  version would remove it. If so, the finding asks for that removal instead.

  ```
  Bad   Rename the `FileOwnerId` type parameter, since three callers pass the file's own id.
  Good  Every caller passes a `number`, so drop the type parameter. The misleading name goes with it.
  ```
- If a plan or spec file is available, do a functionality gap assessment against it, and anchor
  any gap it reveals to the code. Where the plan conflicts with the ticket, the ticket wins, and the
  plan itself is still not a finding.

### Correctness and quality

- Reachable states only. Before asking for a new test case, permission combination, or input,
  confirm the code allows that state: check the model's `clean`, its `CheckConstraint`s, and its
  field choices. Never request coverage for a state the model rejects. Only code or the schema can
  rule a state out. Data an operator can change at runtime, such as permission rows, feature flags
  or admin settings, proves nothing about what is reachable.
- Unjustified optionality. For every optional prop, parameter, or field the PR adds or widens, and
  every `?.`, `??`, `if (!x) return`, or default that covers a missing value, ask what real
  situation produces the missing case, judged by the reachability rule above. If the answer is
  only "a caller might not pass it", it is **Critical**, not a style note: the type is licensing a
  wiring bug to render as empty state. Say in the finding whether the type should be required or
  the consumer should throw.
- Test coverage for new functionality. Use `sc-workflow:general-testing-guidelines`, plus `sc-workflow:python-testing` or
  `sc-workflow:go-testing` for the relevant language.
  - For every branch, guard, or early return the PR adds, name the test that fails when it is
    deleted. If no test fails, that is an **Important** finding, even when a test with the right
    name exists: its setup may never reach the branch.
  - For every input the PR rejects, check which inputs the tests actually send. An error message
    built from the input is checked against its worst input, such as an empty string.

    ```
    Bad   (no finding) a blank-number test exists, so the `if number:` guard is covered
    Good  the only portfolio in the database is the one being imported, so deleting the guard
          leaves the test green. Add a second portfolio that already has a blank number.
    ```
  - A finding that asks for a test says where the test observes the outcome (the response, the
    stored record, the log event). A bare identifier reads as an internal variable, and a test
    never asserts one.

    ```
    Bad   Add a case asserting the settlement is in `flagged_settlement_ids`
    Good  Add a case asserting that the recalculation log event lists the settlement in `flagged_settlement_ids`
    ```

### Data layer

- Database migrations, query efficiency, indexing strategy, and data model design.
- N+1 queries, with a concrete query optimization suggested.

### Observability

- Useful observability on application code. Use the `sc-workflow:logging` skill for this.

## Output Format

The reviewer reads the review top to bottom and stops before Auto-staged. Everything above it is
written for the reviewer's judgment. Everything in it is staged on the PR without being read.

```
<ticket key> · Scope: <scope>
🧭 How it's built
⚖️ Decisions to judge
↩️ Author pushback        (only when someone pushed back)
👤 For you
🤖 Auto-staged (ai)       (a count line)
<status summary>
```

### 🧭 How it's built

Diagrams first, then two or three sentences, both on **how** the developer built it, written from
the code. The reviewer has already read the ticket, so never restate what the user sees or what the
acceptance criteria ask for.

**Diagrams.** Mermaid, one question per diagram, at most 8 nodes. Draw only the ones the PR calls
for:

- **Flow, before and after.** A sequence diagram of which client calls which endpoint and what that
  calls, once for the base branch and once for the PR. A new flow gets only the after diagram.
- **Data model.** An ER diagram of the models and relations the PR adds or changes, only when it
  has a migration.
- **Status transitions.** A state diagram, only when the PR adds or changes the transitions of a
  status field.

A diagram that needs more than 8 nodes is split by question, never grown. A PR with nothing to
draw, such as a rename or a test-only change, gets no diagram.

**Sentences.** Say what the diagrams cannot: which layer and module owns each new rule, how the
other layers learn the result (a flag in a response, a template variable, a status), and which
existing paths stay untouched.

```
Bad   Non-IH vendors now accept a job with one confirmed click, and RMs get a plain "Manually
      Confirm" button on the card. IH vendors keep the scheduling flow.
      (restates the acceptance criteria)
Good  The backend owns the IH/non-IH split. `requires_an_appointment` in
      vendor_assignment_helpers.py sends an `appointment_required` flag to the email template and
      the vendor assignment serializer, and the frontend only branches on that flag. The legacy
      `vendor-response/` PATCH still handles declines.
```

### ⚖️ Decisions to judge

At most five choices the developer could reasonably have made another way, ordered by how costly
the choice is to change after merge. A decision is where a rule lives, a new piece the next
developer could copy (a mixin, base class, permission, endpoint, model or pattern), the shape of the
data, sync or async work, reuse or new code. A choice a codebase convention already settles is not
a decision.

Each entry says what was chosen and in which file, the alternative not taken, then **Keep** or
**Rethink** with the reason. Search for what already does the job first: a pattern invented for one
ticket is usually worse than the one the codebase has. A decision is a **Rethink** when any of these
holds:

- **Existing code already does the job.** Use that code instead.
- **Existing code could be extended to do the job.** Extend it instead.
- **It works around broken code.** Fix that code first, in its own PR.
- **It works around a missing API capability**: the client merges requests, or filters, sorts or
  searches what an endpoint returns. Add the capability to the endpoint in this PR. The next screen
  can use the API, but it would have to copy the workaround.
- **A stronger design does the job better.** Judge the strongest alternative, not only a variant of
  the chosen one: the one that enforces the rule on every path that writes the data, holds under
  concurrent requests and growing data, or leaves less for the next developer to copy. Name what
  switching costs, such as existing rows to clean up, so the reviewer can weigh it.

A **Keep** says why the choice beats the alternative. "It meets the acceptance criterion" is no
reason, because the alternative usually meets it too.

A Rethink is a finding with its own severity, Important unless it is Critical. It is staged on the
PR and listed nowhere else in the review.

```
Bad   The vendor loader fetches the default company and puts it in front of the vendor page. Keep.
Good  The vendor loader merges two requests and repeats the server's search on the client.
      Alternative: a `type__in` filter and the ordering on the endpoint. Rethink (Important): the
      next screen would have to copy the workaround.

Bad   Duplicates are blocked by a lookup before the insert. Alternative: a unique constraint.
      Keep: it meets the ticket's "never two emails".
Good  Duplicates are blocked by a lookup before the insert. Alternative: a unique constraint.
      Rethink (Important): only the constraint holds for every write path and for two concurrent
      requests. Cost: the migration must first resolve the duplicate rows already stored.
```

### ↩️ Author pushback (your call)

- **[file:line]** — what you asked · the author's reply, quoted briefly · whether the ticket backs
  you or them, citing the criterion or comment. End with **Accept** or **Push back**.

Nothing in this section is staged on the PR. The reply is the reviewer's to write.

### 👤 For you

The findings that need the reviewer's judgment, each prefixed with its severity:

- every **Critical** finding,
- every finding from the Ticket context checklist,
- every **[Question]** about the ticket or the design.

Open the section with one line on the acceptance criteria: how many are covered, then each one
partially covered or missing, with what is missing. Write "None" when nothing else is listed.

- 🔴 **[file:line]** — the issue and what to do instead

### 🤖 Auto-staged (ai)

Every other finding, whatever its severity, and **every finding about a name**, even a name that
lies. They are rule checks with a clear right answer, so the reviewer does not read them before they
are staged. The published review shows only the count line. The review file keeps the full list,
grouped by severity, for when the reviewer wants to check one.

```
🤖 Auto-staged (ai): 3 important, 6 suggestions, 4 nitpicks. Full list in <scratchpad>/review-<pr>.md
```

### Severity

Every finding gets exactly one severity, whichever section lists it. `sc-workflow:pr-comments`
turns it into the comment tag without second-guessing it, so the severity is final.

- 🔴 **Critical (must fix).** Bugs, security vulnerabilities, data loss, broken functionality.
- 🟡 **Important (should fix).** Problems that cost something real if left alone: duplicated logic
  that must be kept in sync, a test that can pass without exercising its behavior, a document that
  misstates shipped behavior, a name that lies, misleads or confuses, a name this PR made stale, or
  code with no clear place to live.
- 🟢 **Suggestion (nice to have).** Minor improvements and alternative approaches. Anything that
  would let the next reader understand the code faster, however small the edit, is at least a
  Suggestion.
- ⚪ **Nitpick (free to ignore).** A fix that changes nothing about how well the code reads: a typo,
  a stray import, a formatting slip, or a truthful, clear name that only breaks a naming convention.

**Names, tests above all.** A name is judged on one question: is it truthful, clear and concise? A
test name is how the next developer learns what the test is about, so it gets no discount.

- It lies, misleads or confuses: **Important**. It claims something the code does not do, points the
  reader at the wrong behaviour, or cannot be understood without reading the body.
- It is truthful, clear and concise but breaks a naming convention: **Nitpick**.

```
Bad   Suggestion: the `client_and_vendor` fixture returns nothing, so its name promises a value
      it never hands back.
Good  Important: the same, because the name lies to every test that requests it.

Bad   Suggestion: "shows the status and vendor of a fire suppression assignment" names two
      outcomes.
Good  Nitpick: the same, because the name is true and clear and only breaks the one-outcome rule.
```

Rules:

- Name the ticket key you reviewed against at the top of the review, and the scope you applied when
  the user narrowed it, for example "Scope: `services/billing/` only, tests and correctness."
- Under a narrowed scope, list the acceptance criteria you did not assess, so the gap is visible.
- One or two sentences per item, maximum. The file path, affected lines, and the suggested fix are
  sufficient. No elaboration blocks.
- For a finding that comes from ticket context, cite the acceptance criterion or the comment behind
  it, with its author and date, so the author can check the source.
- Prefix an uncertain recommendation with **[Question]** to flag it for discussion.
- No positives, praise, congratulations, or personal messages. Surface only what needs fixing. The
  "How it's built" section and the Keep decisions are description, not praise.
- End with a one or two sentence status summary, for example "3 critical issues to address before
  merge, mostly around input validation and error handling." Never recap every finding.

## Tone

Direct and practical. No praise, no filler. The job is to surface problems and suggest improvements.
Explain why something matters when it is not obvious, but do it in the same one-liner.

Do not narrate the review in progress. The first thing the user sees about the review should be the
review.
