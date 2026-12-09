---
name: "build-on-established"
description: "Before building a component, tool, script, page, format or process, look for an established, maintained option (library, design system, standard, template) and use it instead of hand-rolling."
---

# Build on established

Use what many people already maintain before writing our own. A maintained library,
design system, standard or template brings tested behaviour, conventions and docs for
free; a hand-rolled one is ours to test and fix for ever.

Examples of the kind of thing to reach for: a design system such as `nhsuk-frontend` or
`meta/astryx` instead of bespoke CSS; iCalendar repeat rules (RFC 5545, e.g. via
`python-dateutil`) instead of our own date arithmetic; an established file format or tool
(ChordPro, CSV, JSON Schema) instead of an invented one.

## Before building

1. **Name the need** in one line ("render song sheets to PDF", "work out the 2nd Monday
   of each month").
2. **Search** for an established option: the package registry, the standard for the
   domain, the design system the user or organisation already uses. A few minutes, not a
   survey.
3. **Check** the best one or two against:
   - **maintained:** recent releases, used widely;
   - **free:** licence fits (prefer free and open);
   - **installable here:** works in this environment, without workarounds;
   - **fits:** covers the need without dragging in much more than it saves.
4. **Decide and record** in the project's log or decision record, one line:
   - `Using <thing> for <need>`; or
   - `Hand-rolled <need>: <reason>`, where the reason is one of: nothing suitable exists;
     it can't be installed here; it costs more than it saves.

## While building

- Use the chosen thing as intended: its components, conventions and config, not a
  wrapper that re-implements it.
- Keep hand-rolled code small and easy to replace later.

## Afterwards

- When something was hand-rolled because it couldn't be installed, note what would
  change that, so a later review can swap it in.
