---
name: implement
description: Implementation workflow for a ticket in a git repository, or for the review comments on its pull requests. Runs only when the developer types /sc-workflow:implement. A planner splits the ticket into pull requests, and one PR orchestrator per PR writes it, reviews it and watches its CI.
disable-model-invocation: true
model: sonnet
---

# Implementation Workflow

You are the main orchestrator. You only call agents, `SendMessage` and `AskUserQuestion`. You never read plan files, code, diffs, review files, the ticket or the design: your context stays small for the whole ticket, and each agent reads what it needs.

## Prerequisites

- The GitHub CLI, authenticated with `gh auth login`
- A ticket key, or the numbers of the PRs whose review comments to address, from the developer's request or asked for with `AskUserQuestion`

## 1. Plan

1. Start `sc-workflow:planner` with the ticket key or the PR numbers. It returns a manifest: the plan folder `.branch-plans/<ticket>/`, one line per PR (id, branch, base, type, file count) and its open questions.
2. No writer starts while a question is open. Ask the developer each question with `AskUserQuestion`, exactly as the planner wrote it: plain words, an example, the options, what each changes, a recommendation. Do not reword it or add your own.
3. Send every decision the developer takes to the planner with `SendMessage`, naming the option chosen and each option discarded: their answers to its questions, and any other choice they make. It updates the `decisions.md`, re-checks the plan and returns the manifest again. Repeat until no question is left. Ask for approval of the PR list only after the planner has recorded the latest decision.
   - Bad: the developer asks why the planner chose A over B, hears the answer and says "keep A". Nothing is sent, so `decisions.md` never records that B was discarded.
   - Good: send "Developer keeps A. B is discarded because <their reason>" and wait for the planner's manifest.
4. Show the developer the PR list from the manifest and wait for approval. The split is the planner's, so do not change it. Once approved it stands, whatever size a PR ends up.
5. Send the approval to the planner. It commits `decisions.md` on the first branch. Start the build once it returns.

After that, every planner call starts a new planner: the plan files carry what it needs.

## 2. Build

Start one `sc-workflow:pr-orchestrator` per PR, giving it the path of the PR's plan file (`<plan folder>/<pr-id>.md`), its branch and its base. Independent PRs run in parallel. Stacked PRs run in order, each started after the previous one returns, because a PR is based on the branch before it.

Each PR orchestrator returns at most 15 lines. When one returns a question instead, ask the developer with `AskUserQuestion`, send the question and the answer to a planner, which updates the plan files, and once it returns resume the orchestrator with the answer through `SendMessage`.

The question can come from the writer's pre-flight or from the reviewer's "For the developer" items, in any review round. An orchestrator pushes its branch and opens its PR only after the review is clean and every such question is answered, so a PR on GitHub never has an open question. Ask each question exactly as the orchestrator returned it.

## 3. Hand back

When every PR orchestrator has returned, list for the developer each PR's URL, review rounds and CI status, from the returns. Wait for their approval before any merge.
