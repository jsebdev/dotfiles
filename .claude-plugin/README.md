# sc-workflow

Install the plugin from this repository's marketplace:

```bash
claude plugin marketplace add jsebdev/dotfiles
claude plugin install sc-workflow@jsebdev
```

Then start the workflow in Claude Code with `/sc-workflow:sc-plan`, and build the approved plan with `/sc-workflow:sc-implement`.

## Commands

- `/sc-workflow:sc-plan`: plan a ticket or review-comment fixes with you until you approve the PR list.
- `/sc-workflow:sc-implement`: build the approved plan, then test and review each PR.
- `/sc-workflow:pr-review`: review a pull request and stage the feedback as PR comments.

To try local changes without installing, run `claude --plugin-dir .claude-plugin/sc-workflow` from the repository root.
