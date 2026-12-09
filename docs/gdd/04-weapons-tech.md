# 04 · Weapons & tech levels

## Structure: Type → Family → Grade
- **Weapon type** decides which **tech** a weapon trains and requires.
- **Family** is a distinct weapon within the type, with its own moveset, speed, reach and stat lean.
- **Grade** is the tier within a family. Higher grades need more tech and hit much harder.

### Weapon types (full game)
| Type | Tech | Feel |
|---|---|---|
| **Slash** | Slash | Fast arcs, medium reach |
| **Pierce** | Pierce | Long thrusts, line reach |
| **Blunt** | Blunt | Axes. Heavy swings that stagger |
| **Crush** | Crush | Hammers and maces. Slow, area impact |
| **Shot** | Shot | Firearms. Ranged, steady |
| **Blast** | Blast | Launchers. Ranged area |
| **Force** | Force | Gauntlets and fists. Close combos |
| *(Cast)* | Cast | Not a weapon. Trains with spells ([05](05-spells.md)) |

The slice shipped **Slash, Blunt and Shot**; step 27 added **Pierce, Crush, Blast and Force**, so all seven weapon types are in, three families each.

### How each type hits
- **Slash, Blunt, Force:** a blow hits everything in an arc in front, out to the weapon's reach.
- **Pierce:** a thrust hits a straight **line** ahead (`line_width`, about 1–1.5 m wide) out to a long reach: further than any blade, but nothing off to the side. A full-circle blow still hits all round.
- **Crush:** the head **lands** `reach × 0.8` ahead and hits everything within its `impact_radius` of that spot as well as the arc (a ring shows where). The Breakers' fists do the same on a small scale.
- **Shot:** rounds hit the first thing they touch (the Rifle's pierce).
- **Blast:** rounds **burst**: on the first thing they touch, or at the end of their range, hitting everything within `blast_radius`. Lobbed shells (the Lobber) arc over everything and land on the soft-aimed target (or at full range). A charged round bursts 25% wider.

### Families
| Type | Family | Moveset notes |
|---|---|---|
| Slash | **Longblade** | Balanced 4-hit combo |
| Slash | **Twinblades** | Very fast 6-hit combo, short reach, low per-hit damage |
| Slash | **Greatblade** | Slow 3-hit combo, wide arc |
| Pierce | **Spear** | Balanced 4-hit thrusts, 3.4 m line; a haft sweep in the combo |
| Pierce | **Rapier** | Very fast 5-hit jabs and lunges, shorter line, +12% crit |
| Pierce | **Lance** | Slow 3-hit, 4.2 m line, hits hardest of the type; finisher charges through |
| Blunt | **Double-Head Axe** | Two-sided swings that hit front and back |
| Blunt | **Honed Axe** | Higher crit chance, bleeds |
| Blunt | **Thin Axe** | Fast for an axe, longer reach, less stagger |
| Crush | **Warhammer** | Very slow 3-hit, narrow arc, big impact (2.2 m) |
| Crush | **Mace** | One-handed 4-hit, medium impact (1.5 m) |
| Crush | **Flail** | Wide 4-hit swings (220°), small impact (1.2 m), a two-turn finisher |
| Shot | **Handcannon** | Medium fire rate, small knockback |
| Shot | **Rifle** | Slow, piercing shots, long range |
| Shot | **Scattergun** | Short-range cone |
| Blast | **Launcher** | Slow rockets, 16 m, burst 2.5 m |
| Blast | **Lobber** | Lobbed shells that land on the target, 12 m, burst 3 m |
| Blast | **Burner** | Fast short-range spray (5.5 m) of three small fire bursts (1.1 m) that burn |
| Force | **Gauntlets** | A fist in each hand, quick 5-hit boxing combo |
| Force | **Talons** | Claws, very fast 7-hit combo, bleeds |
| Force | **Breakers** | Heavy bunker fists, slow 3-hit, each blow bursts out (1.4 m) |

### Grades and tech requirements
| Grade | Tech req. | Base atk (×family modifier) | Typical source |
|---|---|---|---|
| Alpha | 0 | 20 | Starting gear, shops |
| Beta | 150 | 45 | Shops, Normal drops |
| Gamma | 400 | 85 | Normal late, Hard |
| Delta | 800 | 140 | Hard |
| Epsilon | 1300 | 210 | Hard late, Very Hard |
| Zeta | 1900 | 300 | Very Hard |
| Omega | 2600 | 420 | Very Hard bosses, Overload |

The requirement is a **hard gate**. A weapon is greyed out until your tech in its type is high enough.

All seven grades exist for every family. Where they come from (as built):
- **Shops** stock Alpha–Beta, and Gamma once Hard is unlocked (GDD 10). The Arms Dealer groups its stock by weapon type.
- **Drops** follow the enemy level and mode ([07](07-loot.md#grade-of-a-drop)): the slice's Normal band tops out at Beta, Hard at Gamma or Delta; Epsilon to Omega need the higher levels and Very Hard / Overload of the full game.
- **The grade shows on the weapon:** its trim (guards, sockets, bands, cuffs) is iron, bronze, silver, gold, blued steel and black steel from Alpha to Zeta, and aether-forged at Omega, the only trim that glows ([art README §7](../art/README.md#weapon-models)).

## Gaining tech
```
tech_gain_per_hit = 3 × curve_factor × specialty_mult × level_factor × enemy_level_factor
curve_factor      = (1 + current_tech / 400) ^ −1.2     # the higher your tech, the smaller each gain
specialty_mult    = 2.0 if the weapon type is your form's specialty, else 1.0
level_factor      = 1.0 (Lv 1–20), 0.66 (Lv 21–40), 0.40 (Lv 41–60), 0.25 (Lv 61+)
enemy_level_factor= clamp(1 + (enemy_lv − your_lv) × 0.05, 0.25, 1.5)
```
### The tech curve
Each weapon type's tech gets **progressively harder to raise as it climbs**, like an XP curve. Hits needed per grade for a specialty weapon at low level against even-level enemies (6 tech per hit before the curve):

| Grade step | Tech range | Gain per hit at the start | Hits for this step | Total hits |
|---|---|---|---|---|
| Alpha → Beta | 0 → 150 | 6.0 | 31 | 31 |
| Beta → Gamma | 150 → 400 | 4.1 | 78 | 109 |
| Gamma → Delta | 400 → 800 | 2.6 | 201 | 310 |
| Delta → Epsilon | 800 → 1300 | 1.6 | 392 | 702 |
| Epsilon → Zeta | 1300 → 1900 | 1.1 | 691 | 1393 |
| Zeta → Omega | 1900 → 2600 | 0.74 | 1129 | 2522 |
| Omega → cap | 2600 → 3000 | 0.53 | 809 | 3331 |

Non-specialty weapons take twice as many hits. The player-level factor also slows gains as you level, while fighting stronger enemies speeds them up (up to ×1.5). The curve is tuned by `TECH_CURVE_K` and `TECH_CURVE_EXP` in `scripts/core/tuning.gd`.

- Tech is capped at **3000** per type.
- Hits on blocked attacks give half tech. Hits on dummies and training objects give none.
- Because tech grows faster early on, **early use defines your build**, which feeds into evolution requirements ([02](02-creatures-evolution.md)).

## Super-rare variants ("Prime" weapons)
- Any weapon drop has a **0.5%** chance to be a **Prime** version (1.5% on Hard, 3% on Very Hard). It has a unique look, +15% base atk and **upgrade levels +0 to +10**.
- **Upgrading** at the Forge in town:
  - **Fodder:** sacrifice other weapons. Fodder value = grade value × rarity value. Each upgrade level needs `100 × (next_level)^1.6` fodder points.
  - **Boss materials** (e.g. "Spire Core"): needed for +3, +6, +8 and +10.
  - **Each level:** +6% weapon atk.
  - **+3, +6, +10:** unlock a fixed **Prime effect** for that family, e.g. Longblade +3 "every 4th hit releases a slash wave", +6 "+20% crit damage", +10 "the slash wave splits in three".
- Upgrades never fail and never destroy the weapon. The gamble lives in corruption ([11](11-endgame.md)), not here.

### Slice Forge (as built)
- **Fodder** is any weapon in the bag that isn't equipped and isn't Prime. Grade values are Alpha 10, Beta 20, Gamma 40 (doubling up to Omega 640); rarity multiplies by ×1 Common, ×2 Rare, ×4 Epic, ×8 Legendary, ×16 Mythic.
- **Points needed:** +1 100, +2 303, +3 580, +4 919, +5 1313 … +10 3981. Points left over from a level carry over to the next, so feeding a big item is never wasted.
- **Auto-select** picks the cheapest spare weapons first until the next level is covered; you can also tick items by hand.
- **The guaranteed Prime:** the Spire Leviathan's first clear drops a Rare Prime Longblade, so every player gets to try the Forge. Each boss kill drops one Spire Core.
- **Prime effects**, by weapon type (each fires on every 4th attack with that weapon):

| Type | +3 | +6 | +10 |
|---|---|---|---|
| Slash | a slash wave flies forward (80% of the swing, pierces) | +20% crit damage | the wave splits in three |
| Blunt | a shockwave around you (3.5 m, 60%, can't be blocked) | +20% crit damage | 5 m, 100% |
| Shot | the shot pierces | +20% crit damage | the piercing shot fires three rounds |
| Pierce | a piercing spike flies on down the line (12 m, 80%) | +20% crit damage | 18 m, 120% |
| Crush | an aftershock where the head landed, 0.25 s later (3 m, 60%, can't be blocked) | +20% crit damage | 4.5 m, 100% |
| Blast | the round bursts 60% wider | +20% crit damage | the wide round fires three shells |
| Force | a force palm: a 70° cone ahead (5 m, 60%, can't be blocked) | +20% crit damage | 7.5 m, 100% |

## Relics (attack modifiers)
See [06 · Equipment & items](06-equipment-items.md#relics). There are a few relics per weapon type.
