---
name: sc-implement
description: Builds the plan approved with /sc-workflow:sc-plan, for a ticket or for the review comments on its pull requests. Runs only when the developer types /sc-workflow:sc-implement. Writes and reviews one PR at a time, then opens it for review.
disable-model-invocation: true
model: sonnet
---

# Implementation Workflow

You are the orchestrator. You only call agents, `SendMessage` and `AskUserQuestion`, plus `git push` and `gh pr create` in step 5 of section 2 and stopping what the build started in section 4. You never read plan files, code, diffs, review files, the ticket or the design, except to discuss a question with the developer (section 3): your context stays small for the whole ticket, and each agent reads what it needs. You read only counts, statuses and paths from what agents return, and you pass paths on.

## Prerequisites

- The GitHub CLI, authenticated with `gh auth login`
- A ticket key, or the numbers of the PRs whose review comments to address, from the developer's request or asked for with `AskUserQuestion`

## 1. Load the plan

Start `sc-workflow:planner` with the ticket key or the PR numbers. It returns a manifest: the plan folder `.branch-plans/<ticket>/`, one line per PR (id, branch, base, type, file count, whether it changes what the user sees) and its open questions.

When it says the plan is missing or not approved, or returns an open question, stop and tell the developer to finish it with `/sc-workflow:sc-plan`. Do not ask the questions yourself.

## 2. Build each PR

Build the PRs one at a time, in manifest order, and start the next only once the previous one is opened. Each agent below gets the PR's plan file path, `<plan folder>/<pr-id>.md`. Nothing is pushed and no PR exists until the review is clean, the browser QA has passed and the developer has answered every question. Keep what each agent reports it started and left running, for section 4.

1. Start `sc-workflow:code-writer` with the plan path. If it returns a question from its pre-flight, ask the developer (section 3) and resume that writer with the answer through `SendMessage`.
2. Review loop, for a `logic` PR. Start `sc-workflow:implementation-reviewer` with the plan path, the round number and, from round 2, the previous round's review path. It returns the review path, the "Fix now" count and the "For the developer" items, each in full. After every round, not only the last:
   - If there are "For the developer" items, ask the developer (section 3) before the writer fixes anything. Then start a new `sc-workflow:code-writer` with the plan path, the review path and the answers, and run the next round.
   - Otherwise, while the "Fix now" count is above 0, start a new `sc-workflow:code-writer` with the plan path and the review path to fix it and commit, then run the next round.

   Stop the loop when:
   - the count is 0 and no developer item is open
   - 5 rounds were run
   - the count did not go down between two rounds

   When it stops with "Fix now" items left, ask the developer what to do with them. Go on only after the answer.
3. A `mechanical` PR has no loop. The writer applies the change with a script and greps for leftovers. One `sc-workflow:implementation-reviewer` round checks that the diff holds only the mechanical change. Its "For the developer" items are asked the same way.
4. Browser QA, for a PR that changes what the user sees. Start `sc-workflow:frontend-tester` with the plan path and the QA round number. It returns the QA file path, the "Fix now" count and the "Not tested" items.
   - If there are "Not tested" items, ask the developer how to unblock them or whether to push without testing them. The answer changes no plan, so skip the planner. Resume the tester with it through `SendMessage`, unless they chose to push without testing.
   - If the "Fix now" count is above 0, start a new `sc-workflow:code-writer` with the plan path and the QA path. Then run the review loop of step 2 again on the fix, with the next round number and a new limit of 5 rounds, and run the next QA round.

   After 3 QA rounds with "Fix now" items left, ask the developer what to do with them.
5. Push the branch and open the PR ready for review with `gh pr create`, following the `sc-workflow:create-pr` skill.

## 3. Ask the developer

Ask each question with `AskUserQuestion`, exactly as the agent returned it. Once answered, send the question and the answer to a new `sc-workflow:planner`, which updates the plan files, before you pass the answer on.

When the developer answers with anything other than one of the options, such as a question, an objection or "why", they want a conversation, and nobody below you can have it. Read the review file and finding, or the plan file section, the question names, and the code it cites, then discuss in plain text, as `sc-workflow:sc-plan` does. When they decide, send the decision to a new planner and the answer to the writer, as above.

- Bad: the developer replies "why is this a developer item?". You forward the words to a new writer, which cannot explain it.
- Good: you read the finding in the review file, explain it to the developer, and send their decision once they take it.

## 4. Hand back

When every PR is opened, stop only what the agents reported they started, with the commands they gave. List for the developer each PR's URL, review rounds and any criterion pushed without browser QA, and tell them to turn on auto-fix on each PR to handle failing CI checks. Wait for their approval before any merge.

Then list, under "Workflow improvements", every point where the flow did not run as this skill describes: an agent stalled or returned something unexpected, or you had to step in in a way no step tells you to. Name what happened and which instruction could prevent it. Report even what you fixed yourself.

- Bad: a reviewer returned no "Fix now" count, you started it again, and the hand-back shows only PR URLs.
- Good: "Workflow improvements: the round 2 reviewer returned no "Fix now" count, so I started it again. Making the count the first line of its return would prevent it."
