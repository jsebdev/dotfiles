# Global Development Guidelines

## Core Principles

### Communication

- Ask clarifying questions when multiple valid approaches exist before proceeding
- Explain trade-offs between approaches when relevant
- Confirm understanding of requirements for non-trivial changes
- Reference files by a path that identifies them uniquely. A bare filename is only acceptable when no other file in the repo shares that name; otherwise give the path (`rally_core/models/check.py`, not `check.py`)

### Code Quality

**Readability over documentation**

- Write self-documenting code with meaningful variable and function names
- Extract complex logic into well-named functions instead of adding comments
- Avoid comments and docstrings; the code should speak for itself
- Naming of variables, functions, classes, etc should be clear and don't use abbreviations or acronyms

**Formatting standards**

- No unnecessary blank lines; use whitespace purposefully
- Keep imports at module level unless lazy loading is required
- Follow language-specific formatters (see [Tooling](#tooling))

## Git Safety Rules

### Protected Branches

The following branches are protected across all projects: `main`, `master`, `staging`

**Forbidden without explicit user request:**

- Direct commits or modifications
- `git push` commands
- Force pushes or history rewrites

**Required workflow:**

1. Create a feature branch from the target branch
2. Make changes on the feature branch
3. Request user approval before any merge or push to protected branches

### Exempt Repositories

These are personal repositories where no branch is protected. Work directly on `main`, commit there, and never create a feature branch unless I ask for one:

- `~/coding/dotfiles`
- `~/Library/CloudStorage/GoogleDrive-sebas93cay@gmail.com/My Drive/second_brain`

Still ask before pushing.

## Development Environment

### General

- Try to avoid compound commands (pipes | or &&, etc), or with $() command substitution, to minimize asking for permissions.
- Avoid command that contains quoted characters in flag names.

### Container Environment Rule

Never run project commands on the host machine. Use the `devcontainer` skill when the project has a `.devcontainer/` directory, or the `docker-compose` skill when it has a `docker-compose.yml` or `compose.yml`. When both are present, `devcontainer` takes precedence.

### Package Management

- Never install packages at system level
- Always use virtual environments (.venv, nvm, etc.)
- Document dependencies in appropriate manifest files
- Identify the relevant package manager to manage project dependencies
- Manage dependencies using docker compose run <service> if available

### Tooling

| Language              | Formatter | Linter |
| --------------------- | --------- | ------ |
| Python                | black     | flake8 |
| JavaScript/TypeScript | prettier  | eslint |
| HTML                  | prettier  | -      |
| CSS/SCSS              | prettier  | -      |

## Workflow Agents

Use the appropriate agent for each task:

| Agent                       | Purpose                |
| --------------------------- | ---------------------- |
| `sc-workflow:code-writer`   | Implementing new code  |
| `sc-workflow:code-reviewer` | Reviewing code changes |

## Useful skills

| Skill                         | Purpose                                                                          |
| ----------------------------- | -------------------------------------------------------------------------------- |
| `sc-workflow:software-designer-mindset` | write/review code to use modern principles of software design                    |
| `devcontainer`                | Find and execute commands inside the VSCode devcontainer for the current project |
| `docker-compose`              | Execute project commands inside Docker Compose services                          |
| `sc-workflow:general-testing-guidelines` | Language-agnostic test naming, structure, and organization — use when writing or reviewing any tests |

## Useful commands

Type these yourself; Claude never invokes them on its own.

| Command      | Purpose                                                                                            |
| ------------ | -------------------------------------------------------------------------------------------------- |
| `/elaborate` | Show, step by step with file:line stops, the code behind a claim Claude made earlier in the session |
| `/sc-workflow:sc-plan` | Non-trivial code changes, discuss and approve the plan                                              |
| `/sc-workflow:sc-implement` | Build the plan approved with `/sc-workflow:sc-plan`                                                   |

## Quick Reference

```
✓ Ask before choosing between valid approaches
✓ Use feature branches for all changes, except in exempt repositories
✓ Self-documenting code, no comments
✓ Virtual environments for packages
✓ Run formatters before committing

✗ Push directly to main/master/staging
✗ System-level package installations
✗ Unnecessary blank lines or comments
✗ Top-level side effects in imports
```

## Rephrase behavior

When asked to rephrase or rewrite a piece of text, the following guidelines should be followed:
- Maintain the original meaning and intent of the text
- Use simpler language and sentence structures where possible
- Use mainly commas and periods for punctuation
- Avoid dashes, semicolons.
