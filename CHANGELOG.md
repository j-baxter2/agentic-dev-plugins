# Changelog

All notable changes to this marketplace and its plugins. The format follows
[Keep a Changelog](https://keepachangelog.com/), and versions follow
[Semantic Versioning](https://semver.org/). Each plugin has its own version in its
`plugin.json`; an entry names the plugin and version it changes.

## [Unreleased]

## [0.1.0] - 2026-12-09

First public release. Every plugin starts at 0.1.0.

### Added

- `arrangement-first` 0.1.0: plan cheaply in 2D and get the plan approved before building.
- `build-on-established` 0.1.0: look for an established, maintained option before
  hand-rolling.
- `evidence-led-design` 0.1.0: measure successful reference works before a big design
  decision.
- `python-standards` 0.1.0: additions to Trail of Bits' `modern-python` (uv workspaces,
  import-linter layers, Hypothesis, a version and changelog per package, versioned contracts,
  UTF-8 on Windows).
- `coordinated-build` 0.1.0:
  - the `coordinated-build` skill: a coordinator hands packages to helpers, with records in the
    repo, review points, review before merge and handovers;
  - five helper agent types with a model and effort each: `deep-helper`, `builder-helper`,
    `test-writer`, `routine-helper` and `lookup`;
  - the `/coordinate`, `/afk`, `/atk` and `/wrapup` skills, and `using-other-agents`;
  - settings read from a `## Coordinated build` section of CLAUDE.md, with defaults: who
    merges, the review, what may merge while away, the board and its limits, the waiting
    label, work reserved for the user, the comment footer and the comment watcher;
  - the no-merge guard, a PreToolUse hook on the Bash and PowerShell tools that blocks merges
    and pushes to main or master while `~/.claude/overnight-run.active` exists.
- `scripts/build-zip.sh`: one zip of the marketplace for machines that can't reach GitHub.
- `scripts/check-no-private.sh`: a leak check run before every commit and every zip build.
