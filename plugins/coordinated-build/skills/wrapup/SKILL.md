---
name: wrapup
description: End a coordinator session cleanly. Finish or stop the helpers still running, get GitHub up to date with local work (push what belongs there, list what doesn't), then remove the worktrees and helper branches that GitHub already holds. Use when the user types /wrapup or asks to wrap up, tidy up, or clean up worktrees at the end of a session.
---

# Wrapup: close the session cleanly

Run from the parent folder that holds the repos, or from one repo. Nothing here deletes work
that exists only on this machine.

## 1. Helpers

List the background helpers and monitors still running in this session.

- A helper that has nearly finished: wait for its report.
- Otherwise: ask it with SendMessage to commit and push what it has to its branch, then stop
  it. Never stop a helper with uncommitted work that matters.
- Log `done:` or `stopped:` for each in the AFK log, if there is one.

## 2. Survey

Run the script in this skill's folder, without `--apply`:

```
bash <skill folder>/wrapup.sh --own-pid $PPID <parent folder>
```

`--own-pid` lets it treat worktrees locked by this session's finished helpers as free. It
fetches every repo and lists: uncommitted changes, branches ahead of their upstream or on no
remote, worktrees it can remove, and ones it keeps (with the reason).

## 3. Get GitHub up to date

For each item the survey lists:

- **Branch ahead of its upstream, in a repo you worked in this session:** push it (plain
  `git push`; never force). If the push needs a different account, set the token for that one
  command (`GH_TOKEN=$(gh auth token --user X)`); never `gh auth switch`.
- **Branch with commits on no remote:** read what the commits contain first. Push it as a new
  branch only if it is your own work from this session and holds no secrets, personal data or
  anything else the project's rules keep out of the repo. Otherwise leave it and list it for
  the user.
- **Uncommitted changes in a helper worktree:** commit and push if they are this session's
  work; if not, leave them and list them.
- **Main checkout dirty, on another branch, or diverged from its remote:** never stash, reset,
  rebase or force. List it for the user with what you found.
- **Open PRs from this session:** make sure each one's description and last comment say where
  it stands, so the next session can find it.

Follow each repo's CLAUDE.md as usual: wrapping up gives no new right to merge, publish or
delete.

## 4. Prune

Run the script again with `--apply`. It removes each worktree that is clean, whose HEAD is on
a remote, and that no other live process has locked, plus each `worktree-agent-*` branch a
remote already contains, and runs `git worktree prune`. Then run it once more without
`--apply` and check that only the items you chose to leave remain.

## 5. Reply

Short, in this order:

- **Pushed:** branch and repo for each.
- **Removed:** the number of worktrees and branches, by repo.
- **Left for you:** each item with its reason and your recommendation, asked as a question
  where it is the user's decision.

Then append `wrapup at <time>` to the AFK log, if there is one.
