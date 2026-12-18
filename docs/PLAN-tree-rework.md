# Passive tree rework (picked with the owner, notable by notable)

Layout (owner: A + C): start -> 3 hubs; each hub is an either/or pair (own one). Each hub sends a path
to each neighbour (6 paths, themed smalls + 1 notable each); paths meet at 3 keystones that mix two
themes. About 60% of a tree is affordable. Defaults until the owner says otherwise: form trees only,
keystones carry a drawback, the radial map view is part of the rework.

Decided with the owner (round 4):
- **Earlier trees lock on evolving:** owned nodes keep working, nothing more can be bought there.
- **Hub swap is a paid camp action** (gold, like `PRIME_SWITCH_FEE`); the rest of the tree stays.
- Landslide stays; the Fist hub's Aftershock became Full Swing. Feral keeps parry (see below).

Defaults proposed (owner may override):
- Save migration refunds **100%** of shards spent in the old trees (the whole tree is replaced).
- Each themed small node keeps a small % stat share too, so raw stats don't drop; balance pass after.
- Slipstream and Comet each also grant +5% passive dodge (passive dodge is only on light weapons and
  the Rapier, so they would do nothing elsewhere).
- Grounded overlaps Magmaul's signature trait (stuns build Fortified): swap to Seismic Sense ★.
- Spells can't crit today; Hunter's Flame adds it. ★ = needs a new engine effect.

## Cindrel
Hubs
- Ember: Smoulder Back ★ (enemies that hit you Burn) vs Ember Skin ★ (below 50% HP, take 15% less damage)
- Claw: Searing Mark (crits always Expose) vs Opening Strike ★ (first hit on a full-HP enemy always crits)
- Spark: Spark Well (spells refill 4% MP) vs Lingering Flame ★ (spell hits Burn; spell Burn lasts 50% longer)
Keystones (drawback in brackets)
- Ember×Claw: Kindled Fang ★ (crits: blows +25% for 3 s) [you can never gain barriers]
- Claw×Spark: Flash Point ★ (Exposing a Burning enemy sets off its remaining Burn at once) [Burn lasts half as long]
- Spark×Ember: Last Ember (below 30% HP, 1/3 of hits taken raise a 12% barrier) [−10% max HP]
Path notables
- Ember→Claw: Ashen Grit ★ (each hit taken: +3% damage for 4 s, stacks 5)
- Claw→Ember: Bloodied Edge ★ (crits on enemies below 50% HP: +20%)
- Claw→Spark: Rend Open (finishers apply Exposed)
- Spark→Claw: Quick Kindle (40% of spell hits Burn)
- Spark→Ember: Mana Coal ★ (while you have a barrier, spells cost 25% less MP)
- Ember→Spark: Slag Skin (1/5 of hits taken: Fortified 3 s)

Small nodes (owner): **themed**, feeding their path's notable (e.g. Burn lasts 10% longer, +4% crit
chance, barriers 10% stronger). Needs new stat hooks ★.

Cindrel status: all notables picked. Next: Pyrefang, then Magmaul, same rounds.

## Pyrefang
Hubs
- Fang: Gnash ★ (Bleed +30% on enemies below 50% HP) vs Hamstring ★ (Bleeding enemies move 20% slower)
- Haste: Winding Up (every 4th attack: blows +20% for 1.2 s) vs Slipstream (dodging: Hastened 3 s)
- Flame: Flare Feed (1/3 of spell hits Burn) vs Ash Run (half of spell casts: Hastened 2 s)
Keystones (drawback in brackets)
- Fang×Haste: Feral ★ (+15% passive dodge chance) [holding guard blocks nothing; tapping guard still parries]
- Haste×Flame: Comet ★ (dodging releases a fire burst around you) [−10% DEF]
- Flame×Fang: Hunter's Flame ★ (spells apply Bleed instead of Burn and can crit) [−20% spell damage]
Path notables
- Fang→Haste: Lean Hunter ★ (+2% dodge per Bleeding enemy near you, max +6%)
- Haste→Fang: Carrion Rush (kills: Hastened 4 s)
- Haste→Flame: Ember Trail ★ (while Hastened, leave a short fire trail that Burns)
- Flame→Haste: Heat Shimmer ★ (+5% dodge while any enemy near you Burns)
- Flame→Fang: Hex Fang (1/4 of spell hits apply Exposed)
- Fang→Flame: Keen Eye ★ (+6% crit chance)

