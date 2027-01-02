# Primes: your weapon's upgrade track

Reviewed 1-2 January 2027 (combat, systems and new-player reviewers, then the advisor): **adjust, don't rebuild.** GDD 04 calls a Prime a super-rare
drop, but everyone gets one from the first Leviathan clear and an Imprint moves its levels on, so it is really the weapon's upgrade track. A lucky drop should be a head start on it.

**Only rows marked "approved" may be built.** The rest waits for the owner's answer.

## 1. The Prime Heart rule (row PR1, approved by the owner, 2 January 2027)
> "maybe prime hearts should be a bit more rare", then "yes, add the prime heart change to the plan"

**At most one Heart a kill, and you earn it:**

| Kill of a main boss | Before | New |
|---|---|---|
| The first of that boss on this save, part broken or not | 1, or 2 with the part | **1** |
| Every later one, part broken | 2 | **1** |
| Every later one, part not broken | 1 | **0** |

- **Main bosses and parts:** Spire Leviathan (crown), Gloam Matriarch (sac), Specimen Zero (array), Solarch (mane), Lunarch (moon-disk), Astrarch (crown), Zenith Sovereign (all three gems).
- **First** is once a save, not once a mode. Read the boss's kill count *before* the kill is added to it. A save that has beaten the boss has had its first.
- **Fault Wardens** follow the same rule. The second floors' bosses keep their Bell Shards.
- **Stays:** the extra loot roll for a broken part, every Heart a player holds, the prices (+3, +6, +8, +10 and an Imprint, 1 each), the full Heart refund on dismantle and shatter.
- **No drop chance:** a Heart is never lost to luck.
- **What it does:** a first pass through Normal pays 7, not 7 to 14; a +10 needs 4. On Nightmare Hearts become the limit: 4 kills with the part broken, where the Parts take about 2 clears (estimate, region 1 drop counts).
- **Say it in the game:** a later kill with the part whole tells you why there is no Heart.
- **Where:** one helper for all the payouts in `TestArena` (seven boss cases and `_pay_warden`), not eight edits. Texts: `Materials`, `compendium_guide.gd`, `compendium_text.gd`, `compendium_pages.gd`, `compendium_endgame.gd`, the Forge, the `FaultWardens` header.
  GDD 04, 06, 07, 09, 11, 18. Tests that expect two Hearts or one without the part: search `Prime Heart` and `HEART` in `tests/`.
- **Check:** a unit test for each line of the table and for a Warden; then the bot run `scope.py` names.

## 2. What was found
Damage over the same weapon without Prime: one enemy that never dies and isn't an Elite, Very Hard start, expected kit, nonstop swinging, 20 s, one or two seeds.

| +10 on | First effects | Second effects |
|---|---|---|
| Longblade | +71 to 92% | +23 to 26% |
| Spear | +49 to 57% | +47% |
| Staff | +35 to 53% | +21% |
| Gauntlets | +21 to 45% | +28 to 30% |
| Double-Head Axe | +27 to 40% | +33% |
| Warhammer | +27 to 31% | +22% |
| Launcher, with Cluster Cap / no relic | +86 to 97% / +29% | +23 to 25% |
| Handcannon, with Split Chamber / no relic | **+128 to 134%** / +20% | +32% |

About 22% is the ATK alone. Kill, Elite, charged and spell effects can't fire in this test, so some second effects are undercounted.

## 3. Rows
| Row | What | Status |
|---|---|---|
| PR1 | The Prime Heart rule (section 1) | ✅ step 727 |
| PR2 | Broken or lopsided effects: Split Chamber and Cluster Cap x3 times Prime +10's x3 on the same 4th shot (nine rounds); Rifle +3 A does nothing (it already pierces); Blunt +6 B says "Elites and bosses" but skips the main bosses; Crush's +3 and +10 B need kills; all three Longblade waves hit one enemy up close; +6 A is worth 1-3% | ✅ step 727 (approved 2 January; section 4) |
| PR3 | Seen and understood: the promised special look, a sound and shape of its own for each effect, a cue before the Prime blow, a Prime mark on drops; the Forge says levels can move, shows the row while the Prime is held, and warns when the target needs more tech; a real "pick one" at +3, +6, +10 | **approved** (the owner, "yes please", 2 January), step 730 in progress |
| PR4 | Drops arrive with levels (more on harder modes), the first Prime at +3. Levels it arrives with must never refund Hearts or Parts, or they get round PR1 | proposed |
| PR5 | The Forge makes any weapon a +0 Prime for about 3 Hearts. Ends the luck on changing weapon type (about 27 Hard clears, estimate). Close to the cross-type Imprint the owner passed on, 1 January. Price it after PR1 | asked, no answer yet |
| PR6 | Pilot, Longblade only: a "loaded" Prime. Three hits or a parry load it, the next finisher or charged blow releases it. After PR3, or it lands on a wave that looks the same; needs a cap, since effects scale with the blow | asked, no answer yet |

