---
name: "python-standards"
description: "Python standards on top of Trail of Bits' modern-python: uv workspaces, import-linter layers, Hypothesis, per-package versions and changelogs, versioned contracts. Use for Python projects that follow these standards."
---

# Python standards

**Base: Trail of Bits' `modern-python` skill** (uv, ruff, ty, pytest, prek, src layout,
security tooling). Follow it first; it is installed from its own source and stays the one
copy of those rules. In Claude Code:

```
/plugin marketplace add trailofbits/skills
/plugin install modern-python@trailofbits
```

If it is not available in this session, say so and follow its published guidance at
https://github.com/trailofbits/skills (under `plugins/modern-python`) rather than guessing.

This skill holds **only the additions** below. It overrides nothing in modern-python. If
the two ever conflict, stop and tell the user rather than picking one.

Project-specific choices (for example a package namespace) live in that project's own
decision record, not here.

## 1. uv workspaces for several packages in one repo

- One folder per package, each with its own `pyproject.toml` and `src/` layout, tests
  beside it.
- A root `pyproject.toml` declares the workspace (`[tool.uv.workspace] members = [...]`)
  with **one `uv.lock`**, so a single `uv sync` gives the same environment on every
  machine and in CI.
- Packages depend on each other by name (`[tool.uv.sources] <pkg> = { workspace = true }`),
  as if installed from an index, so any one can later move to its own repo unchanged.
- Check uv's workspace docs for current syntax: https://docs.astral.sh/uv/concepts/projects/workspaces/

## 2. Layer rules enforced by import-linter

- Write a contract in `pyproject.toml` (`[tool.importlinter]`) so CI fails when a lower or
  general layer imports from a higher or project-specific one (a shared package reaching
  into a project; production code importing labs, debug or test tools).
- On existing code: first write today's real layers from the imports as they are, then
  tighten.
- Run it in prek and CI next to ruff and ty.

## 3. Property-based tests with Hypothesis

- Where code has rules over a range of inputs (data rules, parsers, generators, maths),
  add Hypothesis tests that check invariants: value ranges, round-trips, determinism from
  a seed, counts preserved.
- Keep hand-picked example tests for known cases; Hypothesis adds to them, not instead.
- Use the `hypothesis` pytest integration; keep `derandomize`/`max_examples` settings in
  a profile for CI if runs get slow.

## 4. A version and changelog per package

- Every package has its own version (Semantic Versioning: https://semver.org/) and a
  `CHANGELOG.md` in the Keep a Changelog format (https://keepachangelog.com/).
- Record each user-visible change under `Unreleased`; move it under a version when
  released, and tag the release.
- Consumers pin the exact version they were built on.

## 5. Versioned contracts wherever two programs exchange data

- Where two programs talk (files, messages, tables, an API), the data follows a
  **versioned schema** kept in one place (e.g. JSON Schema, or a typed model that exports
  one).
- **Contract tests on both sides:** the producer's output validates against the schema;
  the consumer is tested against example data that validates too.
- A breaking change bumps the schema's major version; both sides say which versions they
  accept.
- No boundary, no contract: the rule simply doesn't apply.

## 6. Run Python with UTF-8 on Windows

- On Windows (a locked-down work machine included), Python writes piped or redirected stdout in cp1252
  whatever the shell, Git Bash too, so non-Latin characters raise `UnicodeEncodeError`.
- `-I` (the rule for scripts that read files Claude didn't write) ignores every `PYTHON*`
  environment variable, so `PYTHONIOENCODING` does nothing under it.
- Run `python -I -X utf8 script.py`, or `uv run ... python -I -X utf8`. `-X utf8` still works
  under `-I`.

## Wiring in a repo

Add one line to the repo's `CLAUDE.md`:

```
Python: follow the modern-python and python-standards skills.
```

Record any deliberate exception in the repo's decision record, with the reason.
