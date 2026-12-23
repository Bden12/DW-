# The bestiary (GDD 21 §7, G2): plan, built

**Status: done (steps 457-480).** B1 step 457, B2 step 462, B3 steps 466 (region 2), 472 (region 3), 475 (region 4) and 480 (the Knellborn and the
Lode Warden). The owner took all six recommendations and approved every line. A new kind brings its own three lines (`BestiaryText.LORE`).

Kills per enemy, a model you can turn, and lore that opens as you defeat more. It extends the Compendium's **Enemies** section; it is not a
second book. Facts are from the code on `main` at step 453. Names, counts and sample lines are proposals.

## 1. What is already there

| Part | Today |
|---|---|
| Kills per kind | **Counted and saved already** (`PlayerProgress.kills`, key `Goals.kill_key(kind)`), so old saves arrive with their kills. Never shown on the enemy's page |
| Enemy pages | 57 kinds (41 enemies, 16 bosses and mini-bosses), hidden as "? ? ?" until met; boss phases hidden until beaten |
| Showing a model | The bag's hero column turns the player's creature in its own small 3D view (`MenuScreen._build_hero`). The Compendium hides that column |
| Lore | None. The pages explain how to fight, not what the creature is |
| Elite and Super Elite kills | One total each, not per kind (GDD 11 wants Super Elites per kind) |

## 2. What the player gets
- **On each enemy's page:** "Defeated 14", then three lore lines. A locked one says what opens it: "Defeat 16 more".
- **Confirm on the page opens the viewer:** the creature large on the plate; turn it, zoom, and play its idle, walk and attack.
- **On the section's row:** lore found out of the total, beside the kinds met. "At a glance" gains a Defeated column.
- **On the kill that opens a line:** one short toast. The full text waits in the book, so a fight is never interrupted.
- The title screen's Compendium shows the same pages from the save.

Sample, Gristlehop: **1** "It hops because the ground hurts it. Nobody has found out why." **10** "A pack shares one leap: the first one down
calls the next." **30** "They circle the places where a shard fell, and will not cross them."

## 3. The owner's choices

| # | Choice | Recommended | Other ways |
|---|---|---|---|
| 1 | Kills that open lore | **1 / 10 / 30 for enemies, 1 / 3 / 10 for bosses and mini-bosses** (30 clears for one line is a grind) | 1 / 10 / 30 for all, as GDD 21 has it |
| 2 | Reward | **Lore only.** The ledger already pays shards for 10 of each region 1 kind | Shards at the last line; or a small damage bonus (stacks with the lab study's +10%, so it needs a balance pass) |
| 3 | Where the model shows | **A full view, opened from the page** | A small turning model inside the page: always seen, but it takes width from the tables |
| 4 | When the model can be viewed | **Enemies once met, bosses once beaten** | Everything once met; or silhouettes for unmet kinds, which gives away what is coming |
| 5 | Super Elites | **Count them per kind from now on, and show the number.** Old Super Elite kills can't be split by kind | Leave out; or add GDD 11's rewards per kind later |
| 6 | Who writes the lore | **I draft all 171 lines (57 × 3), a region at a time, and you approve each batch** | Region 1 first and the rest later, with those pages saying nothing about lore until then |

Kills in every mode count, the Long Wager included, as they do now. Summoned adds count too: they pay nothing, so with choice 2 as recommended
there is nothing to farm.

## 4. Steps

| Row | What | Main files | Skill | Check |
|---|---|---|---|---|
| B1 | Kill counts, lore lines and locks on the pages, the toast, Super Elites per kind; region 1's lore | `compendium_pages.gd`, new `bestiary_text.gd`, `records.gd`, `test_arena.gd` | `ui-feature` | unit, quick bot, one render |
| B2 | The model viewer | new `bestiary_view.gd`, `compendium_pages.gd`, `menu_screen.gd` | `ui-feature`, `menu-fit` | unit, renders of the smallest kind and the largest boss |
| B3 | Lore for regions 2 to 4 and the Knellborn, then GDD 11, 16 and 21 and the roadmap | `bestiary_text.gd`, docs | `docs-sync` | unit |

B1 is useful alone. B2 doesn't need B1. No new save field is needed: the counts live in `kills`.

## 5. Risks
- **Bosses in the viewer.** Some boss scripts may add parts or scale on top of the base model. B2 starts by opening all 57 and listing any that look wrong.
- **Size.** Kinds run from knee-high to arena-sized, so the view must frame each by its bounds. One model is loaded at a time.
- **Lore against the story.** The lines must agree with the falling star (`PLAN-first-ten.md`) and the broken bell (`PLAN-knellborn.md`).
- **Shared file.** `test_arena.gd` is busy in other sessions; B1 touches only the kill handler.
