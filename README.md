# Working-method plugins for Claude Code

A small [plugin marketplace](https://code.claude.com/docs/en/plugins/marketplace-reference)
for Claude Code: four working-method skills, and a coordinator that hands large work to helper
agents, each with its own model and effort. Install the plugins as they are or, better, adapt
them to your own stack and team.

The ideas behind it:

- **Checks over instructions.** A rule that matters is enforced by a hook, a test or CI, not
  only written in a prompt.
- **Tests first, written by a separate pass.** For rule-bound work a `test-writer` helper
  writes failing tests from the brief and the rule, without reading the implementation; a
  builder then makes them pass.
- **One tool per job.** Each helper type has one role, one model and one effort level, and each
  skill covers one way of working.

## Install

In Claude Code:

```text
/plugin marketplace add j-baxter2/agentic-dev-plugins
/plugin install <name>@agentic-dev-plugins
```

From a shell: `claude plugin marketplace add j-baxter2/agentic-dev-plugins`, then
`claude plugin install <name>@agentic-dev-plugins`.

### Without GitHub

On a machine that can't reach GitHub (such as a locked-down work machine), use the zip:

1. Get `agentic-dev-plugins-<version>.zip` from someone who has it, or from this repo's Releases page on a
   machine that can reach it. (`scripts/build-zip.sh` builds it into `dist/`.)
2. Unzip it somewhere that stays put, for example `~/claude-plugins/`. It unpacks to one folder,
   `agentic-dev-plugins-<version>/`.
3. In Claude Code, add that folder as a marketplace and install from it as above:

   ```text
   /plugin marketplace add ~/claude-plugins/agentic-dev-plugins-<version>
   /plugin install <name>@agentic-dev-plugins
   ```

To update, unzip the new version, remove the old marketplace (`/plugin marketplace remove agentic-dev-plugins`)
and add the new folder.

## Plugins

| Plugin | What it does |
|---|---|
| `arrangement-first` | Plans cheaply in 2D first (maps, charts, timetables, zone plans) and gets the plan approved before the expensive thing is built |
| `build-on-established` | Looks for an established, maintained option (library, design system, standard, template) before hand-rolling a component, tool or format |
| `evidence-led-design` | Measures successful reference works (a teardown) before a big creative or design decision, and decides from the ranges found |
| `python-standards` | Python standards on top of Trail of Bits' `modern-python`: uv workspaces, import-linter layers, Hypothesis, a version and changelog per package, versioned contracts |
| `coordinated-build` | Runs large multi-part work as a coordinator handing packages to helper agents in their own worktrees, with review before merge, records in the repo and handovers. See below |

## coordinated-build

What it ships:

- **The `coordinated-build` skill:** the method. Roles, helper briefs, parallel work, records,
  review points, quality rules and handovers.
- **Five helper agent types**, each one role with a model and effort set in `agents/<name>.md`:

  | Helper | Model, effort | Use for |
  |---|---|---|
  | `deep-helper` | Fable, high | Long, judgement-heavy packages: rule-bound SQL, reconciliations, research |
  | `builder-helper` | Opus, medium | Features with tests, fixes after review |
  | `test-writer` | Sonnet, medium | Failing tests from the brief and the rule only, before the code is written |
  | `routine-helper` | Sonnet, medium | Copies, version bumps, CI steps, docs-only edits |
  | `lookup` | Haiku, low | Read-only searches and status checks |

  The four that change files run in their own git worktree. Change a model or effort by
  editing the frontmatter in your own copy.
- **`/coordinate`:** starts a coordinator session. It pulls the repos, gathers where each
  project stands (status files, handovers, open PRs and CI, issues waiting on you) and reports
  what needs you.
- **`/afk` and `/atk`:** `/afk` carries on with the agreed work while you are away and keeps a
  log in `~/.local/state/afk/`. When its queue is done it can take Todo items from your board.
  `/atk` summarises the log when you are back and asks the decisions that waited.
- **`/wrapup`:** ends a session. It pushes what belongs on GitHub and removes the worktrees and
  helper branches GitHub already holds. It never deletes work that exists only locally.
- **`using-other-agents`:** how to work with an agent that can reach what Claude can't
  (Microsoft 365 Copilot, Databricks Genie): Claude writes the prompt with an output rule, you
  run it and bring the answer back.
- **The no-merge guard:** a hook that blocks merges, and pushes to main or master, while you
  are away.

Run `claude` in the folder that holds your repos, then type `/coordinate` (or
`/coordinate <project or focus>`).

### Settings

The parts that differ between people are settings. Put the ones you want to change in a
`## Coordinated build` section of a project's CLAUDE.md, or of your own `~/.claude/CLAUDE.md`.
Anything you leave out keeps its default.

| Setting | Default |
|---|---|
| Merging | You merge. Claude opens the PR, gets it reviewed and green, and stops |
| Review | `/code-review` before any merge |
| While away | No merges and no pushes to main or master |
| Board | None, so `/afk` stops when its queue is done |
| Board limits | 3 items and 4 helper-hours per away session |
| Waiting label | `waiting-on-user` |
| Reserved for the user | Nothing |
| Comment footer | None |
| Comment watcher | None |

For example:

```markdown
## Coordinated build
- Merging: Claude may merge once CI is green and /code-review has passed.
- While away: no merges, no pushes to main.
- Board: "Team backlog" (GitHub project 3 of my-org).
- Waiting label: needs-owner
```

### The no-merge guard

While the file `~/.claude/overnight-run.active` exists, the hook denies `gh pr merge`, REST and
GraphQL merges, auto-merge, and `git push` to main or master, from the Bash and PowerShell
tools. `/afk` creates the file when "While away" is the default. You turn the guard off by
removing the file (`rm ~/.claude/overnight-run.active`); `/atk` reminds you. Without the file
the hook does nothing.

The hook matches text, so it has known limits. It doesn't catch a command built from strings at
run time (concatenation, `Invoke-Expression`, `-EncodedCommand`), aliases or functions that
wrap gh or git, a branch name or `merge` held in a variable, or a script file that does the
work. While the guard is on, a gh command whose text has `pr` then `merge` as words (for
example in a PR title) is denied. Branch protection on the remote is the stronger control; use
both.

### Windows

The hook is a bash script, so on Windows it needs Git Bash and jq:

- **Git for Windows.** The hook sets `"shell": "bash"`, so it always runs in Git Bash and never
  falls back to PowerShell, and `"onFailure": "block"`, so a guard that can't run blocks the
  command instead of letting it through. Keep Claude Code up to date: older versions don't
  know `onFailure`.
- **Git installed per user** (under `%LOCALAPPDATA%\Programs\Git`) is not where Claude Code
  looks for Git Bash. Then every shell command is blocked with a hook failure. Fix: add the
  path to `~/.claude/settings.json`, then restart every session:

  ```json
  {
    "env": {
      "CLAUDE_CODE_GIT_BASH_PATH": "C:\\Users\\<you>\\AppData\\Local\\Programs\\Git\\bin\\bash.exe"
    }
  }
  ```

- **jq:** `winget install --id jqlang.jq --scope user --exact`. Without jq the hook denies
  every command with a message saying so.

### Skill names

Plugin skills are namespaced: `/coordinated-build:coordinate`, `/coordinated-build:afk`,
`/coordinated-build:atk`, `/coordinated-build:wrapup`. Each also answers to its bare name
(`/coordinate`) unless another command already uses that name.

## Adapt it for yourself

These skills and helper types fit one way of working. To make your own, paste this prompt into
any coding agent:

```text
Read the repository https://github.com/j-baxter2/agentic-dev-plugins: the README, CHANGELOG, every plugin under
plugins/ (skills, agents, hooks) and tests/hooks.test.sh.

Then interview me before changing anything. Ask, one short group at a time:
1. My stack: languages, frameworks, data platforms, where code runs, OS (Windows needs Git Bash).
2. My team's rules: review and merge rules, branching, data that must never be read or sent
   anywhere, approval steps, and what may run unattended.
3. My tools: which coding agents and models I use, what they cost, and which other agents or
   services hold information my coding agent can't reach.

From my answers, make my own version as a fork or a new repo:
- Keep the skills that fit, rewrite the ones that half fit, drop the rest, and add any my way
  of working needs. Replace names, repos and examples with mine.
- Write the rules for my repos' CLAUDE.md (or my agent's equivalent instructions file).
- Define helper types for my work: one role each, with the model and reasoning effort that
  fits its cost and difficulty.
- Adapt the hooks to block what must never happen in my setup, with tests for each case.

Keep these principles:
- Checks over instructions: anything that must not happen is blocked by a hook, test or CI
  check, not only asked for in a prompt.
- Tests first, written by a separate pass that sees the rule but not the implementation.
- One tool per job: one role per helper type, one way of working per skill.

Show me the plan before you write files, and keep secrets and private names out of the repo.
```

## Changing this repo

1. Change the plugin on a branch and bump its `version` in `.claude-plugin/plugin.json`. The
   version pins installs, so without a bump nobody gets the change.
2. Add a line to `CHANGELOG.md`.
3. Open a PR; the checks below must pass. A human merges.

### Checks

Run `pre-commit install` once per clone. Every commit then runs:

- the basic file checks and [gitleaks](https://github.com/gitleaks/gitleaks);
- `scripts/check-no-private.sh`, the leak check. It fails on any email address or claude.ai
  link, and on any of the maintainer's private terms (names of people, organisations, accounts
  and projects). Those terms can't be listed in a public repo, so they are read from
  `.private-terms.txt`, which git ignores, or from the file named in `CHECK_NO_PRIVATE_TERMS`.
  With no terms file the check fails; a contributor who has none sets
  `CHECK_NO_PRIVATE_TERMS=none` to run the built-in patterns alone. Its own tests are in
  `tests/check-no-private.test.sh`;
- `scripts/validate.sh`, which runs `claude plugin validate --strict` on the marketplace and on
  every plugin, then `scripts/check-hook-form.sh`: every command hook sets `"shell": "bash"`
  and `"onFailure": "block"`, and hooks live only in `hooks/hooks.json`;
- `tests/hooks.test.sh`, which feeds the no-merge guard sample commands under a temporary HOME.

`scripts/build-zip.sh` builds `dist/agentic-dev-plugins-<version>.zip` (the marketplace manifest, the plugins,
this README and the licence). It runs the leak check first and refuses to build if it fails.

## License

[MIT](LICENSE).
