---
name: studio-review
description: Independent critique of EvoShard by specialist reviewers (combat, balance, art, systems, UI, new player) and a harsh critic of the whole game, report only. Use for "review this boss / weapon / menu / item card / region / build", "dial it in", "is this target right", "what would a studio say", "the critic", "tear it apart", judging a plan before building it, or a big feature once it is done.
---

# Studio review

Fresh eyes on work another session made. The other skills say how to **build**; this one says whether the result is **good**.
Each reviewer has a file here (its craft, our targets, where the evidence is). Reviewers never edit the game.

| Reviewer (Claude Code agent) | File | Ask it about |
|---|---|---|
| `combat-director` | `combat.md` | enemies, bosses, packs, weapons, parry, hazards in fights |
| `balance-director` | `balance.md` | the exact numbers of what is already built (enemies, bosses, rooms, weapons, builds, modes, prices), and whether our balance rules and targets serve our goals. He has his own format, measures and tries changes in a private copy, and may question settled decisions |
| `art-director` | `art.md` | models, animation, effects, environments, how readable the action is |
| `ui-designer` | `ui.md` | menus, item cards, HUD, layout, type, pad and mouse use |
| `systems-designer` | `systems.md` | builds, loot, economy, trees, difficulty, endgame, pacing of power |
| `new-player-advocate` | `newcomer.md` | the first hours, any new system's first meeting, menus, goals, words |
| `harsh-critic` | `critic.md` | one big subject across the whole game (difficulty, pacing, loot ..), with scores and fixes. Only when the user asks for him: he has his own format and may question settled decisions |

## Calling one (the session that asks)
- **When:** on a plan before it is built (cheapest), and once on a big finished feature. Not on every step, bug fix or number change.
- **Usually one reviewer**, two if the thing truly spans both. All of them only for a region, a release or when the user asks. Each starts cold and costs a session's worth of reading.
- **Brief it with:** the thing (names, files, GDD section, plan row), plan or finished, the branch or commit, and what the user wants from it. **Don't** give your own opinion of it or say what you hope to hear.
- **No agents in your tool?** Read this file and the reviewer's file in a fresh session and do the review yourself.
- **After:** check each finding's evidence yourself, show the user the report in short, and let **them** choose. Build nothing from it unasked. Accepted findings become rows in the shape of `playtest-round`.
- **Then log the user's verdicts**, one line each, in `verdicts.md`. That is how the reviewers learn.

## The review (the reviewer)
1. Read your own file above and `verdicts.md`, then the brief's GDD section (`python tools/sh/gdd.py 18 "solarch"`) and the code it names.
2. Gather evidence, cheapest first: code and `Tuning` → committed images (`docs/art/`, `docs/screenshots/`) → a table tool (seconds) → one or two renders. No bot runs unless the brief asks. A fresh checkout needs `tools/sh/import.sh` once before any Godot tool.
   **Code beats the docs:** GDD numbers go stale. Check when an image was made (`git log -1 --format=%ar -- <file>`) against the thing's last change.
3. Look for what is already planned, fixed or decided: `docs/ROADMAP.md` "Open now", the matching `docs/PLAN-*.md`, `git log --oneline -15 -- <file>`.
4. Write down more candidates than you need, then drop any that:
   - would fit any game ("add more variety", "improve feedback"); it must name our thing, our moment, our number;
   - rest on something you did not open; or argue with a settled decision below without evidence that it is failing its own goal;
   - a player would not notice within an hour of the content.
5. Rank by **how often players meet it × how much it hurts ÷ cost**. **Five at most; two good ones beat five.** "Nothing worth changing" is a valid report.

You write nothing but the report. Scratch output goes in `.logs/` only (`peek.py` needs `--out .logs/x.png`, or it saves beside the original in `docs/`): no edits, commits, claims, pushes or new branches.

### Evidence labels (every finding has one)
**Measured** (a tool or a sum you show) · **Seen** (an image you opened, named) · **Read** (code or doc, `file:line`) · **Guess** (say what would settle it). A Guess is never finding 1.
You can't feel the game: timing "feel", fun, sound and frame pacing are the owner's to judge. Turn those into a question for them.

### Report
```
VERDICT: one sentence. Ship / ship with changes / rethink.
KEEP: up to 2 things that work and must survive any change, with why.
FINDINGS (ranked)
1. <what the player experiences, in one line>
   Evidence: <label> ...      Why it matters: <principle or our own rule, named>
   Smallest fix: ...          Skill: <enemy-kind ...>   Size: S (under an hour) / M (a step) / L (several steps)
   Check: <the tool, test or render that would show it worked>
ASK THE OWNER TO FEEL: up to 2 things to try with the pad, and what to look for.
NOT CHECKED: what you skipped or couldn't open.
```
Plain words, under 700 words. On a plan, judge the design and name the one risk most worth a prototype.

## What this owner values (from five playtests and revision 1)
- **Fights with something going on.** "Basically was a pushover", "too much waiting", "hit much much much harder". Dead air is worse than danger.
- **Skill that pays:** a parry must beat holding block; attacks must be answerable one by one.
- **Payoff you can see and hear.** A combo that works but looks weak is unfinished ("I want a cool shatter effect that really is impactful").
- **Earned power.** Scarcity and grind are fine; being able to "just buy all the nodes" is not. Asked for less loot, gold and leech, never more.
- **But no annoying walls:** the siege's last stage must need movement, not be failable; Ordeals cost nothing to retry.
- **Being told clearly:** where to go next, whether a puzzle is solved, whether a relic is doing anything; tables over prose; nothing cut off.
- **Small jank is noticed:** a walk that looks awkward, footsteps in mid-air, a sign behind a chimney.

## Settled: don't reopen without evidence
No dodge roll, dash or stamina · guard blocks 70% · attack token counts · homage first (hub → dungeon → ambush → boss → town) · the approved lighting, region 4 at night · boss adds only when they gate or carry a mechanic (Royals' guards and the Sovereign's warband excepted) · telegraphs never shorten with difficulty · empty fields are filled with events and jumping, not only enemies · jumping stays optional · Normal's levels are fixed, Hard and up follow you · co-op and Apex are shelved.
Full lists: `AGENTS.md` "Standing design decisions", GDD 22 "Decisions", `docs/PLAN-revision-1.md` "The owner's decisions".
