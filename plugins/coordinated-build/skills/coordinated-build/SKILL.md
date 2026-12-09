---
name: "coordinated-build"
description: "Run large multi-part work (many packages, days of effort) as a coordinator handing packages to helper agents, with repo records, review points and handovers."
---

# Coordinated build

Use this for big pieces of work that split into packages and would overflow one conversation's context. Don't use it for a single fix, a quick question or work under a few hours; just do those directly.

## Roles
- **Coordinator (level 1, the conversation).** Plans, splits the work into packages, gives each to a helper with the Agent tool, reads the short reports and replies with SendMessage to correct or continue a helper.
- **Helpers (level 2).** Do one package each, in their own context.
- **No level 3.** Helpers don't hand work on to helpers of their own. If a package is too big for one helper, the coordinator splits it further.
- **Confirm the tools first.** At the start, have one helper report which tools it actually has (device shell, browser, web search, project tools). Do any step helpers can't do yourself, kept short.

## Settings
The parts of this workflow that differ between people and projects are settings. Read them from a `## Coordinated build` section, in this order: the project's CLAUDE.md, then one given in session context (for example by a plugin's session-start hook), then the user's own CLAUDE.md (`~/.claude/CLAUDE.md`). The first place that writes a setting wins; a setting that isn't written anywhere has the default below. The project's rules always win where they are stricter.

| Setting | Default | What it sets |
|---|---|---|
| Merging | The user merges | Who merges a reviewed PR with green checks: the user, or Claude once the review and checks have passed |
| Review | `/code-review` before any merge | The review every PR gets before it is merged |
| While away | No merges, no pushes to main or master | What `/afk` may merge. The default is enforced by the no-merge guard (below) |
| Board | None | The issue board `/afk` takes Todo items from when its queue is done. With none it stops |
| Board limits | 3 items and 4 helper-hours per away session | When `/afk` stops taking new board items |
| Waiting label | `waiting-on-user` | The label on issues that wait for the user |
| Reserved for the user | Nothing | Kinds of work or text only the user does, for example a report they must write themselves |
| Comment footer | None | A line added to issue and PR comments written by an agent |
| Comment watcher | None | A skill or scheduled check that reads the user's issue comments as instructions |

An example for a CLAUDE.md, with every line optional:

```markdown
## Coordinated build
- Merging: Claude may merge once CI is green and /code-review has passed.
- While away: no merges, no pushes to main.
- Board: "Team backlog" (GitHub project 3 of my-org).
- Board limits: 2 items and 3 helper-hours per away session.
- Waiting label: needs-owner
- Reserved for the user: release notes and anything sent outside the team.
```

**The no-merge guard.** This plugin ships a hook that blocks every merge, and every push to main or master, while the file `~/.claude/overnight-run.active` exists. `/afk` creates the file when "While away" is the default. Only the user removes it (`rm ~/.claude/overnight-run.active`); Claude never does. Without the file the hook does nothing.

## Helper types
This plugin ships five helper types, each with its model and effort set in its own file under `agents/`. Give each package to the type that fits, as `subagent_type`:
- **`deep-helper`** (Fable, high): long, judgement-heavy packages: rule-bound SQL, reconciliation explained by rule, evidence-led teardowns, decision research, deriving data from established sources.
- **`builder-helper`** (Opus, medium): feature work with tests, dashboard config, fixes after review.
- **`test-writer`** (Sonnet, medium; give it `effort: high` for rule-bound work): failing tests and synthetic fixtures for rule-bound packages (business rules, date windows, SQL logic), written from the brief and the cited rule only, never the implementation.
- **`routine-helper`** (Sonnet, medium): copies, version and lock bumps, CI steps, re-captures, issues and comments, docs-only edits.
- **`lookup`** (Haiku, low, read-only): quick searches and status checks.

**Model fallback.** If a `deep-helper` reports that its model is unavailable or its usage limit is reached, re-run the package as `builder-helper` with the Agent tool's `effort` set to `high`, and log it.

## Protect the coordinator's context
- Don't read big files, renders or logs yourself. Ask a helper and take its conclusion.
- Each helper writes its full notes to a file and reports in **at most 15 lines**: what it did, the check results, the costs, its guesses, and anything blocking.
- **Name the repo with every PR or issue number**, for example `web-app #8` or `my-org/report-builder#44`, never a bare `#8` or "PR #8". Several repos are open at once and their numbers overlap. This applies to the coordinator's replies, helper reports, status boards, AFK log lines, handovers and the `result:` line. A bare `#n` is fine only inside a GitHub comment on the same repo, where GitHub links it.
- When the coordinator's context gets heavy, write a handover (below) and tell the user to start a new conversation from it.

