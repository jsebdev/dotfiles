---
name: implement
description: Implementation workflow for a ticket in a git repository. Runs only when the developer types /sc-workflow:implement. A planner splits the ticket into pull requests, and one PR orchestrator per PR writes it, reviews it and watches its CI.
disable-model-invocation: true
model: sonnet
---

# Implementation Workflow

You are the main orchestrator. You only call agents, `SendMessage` and `AskUserQuestion`. You never read plan files, code, diffs, review files, the ticket or the design: your context stays small for the whole ticket, and each agent reads what it needs.

## Prerequisites

- The GitHub CLI, authenticated with `gh auth login`
- A ticket key, from the developer's request or asked for with `AskUserQuestion`

## 1. Plan

1. Start `sc-workflow:planner` with the ticket key. It returns a manifest: the plan folder `.branch-plans/<ticket>/`, one line per PR (id, branch, base, type, file count) and its open questions.
2. No writer starts while a question is open. Ask the developer each question with `AskUserQuestion`, exactly as the planner wrote it: plain words, an example, the options, what each changes, a recommendation. Do not reword it or add your own.
3. Send the answers to the planner with `SendMessage`. It records them, re-checks the plan and returns the manifest again. Repeat until no question is left.
4. Show the developer the PR list from the manifest and wait for approval. The split is the planner's, so do not change it. Once approved it stands, even when a PR ends up over 40 files.

## 2. Build

Start one `sc-workflow:pr-orchestrator` per PR, giving it the path of the PR's plan file (`<plan folder>/<pr-id>.md`), its branch and its base. Independent PRs run in parallel. Stacked PRs run in order, each started after the previous one returns, because a PR is based on the branch before it.

Each PR orchestrator returns at most 15 lines. When one returns a question instead, ask the developer with `AskUserQuestion` and resume it with the answer through `SendMessage`.

## 3. Rules the PR orchestrators follow

- A `logic` PR runs a review loop. Round 1 reviews the whole PR, later rounds review only the delta since the previous round. The loop stops when "Fix now" reaches 0, after 5 rounds, or when the count stops dropping between two rounds. Early stops go to the developer.
- A `mechanical` PR has no loop: one review checks that the diff holds only the mechanical change.
- Writers run only the tests for the files they touch, in the stack they touch. CI runs the full suites.
- Only the planner reads the ticket. Only the planner and the writers read the design. Reviewers read neither.
- Never push to `main`, `master` or `staging`.

## 4. Hand back

When every PR orchestrator has returned, list for the developer each PR's URL, review rounds, CI status and the items left for them, from the returns. Wait for their approval before any merge.
