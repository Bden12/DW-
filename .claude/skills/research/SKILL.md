---
name: research
description: Do web research the user asked for ("research X", "compare with games like...", "look at how other games do it") properly - read the repo first, split the question into one narrow search per subject, use sources that fit the medium (3D game art, not 2D illustration tutorials), open and read the best pages, reject weak results, and finish with a sourced comparison and a recommendation before any building. Use whenever the user says research, compare, survey, look at other games, or "consider all options".
---

# Research

A search is only as good as its query and what you do with the results. Titles and URLs are not
research. Never design from search snippets alone.

## 1. Start from the repo, not the web
- Read the anchors for the thing being changed (the matching skill, GDD page, the one function).
  Note what exists now and what the pipeline can actually do (e.g. weapons: `ModelLibrary.weapon_shape`,
  skill `weapon-family`, Blender via `creature-model`, triangle budgets).
- Write down the question in one line and the **medium**: ShardFall is 3D, scripted Blender,
  low triangle budgets, procedural animation. Sources about 2D drawing or painting rarely apply.

## 2. Split the question
- One subject per search. "Games like A, B, C, D" means one search per game, not one query with all
  names. Add the axis you care about (silhouette, shape language, readability, tiers, animation).
- Plan the list first (subject x axis), then send the searches in the same turn.
- Put medium terms in the query: `3D`, `low poly`, `model`, `kitbash`, `Blender`, `game art breakdown`,
  `GDC talk`, `postmortem`, `art director`. Avoid generic words like "design principles", "tips".
- Use `standard` mode first. Re-run a subject in `extended` mode when results come back thin,
  off-target or tutorial-shaped, and from the start for niche or very recent facts.

## 3. Judge the results before reading
Keep: developer talks and postmortems, art-station breakdowns of shipped assets, wiki pages with
the actual designs, community analysis with images or measurements, official docs.
Drop: generic "how to draw X" tutorials, SEO listicles, skill/prompt indexes, pages that only
match on keywords, anything you cannot tell the author of.
If fewer than two good sources come back for a subject, change the query (narrower, different
words, the specific item name) and search again. Do not move on with junk.

## 4. Read, don't skim
- Open the 2 to 4 best pages per subject (WebFetch, or the `web-fetch` agent for pages you only
  need the answer from) and ask a concrete question of each: what shapes, what rules, why it works.
- Prefer one thing learned per source over a long summary. Note the URL beside each claim.
- Do not claim what a page says unless you opened it.

## 5. Compare, then decide
- Table: subject x axis, one line per cell, with source.
- Pull out the **transferable rules** (e.g. "one dominant silhouette read at 10 m", "tier = added
  parts, not just recolour") and the ones that do not fit our medium or budget, with a reason.
- List the options the pipeline allows and the cost of each (triangles, build time, risk).
- End with a recommendation: what to build, in what order, what to try on one item first.

## 6. Report and stop
- Short summary in chat: sources used (count and which), the rules found, the recommendation.
  Say plainly what you could not find or could not open.
- Write the full comparison to `docs/` (or the matching GDD page) only if the user wants it kept.
- For work that changes models or design, **stop and get approval of the plan** before building,
  unless the user said to go ahead.
- When the user asks for "research" plus "build": the research output is the brief for the build.
  Build one item, check it (small render via `tools/sh/peek.py`), then do the rest.

## Pitfalls seen
- One mega-query naming five games returned generic illustration tutorials and nothing about the
  games. Fix: one search per game, medium terms, then open the pages.
- Starting the web search before reading what the repo already does, so the research answered the
  wrong question. Fix: step 1 first.
