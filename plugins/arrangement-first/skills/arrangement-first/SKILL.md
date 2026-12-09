---
name: "arrangement-first"
description: "Plan cheaply in 2D first (maps, charts, timetables, zone plans, seeded distributions) and get them approved before modelling, coding, rendering or recording."
---

# Arrangement first

Choose the arrangement where changing it costs nothing, before building the expensive thing. Use this for world building, layouts, procedural systems, schedules, sound design, and any work where placement and timing can be separated from the assets themselves.

## The idea
- **Separate the arrangement from the content.**
  - The arrangement is what goes where and when.
  - The content is the models, code, textures and sounds.

  For example: define the zones of a map and give each a palette of sounds, with when and where each plays as a function of time, day, weather and so on. That's separate from the sounds themselves.
- **Make the arrangement as cheap 2D views.**
  - Plan maps with a key, coloured by type.
  - Charts over time with labelled axes.
  - Timetables.
  - Zone maps with rules.
- **Get the arrangement approved, then build from it.**

## How
1. **Research first where there's a real reference** (photos, street-level imagery, real data), and record what was found, with locations. Use it as reference only.
2. **Keep the arrangement as data** (JSON, a table or a manifest). The 2D views are drawn from it, and the build reads the same data, so the picture approved is the thing built.
3. **Draw the views** as clear images. Show several samples where there's randomness, for example two years of weather side by side.
4. **Review point:** the user approves or gives feedback. Change the data and redraw; it's cheap.
5. **Build from the approved data,** and check the build matches it, in code where possible (placement checks, counts).

## Statistical distributions
- Anything that varies is drawn from a suitable distribution, not a flat random number or a fixed pattern. For example:
  - amounts: gamma;
  - spells and states that persist: a Markov chain;
  - arrivals: a Poisson process;
  - delays: lognormal;
  - group sizes: negative binomial;
  - times around an event: normal, with a fixed offset per individual;
  - mixes of types: categorical, with frequencies from the research.
- **Fit parameters to real data** where there is some.
- **Seed everything** so results can be repeated and worked out directly. Key the randomness on absolute time or position, not a repeating cycle, when repeats would show.
- **Show the distributions in the 2D views** (histograms beside the maps and charts), so they're reviewed too.

## Foresight
While arranging, record what later systems will need, even if they aren't built yet. For example, tag every light with its room and household so a future NPC system can switch it. A field added now is cheap; changing every placement later is not.
