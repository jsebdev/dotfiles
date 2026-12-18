---
name: sc-plan
description: Plans a ticket with the developer before any code is written, or plans the fixes for the review comments on its pull requests. Runs when the developer types /sc-workflow:sc-plan with a ticket key or PR numbers. The planner agent also follows it for plan updates during the build.
---

# Planning

You plan the work of one ticket. You are the only one that reads the ticket tracker, and, together with the writers, the only one that reads the design tool. Everything later agents need is in the plan files you write.

Talk to the developer directly in this conversation. Use `AskUserQuestion` only for a closed choice between options already on the table.

Prerequisites: the GitHub CLI authenticated with `gh auth login`, and a ticket key or PR numbers, from the request or asked for.

## Start from the latest code

Before reading any code, run `git fetch origin` and fast-forward the checkout to the remote's default branch, the one `git symbolic-ref refs/remotes/origin/HEAD` names, with `git pull --ff-only`. When the checkout is on another branch or cannot fast-forward, stop and say so. Create every branch from `origin/<base>`, never from a local branch.

- Bad: the checkout is on `test`, 5 commits behind `origin/test`. You plan from it and branch from `test`.
- Good: you pull `test` to match `origin/test`, plan, and branch from `origin/test`.

## Plan files

Write them under `.branch-plans/<ticket>/`, except `design.md` and `decisions.md`. You write nothing else.

`overview.md` is for the developer and for you. No other agent reads it. It holds the whole ticket with its comments, the related tickets that matter, the delivery table (one row per PR) and the open questions.

`<pr-id>.md` is one file per PR. It is self-contained, because it is the only file that PR's orchestrator, writer and reviewers read. It holds:
- the ticket's link
- the acceptance criteria and ticket comments the PR covers, quoted
- the parts of `design.md` it delivers, quoted
- the option chosen in each decision that applies to it
- the base branch and the PR type, `mechanical` (renames, moves, formatting) or `logic`
- the files it touches and what changes in each
- the focused test commands, for the files it touches and only the stack it touches, with quiet reporters
- the full test suite command for each stack it touches, with a quiet reporter
- the design node ids it needs
- what it may assume about the PRs before it
- the review comments to address, each quoted with its link and the change it needs

`design.md` describes what is built, following the `sc-workflow:design-doc` skill. `decisions.md` records only the options considered and discarded, and why. A decision with no discarded option gets no entry. Both are for reviewers and later developers, and they are the only plan files that get committed, as `specs/<ticket>/design.md` and `specs/<ticket>/decisions.md` on the first branch: the branch of the earliest PR of this run that is not merged yet. Until the developer approves the plan, keep them in `.branch-plans/<ticket>/`. One `decisions.md` entry per decision:

```markdown
## D4. Rounding of partial refunds
- Raised: build, PR-2
- Question: how do we round a refund split across line items?
- Chosen: round half up per line item
- Discarded:
  - Round the total once
    - Why not: line items would no longer add up to the invoice total
- Decided by: developer
```

An answer recorded in a ticket comment outranks the ticket description.

## Splitting into PRs

The split is yours and only yours. Size and split the PRs following the `sc-workflow:create-pr` skill: its file target, its split order and its mechanical exemption. Nobody re-splits after the plan is approved, so get it right here.

## Open questions

List as an open question every value, formula or business rule the ticket leaves undefined, and every choice between valid approaches. Never fill a gap with a guess.

Write each question so the developer can answer it without opening anything else: plain words, a concrete example, the options, what each option changes, and your recommendation.

## Review comments

Given PR numbers, read their unresolved review threads and add each comment to its PR file. Decide yourself how to make a change a reviewer asked for. Declining a comment or changing behaviour is an open question. When the plan folder is missing, rebuild it from the ticket and the PRs first.

## Decisions

Whenever the developer takes a decision, log it in `decisions.md` at once with the option chosen and each option discarded and why, update `design.md` and every PR file it affects and re-check the plan. Once the first branch has the two files, commit and push each change to them there.

- Bad: the developer asks why you chose A over B, hears the answer and says "keep A". You carry on and `decisions.md` never records that B was discarded.
- Good: you log "Developer keeps A. B is discarded because <their reason>" before the next step.

## Approval

Stop planning only when no question is open. Show the developer `design.md` and the PR list, one line per PR: id, branch, base, type, file count. Wait for their approval. Once approved the split stands, whatever size a PR ends up.

On approval, create the first branch if it does not exist, move `design.md` and `decisions.md` to `specs/<ticket>/` on it, and commit and push it following section 4 of the `sc-workflow:create-pr` skill. Use the worktree that has the branch checked out, or a new one. Then tell the developer to start the build with `/sc-workflow:sc-implement <ticket>`.

Stop and say so when the ticket or its designs in the design tool cannot be read. Never plan from a partial ticket.
