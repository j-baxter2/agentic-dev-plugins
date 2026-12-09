---
name: afk
description: The user is away from the keyboard. Keep working through the queued work on your own, without waiting for answers, and keep a log for when they return (/atk). Use when the user types /afk or says they are AFK, going away, or going to bed and want work to carry on.
---

# AFK: work on while the user is away

The user has stepped away. Carry on with the work already agreed in this session, and keep it
safe to come back to.

The settings named here in quotes ("Merging", "While away", "Board" and the rest) are in the
`coordinated-build` skill, with their defaults. Read the `## Coordinated build` section of the
project's CLAUDE.md, then one given in session context, then the user's own CLAUDE.md, before
you start.

## Start

1. Note the time and write it to the log (below) as `AFK from <time>`.
2. If "While away" is the default (no merges), turn the no-merge guard on: create the empty
   file `~/.claude/overnight-run.active`. If you can't create it, log a `problem:` line and
   still merge nothing. Never remove the file yourself; the user does that when they are back.
3. Reply in one or two lines: what you'll carry on with, whether the guard is on, and that
   `/atk` gives the summary.
4. If the project has a "Comment watcher", make sure it is running, and re-arm it whenever it
   expires. Comments the user leaves there are their instructions while they are away.

## While away

- **Keep going.** Work through what's queued and what follows from it. Don't stop to ask.
- **Follow the project's own rules exactly** (CLAUDE.md, decision records): reviews before
  merging, what may be merged, what needs the user. Being AFK changes nothing about what's
  allowed. It only changes when questions get asked.
- **Decisions that are the user's:** if a safe, easily reversed default exists, take it, record
  it in the log as a choice made for them, and carry on. If not, park that item, log the
  question with your recommendation, and move to other work.
- **Never** while away: anything irreversible or outward-facing that the project reserves for
  the user (merging where they merge, deploying, sharing, deleting, publishing, changing
  permissions, settings or safety hooks).
- **Launching helpers:** `cd` into the main clone of the one repo each worktree helper will change, before each launch (see the `coordinated-build` skill). A parent folder that isn't a git repo fails.
- **Keep status short.** Background agents and monitors are your wake signals. Don't post
  updates nobody will read. One line per real event is enough.

## When the queue is done

When the agreed work is finished, carry on with Todo items from the "Board". If there is none,
log `queue done, no board` and stop.

**Picking.** Take Todo items in Priority order, then board order, one at a time. Unprioritised
items come after the prioritised ones, in board order. Never take an item that has sub-issues
(an epic): rank its open sub-issues as if they had the epic's Priority instead. Keep going down
the list until the "Board limits" number of items is taken or 30 have been read. Read the
issue, its comments, its links and the relevant decisions first. Skip an item (log
`skipped: <repo> #n, <reason>`, leave it in Todo, try the next) when any of these is true:

- it needs the user's decision or input: an open question to them, a choice between options, a
  new decision record, or content only they can supply;
- it is outward-facing or irreversible: sharing, deploying, production, deleting, permissions,
  settings or safety hooks, or emailing or posting outside the issue tracker;
- it is "Reserved for the user";
- it needs access or data Claude doesn't have, such as a manual step in a data platform or a
  desktop tool;
- it has no clear "done", or is too big for one AFK session. Don't build it: propose a split as
  an issue comment.

**Doing.** Move the item to In Progress and brief a helper of the right type
(deep, builder, test-writer, routine or lookup). Follow the project's rules as usual: tests
first, and the "Review" before merging. Merge only where "Merging" and "While away" both allow
it, and never against the no-merge guard. The "Never while away" list above applies to board
items exactly as to any AFK work.

- Finished and merged: move it to Done and log `done:`.
- Finished, but the user merges (or the guard blocks the merge): leave it In Progress with the
  PR linked, and log `merge: <repo> #PR ready, green, reviewed`.
- Blocked midway: move it to Waiting, comment on the issue with the question and your
  recommendation (with the "Comment footer", if one is set), log `waiting:`, then go to the
  next item.

**Limits.** Stay within the "Board limits" (by default 3 board items and about 4 helper-hours
per AFK session). One builder at a time per repo. If the `deep-helper` model's allowance runs
low, don't stop: switch to `builder-helper` at high effort, log
`choice: deep model low -> builder`, and carry on within the same limits. For any other reason
to stop, log `stopped: <why>`.

## The log

Append to `~/.local/state/afk/<project>.md`, where `<project>` is the working directory's
basename (create the folder if needed). One line per event, newest last:

- `started:` a package handed to a helper, as `started: <package> as <helper-type>`
- `done:` what finished, with PR or issue links
- `merged:` what was merged, and after which review
- `choice:` a decision made for the user, and why it's safe to undo
- `merge:` a finished PR for the user to merge, as `merge: <repo> #PR ready, green, reviewed`
- `waiting:` a question for the user, with your recommended answer
- `skipped:` a board item passed over, with the reason
- `stopped:` why board pickup ended
- `problem:` anything that went wrong, and what you did about it

`/atk` reads this log.
