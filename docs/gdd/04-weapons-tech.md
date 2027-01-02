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
| *(Cast)* | Cast | Trains with spells ([05](05-spells.md)) and with casting weapons, whose blows use WIS against SPI instead of STR against DEF. The staff and the wand, found and sold like any weapon since step 542 ([PLAN-new-forms.md](../PLAN-new-forms.md) section 10) |

The slice shipped **Slash, Blunt and Shot**; step 27 added **Pierce, Crush, Blast and Force**, so all seven weapon types are in, three families each.

### How each type hits
- **Slash, Blunt, Force:** a blow hits everything in an arc in front, out to the weapon's reach.
- **Pierce:** a thrust hits a straight **line** ahead (`line_width`, about 1–1.5 m wide) out to a long reach: further than any blade, but nothing off to the side. A full-circle blow still hits all round. Every Rapier and Lance swing is animated as a thrust (`rp_stab`, `ln_drive`), never a slash: the body drives forward and the line is where the point goes.
- **Crush:** the head **lands** `reach × 0.8` ahead and hits everything within its `impact_radius` of that spot as well as the arc (a ring shows where). The Breakers' fists do the same on a small scale.
- **Shot:** rounds hit the first thing they touch (the Rifle's pierce).
- **Light dodge:** every light family also has a passive 15% dodge (`Tuning.LIGHT_DODGE`); the Rapier keeps its own higher 20% (+4% per grade), which replaces the 15%, not adds to it.
- **Slash finisher wave size (the combo's last hit):** was 7 m / 1.6 m wide for every Slash weapon; now by family at finisher scale 1.0 (x1.4 and more with grade, W5): Longblade 9 m and 0.7 m half-width, Greatblade 12 m and 1.1 m, others 8 m and 0.6 m; the hit area matches the drawn crescent. `Tuning.FINISH_WAVE_SIZE`.
- **Prime slash wave size:** Longblade 12 m long, ~2.6 m wide; Greatblade 15 m, ~3.6 m (other Slash 11 m, ~2.4 m); `Tuning.PRIME_WAVE_SIZE`.
- **Wind Wave relics (Step 91, W4):** Wind Seam (Slash, now also the Thin Axe) and Gale Tip (Pierce) send a wave on the charged blow: 120% damage (was 60%; Quake Brand/Fault Stone ring is 70% over 4.5/5 m), pierces every enemy in line, about 2.5 m wide, 11.7 / 14.3 m long (+30%), stops at walls but not `SHOTS_PASS` ones, hitstop and a light shove per enemy (not bosses). Own shapes in `ShotFx` (`seam_wave`, `gale_gust`). Test: `tests/unit/test_wind_wave.gd`.
- **Archetype SPD (Step 91):** light families (Twinblades, Rapier, Thin Axe, Gauntlets, Talons, Handcannon, Wand) +10% attack speed, medium (Longblade, Spear, Honed Axe, Mace, Flail, Rifle, Scattergun, Burner, Breakers) +5%, heavy (Greatblade, Lance, Double-Head Axe, Warhammer, Launcher, Lobber) +0%; run speed gets half. See GDD 03.
- **Aiming guns (Step 90):** every Shot and Blast family can be aimed: hold **Aim** (L2 / right mouse) to strafe at 55% speed, steer the aim with the right stick or the mouse, and see where the round goes (a crosshair on the first body or wall; a blast-radius ground ring for the Lobber and Launcher, whose landing point the stick or mouse moves nearer or farther up to the weapon's range). Without Aim, shots keep the 25° soft auto-aim; with it only a 6° snap. Melee families ignore the button. See GDD 03 Player feel.
- **Blast:** rounds **burst**: on the first thing they touch, or at the end of their range, hitting everything within `blast_radius`. Lobbed shells (the Lobber) arc over everything and land on the soft-aimed target (or at full range). A charged round bursts 25% wider.

### Damage, effect shots and rounds (batch A, step 73)
- **All weapon damage is x0.85** (`Tuning.WEAPON_DAMAGE_MULT`), applied once in `PlayerController.weapon_strike`; menus show a weapon's ATK with it (`GearItem.shown_atk`). `Tuning.REGULAR_DMG` went 0.70 to 0.63 with it ([09](09-world-dungeons.md) balance note); that number has not been re-measured.
- **Spells and shots leave on the cast pose's contact frame** (`CreatureModel.CONTACT['cast']`), so the effect lands with the gesture (Minor Mend's heal came 0.2 s before its release).
- **Relic and Prime effect shots** (Wind Seam, Gale Tip, Prime wave and spike) have a shape per effect and element, a launch burst, a trail and their own impact (`ShotFx`, art README section 7).
- **Gun rounds** each have their own look (`RoundFx`, art README section 7); enemy shots keep the plain ball.
- **The Lobber shows where it lands:** a blue circle (never red) at the real blast radius, filling with the flight and gone on landing (`Projectile.show_landing`).

### Families
| Type | Family | Moveset notes |
|---|---|---|
| Slash | **Longblade** | Balanced 4-hit combo |
| Slash | **Twinblades** | Very fast 6-hit combo, short reach, low per-hit damage |
| Slash | **Greatblade** | Slow 3-hit combo, wide arc |
| Pierce | **Spear** | Balanced 4-hit thrusts, 3.4 m line; a haft sweep in the combo |
| Pierce | **Rapier** | Very fast 5-hit jabs and lunges, reach 3.1 m, the highest crit chance, and a **passive dodge**: each hit that lands on you has a 20% chance (+4% per grade above Alpha) to miss entirely ("Dodged", its own sound; `Tuning.RAPIER_DODGE_BASE`, `RAPIER_DODGE_PER_GRADE`). A chance, never a roll or a button, so the no-dodge rule of [03](03-stats-combat.md) stands. Every hit ×0.9 (step 708): top damage, long reach and the dodge together were too much |
| Pierce | **Lance** | Heavy 3-hit (0.44 s swing), 4.2 m line, hits hardest of the type; **skewers**: each enemy further down the line takes +15% (up to +45%; `Tuning.LANCE_SKEWER_*`); 20% stun; finisher charges through |
| Blunt | **Double-Head Axe** | Two-sided swings that hit front and back; every hit ×1.15 (step 708: it only paid when surrounded) |
| Blunt | **Honed Axe** | Higher crit chance, bleeds |
| Slash | **Thin Axe** | Fast for an axe, long wide reaching sweeps, less stagger; pairs with the Slash relics |
| Crush | **Warhammer** | Very slow 3-hit, narrow arc, big impact (2.2 m); plain blows ×1.2 / 1.35 / 2.0 (step 708, were 1.0 / 1.15 / 1.8; a charged blow is unchanged) |
| Crush | **Mace** | One-handed 4-hit, medium impact (1.5 m) |
| Crush | **Flail** | Wide 4-hit swings (220°), small impact (1.2 m), a two-turn finisher |
| Shot | **Handcannon** | Medium fire rate; every hit pushes a normal enemy back 0.5 m (special or charged rounds ×1.8, Elites half, bosses and mini-bosses never, never cancels a tell; `Tuning.HANDCANNON_KNOCKBACK`, `Enemy.knock`, step 163) |
| Shot | **Rifle** | Slow, piercing shots, long range; **tell shot**: a hit on an enemy mid wind-up (`Enemy.is_telling`) is a sure crit, so read the tell and shoot (step 163). Only the Rifle's charged shot pierces now (it pierces on its own); other guns' charged shots no longer do |
| Shot | **Scattergun** | Short-range cone of five pellets; every hit ×0.7 (step 708: each pellet carries all your Strength, so point blank it beat every weapon) |
| Blast | **Launcher** | Slow rockets, 16 m, burst 3.4 m; a kill has a 40% chance to throw shrapnel (5 m, 0.6× the shot) |
| Blast | **Lobber** | Lobbed shells that land on the target, 12 m, burst 3 m |
| Blast | **Burner** | Fast short-range spray (5.5 m) of three small fire bursts (1.1 m) that burn. Step 89: one shot per 0.375 s (was 0.3) and every hit ×0.765 (`WeaponDef.damage_scale`; 0.85, then a further 10% off), after playtest: single-target DPS about 38% lower (Gamma, STR 40, tech 400: 920 → 566, `tools/dps_table.gd`). Step 708: ×0.62, another 19% off |
| Force | **Gauntlets** | A fist in each hand, quick 5-hit boxing combo |
| Force | **Talons** | Claws, very fast 7-hit combo, bleeds |
| Force | **Breakers** | Heavy bunker fists, slow 3-hit, each blow bursts out (1.4 m) |
| Cast | **Staff** (step 528) | Slow two-handed sweeps, 3-hit; the finisher bursts all round you (3.2 m). **A full hold casts your first spell charged** ([05](05-spells.md)); press the other spell's button while holding to charge that one |
| Cast | **Wand** (step 535) | Light and quick: a star bolt with each flick, 8 m, 4-hit; the last is a big star that gives 2% of your MP back. **A full hold throws five bolts** shared among everyone in front (all at one enemy, if it is alone). Its bolts are weapon hits: no gun perk and no spell effect sees them, and what stops shots stops them |

### Crits and stuns
Each family has its own **crit chance** and **crit multiplier**, and impact weapons a **stun chance** (step 28). The numbers come from three rules:
- **Crits shape the feel, not the power.** A crit adds `chance × (multiplier − 1)` on average; every family sits between +3% and +12%, so crits never decide which weapon is strongest. Within that, light and precise weapons crit often for a small multiplier (Rapier 18% ×1.5, Talons 14% ×1.4), heavy ones rarely but hard (Warhammer 4% ×2.2, Greatblade 5% ×2.0). This is the usual split in action RPGs (daggers and claws crit often, hammers and two-handers crit big), and it keeps a heavy weapon's crit an event you notice. The **crit weapons** sit at the top of the band: Honed Axe (15% ×1.8, +12%) and Rifle (8% ×2.0, +8%, plus a sure crit on any enemy mid wind-up: the aimed shot is the skilled one, not the lucky one; step 163, was 12%). Multi-pellet and area weapons crit per pellet or per target, so they sit at the bottom (+3%).
- **Stuns belong to impact.** Only weapons that hit with weight stun: the axes (stagger, GDD Blunt), all of Crush, the Lance's momentum, launcher blasts, and fists (Gauntlets lightly, Breakers heavily). Blades, Rapier, Spear, guns, Burner and Talons don't (Talons bleed instead).
- **No stun-locks.** A stun is rolled per unblocked hit; the chance is scaled by the hit's multiplier (finishers stun more, a charged blow at most doubles it), halved on Elites and Super Elites (`STUN_ELITE_MULT`), and bosses and mini-bosses are never stunned by weapons (only by a parry's counter). After a stun wears off the enemy can't be stunned again for 3 s (`STUN_GUARD`). Under steady attack that keeps a normal enemy stunned at most about a sixth of the time. A stun drops whatever it was winding up, so it is also defence.

| Family | Crit | ×Crit | Avg. from crits | Stun | Stunned under steady attack* | Damage, % of a Longblade: one enemy / five in front† |
|---|---|---|---|---|---|---|
| Longblade | 8% | 1.6 | +4.8% | — | 100 / 100 | 3.57 |
| Twinblades | 12% | 1.4 | +4.8% | — | 116 / 119 | 3.44 |
| Greatblade | 5% | 2.0 | +5.0% | — | 92 / 133 | 3.35 |
| Spear | 10% | 1.6 | +6.0% | — | 97 / 84 | 3.38 |
| Rapier | 18% | 1.5 | +9.0% | — | 129 / 116 | 3.59 |
| Lance | 6% | 2.0 | +6.0% | 20%, 0.8 s | 84 / 95 | 3.17 |
| Double-Head Axe | 5% | 1.7 | +3.5% | 10%, 0.7 s | 89 / 93 (385 surrounded, before the +15%) | 2.91 |
| Honed Axe | 15% | 1.8 | +12.0% | — | 104 / 103 | 3.29 |
| Thin Axe | 7% | 1.6 | +4.2% | 5%, 0.5 s | 92 / 104 | 2.93 |
| Warhammer | 4% | 2.2 | +4.8% | 22%, 1.2 s | 70 / 120 | 2.87 |
| Mace | 6% | 1.8 | +4.8% | 16%, 0.9 s | 86 / 149 | 3.08 |
| Flail | 6% | 1.7 | +4.2% | 10%, 0.7 s | 86 / 129 | 2.60 |
| Handcannon | 7% | 1.6 | +4.2% | — | 68 / 42 | 1.67 |
| Rifle | 8% (100% on a tell) | 2.0 | +8.0% (more on tells) | — | 45 / 16 + tell shots | 1.53 + tell shots |
| Scattergun | 5% | 1.6 | +3.0% | — | 70 / 29 at 4 m; 129 point blank | 2.41 (all pellets) |
| Launcher | 4% | 1.8 | +3.2% | 8%, 0.6 s | 35 / 61 | 1.21 (per target) |
| Lobber | 4% | 1.8 | +3.2% | 8%, 0.6 s | 27 / 50 | 0.97 (per target) |
| Burner | 4% | 1.75 | +3.0% | — | 97 / 58 | 2.25 (all bursts) |
| Gauntlets | 9% | 1.5 | +4.5% | 6%, 0.5 s | 127 / 126 | 3.63 |
| Talons | 14% | 1.4 | +5.6% | — | 131 / 124 | 3.30 |
| Breakers | 5% | 1.9 | +4.5% | 18%, 1.0 s | 82 / 128 | 2.87 |
| Staff | 5% | 1.6 | +3.0% | — | 68 / 107; its spells crit with this too | its spells crit with this too |
| Wand | 8% | 1.5 | +4.0% | — | 47 / 16; its spells crit with this too | its spells crit with this too |

\* Share of the time a Normal enemy spends stunned while you keep comboing it.
† Measured in the game for the weapon review (step 708; about ±6): tapped blows at Hard's start (STR 452), Gamma, the same kit for every family, no tree, relics, perks or Prime levels; guns stood 4-5 m off. An earlier column left out Strength,
which is added to the weapon's ATK and by Hard is most of every hit, so it read wrong. For the same reason `atk_mod` barely moves a family: tune one with `WeaponDef.damage_scale` (every blow) or `combo` (plain blows only). Guns carry their safety in range and hold better than they tap.

### Grades and tech requirements
| Grade | Tech req. | Base atk (×family modifier) | Typical source |
|---|---|---|---|
| Alpha | 0 | 20 | Starting gear, shops |
| Beta | 150 | 45 | Shops, Normal drops |
| Gamma | 400 | 85 | Normal regions 2-3 |
| Delta | 800 | 140 | Hard |
| Epsilon | 1300 | 210 | Very Hard |
| Zeta | 1900 | 300 | Nightmare |
| Omega | 2600 | 420 | Nightmare (5%), Overload |

Melee families (everything not ranged) get a flat **+8%** (`Tuning.MELEE_ATK_BONUS`) on top: they fight at arm's length, in reach of every enemy attack, so they should pay back the risk.

The requirement is a **hard gate**. A weapon is greyed out until your tech in its type is high enough.

All seven grades exist for every family. Where they come from (as built):
- **Shops** stock Alpha–Beta, Gamma and Delta once Hard is unlocked, and Epsilon once Very Hard is (GDD 10). The Arms Dealer groups its stock by weapon type and rolls the rarity when you buy (step 731, GDD 06).
- **Drops** follow the enemy level and mode ([07](07-loot.md#grade-of-a-drop)): Normal stops at Gamma, Hard at Delta, Very Hard at Epsilon and Nightmare at Zeta, with a rare Omega (step 276).
- **The grade shows on the weapon** (step 138): each family has its own trim ladder for its guards, sockets, bands and cuffs, from a plain metal at Alpha to rarer ones at Zeta. Omega is aether-forged for every family, the only trim that glows. Higher grades have smoother steel and brighter edges, and every grade adds one small part, stacking: Beta grip bands, Gamma a bright collar, Delta studs, Epsilon a dark plate or inlay, Zeta spurs, Omega aether lines and an aura of aether haze and rising motes. The silhouette and reach never change ([art README §7](../art/README.md#weapon-models)).

## Gaining tech
```
tech_gain_per_hit = 0.24 × curve_factor × specialty_mult × level_factor × enemy_level_factor × late_mult × speed_factor
curve_factor      = (1 + current_tech / 400) ^ −1.2     # the higher your tech, the smaller each gain
specialty_mult    = 2.0 if the weapon's family is in your form's group (GDD 02 Weapon groups), else 1.0
level_factor      = 1.0 (Lv 1–20), 0.66 (Lv 21–40), 0.40 (Lv 41–60), 0.25 (Lv 61+)
enemy_level_factor= clamp(1 + (enemy_lv − your_lv) × 0.05, 0.25, 1.5)
late_mult         = while this weapon type is under 800 tech: 1.65 if the enemy is over Lv 40, 4.0 if over Lv 53, else 1.0
speed_factor      = clamp(seconds_per_hit(weapon) / seconds_per_hit(Longblade), 0.5, 1.5)
```
**Weapon speed** (step 501, playtest 5): a second of swinging earns about the same tech with every family. `seconds_per_hit` is the family's swing time over a full combo (the finisher
x1.6), divided by the hits (each pellet of a shot counts) and by the weight's speed bonus; attack speed from gear and chips is left out, so it still pays. Longblade 1.0, Twinblades about 0.55;
Talons, Scattergun and Burner are held at 0.5. Slow weapons stop at 1.5, as they often hit several enemies at once. Cast and Bell Shards are not scaled. Tech already earned stays.
**Bell Shards** (step 427): a Knellborn (GDD 18) drops one or more. Picked up, a shard rings in the weapon you hold: its type gains the tech of `KB_SHARD_HITS` (200) blows on the boss that
dropped it, by the same curve, mode and level rules as real blows (its `late_mult` stops at 1.65, step 487). So you choose the weapon type by what you hold when you walk over it.

### The tech curve
> **Step 195 (playtest 2):** the base is now **0.22** per hit (was 1.2): at the old pace a normal Region 1 + 2 run ended near 1200 tech in the main weapon type, now about 400 for the same hits (each step below takes about 5.5x the hits the table shows; the table is the 2.4-per-hit era and kept for its shape).
>
> **Step 235: accepted.** The 18 Dec 2026 Normal playtest (region 1, region 2 to the dungeon gate) found this pace right. Measured: about 160 tech in the main type after the region 1 Normal clear (Beta opens at the Leviathan). `tests/unit/test_progression.gd` pins it; change it only after a new playtest (GDD 09 "Accepted baseline").

> **Step 373 (owner's call after a Normal clear at about 530 tech):** the base goes 0.22 to **0.24** (+9%), and hits on enemies **over Lv 55** give **×1.35** while that weapon type is **under 800** (Delta's requirement; `TECH_LATE_*`; not Cast). Worked out from the same hits, not played: a Normal clear ends near 590 (still Gamma), Delta opens a bit before the middle of Hard (was near its end), Hard ends near 950 and Very Hard near 1,300 (Epsilon). **Step 374 (owner):** the bonus is now **×1.65 over Lv 40** (was ×1.35 over 55), so most of the Aetherworks and all of Skyreach give it. Estimated again, replacing the figures above: a Normal clear ends near 640, Delta opens about a quarter into Hard (step 385's bot runs: around the end of the first dungeon), Hard ends near 1,040 and Very Hard near 1,370.

> **Step 487 (owner):** Delta should be ready near the end of the fourth region, not earlier. Enemies **over Lv 53** (all of the Skyreach on Normal; the Aetherworks ends at 53) now give **×4** while the weapon type is under 800; Lv 41-53 keeps ×1.65, and regions 1-3 don't change (`TECH_LATE_BANDS`). Worked out from the same hits, not played, replacing the figures above: Delta opens about 90% through the Skyreach, a Normal clear ends near 810, Hard near 1,120 and Very Hard near 1,430. Normal still drops nothing above Gamma, so the first Delta weapon comes from Hard. On Hard and up every enemy is over Lv 53, so a second weapon type also climbs to 800 fast.

Each weapon type's tech gets **progressively harder to raise as it climbs**, like an XP curve. Hits needed per grade for a specialty weapon at low level against even-level enemies (2.4 tech per hit before the curve; the base was cut from 3 to 2.25, then to 1.2, in Dec 2026 after play-testers skipped the early grades):

| Grade step | Tech range | Gain per hit at the start | Hits for this step | Total hits |
|---|---|---|---|---|
| Alpha → Beta | 0 → 150 | 4.5 | 41 | 41 |
| Beta → Gamma | 150 → 400 | 3.1 | 105 | 146 |
| Gamma → Delta | 400 → 800 | 2.0 | 268 | 414 |
| Delta → Epsilon | 800 → 1300 | 1.2 | 522 | 936 |
| Epsilon → Zeta | 1300 → 1900 | 0.79 | 921 | 1857 |
| Zeta → Omega | 1900 → 2600 | 0.55 | 1506 | 3363 |
| Omega → cap | 2600 → 3000 | 0.40 | 1078 | 4441 |

Non-specialty weapons take twice as many hits. The player-level factor also slows gains as you level, while fighting stronger enemies speeds them up (up to ×1.5). The curve is tuned by `TECH_CURVE_K` and `TECH_CURVE_EXP` in `scripts/core/tuning.gd`.

- Tech is capped at **3000** per type.
- **Catch-up** (plan row B12): a weapon type whose tech is below **half of your best type's** tech gains **×1.5** per hit, until it reaches half. The best type itself never gets it, and Cast is not counted (a casting weapon's own blows do get it) (`CATCHUP_TECH_MULT`, `CATCHUP_FRACTION` in `Tuning`; `TechProgress.add_hit`). It softens the cost of trying a second weapon type without erasing early commitment.
- **Mode** (step 293, owner's call): harder modes raise tech faster. Every gain is ×1.0 on Normal, ×1.15 on Hard, ×1.3 on Very Hard and ×1.5 on Nightmare (`MODE_TECH_MULT` in `Tuning`), on top of the enemy-level factor the mode's level lead already gives.
- Hits on blocked attacks give half tech. Hits on dummies and training objects give none.
- Because tech grows faster early on, **early use defines your build**, which feeds into evolution requirements ([02](02-creatures-evolution.md)).

## Super-rare variants ("Prime" weapons)
- Any weapon drop has a **0.5%** chance to be a **Prime** version (1.5% on Hard, 3% on Very Hard). It has a unique look, +15% base atk and **upgrade levels +0 to +10**.
- **Upgrading** at the Forge in town:
  - **Weapon Parts:** dismantle spare weapons ([06](06-equipment-items.md)). Level n costs `10 × n^1.6` Parts.
  - **Prime Hearts** (a main boss, at most one a kill: its first kill, then whenever its part is broken; GDD 07): one needed for +3, +6, +8 and +10.
  - **Each level:** +6% weapon atk.
  - **+3, +6, +10:** unlock a fixed **Prime effect** for that family, e.g. Longblade +3 "every 4th hit releases a slash wave", +6 "+40% crit damage", +10 "the slash wave splits in three".
- Upgrades never fail and never destroy the weapon. The gamble lives in corruption ([11](11-endgame.md)), not here.

### Slice Forge (as built)
- **Parts needed (step 706):** +1 10, +2 30, +3 58, +4 92, +5 131, +6 176, +7 225, +8 279, +9 336, +10 398 (1,735 in all). An Alpha Common gives 1, a Gamma Rare 8, a Delta Epic 32: the same worth as the old fodder points at a tenth of the number, and one step instead of two (fodder and family components are gone).
- A blocked upgrade names everything it is short of and where it comes from, and takes nothing.
- **Dismantle spare weapons** on the Prime's page opens the mark page with the plain spares ticked (never a Prime, Epic and up, Delta and up, masterworked, locked, worn or in a loadout: `PrimeUpgrade.spares`).
- **The guaranteed Prime:** the Spire Leviathan's first clear drops a Rare Prime of the weapon family you are holding (`SliceContent.first_prime`, step 706; a Longblade before), so every player gets to try the Forge with the weapon they play. Prime Hearts: GDD 07.
- **Prime effects**, by weapon type (each fires on every 4th attack with that weapon):

| Type | +3 | +6 | +10 |
|---|---|---|---|
| Slash | a slash wave flies forward (80% of the swing, pierces) | +40% crit damage | the wave splits in three; one enemy takes the first in full, the others at 25% |
| Blunt | a shockwave around you (3.5 m, 60%, can't be blocked) | +40% crit damage | 5 m, 100% |
| Shot | the shot pierces; the Rifle, whose rounds all do, hits 60% harder (the middle round) | +40% crit damage | that shot fires three rounds |
| Pierce | a piercing spike flies on down the line (12 m, 80%) | +40% crit damage | 18 m, 120% |
| Crush | an aftershock where the head landed, 0.25 s later (3 m, 60%, can't be blocked) | +40% crit damage | 4.5 m, 100% |
| Blast | the round bursts 60% wider | +40% crit damage | the wide round fires three shells |
| Force | a force palm: a 70° cone ahead (5 m, 60%, can't be blocked) | +40% crit damage | 7.5 m, 100% |
| Cast | a star falls on the blow's target 0.3 s later (2.2 m, 60%, can't be blocked, and nothing that stops shots stops it) | +40% crit damage | 3.2 m, 100% |

**Step 727 (PLAN-primes row PR2), effects that did nothing or too much:** a relic's split (Split Chamber, Cluster Cap) and the +10's add up on their shared 4th shot (five rounds, nine before; `PrimeUpgrade.rounds`);
the Blunt +6 choice B works on bosses, as it says (`elite_or_boss`); the Crush +3 and +10 choices B pay on finishers too (Fortified for 2 s; a ward of 6%), so a lone boss is worth something.
Measured at Very Hard's start, +10 over no Prime on one enemy: 1.3 to 1.8 times for every type tried (a Rifle at point blank 2.0), 1.3 to 2.8 before.

**Step 730 (PLAN-primes row PR3), seen and understood:** a Prime wears bands of aether across its steel, one and one more for each effect learned, its rim lit at +10; the whole weapon shines while its
next attack carries the effect (`PlayerController.prime_ready`, read from the state each frame). Each type's first-choice effect has a shape and a sound of its own (art README section 7, audio README), all under one
sign, a pale four-pointed star, which also lies under a Prime on the ground with its name, whatever its rarity. Reaching +3, +6 or +10 opens a page to **pick one of the two** (free; "Decide later" keeps it free and acts
as the first). The Forge says levels move by Imprint, shows that row for the Prime in your hand ("Unequip first"), and an Imprint warns when the target needs more tech than you have.

### Mastery perks (step 154)
Tech also unlocks each family's **mastery perks** at 150 / 400 / 800 / 1300 of that weapon type (GDD 06 Weapon perks).

## Relics (attack modifiers)
See [06 · Equipment & items](06-equipment-items.md#relics). There are a few relics per weapon type.