Pyrefang status: all notables picked.

## Magmaul
Hubs
- Fist: Full Swing ★ (fully charged blows +25%; replaced Aftershock, which Landslide outgrew) vs Braced Charge ★ (take 20% less damage while charging)
- Wall: Spiked Shell ★ (blocked blows hurt the attacker for 30% of the blocked damage) vs Wide Window ★ (parry window 30% longer)
- Quake: Dazing Hits (8% of hits Numb) vs Faultline ★ (hits on a stunned enemy +20%)
Keystones (drawback in brackets)
- Fist×Wall: Landslide (charged blows strike again for 70%) [−15% SPD]
- Wall×Quake: Fault Wall ★ (parries send a shockwave that Numbs enemies near you) [guarding blocks half as much]
- Quake×Fist: Avalanche ★ (charged blows charge 40% faster) [light combos stop after the 2nd hit]
Path notables
- Fist→Wall: Heavy Momentum ★ (charged blows charge 15% faster)
- Wall→Fist: Loaded Parry ★ (parries fully charge your next charged blow; renamed: the Riposte chip exists)
- Wall→Quake: Iron Calm ★ (Numb enemies deal 15% less damage to you)
- Quake→Wall: Grounded (stunning an enemy: Fortified 3 s)
- Quake→Fist: Quake Step ★ (charged blows Numb every enemy around you)
- Fist→Quake: Quick Release ★ (right after a stun, your next charge is 50% faster)

Magmaul status: all notables picked.

## Engine work the ★ picks need (grouped)
1. **Conditions:** enemy at full HP (Opening Strike); you have a barrier (Mana Coal); you are Hastened
   (Ember Trail); enemy stunned (Faultline); enemies near you that are Bleeding/Burning (Lean Hunter,
   Heat Shimmer); you are charging (Braced Charge); just stunned (Quick Release).
2. **Modifiers (tree stats beyond the 7 % stats):** damage taken (Ember Skin, Braced Charge, Iron Calm),
   dodge chance (Feral, Lean Hunter, Heat Shimmer), crit chance (Keen Eye), crit damage vs wounded
   (Bloodied Edge), spell MP cost (Mana Coal), status duration (Lingering Flame, Flash Point), status damage
   (Gnash), enemy slow (Hamstring), charge speed (Heavy Momentum, Avalanche, Quick Release), parry window
   (Wide Window), guard strength (Fault Wall). The themed small nodes use the same hooks.
3. **Effects:** status/damage back at the attacker (Smoulder Back, Spiked Shell); a stacking self-buff
   (Ashen Grit); set off remaining Burn (Flash Point); fire burst on dodge (Comet, via `element_burst`); fire
   trail (Ember Trail); spells Bleed and crit (Hunter's Flame); area Numb (Tremor Step, Fault Wall); instant
   full charge (Riposte).
4. **Keystone locks:** no barriers (Kindled Fang), no guard (Feral), combo cap after hit 2 (Avalanche).
5. **Tree layout + either/or hubs** in `PassiveTree` (a hub pair: owning one blocks the other), save
   migration (old node ids refunded, as before), and the radial map page.

## Build rows (one fresh session each; step numbers claimed when started)
| Row | Work | Check |
|---|---|---|
| T1 | BuildEvents conditions, modifiers, effects and keystone locks (★ list above), unit tests | unit tests |
| T2 | `PassiveTree` web layout, either/or hubs, paid hub swap, lock-on-evolve, 100% save migration | `--full` |
| T3 | Content: three trees, themed smalls; name check vs traits, ascendancy, element trees, chips | unit + `--smoke` |
| T4 | Radial map page (GDD 16, `ui-feature`, `menu-fit`) | `screenshot_camp` + menu-fit |
| T5 | Balance pass (skill `balance-pass`); GDD 22 updated (`docs-sync`) | balance runs |
Avalanche (combo cap) touches every weapon family's `MoveSets` and finisher chips/relics/Prime: test it
on each family in T1.
