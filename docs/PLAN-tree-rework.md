# Passive tree rework (picked with the owner, notable by notable)

Layout (owner: A + C): start -> 3 hubs; each hub is an either/or pair (own one). Each hub sends a path
to each neighbour (6 paths, themed smalls + 1 notable each); paths meet at 3 keystones that mix two
themes. About 60% of a tree is affordable. Defaults until the owner says otherwise: form trees only,
keystones carry a drawback, the radial map view is part of the rework.

Decided with the owner (round 4):
- **Earlier trees lock on evolving** (undone in step 576, owner)**:** owned nodes keep working, nothing more can be bought there.
- **Hub swap is a paid camp action** (gold, like `PRIME_SWITCH_FEE`); the rest of the tree stays.
- Landslide stays; the Fist hub's Aftershock became Full Swing. Feral keeps parry (see below).

Defaults proposed (owner may override):
- Save migration refunds **100%** of shards spent in the old trees (the whole tree is replaced).
- Each themed small node keeps a small % stat share too, so raw stats don't drop; balance pass after.
- Slipstream and Comet each also grant +5% passive dodge (passive dodge is only on light weapons and
  the Rapier, so they would do nothing elsewhere).
- Grounded overlaps Magmaul's signature trait (stuns build Fortified): swap to Seismic Sense ★.
- Spells already crit at the 5% base but never fire CRIT; Hunter's Flame makes them roll your crit chance and fire CRIT. ★ = needs a new engine effect.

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
- Quake→Wall: Seismic Sense ★ (parry window 15% longer while an enemy near you is Numb; replaced Grounded)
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
| T1 | BuildEvents conditions, modifiers, effects and keystone locks (★ list above), unit tests | unit tests, `--full` — **built, step 241** |
| T1b | Ember Trail (a friendly fire trail: hazard node, VFX, sound); moved out of T1 | unit + `--smoke` — **built, step 250** |
| T2 | `PassiveTree` web layout, either/or hubs, paid hub swap, lock-on-evolve, 100% save migration | `--full` — **built, step 241** |
| T3 | Content: three trees, themed smalls; name check vs traits, ascendancy, element trees, chips | unit + `--smoke` — **built, step 251** |
| T4 | Radial map page (GDD 16, `ui-feature`, `menu-fit`) | `screenshot_camp` + menu-fit — **built, step 255** |
| T5 | Balance pass (skill `balance-pass`); GDD 22 updated (`docs-sync`) | balance runs — **done, step 257** (table pass: Bloodied Edge 35%, hub swap 1,500 gold) |
Avalanche (combo cap) touches every weapon family's `MoveSets` and finisher chips/relics/Prime: test it
on each family in T1.

## T1 built (step 241): how the ★ picks map onto the engine
Mods are rules with "mod" instead of "trigger" (`BuildEvents.mod(key, ctx)`, keys `MOD_*` / `LOCK_*`); no mod rules
means every hook reads as before. Content (T3) writes, for example:
- Ember Skin `{mod: dmg_taken, v: -0.15, conds: [hp_below 0.5]}` · Braced Charge `{dmg_taken -0.2, conds: [charging]}` ·
  Iron Calm `{dmg_taken -0.15, conds: [enemy_has NUMB]}` (the attacker is the ctx enemy)
- Opening Strike `{crit_chance 1.0, conds: [enemy_full_hp]}` · Keen Eye `{crit_chance 0.06}` · Bloodied Edge
  `{crit_dmg 0.2, conds: [enemy_hp_below 0.5]}` · Full Swing `{hit_dmg 0.25, conds: [charged]}` · Faultline
  `{hit_dmg 0.2, conds: [enemy_stunned]}`
- Feral `{dodge 0.15}` + `{no_hold_guard 1}` · Lean Hunter `{dodge 0.02, per: {BLEED, 6 m, max 3}}` · Heat Shimmer
  `{dodge 0.05, conds: [near BURN]}` · total dodge capped at `Tuning.DODGE_CAP` (50%)
- Wide Window `{parry_window 0.3}` · Seismic Sense `{parry_window 0.15, conds: [near NUMB]}` · Fault Wall `{guard_block -0.5}`
  plus PARRY → `nova` Numb · Spiked Shell GUARD → `reflect 0.3` (of the raw blow)
