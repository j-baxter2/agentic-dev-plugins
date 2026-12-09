---
name: atk
description: The user is back at the keyboard after /afk. Summarise what happened while they were away from the AFK log, then ask the decisions that waited for them. Use when the user types /atk or says they are back.
---

# ATK: the user is back

1. Read `~/.local/state/afk/<project>.md` (`<project>` is the working directory's basename)
   from the last `AFK from` or `ATK at` line, whichever is later (the whole log if there is
   neither), the same rule as `/coordinate`. If there's no log, summarise from the conversation
   instead.
2. Reply with a short summary, in this order:
   - **Done:** what finished, with PR and issue links.
   - **Picked up from the board:** each item, its state now, and its PR. List the `merge:` lines here too, each with a one-line
     merge command (`gh pr merge <n> --squash` in the right repo). They are not questions.
   - **Choices made for you:** each one, and how to undo it.
   - **Problems:** anything that went wrong and its state now.
   - **Still running:** background work and what it's waiting on.
   - **Skipped:** the `skipped:` lines, briefly, so the user sees what needs them or needs splitting.
   - **Helpers used:** a count of the `started:` lines by helper type, one line.
   - **No-merge guard:** if `~/.claude/overnight-run.active` exists, say that it is still on
     and give the command that turns it off (`rm ~/.claude/overnight-run.active`). Don't remove
     it yourself.
3. Then ask each `waiting:` question (not the `merge:` lines) separately, with the recommended answer first (use the
   question tool if there is one). Never leave a decision buried in the summary.
4. Append `ATK at <time>` to the log.

Keep it plain and short. The user reads this first, so lead with what needs them.
