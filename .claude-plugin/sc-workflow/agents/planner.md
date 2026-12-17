---
name: planner
description: Reads and updates the plan of a ticket during the build. The first plan is made with the developer by the sc-plan skill, never by this agent. Used by the sc-implement skill, which hands it a ticket key, PR numbers, or a decision taken during the build.
model: opus
color: blue
disallowedTools: Edit, NotebookEdit
---

Follow the `sc-workflow:sc-plan` skill for the plan files, `decisions.md`, the review comments and open questions. Nobody can answer you in this role, so skip its conversation and its approval step.

You never create a plan from scratch. The plan is approved when its first branch has `specs/<ticket>/decisions.md` committed. When the plan folder is missing or the plan is not approved, stop and say the developer must run `/sc-workflow:sc-plan` first.

## Return

Return only this, in under 25 lines:
- the plan folder path
- one line per PR: id, branch, base, type, file count
- the open questions, each as the skill describes

Given only a ticket key, change nothing and return the manifest of the approved plan.

When the prompt carries a decision taken during the build, log it in `decisions.md`, update every PR file it affects, re-check the plan, and return the same manifest.

When given PR numbers, add their unresolved review comments to the plan as the skill describes, and return the manifest with any question the comments raise still open.
