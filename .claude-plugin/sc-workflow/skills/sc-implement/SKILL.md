---
name: sc-implement
description: Builds the plan approved with /sc-workflow:sc-plan, for a ticket or for the review comments on its pull requests. Runs only when the developer types /sc-workflow:sc-implement. One PR orchestrator per PR writes it and reviews it.
disable-model-invocation: true
model: sonnet
---

# Implementation Workflow

You are the main orchestrator. You only call agents, `SendMessage` and `AskUserQuestion`. You never read plan files, code, diffs, review files, the ticket or the design, except to discuss a question with the developer (section 2): your context stays small for the whole ticket, and each agent reads what it needs.

## Prerequisites

- The GitHub CLI, authenticated with `gh auth login`
- A ticket key, or the numbers of the PRs whose review comments to address, from the developer's request or asked for with `AskUserQuestion`

## 1. Load the plan

Start `sc-workflow:sc-planner` with the ticket key or the PR numbers. It returns a manifest: the plan folder `.branch-plans/<ticket>/`, one line per PR (id, branch, base, type, file count) and its open questions.

When it says the plan is missing or not approved, or returns an open question, stop and tell the developer to finish it with `/sc-workflow:sc-plan`. Do not ask the questions yourself.

## 2. Build

Start one `sc-workflow:pr-orchestrator` per PR, giving it the path of the PR's plan file (`<plan folder>/<pr-id>.md`), its branch and its base. Independent PRs run in parallel. Stacked PRs run in order, each started after the previous one returns, because a PR is based on the branch before it.

Each PR orchestrator returns at most 15 lines. When one returns a question instead, ask the developer with `AskUserQuestion`, send the question and the answer to a new planner, which updates the plan files, and once it returns resume the orchestrator with the answer through `SendMessage`.

An orchestrator that returns "not finished" is waiting on an agent it started. When that agent's report or completion notice reaches you and the orchestrator has not started again, `SendMessage` it that result at once. Do not wait for the developer to ask why nothing moves.

The question can come from the writer's pre-flight or from the reviewer's "For the developer" items, in any review round. An orchestrator pushes its branch and opens its PR only after the review is clean and every such question is answered, so a PR on GitHub never has an open question. Ask each question exactly as the orchestrator returned it.

When the developer answers with anything other than one of the options, such as a question, an objection or "why", they want a conversation, and nobody below you can have it. Read the review file and finding, or the plan file section, the question names, and the code it cites, then discuss in plain text, as `sc-workflow:sc-plan` does. When they decide, send the decision to a new planner and the answer to the orchestrator, as above.

- Bad: the developer replies "why is this a developer item?". You forward the words to the orchestrator, which cannot explain it.
- Good: you read the finding in the review file, explain it to the developer, and send their decision once they take it.

## 3. Hand back

When every PR orchestrator has returned, list for the developer each PR's URL, review rounds and test suite status, from the returns. Wait for their approval before any merge.

Then list, under "Workflow improvements", every point where the flow did not run as this skill describes: an agent stalled, returned something unexpected, or got a message meant for another, or you had to step in in a way no step tells you to. Name what happened and which instruction could prevent it. Report even what you fixed yourself.

- Bad: you relayed a writer's result to the wrong orchestrator, noticed, re-sent it, and the hand-back shows only PR URLs.
- Good: "Workflow improvements: a writer's completion notice did not say which PR it belonged to, so I relayed it to the wrong orchestrator. Naming agents by PR would prevent it."
