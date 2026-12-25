# 24 · Challenge Runs (step 545)

Title screen > **Challenge Runs**: play from a fresh Cindrel to a finish line, against the clock and under rules you choose.
A run has a **save of its own** (`user://challenge_run.json`); the story save is never opened. Times live in a record book
(`user://challenge_records.json`) that outlives both.

**Status:** built, tested by unit tests and `tools/challenge_check.gd`. The ember's numbers and every burden are first guesses
nobody has played by hand yet. The arena bot, which hurries from room
to room, clears the Spire on it without a knock-out (never under 49 s of 60); the fields and the later regions are untested on it.

## The challenges
| Challenge | Rules | Burden |
|---|---|---|
| **Speedrun** | none; the strict clock | 0 |
| **One Life** | the first knock-out ends the run | 3 |
| **Humble Arms** | no weapon above a tier you pick: Alpha (default), Beta or Gamma | 3 / 2 / 1 |
| **Sworn Arm** | one of the 8 weapon types, and you start with its weapons | 1 |
| **Fickle Arms** | every minute out in the world your weapon turns into another family; all types share your best tech | 2 |
| **Last Ember** | one minute of flame that burns outside camp; kills and blows on bosses feed it; out means knocked out | 3 |
| **Stay Small** | no evolution | 2 |
| **Bare Fur** | no armor core or board | 3 |
| **Glass Shard** | all damage doubled, both ways | 2 |
| **Elite Hunt** | every rolled enemy one rank higher (and its loot) | 3 |
| **Nothing Given** | One Life, no buying, no healing but shrines and camp, no trees | 10 |
| **Custom Run** | any mix of the twelve rules, and the strict clock if you want it | their sum |

**Burden** is the sum of the rules' weights. It ranks nothing and pays nothing by itself, except the second coat below.

**Finish lines:** the Drowned Spire (Leviathan), Blightroot Hollow (Matriarch), the Crucible (Specimen Zero), the whole story
(Zenith Sovereign). Each has 3 splits a region (the gate, the mini-bosses, the boss) and 5 in region 4: 3, 6, 9 or 14 in all.

**Rewards:** two coats, worn in any save: **Cinder** (finish any run) and **Slate** (finish one with a burden of 8 or more).

## The clock
- It starts with your first move, not with the press on the title screen, and stops the frame the last boss falls.
- **Loading never counts**: from the moment a cover takes control away until it gives it back (`ScreenTransition.covering`).
- **Strict** (Speedrun): it runs through menus and pauses, so sorting your bag costs time. Every other challenge stops with the world.
- It reads the computer's clock, not the game's: hitstop and slow motion can't bend a time.
- The result also shows the **real time** (loading and pauses in), knock-outs and **sittings**: a run left and picked up again says so.
- On the HUD: the next split and your best time there; once that has gone by, how far behind you are. A passed split shows
  ahead (−) or behind (+) for 7 s, in words, sign and colour. **BEST SPLIT**: that stretch was never run faster, even in a slower run.
- Two runs race each other only if finish line, rules and clock are the same (`ChallengeRun.key`). A custom run with a named
  challenge's rules shares its times.

## In a run
- You start in camp in the first core and board (no opening, no flyover). Keepers and scouts don't stop you to talk; what they
  would have paid is paid. Tips stay quiet.
- The pause menu's **This run**: rules, splits, Restart run, Give up. A won or lost run's save is gone at once.
- Normal mode, as every new creature. Modes, Overload and Distortion open as they do in the story.

## What the research said
- **Rules that change what you do beat bigger numbers.** Hades' Pact lets you mix conditions and adds up their Heat; the ones
  that change behaviour (a timer per region, talents switched off, new boss moves) sit beside plain damage shares
  ([Pact of Punishment](https://hades.fandom.com/wiki/Pact_of_Punishment)). Hence twelve rules that mix, and one total.
- **Players already invent these.** Level 1, one weapon type, no healing and no-hit runs are the staples
  ([DS3 run ideas](https://www.fandomspot.com/ds3-challenge-run-ideas/), [GamesRadar on an Elden Ring challenge runner](https://gamesradar.com/after-beating-elden-ring-100-times-this-tarnished-is-still-finding-ridiculous-ways-to-play)).
- **Leave loading out, keep menus in.** Runners asked by developers point at a loadless in-game timer, with Celeste's as the
  model, and argue for menu time on the clock ([speedrun.com](https://www.speedrun.com/posts/2l22i)).
- **One colour per meaning, gold for a best stretch** ([how splits are read](https://speedrun.com/pl-PL/metal_arms_glitch_in_the_system/guides/gebfy)). Ours also say it in words (GDD 16).
- **One life belongs in its own save** (Hollow Knight's Steel Soul, [wiki](https://hollowknight.wiki/w/Steel_Soul_Mode)). Steel Soul waits for a first clear; ours is open from the start.

## How it is built
| What | Where |
|---|---|
| Rules, challenges, finish lines, splits (data and words) | `scripts/challenge/challenge_rules.gd` |
| One run: what it allows, its clock, its splits, its save | `scripts/challenge/challenge_run.gd`; on the creature as `PlayerProgress.challenge` (null in the story) |
| The world side: first move, ember, turning weapon, the end | `scripts/challenge/challenge_director.gd`, added by `TestArena._begin_run` |
| The record book | `scripts/challenge/challenge_records.gd` |
| Title pages and the pause page; HUD panel; result | `scripts/ui/challenge_pages.gd`, `challenge_hud.gd`, `challenge_result.gd` |

Splits are read from what the save already counts (`kills`, `quests_done`), so bosses don't report to it.

**A new rule:** a row in `ChallengeRules.ALL`; the question on `ChallengeRun` (`weapon_blocker`, `shop_blocker`, ...), asked at the
one place that thing goes through (`Equipment.blocker`, `Shop.buy`, `PassiveTree.buy_blocker`, `EvolutionService.can_evolve`,
`Combatant.receive`, `VariantRoller.roll`), or a clock of its own in the director; a test in `test_step545.gd`. Rules need no
code to be mixed, so check it against Fickle weapon and Sworn arm.

**Checks:** `$GODOT --headless --path . --script res://tools/challenge_check.gd` plays a run's parts in the real scene (15 s).
`SMOKE_RULES="ember=1"` makes the arena bot play as a Challenge Run. Pictures: `render.sh challenge_check <hud|pause|won|lost> out.png`,
`render.sh screenshot_title <runs|run_setup|run_custom|run_records|run_confirm> out.png`.

## Not built
- Set seeds: loot and rooms are rolled from many places, so two runs can't yet be made the same.
- Online boards. A run code like the Faults' (GDD 11) would be the first step.
- Starting on a harder mode.
