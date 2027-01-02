# 07 · Loot

## What drops
- **Aether shards** always drop.
- **Gold** from most enemies.
- **Items** (a chance per enemy): weapons, armor cores, boards, chips, disks, relics (rare), boss materials (bosses and Elite+ only). Chips drop 15% more often than the base weight (`Tuning.CHIP_DROP_MULT`). **Glass** chips and glass perks (a big upside, extra damage taken; GDD 06) drop only from Hard up (`Tuning.GLASS_CHIP_CHANCE`, `GLASS_PERK_CHANCE`, one entry per mode).
- **Armor families** (step 510): six from the start, six more after the first Spire Leviathan clear. From then on a region's armor drops lean 3 to 1 to its own two families (GDD 06 "Where the later families come from").

## Item rarity
Rarity sits **on top of** grade. A Beta Longblade can be Common or Legendary. Rarity controls chip slots, bonus affixes and stat rolls.

| Rarity | Color | Base weight | Chip slots | Bonus affixes | Stat roll |
|---|---|---|---|---|---|
| Common | White | 70 | 0–1 | 0 | 85–105% |
| Rare | Blue | 22 | 1–2 | 1 | 88–112% |
| Epic | Purple | 6.5 | 2–3 | 2 | 92–118% |
| Legendary | Orange | 1.4 | 3–4 | 3 | 96–124% |
| Mythic | Red | 0.1 | 4–5 | 3 + 1 unique | 100–130% |