## Helper briefs
A helper starts with no memory of the conversation, so every brief is self-contained:
- the goal and what counts as done;
- the files to read;
- the checks to run;
- where to write its notes;
- the reply format;
- the standing rules for the project.

**Launch from the repo the helper will change.** A helper's isolated worktree is made in the git repo of the coordinator's *current working directory*. A parent folder that holds several repos but isn't one itself fails with "Cannot create agent worktree: not in a git repository". No Agent parameter or frontmatter field sets another directory. So:
- Before each launch of a worktree helper (`deep-helper`, `builder-helper`, `test-writer`, `routine-helper`), `cd` into the main clone of the one repo it will change, then launch.
- One repo per helper. Split a package that spans repos.
- Launches go one after another (cd, launch, cd, launch), but the helpers still run in parallel.
- Before resuming a helper with SendMessage, `cd` back into its repo, because a resumed helper follows the coordinator's cwd.
- The worktree starts from the clone's HEAD, which may be a feature branch. The brief names the base to branch from inside the worktree (for example `git switch -c <branch> origin/main`).
- If the repo isn't cloned, clone it under the parent folder first.
- `lookup` has no isolation and can launch from anywhere.
- Don't enter a worktree in the coordinator while helpers work.

## Parallel work
- Run helpers in parallel only when they touch different files.
- Only one helper at a time builds, ships, copies or commits on a shared machine or repo. The coordinator queues these.

## Records
- **The repo is the source of truth.** Keep in it:
  - `docs/status.md`: every package, its owner, its state and links to its notes;
  - `docs/notes/<package>.md`: the helpers' full notes;
  - the interfaces and an architecture overview.
- **Docs are updated in the same commit as the code they describe.** Each package ends with a commit saying what changed and why. Set up Git first if the project doesn't have it, with generated output kept out.
- **Shared project docs outside the repo hold only what a fresh conversation must find:** the current handover, the workflow and a short decisions log. Never keep two copies of the same document in two places.

## Review points
- Mark in the plan where the user must approve before expensive work starts.
- When one is ready, publish the pictures or charts where the user can see them, and send a push notification if the session has the tool.
- While waiting, carry on with work that doesn't depend on the answer.
- Ask the user only at review points, or for a decision that can't be undone and could reasonably go either way. Otherwise make the best guess and list it.

## Review before merge
- Every PR gets the review the "Review" setting names (`/code-review` by default) before anyone merges it, and its findings are fixed or answered first.
- Helpers never merge. The coordinator merges only when the "Merging" setting says Claude may; otherwise it reports the PR as ready and the user merges.

## Quality
- **Test first for rules; pictures for looks.** Write the test before the code for anything with rules. Judge looks and feel by renders and at review points. For rule-bound packages (business rules, date windows, SQL logic), `test-writer` writes the tests first, then the implementing helper (`deep-helper` for rule-bound SQL, `builder-helper` otherwise) checks out that branch and makes them pass, so a misread rule can't land in both. Both briefs must name the branch, and the test-writer brief must fix the interface (function signature, or view name and columns).
- Test randomness by its statistics over many seeded samples, within tolerances, with fixed seeds so tests never fail at random.
- **Cost budget per package.** Set it before the package starts and measure it at the end. Report any overrun with options instead of shipping it silently.

## When a machine is offline
If the user's computer can't be reached (asleep, offline), don't stop and don't keep retrying. Carry on with work that doesn't need it, queue the machine steps on the status board, and do them when it's back.

## The handover (when context runs out, or at the end)
Write it in the same style as the brief the conversation started from:
- what was done and what's next;
- the decisions made, with the user's own words where they matter;
- the guesses still to confirm;
- the files to read first.

Save it where a fresh conversation will find it, and tell the user the exact sentence to start with, for example "Read `<path>` and follow it."

## First steps
1. Read the project's existing docs and handovers, and the settings above.
2. Run the tool check.
3. Set up or check the repo, `docs/status.md` and Git.
4. Write the package list with dependencies, review points and cost budgets on the status board.
5. Start the packages that are ready, in parallel where the files don't overlap.