- Heavy Momentum `{charge_speed 0.15}` · Avalanche `{charge_speed 0.4}` + `{combo_cap 2}` · Quick Release STUN →
  `timed_mod charge_speed 0.5, 3 s` · Loaded Parry PARRY → `timed_mod charge_ready` (used up by the next charge)
- Mana Coal `{spell_cost -0.25, conds: [has_barrier]}` · Hunter's Flame `{spell_crit 1}` + `{spell_status_swap BURN→BLEED}`
  + `{spell_dmg -0.2}` · Lingering Flame SPELL_HIT → `apply_status BURN, secs_mult 1.5`
- Gnash `{status_dmg BLEED 0.3, conds: [enemy_hp_below 0.5]}` (checked when the Bleed lands: DoT damage is fixed then) ·
  Hamstring `{status_slow BLEED 0.2}` · Flash Point STATUS (status_is EXPOSED, enemy_has BURN) → `detonate BURN` +
  `{status_secs BURN -0.5}`
- Ashen Grit TAKEN → `dmg_stack 0.03, 4 s, max 5` · Kindled Fang `{no_barrier 1}` (every barrier goes through
  `gain_barrier`) · Comet DODGE → `nova` (mult, BURN) · Quake Step CHARGED → `nova` NUMB
- Already buildable without new engine: Smoulder Back (TAKEN's ctx enemy is the attacker), stat drawbacks as negative pct.

## T2 built (step 241)
- A node's `hub` field makes an either/or group: owning one shuts the others; `swap_hub` trades it at camp for
  `Tuning.TREE_HUB_SWAP_FEE` (600 gold), the shards paid moving with it, only if the tree stays joined.
- A node's `rule` may be an Array (a keystone and its drawback); `PassiveTree.node_rules`.
- `is_locked`: an earlier form's tree takes no buys or swaps once you evolve; refunds and respec stones still work;
  element trees never lock. The camp list marks it LOCKED.
- Saves carry `tree_version`; an older one gets every form-tree shard back and keeps no nodes. **T3 bumps
  `Tuning.TREE_VERSION` to 2** in the same commit that swaps the content in.
- The web layout itself (3 hubs, 6 paths, 3 keystones) is built by T3's content builder, with hub pairs linked to the
  start and to both of their paths, so a swap never strands a path.

## T3 built (step 251)
- `PassiveTrees._web` lays each form as 34 nodes: start, 3 hubs (either/or pairs `<hub>_a`/`<hub>_b`, `hub` group), 6 paths
  (`<from>_<to>_0..3`: three themed smalls, then the notable) and 3 keystones (`key_0..2`, `key_i` between hub i and hub i+1).
  Hub order: Cindrel ember, claw, spark; Pyrefang fang, haste, flame; Magmaul fist, wall, quake.
- Smalls keep a 3-5% stat share and add one small modifier (crit chance, status duration, parry window, ...); keystone drawbacks are a
  lock/mod plus, for stat drawbacks, a negative `pct` (the only negative shares allowed).
- **Ember Trail** (Haste->Flame notable, `haste_flame_3`) uses T1b's rule `{mod: ember_trail, v: 1, conds: [self_has HASTENED]}`.
- `Tuning.TREE_VERSION` is 2: older saves get every form-tree shard back. `BuildPresets.ROUTES` replaces the old arms (hub, path, keystone).
- `test_names_are_unique_and_clear_of_other_systems` is the name check (traits, ascendancy, element trees, trigger chips).

## T1b built (step 250): Ember Trail
- Rule for T3 content: `{mod: ember_trail, v: 1, conds: [{k: self_has, status: HASTENED}]}` (`BuildEvents.MOD_EMBER_TRAIL`;
  new condition `self_has`). `PlayerController._tick_ember_trail` lays an `EmberTrail` patch every 1.4 m run.
- A patch (`scripts/world/ember_trail.gd`) lives 3 s, radius 1.1 m, at most 8 alive (the oldest gives way), and every
  0.5 s Burns each enemy in it (a weak Burn: 0.3 x the reaction basis). It only looks at the enemies group: friendly,
  never hurts a player. VFX: a flickering fire puff and a ground ring; sounds `ember_lay` (laid) and `ember_burn` (scorch).