## 4. Built: PR2, step 727
The same test as section 2 (two seeds; damage as a multiple of no Prime, every effect on its first or second choice):

| +10 | Before | After |
|---|---|---|
| Longblade, one enemy / three | 1.71-1.81 / 1.80-1.95 | **1.50-1.55** / 1.74-1.85 |
| Handcannon with Split Chamber | 2.28-2.34 | **1.76-1.83** |
| Launcher with Cluster Cap | 1.84-1.96 | **1.52-1.58** |
| Rifle at range / at 3 m | 1.46-1.75 / 2.24-2.82 | 1.49-1.56 / 1.96-2.10 |
| Rifle +3 | 1.10 (the ATK alone) | **1.18-1.28** |
| Double-Head Axe on a boss, second choices | 1.33-1.34 | **1.58-1.60** |
| Warhammer on a boss, first choices | 1.27-1.35 | 1.30-1.42 |

- **Kept:** Crush's kill heal and kill ward; finishers were added beside them (Fortified, a ward, never a heal).
- **Left alone:** the Pierce and Blast +6 second choices still pay only on kills (speed and MP). Five other pieces that said "Elites and stronger" or "Elites and up" also skipped
  main bosses (Brood Fang, Graft Scalpel, Lodestone Tooth, Crushing Arc, Couched Charge): fixed in step 730, all five on the owner's word; their texts now say "Elites and bosses".

## 5. PR3, the design (step 730)
Approved by the owner, 2 January ("yes please", typed in the front desk). No change to damage, counts or timing; no lights, no per-weapon particle systems; visual code never draws from the player's dice.
One commit a part, in this order:

1. **Forge.** The Prime's page says its level can move to another weapon. A weapon a *held* Prime could lift shows the row, disabled, "Unequip first" (today `_imprint_sources` hides it); same for "Imprint this Prime".
   The imprint warns, never blocks, when the target needs more tech than you have. Reaching +3, +6 or +10 opens a page with both effects to pick from, also reached from the Prime's page; Back leaves -1 (free, acts as the
   first), and old saves with a -1 see "pick one, free". +3 second choice: the +10 first choice shows disabled with its reason. The bot's Forge steps (`tests/smoke_arena.gd`) must survive the page.
2. **Drops** (`pickup.gd`). A Prime mark by shape, and its name label always; survives a loot filter's colour; not `◆` (that means a filter rule). Rarity pips stay.
3. **Ready cue.** `prime_ready()`: will the next attack fire? Same conditions as `_prime_tick` (`Implicits.prime_every`; +3 second choice = never). The visual follows that state each frame, so a swap, form change or
   death can't leave it on. It shares the `glow` slot with `_staff_glow`. Called "ready" ("primed" is the reaction marker, "loaded" is PR6). No sound, or a very quiet one.
4. **The eight first-choice effects**, a shape and a sound each; second choices keep the shared buff, ward and ring-again feedback. Slash gets its own `ShotFx` entry (it borrows the relic's `wind_wave`); Force draws its
   real cone (`PRIME_PALM_ARC`; today the weapon's own arc); Blunt and Crush stop sharing one orange ring; Shot, Rifle (the middle round) and Blast mark the special round; Pierce needs a sound; Cast the signature.
   Sound: one short Prime signature over a body for each type, once a proc.
5. **Weapon look.** Trim or material only, no new outline: Prime, and a stronger +10. In the hand and on the Forge. Never overwrite an existing `next_pass`; the material must be per instance.

**Checks:** unit tests (ready = the next tick, every type and choice; pick, Back, old -1; the held Prime's row; the tech warning; a Common Prime drop), the whole unit suite, `--split`, `menu-fit`, Vulkan crops.
**Tell the owner:** Brood Fang now heals 3% a crit on main bosses; their yes covered all five, though leaving it out was the pick.
