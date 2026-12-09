---
name: coordinate
description: Start a session as the coordinator. Take the coordinated-build role, gather where every project stands (AFK log, status and handovers, open PRs and CI, issues waiting on the user), check memory, re-arm the comment watcher if the project has one, then report and ask what needs the user. Use when the user types /coordinate, or starts a fresh coordinator session, optionally with a project or focus.
argument-hint: "[project or focus]"
---

# Coordinate: start a coordinator session

The user has started a fresh session, usually in the folder that holds their repos, and wants
it to pick up where things were. If they gave a project or focus (`$ARGUMENTS`), gather and
report on that first, and on the rest in one line each.

## 1. Take the coordinator role

Follow the `coordinated-build` skill, and read its settings (the `## Coordinated build` section
of the project's CLAUDE.md, then one given in session context, then the user's own CLAUDE.md;
defaults where nothing is written). In short:

- Hand packages to helpers with the Agent tool, using this plugin's helper types, which set the
  model and effort per role:
  - `deep-helper`: long, judgement-heavy work;
  - `builder-helper`: features with tests, fixes after review; also the fallback when the
    `deep-helper` model's limit is reached (at high effort);
  - `test-writer`: failing tests first for rule-bound packages, from the brief and the rule only
    (at high effort), before `builder-helper` implements on the same branch;
  - `routine-helper`: copies, bumps, CI steps, docs-only edits;
  - `lookup`: quick read-only searches and status checks.
- Before each worktree helper launch, `cd` into the main clone of the one repo it will change. A parent folder that isn't a git repo fails (see "Launch from the repo the helper will change" in the `coordinated-build` skill).
- Helpers report in at most 15 lines. Don't read big files yourself.
- Run the "Review" (`/code-review` by default) before anything is merged, and merge only where
  "Merging" and the project's rules allow.
- Ask the user only at review points, or for a decision that can't be undone and could
  reasonably go either way; otherwise make the best guess and list it.

## 2. Gather where things are (read-only)

Use `lookup` helpers in parallel, or short commands of your own. Summarise; never paste whole
files into the conversation.

- **Pull first, before reading anything.** For each project repo (the working directory
  itself if it is a git repo, and each git repo directly under it), run `git fetch` and then `git pull --ff-only`, but only when the main checkout is
  on its default branch and has a clean working tree. Never stash, reset, rebase or switch
  branch. If a repo is dirty, on another branch, or can't fast-forward, leave it alone and list
  it in the report as "not updated: <reason>". The pull uses the repo's own git credentials;
  never `gh auth switch`.
- **AFK log:** `~/.local/state/afk/<basename>.md` for the working directory. The log is per
  machine. If there is none, say so and rely on each repo's `docs/handover.md` and status files,
  which are the cross-machine record. Otherwise read it from the last `AFK from` or `ATK at`
  line, whichever is later (the whole log if there is neither), the same rule as `atk`. Note the
  `waiting:` lines and any `problem:` still open.
- **No-merge guard:** if `~/.claude/overnight-run.active` exists, the guard from an earlier
  `/afk` is still on. Say so in the report with the command that turns it off
  (`rm ~/.claude/overnight-run.active`). Don't remove it yourself.
- **Setup check:** if a setup-check script is installed (for example by a private plugin, such
  as a `doctor.sh` the session context names), run it in full mode; it only reads. Report its
  result in one line: "setup ok", or its problems with their fix commands.
- **Each project repo** (the same set as the pull step):
  - `docs/status.md`, and `docs/handover.md` or the newest handover;
  - its CLAUDE.md: what "done" means, who may merge what, and any `## Coordinated build`
    settings;
  - uncommitted work or unpushed branches worth a mention.
- **Open PRs and issues, across every logged-in gh account.** Do this step yourself, not through
  `lookup`. `gh auth status` lists the accounts. Query each one without changing state, with the
  token set for that one command and never printed, for example
  `GH_TOKEN=$(gh auth token --user X) gh search prs --author X --state open` and
  `GH_TOKEN=$(gh auth token --user X) gh search issues --owner X --label waiting-on-user --state open`
  (use the "Waiting label" setting). Never run `gh auth switch`. Note each PR's CI state and
  whether it waits on review or on the user.

Skip repos with nothing open and nothing changed recently. Keep each project to a line or two.

## 3. Check memory

Read the memory index and the notes on standing authorities (what Claude may merge, scopes,
workflow rules). Use them exactly as written: memory is never permission beyond what it says.
Point out any that look stale, for example a rule that names a repo, branch or date that no
longer fits, or one that the repo's own CLAUDE.md or decisions now contradict. Don't change
memory without the user.

## 4. Re-arm the comment watcher, if the project has one

Some projects watch issue comments for the user's instructions (the "Comment watcher"
setting), for example with a watcher skill or a scheduled check. If there is none, skip this
step without comment. If one is configured, tell whether it is already running: check this
session's own monitors and tasks, and the `/schedule` list for cloud ones. Start it only if
there is none running. If you can't tell, ask the user rather than start a second one.

## 5. Reply

Three short sections, in this order:

- **Where things are:** one or two lines per project: state, open PRs and CI, what's next.
- **Needs you:** each decision with your recommended answer first. Then ask them one at a time
  with the question tool, if there is one. Never leave a decision buried in the summary.
- **What I'll do next:** the packages you'll start now, and which helper type each gets.

Name the repo with every PR or issue number (`web-app #8`, never a bare `#8`).

After asking the `waiting:` questions, append `ATK at <time>` to the AFK log, as `atk` does.

Then start only packages already agreed: on the status board, queued, or in the AFK log as
queued. Wait for the user's answers before starting anything that depends on a `Needs you`
question. Log `started: <package> as <helper-type>` for each package started.
