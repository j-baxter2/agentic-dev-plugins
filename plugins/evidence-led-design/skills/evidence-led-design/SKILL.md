---
name: "evidence-led-design"
description: "Before a big creative or design decision, measure successful reference works (a teardown) and decide from the ranges found, not from invention."
---

# Evidence-led design

Rederive creative decisions by measuring work that succeeded, instead of inventing them.
The output is a **teardown**: references measured, every number sourced, ranges found,
and a stated reason for where our own work sits in each range. Distinctiveness comes
from our own source material and our choices, never from copying.

This is the design version of established practice: benchmarking (Camp, Xerox) and
precedent analysis in architecture and design.

## When to use

- A decision that is expensive to change later and has comparable successful work to
  learn from: a game world's density, a song's structure, a paper's shape, a shop
  site's layout, a pricing range.
- Not for small or easily reversed choices, or when there's nothing comparable to measure.

## How

1. **Question.** One line on the decision being made, and what would count as an answer.
2. **References.** Usually 4 to 6, chosen with the user. Pick them for success and
   relevance, and include at least one that does it differently, so the ranges show real
   choices. Record why each was picked.
3. **Measures.** Decide what to count before counting. Prefer counts and ratios that can
   be compared across references (per area, per minute, per page).
4. **Measure, with sources.** Every number gets its source and a grade:
   - **A:** counted from the work's own data or files (throwaway scripts are fine with the
     user's okay; keep only counts and links, never copied content);
   - **B:** measured by hand from the work (play, footage, the text);
   - **C:** taken from a secondary source (wiki, interview, article);
   - **D:** estimated, with how.
   Keep the measurements as data (a table or CSV), not prose.
5. **Ranges.** For each measure: lowest, highest, middle, across the references.
6. **Agree or differ.**
   - References agree: a **likely rule**. Follow it unless there's a stated reason.
   - References differ: a **choice** with a known trade-off. Name the trade-off.
7. **Where we sit.** For each measure, place our work in or outside the range and give
   the reason (our source material, our constraints, a deliberate difference).
8. **Review point.** The user agrees the teardown before anything is built from it.

Next, lay the chosen numbers out cheaply and get them approved before building (e.g. the
arrangement-first skill, if installed). The teardown's data is what any distributions
there should be fitted to.

## Teardown file

One file per teardown, in this order, so teardowns stay comparable across projects:

```
# Teardown: <topic>
Question:
References:       name, why chosen
Measures:         name, unit, how counted
Data:             link to the table or CSV
Ranges:           measure, low, middle, high
Agree (rules):
Differ (choices): measure, trade-off
Where we sit:     measure, our value, reason
Open:             what still needs measuring
```

## Rules

- No number without a source and grade. An ungraded number is an opinion.
- Measure, don't copy: no assets, text, music or code from the references in our work.
- Early patterns from one or two references are "patterns so far", not rules.
- Say what the measures can't capture (feel, context) instead of over-claiming.
