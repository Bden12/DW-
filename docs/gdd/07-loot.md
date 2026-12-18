# 07 · Loot

## What drops
- **Aether shards** always drop.
- **Gold** from most enemies.
- **Items** (a chance per enemy): weapons, armor cores, boards, chips, disks, relics (rare), boss materials (bosses and Elite+ only). Chips drop 15% more often than the base weight (`Tuning.CHIP_DROP_MULT`). **Glass** chips and glass perks (a big upside, extra damage taken; GDD 06) drop only from Hard up (`Tuning.GLASS_CHIP_CHANCE`, `GLASS_PERK_CHANCE`, one entry per mode).

## Item rarity
Rarity sits **on top of** grade. A Beta Longblade can be Common or Legendary. Rarity controls chip slots, bonus affixes and stat rolls.

| Rarity | Color | Base weight | Chip slots | Bonus affixes | Stat roll |
|---|---|---|---|---|---|
| Common | White | 70 | 0–1 | 0 | 90–100% |
| Rare | Blue | 22 | 1–2 | 1 | 95–105% |
| Epic | Purple | 6.5 | 2–3 | 2 | 100–110% |
| Legendary | Orange | 1.4 | 3–4 | 3 | 105–115% |
| Mythic | Red | 0.1 | 4–5 | 3 + 1 unique | 110–120% |

- **Mythic does not drop on Normal.** It is enabled from Hard upward.
- **Affix pool** (examples): +STR / DEF / SPI / WIS / SPD, +element resistance, +crit, +tech gain %, +shard pickup %, +damage vs. variants.

## Grade of a drop
A drop's grade comes from the enemy level and the mode:
```
grade_index = clamp( floor(enemy_level / 12) + mode_bonus, 0, 6 )   # 0 = Alpha … 6 = Omega
mode_bonus  = Normal 0, Hard +1, Very Hard +2, Overload +2
```
With a 15% chance, the grade is one step lower (so gear you can already use still drops).

## Drop chances (per enemy kill, Normal mode)
Step 195: every mode keeps **75%** of these (`Tuning.DROP_VOLUME`, one entry per mode): the item chance is multiplied; a table that always drops rolls 75% as many items, rounded at random, never fewer than one. Rarity weights are unchanged. Leech chips are a third as common among plain chip drops (`Tuning.CHIP_FAMILY_WEIGHT`), and Leech is gone from the passive, element and ascendancy trees (those nodes now raise a barrier of the same size).

| Enemy rank | Item chance | Item rolls | Rarity bump |
|---|---|---|---|
| Normal | 12% | 1 | none |
| Rare | 60% | 1 | +1 tier floor (min Rare) |
| Elite | 100% | 2 | min Rare, Epic weight ×3 |
| Super Elite | 100% | 3 | min Epic, Legendary weight ×4 |
| Mini-boss | 100% | 2 + material | min Rare |
| Boss | 100% | 3 + material | min Rare, first clear guaranteed Epic |

## Bad-luck protection
Each item roll that comes out **below Legendary** adds +0.007 to a hidden Legendary weight bonus (per player). It resets when a Legendary or Mythic drops. After about 200 misses, the Legendary weight has roughly doubled (1.4 → 2.8).

## Boss materials
Each boss drops its own material (e.g. "Spire Core" from the Drowned Spire boss), used for Prime upgrades and some evolution requirements. Hard and Very Hard drop a refined version ("Spire Core+").

## Blightseeds
The rare, typed materials used for corruption. They drop only from bosses of level 50 or higher on Hard or harder, and are never guaranteed (6–25%). See [11 · Endgame](11-endgame.md#blightseeds-where-they-come-from).