- **Mythic does not drop on Normal.** It is enabled from Hard upward. (The gear shops' gamble can give one on any mode, 1 in 1,000: [06](06-equipment-items.md) Shops, step 731.) Its **unique** (step 405) is one of GDD 11's implicits at half strength (`GearItem.unique`).
- **Rolls (step 204, grind pass):** about 2.5x the old spread with the same middle, so a great roll of a grade is worth
  farming and a great Common can beat a poor Rare. Bonus affixes roll 70–130% of their size (was 80–120%). The item shows
  `Roll 112% (92–118%, top roll)` (top 10% of its range, `Tuning.TOP_ROLL`); old saves keep their rolls.
- **Special sockets (step 515):** above Epsilon, 20% of Zeta and 35% of Omega gear drops with one socket that strengthens its chip ([06](06-equipment-items.md) Chips).
- **Affix pool** (examples): +STR / DEF / SPI / WIS / SPD, +element resistance, +crit, +tech gain %, +shard pickup %, +damage vs. variants.

## Grade of a drop
A drop's grade comes from the enemy level and the mode:
```
grade_index = clamp( floor(enemy_level / 12) + mode_bonus, 0, mode_top )   # 0 = Alpha … 6 = Omega
mode_bonus  = Normal 0, Hard +1, Very Hard +2, Nightmare +3 (Overload: Nightmare's)
mode_top    = Normal Gamma, Hard Delta, Very Hard Epsilon, Nightmare Zeta
```
Step 276: each mode has a best grade (`Tuning.MODE_TOP_GRADE`). On Nightmare a drop worth Omega becomes one 5% of the time (`OMEGA_CHANCE`), the only place Omega drops; Overload raises that by 0.5% a level, to 20% at most ([10](10-difficulty.md)).
With a 15% chance, the grade is one step lower (so gear you can already use still drops).

## Drop chances (per enemy kill, Normal mode)
Step 195: every mode keeps **75%** of these (`Tuning.DROP_VOLUME`, one entry per mode): the item chance is multiplied; a table that always drops rolls 75% as many items, rounded at random, never fewer than one. Rarity weights are unchanged. Leech chips are a third as common among plain chip drops (`Tuning.CHIP_FAMILY_WEIGHT`), and Leech is gone from the passive, element and ascendancy trees (those nodes now raise a barrier of the same size).

**Step 203 (grind pass): rarity is scarce again.** Before it a Hard clear dropped about 35 gear pieces, only ~2 Common and
~12 Epic: Elites rolled twice with a Rare floor and Epic ×3, and there are ~10 a Hard run. Now only Super Elites, bosses
keep a floor; the rest weight Rare and Epic up instead (`Tuning.DROP_TABLE`; the Compendium lists it).
Target per Hard clear: about 3–4 Epic gear, a Legendary every second clear (pity on top). Measured (3 `--full` runs) with hidden
chests still at min Rare: Hard 9 Common, 17 Rare, 6 Epic gear (was 2 / 20 / 12); hidden chests gave half the Epics (~4 a run, 12
rolls), so they lost the floor (Rare ×3, Epic ×3). **Final (3 more runs, with step 204):** Hard median 17 Common, 12 Rare,
2 Epic, 1 Legendary gear; Normal 10 / 10 / 1 / 0 (was 12 Epic a Hard clear, 6 a Normal one). 2 Epic is the low edge of the
3–4 target (the per-source tally gives ~2.75 a run; medians of 3 runs are noisy). Hard and boss times and the skilled share of
HP lost per room are about unchanged (the bot fights with the slice's fixed Prime Longblade; its Hard HP fell from 592 to
522–568 with less rare armor). **Open, cause unknown:** 2 of 6 Hard runs timed out (baseline 0 of 3): one stuck in Ambush A
(3,360% HP taken there), one after the boss; one came right after a "previously freed instance" script error.
`LootRoller.tally` counts every roll by mode, source and rarity; `balance_report.py` prints it.

| Source | Item chance | Item rolls | Rarity |
|---|---|---|---|
| Normal | 12% | 1 | base weights |
| Rare | 60% | 1 | Rare weight ×3 |
| Elite | 100% | 1 | Rare ×3, Epic ×2 |
| Super Elite | 100% | 2 | min Rare, Epic ×2, Legendary ×2 |
| Mini-boss | 100% | 2 + material | Rare ×3, Epic ×2 |
| Boss | 100% | 3 + material | min Rare, first clear guaranteed Epic |
| Chest | 100% | 2 | Rare ×2 |
| Hidden chest | 100% | 3 | Rare ×3, Epic ×3 |
| A won event (step 720) | 100% | 1, always gear | min Rare (an Epic about 1 in 6; a harder event 1 in 3) |
| A chest standing in a field (step 720) | 100% | 1 | Rare ×3 |
| The gate chest (step 722, Saltmere) | 100% | 1, always gear | by its lamps: min Rare · Epic more often than not · min Epic, kind picked |

What pays what, and why: GDD 09 "What an event pays".

The Lantern Deep also gives its own gear, beside these rolls and nowhere else: GDD 20 "Deep gear" (step 676).

**Boss Mythics (step 735, `BossMythics`, `Tuning.BOSS_MYTHIC_DROP`):** beside a boss's relics, seeds and loot, one kill drops a piece of its own gear (GDD 06) at **3 / 5 / 8%** on Hard / Very Hard / Nightmare and Overload, ×1.5 with its part broken, **+1% for each miss** on that boss. Normal never; a Fault's Warden at half of all that; mini-bosses, the Wager and kills that pay nothing don't roll.
None twice until all of that boss's are found, except the one you **marked** on its Compendium page, which is 5× as likely as each other. Simulated on Hard: the first in 10 kills (one in ten players: 19), the marked one in 16 (38).

## Bad-luck protection
Each item roll that comes out **below Legendary** adds +0.007 to a hidden Legendary weight bonus (per player). It resets when a Legendary or Mythic drops. After about 200 misses, the Legendary weight has roughly doubled (1.4 → 2.8).

## Boss materials
**Boss uniques (step 206):** besides materials, each boss can drop its own unique relics; see GDD 06 Relics.

Every main boss drops the same material, a **Prime Heart**, used for Prime upgrades and Imprints (step 706; a core of its own for each boss before).
**At most one a kill (step 727, the owner: "a bit more rare"):** the first kill of each of the seven on a save always pays one; every later kill only with its part broken (`Materials.heart_due`, `HEART_PARTS`), and the kill's message says so when it pays none.
Fault Wardens follow the same rule. The part's extra loot roll is unchanged.

## Blightseeds
The rare, typed materials used for corruption. They drop only from bosses of level 50 or higher on Hard or harder, and are never guaranteed (6–25%). See [11 · Endgame](11-endgame.md#blightseeds-where-they-come-from).
