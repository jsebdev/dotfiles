---
name: pr-review
description: Review a pull request against its base branch and return severity-grouped, actionable feedback following the project's conventions. Use when the user invokes /sc-workflow:pr-review, asks for a PR review, asks for feedback on changes they just finished, or asks to review only part of a PR such as certain files, directories, or concerns. Covers ticket resolution, target resolution, scoping the review, the explanation file, the output format, and staging the feedback as comments on the PR.
---

# PR Review

`<scratchpad>` is the session's scratchpad directory when Claude Code lists one, and otherwise a
directory outside the repository created with `mktemp -d`.

Review a pull request against its base branch and return prioritized, actionable feedback. What to
check and how to rate each finding come from `sc-workflow:review-checklist`. This skill adds the PR:
which one, its ticket and discussion, the scope, and where the findings go.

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
  parts of the checklist that speak to it.

### Scope rules

- With nothing narrowing the review, review every changed file against the whole checklist.
- A path scope narrows which changed files are reviewed. A focus scope narrows which checklist
  sections are applied. They combine, so "the API changes, security only" reviews the files under
  the API path for security alone.
- Resolving and reading the ticket is never skipped, whatever the scope. The ticket is what tells you
  whether the code in scope implements the agreed behavior.
- The ticket context checks still run under a path scope, but assess only the acceptance criteria the
  files in scope are responsible for, and say which criteria you did not assess.
- If a path scope matches no changed file, say so, list the changed files, and stop. Do not silently
  widen the review.
- Findings outside the requested scope are not reported, with one exception: a Critical finding, which
  you report under its normal group with the note that it falls outside the requested scope.
- State the scope you applied at the top of the review, next to the ticket key.

## Steps

1. **Resolve the target PR**
   - A PR number the user named wins.
   - A branch name they named resolves with `gh pr view <branch> --json number,title,baseRefName`.
   - Otherwise resolve the PR for the current branch with `gh pr view --json number,title,baseRefName`.
   - If no PR is found, ask the user for the PR number and stop.
2. **Resolve and read the ticket, before reading a single line of the diff.**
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
4. **Fetch the changes** against the base branch with `gh pr diff` and `gh pr view`.
5. **Apply the scope.** List the changed files with `gh pr diff <number> --name-only`, then reduce
   that list to the files a path scope selects. Reduce the checklist to the sections a focus scope
   selects. Confirm both in one line before reviewing, for example "Reviewing 4 of 23 changed files
   under `api/`, security checks only."
6. **Review the files in scope with `sc-workflow:review-checklist`.** Load it with the Skill tool
   unless it is already loaded, and follow it.
7. **Write the explanation file** with the `sc-workflow:explain-solution` skill, covering the PR, or
   the whole stack when the PRs extend each other, named `ignored/<ticket key>-<what it explains>.md`.
   It is the only place the review explains how the solution is built: the session review never
   does, it only gives the file's path. Decisions and findings stay out of it.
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
   that thread in the session review instead. Never stage a finding on a planning artifact.

## Output Format

The reviewer reads the review top to bottom and stops before Auto-staged. Everything above it is
written for the reviewer's judgment. Everything in it is staged on the PR without being read.

```
<ticket key> · Scope: <scope>
📖 Explanation           (the path of the explanation file)
⚖️ Decisions to judge
↩️ Author pushback        (only when someone pushed back)
👤 For you
🤖 Auto-staged (ai)       (a count line)
<status summary>
```

### 📖 Explanation

One line: the path of the file from step 7 and what it covers, for example "How the export works,
PRs 1 to 3: `ignored/<ticket key>-<topic>.md`". Nothing else. Do not explain how the
solution works in the session.

### ⚖️ Decisions to judge

At most five decisions from the checklist, ordered by how costly the choice is to change after
merge. Each entry says what was chosen and in which file, the alternative not taken, then **Keep**
or **Rethink** with the reason. A Rethink is staged on the PR and listed nowhere else in the review.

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

Rules:

- Name the ticket key you reviewed against at the top of the review, and the scope you applied when
  the user narrowed it, for example "Scope: `services/billing/` only, tests and correctness."
- Under a narrowed scope, list the acceptance criteria you did not assess, so the gap is visible.
- One or two sentences per item, maximum. The file path, affected lines, and the suggested fix are
  sufficient. No elaboration blocks.
- For a finding that comes from ticket context, cite the acceptance criterion or the comment behind
  it, with its author and date, so the author can check the source.
- No positives, praise, congratulations, or personal messages. Surface only what needs fixing. The
  explanation file and the Keep decisions are description, not praise.
- End with a one or two sentence status summary, for example "3 critical issues to address before
  merge, mostly around input validation and error handling." Never recap every finding.

## Tone

Direct and practical. No praise, no filler. The job is to surface problems and suggest improvements.
Explain why something matters when it is not obvious, but do it in the same one-liner.

Do not narrate the review in progress, and do not explain how the solution works outside the
explanation file. The first thing the user sees about the review should be the review.
