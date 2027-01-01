# 19 · Gate Siege: winning the dungeon's door (built: core 8-10, models 413-416, balance 442, sounds 449, deals 461-471, the moving heart 574)

**Step 413: the wards and plinths have real models** (looks only; no number, reach or timing changed). `SiegeKit`
(`scripts/visuals/siege_kit.gd`) loads `art/siege/<id>.glb`, built by `tools/blender/build_siege_kit.py`. A ward's file holds
a model per state (`t1`, `t2` and its two forks) and a head for each that turns and kicks on every pulse. How to read them:
- **Kind by silhouette:** ice spire, wound coil with a charged ball, fire bowl, ring of thorn claws, lamp column, armed statues round a post.
- **Tier by count:** one, two or three lit standing stones on the plinth's rim, and a taller ward each tier.
- **Fork by shape:** Rime a flat snowflake, Hail a ring of darts; Chain three linked coils, Overload one great charge; Wildfire three side
  bowls, Kiln a closed oven; Bramble a thicket, Spike a lance; Lens a great ring, Rally three banners; Garrison three guards, Bulwark two with tower shields.
- **Choked:** rot roots wrap the ward, its light goes out and its head stops.
Without the kit the old primitives stand in (`SiegeKit.use_art`). See it: `render.sh screenshot_siege wards out.png` (`ward:<id>`, `choke`; `prim` for the old look).

**Step 414: the Rotbloom has real models** (looks only: hit areas, tells and timings are the old ones).
- **Maw:** a squat fleshy pod, its ember throat ringed by teeth, hooked limbs over it, roots out over the ground.
- **Lanes:** one ribbon of braided roots per lane with a red glow that runs down it to the Wardheart (`root_lane.gdshader`; the pulses are as before).
- **Heart:** guarded it is a closed green bud; open, six toothed petals splay to raw flesh round a beating core. It greys as it is hurt; roots
  thrash and sacs swell on the same cues. The Blight Siege's maws, heart and sacs are violet (`SiegeKit.VENOM`).
- **Rot caches** stand in a split husk: sap beads for a leaked lane, clear crystal for a clean one. **Sap pods** are ribbed bulbs in torn sepals.

**Step 415: region 3's siege has real models** in the lab's palette: the maw is a floor hatch forced from below, the lanes clamped conduits,
the drop pod a riveted hull whose three plates fall open when it lands, the fence two laser pylons with a hooded switch, the Door Core a reactor
drum behind shutters (its sacs are capacitors, its roots conduits, its relay coil a stacked coil), the sap comes bottled, a choked ward is bound in cables.

**Step 416: the siege on the map.** `GateSiege.map_marks` / `map_lanes`, drawn by `Minimap._draw_siege`, only in uncovered cells and until the siege
is won (again in a replay): red lines for lanes, a red spiked mouth for a maw (bigger and ringed where the heart rose), a blue ring for a plinth
(filled = a ward stands, crossed out = choked), a blue diamond for the Wardheart that flashes when it takes a leak.

**Step 461: the Wardheart's offers** (`SiegeOffers`, `docs/PLAN-siege-offers.md` row O1). When wave 2, 4 or 6 comes out and two more waves are left, the
Wardheart offers up to three deals, each a boon with its own drawback; a tilted ring turns round the stone, a sound plays and the siege bar says until which wave.
Using the stone then opens the page (deals, the early call, leave it). One deal per offer, held until the siege ends; a drawback on walkers starts with the
next wave. Only deals that would do something are offered. Built: **Overcharge** (wards +30% damage / walkers +10% speed, capped at x1.65 with the
mode's), **Thrifty Roots** (wards 40% cheaper / nothing back for one let go), **Rich Sap** (+50% walker sap / 2 more in each wave's biggest group),
**Mended Stone** (Wardheart +25% now / 15% more Elites). Numbers in `Tuning` (`OFFER_*`), measured in step 471 (Siege offers, measured). The bots take one only with `siege_run.gd --offer <id>`.
Step 463 added five: **Long Reach** (ward range +25% / chokes last 50% longer), **Slow Tide** (waves 8 s later / the final heart +35% health), **Second Prize** (one more
sap-swollen walker with the next wave, on a lane of its own / a leaking one hurts double), **Golden Lanes** (every cache the richer kind / walkers carry the Elite shield)
and **Lone Hunter** (your hits on walkers +25%, statuses excluded / wards 25% weaker). See it: `render.sh screenshot_field siege_offer|siege_offer_page out.png`.

**Step 574: the last stage is a fight you move in** (plan item S1; owner: it felt "like you're just spamming the attack until it goes away", and "doesn't need to be hard").
The same rules for the Rotbloom Heart, the Blightheart and the Door Core (`RotHeart`, `HeartSweep`, `BareMark`; see it: `render.sh siege_heart_shot out.png rot|blight|core`):
- **The bare side.** One third lies open: two petals (shutters) down, the core showing, its light on that side and a gold arc with arrowheads on the ground before it.
  Blows from anywhere else do 40% (`CLOSED_MULT`) and gain nothing from an opening, with a dull knock, a small grey number and "Closed petals" / "Shuttered". Only where you
  **stand** counts, so every weapon and spell can do it at its own range. Wards and damage over time ignore it.
- **It moves a third of the way round** every 5.5 s, or once a quarter of the heart's health has gone from it, after a 1.4 s tell: the next petals shiver, a second arc blinks
  there, arrowheads run round to it, and it creaks. Sides overlap by 20 degrees, so it is about 50 degrees of walking (3 m at a blade's distance).
- **Moving pays:** the first blow on a side that has just been bared tears it open ("Torn open!", a spurt, 12% of the break gauge).
- **The sweep.** Each opening brings up one root (a cable) 9 m long that goes round at 55 degrees a second, after 1 s of showing itself. It comes from behind you and pushes the way the bare side
  goes next: walk ahead of it or jump it. Caught: half the heart's strength and a nudge, once a pass. The red strip is exactly what hurts, the red wedge is where it goes next.
- **A red circle at you** as each phase begins and never more than 7 s apart (unless a sweep is on), sacs or no sacs. A Spore Burst with no sac left is thrown by the heart itself.
- **Each phase shows its own move** before it can be burst past: Taproot / Seed Pods (the Blightheart: its tether; without wards a Taproot) / Rot Tide; the Door Core sweeper beams / Reboot / Tide.
  Phase 3 holds at 12%. From phase 2 on that move comes first.
- **Each has its own character.** The Rotbloom goes one way round and turns back at each phase, its root drags; the Blightheart's side goes either way and its root swings out, stops and comes back; the Door
  Core always turns the same way and its cable jerks round like a clock's hand.
- **Where it stands:** the nearest spot to its maw with 6 m of open floor all round (`GateSiege.heart_spot`): the maws of Saltmere and the Aetherworks stand against walls, and a third of the ground round them could not be reached.
- **The end:** every petal falls open, it beats faster and brighter for a second, then bursts and flings them off.
- **Nobody loses here on Normal:** in the heart's stage the Wardheart never falls below 10% (`LAST_STAGE_FLOOR`). Hard and up keep the risk, and so do the waves.
- **Length:** health down to make up for the shut sides (`STRETCH` 3 to 1.5, `BLIGHT_STRETCH` 2 to 1.25, `CORE_STRETCH` 2 to 1.1; the sacs as before). `siege_run.gd`, Normal, expected build, 3 runs each, medians (range):

| Heart | Before, s | After, s | Skilled damage there, after | Phases after, s |
|---|---|---|---|---|
| Rotbloom (Saltmere) | 11.5 (9.7-12.3) | 16.2 (11.4-19.2) | 9% | 6.1 / 3.6 / 5.6 |
| Blightheart (Gloamfen) | 17.1 (17.0-19.7) | 19.7 (16.0-24.9) | 35% | 7.6 / 4.7 / 8.0 |
| Door Core (Aetherworks) | 16.2 (16.0-16.3; 2 runs, one timed out) | 20.2 (15.6-21.8) | 11% | 6.7 / 7.1 / 5.2 |

  So 3 to 5 s longer. The bot walks to the bare side but never steps out of anything, and does not strike while it walks. All nine sieges were won on the first try; one Door Core run ended on the 10% floor. 

  **Hard and up, with one more enemy a wave (step 570; 1 run each, but 4 of Gloamfen and 3 of Aetherworks on Nightmare; bot `hold`, tries up to 3):**

  | Siege | Hard | Very Hard | Nightmare | Heart fight, Hard / VH / NM (s) |
  |---|---|---|---|---|
  | Rotbloom (Saltmere) | first try, 66% left | first try, 64% | first try, 70% | 18 / 26 / 27 |
  | Blightheart (Gloamfen) | first try, 36% | first try, 64% | **1 of 4 runs won** | 19 / 25 / 35 |
  | Door Core (Aetherworks) | first try, 39% | first try, 73% | 2 of 3 runs won, 2-5% left | 25 / 26 / 29 |

  The hearts are fair on every mode: 18-35 s, all three phases seen. The extra enemy is not what loses Nightmare: with it switched off, Gloamfen lost all 3 runs (9 tries) and Aetherworks won both on the second try. Gloamfen on
  Nightmare loses its Wardheart to leaks in the last two waves with about 260 sap unspent (the bot has nothing left to buy); a person moves better than the bot, but it is the siege to watch.

**Step 230: region 3's Lockdown Siege (plan row R3-10, `docs/PLAN-region3.md`).** The Gate Siege again through the `RegionDef.siege` slot
(`AetherworksField._build_siege`, arena = the doors' yard, `tools/aetherworks_map.py`: `M` maws, `1`-`4` lanes, `P` plinths, `S` sap pods,
`X` fence switches), the Crucible's stone `w` as the Wardheart, the blast doors as the gate. What is new in `GateSiege`:
- **7 waves** (8 on Hard), 91 walkers (the Blight Siege has 66), robots and experiments (`SIEGE_WAVES`; Sentries, Bulwarks, an Overseer on wave 7,
  Splicerlings, Voltoads); phase elites a Bulwark and a Voltoad.
- **Drop pods** (a wave entry with `"pod": true`, waves 4-7, 6 in all): `POD_DELAY` (7 s) after the wave comes out a purple ring marks a landing
  60% down the lane for `POD_WARN` (1.5 s), the pod drops and its walkers come out mid-lane. The wave is not over while a pod is still to land.
- **Lane fences** (`fences` in the slot, `LaneFence`, `FenceSwitch`): a switch beside each lane raises a laser fence at 40% of it for 5 s; walkers
  that reach it stand still in front of it (`Enemy.lane_hold`, never hurt: rule 3), the player is blocked too; 12 s to recharge. A new siege resets them.
- **The Door Core** (`RotHeart.core`, heart `&"doorcore"`): the Rotbloom heart's fight (capacitor sacs, break gauge, three phases, burst, taproot as a
  cable, tide) with **sweeper beams** (a line, a cross from phase 2; 1.9 s tell, step out of it) and, from phase 2, a **Reboot pulse**: a 4 s amber ring
  of 12 m, and a relay coil grows beside the core. Break the coil first (a small `RotSac`) and the pulse is cancelled and the core is stunned open for
  3 s; if the ring fills every wreck inside it (`RobotWreck.reboot`) stands up again.
  **Phase hold (step 424):** it can't be burst past a phase before that phase's move has come (as the Royals): phase 1 owes a sweep, phase 2 a Reboot,
  answered or landed. Struck down to the floor first, it slams shut ("Locked down!") and throws that move at once. HP and damage are unchanged, and so are the
  other two hearts. Why: with the fixtures at real strength (step 370) all three phases passed in one 6 s opening.
- Rough / not yet: sounds borrow existing cues; numbers untuned (R3-19). (R3-09's three relays and the blast-door console, step 227, power the doors before the siege can start.) Check: `check.sh --region aetherworks --at siege`.

**Siege table (R3-20, after R3-19: no retune)**
| | Saltmere Gate Siege | Blight Siege | Lockdown Siege |
|---|---|---|---|
| Waves (Hard) | 5 | 6 (7) | 7 (8) |
| Walkers | 35 | 66 | 91 |
| Lane twist | none | flooding lane | laser fences hold walkers 5 s, 12 s recharge; drop pods waves 4-7 |
| Heart | Wardheart | Blightheart | Door Core: sweepers, Reboot pulse, relay coil |

**Step 199: pacing rework (playtest: "too slow, not interesting enough").** Research: Diablo IV's Infernal Hordes
(60 s waves that don't wait for a clear, optional Aether targets, a boon/bane pick between waves;
[Maxroll](https://maxroll.gg/d4/resources/infernal-hordes)), Grim Dawn's Crucible (a bonus timer per wave rewards fast
clears; [official guide](https://www.grimdawn.com/guide/game-settings/crucible/)), Path of Exile's Blight (a skippable
build phase, lane bosses that add a chest; [Maxroll](https://maxroll.gg/poe/currency/blight-farming-guide)). Before, a
wave ended only when its last walker died, so a brute on a 40-130 m lane at 2.4-2.6 m/s meant 30-45 s of watching,
then 8 s of waiting, five times. Now:
- **Waves overlap.** `Tuning.SIEGE_WAVE_OVERLAP` (26 s) after a wave comes out, the next one is queued, walkers left or
  not; its lanes pulse fast for `PULSE` (3 s) first and the HUD counts it down ("NEXT IN n S"). The heart still waits
  for the last wave to clear. Breathers are 6 s (were 8).
- **Call it early.** Using the Wardheart (the waystone) during a breather or mid-wave calls the next wave now: it
  still pulses 3 s first, and the skipped seconds pay sap (`SIEGE_CALL_SAP_PER_S` 1/s, up to `SIEGE_CALL_SAP_MAX` 12).
  Prompt "call the next wave now (+n sap)" (`GateSiege.call_text`, `Waystone.early_prompt/early_call`).
- **The sap-swollen walker** (the mid-event target). On wave `bounty_wave()` (3 of 5 or 6) one forced Elite of the
  wave's biggest walking group comes last down its lane with a green sap orb over it and a message naming the lane.
  Slay it before it leaks: `SIEGE_BOUNTY_SAP` (15) sap and its lane's rot cache uses the better table even if the
  lane leaked (`bounty_lanes`).
- A boon/bane pick between waves (Infernal Hordes' offers): built in step 461, [PLAN-siege-offers](../PLAN-siege-offers.md).
  Untested by eye and unbalanced; the bot builds no wards in Saltmere and still has to win (smoke).

**Step 130: region 2's Blight Siege** reuses all of this through the `RegionDef` siege slot (waves, lanes, phase elites, heart,
start sap, flood) and adds the flooding lane, burrowing columns, Leechlings that latch onto wards, flyers that Thorn Snares and
Sentinels ignore and the Blightheart's Leech Tether; see [09](09-world-dungeons.md) "The Blight Siege".
Step 199's pacing applies to it too (overlapping waves, early call, sap-swollen Elite on wave 3). Its six waves hold 66 walkers (Saltmere's five hold 35), it keeps the plain Lv 16 band when the field is raised (step 209), and no balance pass was run on it (owner, 18 Dec 2026).

**Step 75 (batch D): the final fight rebuilt (`RotHeart`, `GateSiege.heart_phase`, `Ward.choke`).** The heart
now fights the siege, not just the player (GDD 18 rules):
- **Three phases** (below 66% and 33% HP). Each regrows the sacs, makes the lanes burn brighter, and sends one
  **elite** (forced Elite variant, so it rolls traits) down the lane farthest from you: a Rustcarapace in phase 2,
  a Brinecrab Sentinel in phase 3. No padding: the phase 1 runner packs are the only trickle, none later.
- **Taproot** (every phase): a red line to the ward nearest you (the Wardheart if none is built). The ward is
  **choked** 7 s (a rot crust; it does nothing); with no ward, the Wardheart loses 3%. The root stays in the ground:
  the heart is **Rooted** 3.5 s (the opening its own move creates; takes x1.5, break gauge fills x2).
- **Spore Burst** throws one burst per sac still standing (up to one/two/three by phase): breaking sacs weakens it;
  with none standing it roots instead.
- **Seed Pods** (phase 2+): red circles on ward plinths with a pod (a sac): pop it in 4 s or the ward is choked 8 s.
- **Rot Tide** (phase 3): every lane pulses red; when the circle at the Wardheart fills, each lane with no
  working ward within reach of it costs the Wardheart 4%. The heart is left **Withered** 4 s (same opening).
- With nobody in reach it turns on the lanes (Taproot) instead of idling. Hard shortens the gaps and adds the ring.
- Rough: sounds reuse the heart's existing cues (pitched); the Tide is a lane pulse plus a circle at the Wardheart,
  not a travelling wave.

**Lanes and towers (step 75, D1, D3).** A lane's group comes out as a **column**, each walker 0.42 to 0.84 s after the last (30% tighter after playtest 1) (jittered, `Tuning.SIEGE_STAGGER_MIN/MAX/JITTER`), not all in one frame. Sentinel Post range is +15% (5.2 / 5.5 / 5.75 by tier; the Bulwark 6.9). Not yet seen on screen: the new telegraphs, the pods, the column spacing, and whether the longer range reaches a second lane; the bot builds no wards, and `balance_run.gd` has no siege mode, so no pass rates exist.

**Built in step 10 (`RotHeart`, `RotSac`, `RotCache`, `Sapstones`, `GateSiege` HEART state):**
- **Heart wave.** After the last wave the heart rises at the largest maw (longest lane) as a stationary
  mini-boss (`RotHeart`, a `Combatant` in the `enemies` group, so every weapon hits it). GDD 18 rules: red
  ground tells on every blow (spore burst on you, root lash along a line, and on Hard a ring round itself:
  Hard's one extra move); a break gauge (10% of its HP, +25% each time) that opens it for 6 s at 1.5x damage
  with no attacks or runners; three spore sacs (the part that breaks: each fills a third of the gauge, all
  three gone opens it at once); phase 2 below half HP (faster, double bursts, sacs regrow). It sends runners
  down the lanes in turn. Its death wins the siege (`GateSiege.State.HEART`; leaks still count). The HUD
  shows its HP and break gauge under the Wardheart bar.
- **Rewards.** A win grows a rot cache (`RotCache`, a chest) at each maw: lane that never leaked =
  `hidden_chest` table, otherwise `chest`. The first win also drops a boss-table loot drop, about an ambush
  room's XP and shards (50 XP and 80 + 12 shards per enemy level). Leftover sap turns into **sapstones**
  (`Sapstones`: one for every 15 sap since step 706, one kind; the first win always gives at least one).
  The count lives in the bag's materials; wins in `kills.siege_wins`.
- **Forge.** They pay for rerolls and the Blightwell's Stir. Grafting onto chips and combining grades left at step 706; grafts made before stay
  (Vital +HP, Warding +SPI, Fleet +SPD, sized by the stone's grade). One graft per chip; a grafted chip is
  its own stack (`ChipDef.graft`, saved with the chip, in the bag and in gear).
- **Replays.** An attuned waystone now opens a page: travel back to camp, or wake the Rotbloom again once the
  siege has been won. Each replay adds a wave (up to +3) and 10% elite odds per win (up to 50%), keeps your
  wards standing, and pays sapstones (a replay always gives at least its number). The dungeon door
  stays open (`GateSiege.gate_open`), even after a lost replay.
- **Polish pass.** Ten sounds of their own (`rot_tell`, `rot_burst`, `rot_lash`, `heart_open`, `heart_rise`,
  `sac_pop`, `cache_grow`, `plinth_build/upgrade/sell`; synthesised, unheard by the author). Wards now reach the
  heart and its sacs (edge of the body, not the middle): hits are a share of `ward_ref_hp()` (4% of the heart's
  HP, half a sac's), burns too; Chill, Shock and Bind skip them.
- Rough: all numbers (heart HP
  is 16x a Rustcarapace's, blow sizes, gaps, rewards, ward share) are untuned; no bot can win the siege yet.

**Built in step 9 (`WardDef`, `Ward`, `WardPlinth`, `GateSiege` ward API):**
- Six wards as data (`WardDef.DATA`): Frost Spire, Spark Coil, Ember Brazier, Thorn Snare, Beacon,
  Sentinel Post. Tiers cost 20 / 30 / 50 sap (the starting 40 builds two); tier 3 forks two ways; selling
  returns half of what was spent. Damage is a share of the target's max HP.
- Interact with a plinth during the breather or a wave: the menu lists build / upgrade / fork / sell
  (`GateSiege.plinth_items`). The range ring shows while you stand at a plinth. A lost siege (or a fresh
  start) crumbles every ward.
- Effects go through the status system (Chill, Shock, Burn, Bind). A Beacon lifts the power of wards
  within its range by 20% (Lens: +25% their range; Rally: they pulse 20% faster).
- Rough: the Sentinel Post's sentinels are a stand-in (it roots and strikes walkers beside the post, no
  figures that move yet: step 413's statues stand still); wards have no HP, since no walker shoots them yet; sounds borrow
  the status sounds; numbers are untuned (balance pass still to do).

**Built in step 8 (`GateSiege`, `SiegeLane`, `SapPod`, `Enemy.lane`):**
- Saltmere's map carries `M` maws, lane digits `1`-`3`, `P` plinths and `S` sap pods; the waystone is the
  Wardheart (100 HP, leaks take 5-15% by role). Touching it starts a 10 s breather, then 5 waves (6 on Hard,
  +20% walker speed); the lanes pulse red first, wave 1 uses one lane.
- Walkers (Gristlehop, Rustcarapace, Brinecrab Sentinel, with a rot crust and spores) walk their lane and fight
  only when hit or blocked; reaching the Wardheart is a leak. Kills drop sap (counted, nothing to buy until step 9).
- The Spire's `DungeonDoor` is shut (`set_lock`) until the siege is won; the win saves `siege_saltmere` and
  attunes the waystone. Saves written before step 8 count as won (`siege_aware` key).
- HUD panel (wave, Wardheart bar in blue with percent, sap, next wave by lane).
- Step 8's "not yet" list is done: wards (step 9), siege sounds (step 10), models (steps 413-415), map icons (step 416).

Every dungeon's gate is choked by a **Rotbloom**, a growth of corrupted aether. The first time you reach a
gate, you have to burn the Rotbloom out before the door will open. The Rotbloom fights back:
rot-touched creatures crawl out of its maws and march along glowing root-lanes toward the gate's
**Wardheart**, the waystone crystal. You hold them off by building **wards** on the plinths beside the
lanes, and by fighting yourself. Keep the Wardheart alive through every wave and the Rotbloom
withers, the gate opens, and the waystone attunes.

The model is the tower-defence league mechanic of a well-known online action RPG (sources below):
- monsters walk fixed lanes from portals to a central pump;
- the player builds towers with currency collected during the fight;
- towers have tiers and branching upgrades;
- caches at the lane ends open when their lane is beaten.

Only the general mechanic carries over. Every name, the creatures, the art, the ward set and the
rewards are ours, and they are built from systems this game already has.

## Why it fits
- **A gate you earn.** The homage's dungeons start the moment you walk in. A siege makes arriving
  a set piece, and it gives the field a climax before the dungeon.
- **It reuses the combat systems** rather than replacing them:
  - wards apply the statuses from step 33 (Chill, Shock, Burn, Bind, Weaken);
  - waves are `Encounter` recipes (step 41);
  - maws use `SpawnStyle` emergence (step 36);
  - lanes are `AttackTelegraph` lines;
  - the boss wave follows GDD 18's boss rules.
- **Decisions plus action.** Where to build and what to upgrade is the thinking. Plugging the lane
  that's leaking, with your own weapon, is the action.

## The encounter
1. **Arrival.** Two to four Rotbloom **maws** (fleshy aether pods) sit around the gate. Root-lanes run
   from each maw to the Wardheart. The waystone won't attune and the gate's `DungeonDoor` stays shut: "The Rotbloom smothers the stone."
   - A **sap pod** cluster near the gate gives the starting sap.
   - The ward **plinths** stand empty. They are cracked stone circles with a blue rune: blue means
     friendly or safe (art README §2).
2. **Wake it.** Touching the waystone starts a **build breather** of 10 s. A banner gives the wave
   count, and the lanes pulse red toward the Wardheart so you see every route before anything moves.
3. **Waves** (5 on Normal, 6 on Hard, plus the heart wave):
   - each wave spawns from its maws with their emergence tell;
   - rot-touched creatures walk their lane at a steady pace;
   - a short breather between waves (6 s since step 199) lets you build or upgrade; a wave still on the
     lanes no longer holds the next back (26 s), and the Wardheart can call the next wave early for sap;
   - the HUD shows: wave n / N, the Wardheart's HP bar (blue), the sap count, and the next wave's maws
     and kinds as icons.
4. **Heart wave.** The Rotbloom's **heart** rises at the largest maw. It's a stationary mini-boss with
   GDD 18 rules: a readable tell, a break gauge, and a part that breaks (its spore sacs). It keeps
   sending runners down every lane until it dies. **The order stays on screen** for the whole stage
   (step 500): a banner "ATTACK THE ROTBLOOM" (BLIGHTHEART, DOOR CORE), then a red line with the horned
   skull ("Attack the Rotbloom: break its spore sacs, then strike its heart"), a marker with the distance
   at the screen edge (or over it) while the heart is off screen or over 16 m away, and a crosshair pin on
   the map, shown even before that ground is uncovered.
5. **End.**
   - **Win:** the Rotbloom withers (a visual sweep from the maws to the gate). The gate opens, the
     waystone attunes (saved), and the **rot caches** open.
   - **Lose:** if the Wardheart shatters, the Rotbloom regrows, the creatures sink back, and wards
     crumble back to their plinths. You can retry at once from the waystone. Nothing is lost but
     the time and the sap you spent.

## Rot-touched enemies (on the lanes)
- They are the region's own cast, with a rot overlay (a green-black crust and drifting spores). So a
  siege reads as "those creatures, changed", not as new monsters.
- **Lane walkers.** They follow the lane's path, not the player. They attack you only if you stand in
  their path or hit them yourself (the reference does the same); a ward's hit, a status or a hazard
  never draws one off (step 500). Left alone for 2 s (not hit by you, not against you) it takes up its
  lane again, and one that makes no progress for 2 s on the lane (a wall, prop or ward) steps sideways
  and, stuck twice, goes on to the next point; a column behind a fence or a fight stays in line. A walker
  that reaches the Wardheart hits it and dies (a "leak"). Big kinds hit harder.
- Roles carry over. Fodder runs fast in packs, brutes are slow and soak, casters stop on the lane
  and shoot wards (a ward has HP, and broken wards can be rebuilt), and flyers ignore lane bends.
  A **Warcaller** may lead a wave, ordering its walkers to rush.
- **Sap.** Every rot-touched kill drops sap (auto-collected within 4 m, like shards), and so does
  breaking the sap pods that grow along lanes between waves. So fighting near the lanes pays.

## Wards (towers)
Each ward is built on a plinth, has 3 tiers bought with sap, and **forks at tier 3** into one of two
specialisations. That's the reference's branching upgrade, cut to a size the slice can balance. A
ward can be sold for half its cost. The wards only affect enemies, never players (hazard rule 3, in
reverse).

| Ward | Element / status | Does | Tier-3 fork |
|---|---|---|---|
| **Frost Spire** | Water / Chill → Numb | Slows everything in a ring | **Rime**: stronger slow and Numb on a pulse · **Hail**: shards that also hit |
| **Spark Coil** | Thunder / Shock | Jumping bolts, short range | **Chain**: more jumps · **Overload**: one big jolt that stuns |
| **Ember Brazier** | Fire / Burn | Lobs fire onto the lane (a field) | **Wildfire**: wider fields · **Kiln**: one heavy burst |
| **Thorn Snare** | Ground / Bind | Roots the first walker to step in | **Bramble**: roots several · **Spike**: roots and hurts |
| **Beacon** | Light | Reveals cloaked walkers and lifts nearby wards' power by 20% | **Lens**: +range for neighbours · **Rally**: +speed for neighbours |
| **Sentinel Post** | Summon | Two shard sentinels block the lane and fight; range 5.2 / 5.5 / 5.75 (+15% since step 75) | **Garrison**: three sentinels · **Bulwark**: tougher ones |

- **Readability.** A ward's range shows as a thin blue ring while you stand at its plinth. Its shots
  are blue-white, so they never read as an enemy threat (red).
- **Shown on the map:** plinths (blue), maws (red), lanes (red lines), and leaks as a flash on the
  Wardheart icon.
- **Breach alert** (step 649, every region): a hit on the Wardheart brings a band under the siege panel, "BREAKING
  THROUGH: LANE 2", with what is left of it, an arrow to the lane's mouth and a horn (`siege_breach`). Hits within 3.5 s
  share one band: it updates without a new pulse or sound. Under 30% it grows and pulses once more. A hit no lane made
  (the heart's root) reads "THE WARDHEART IS STRUCK". One soft pulse, no strobe. (`Hud.BreachAlert`)
- **Offers point the way** (step 649): while one is open, an edge marker "Offer: until wave N" and a star on the map lead
  to the Wardheart, until it is taken or closes. The first ever brings one card (`LaterCards` "offer"; Options > Tips).
  No menu opens by itself.

## Rewards
- **First win:** the gate opens and the waystone attunes; a guaranteed chest; XP and shards about
  equal to one ambush room.
- **Rot caches:** one at each maw, opening when its lane is beaten. They hold loot from the
  dungeon's table, and are better if that lane never leaked.
- **Sapstones** (a new currency, the reference's "oils" made ours):
  - leftover sap at the end turns into sapstones in three grades;
  - three of one grade combine into one of the next at the Forge;
  - a sapstone **grafts** a small passive onto a chip (e.g. "+15% Burn duration", "Shock jumps once
    more"): a new use for chip slots, one graft per chip.
- **Replays:** after the first win, the waystone offers the siege again. It's optional, harder each
  time (+1 wave, Elite odds up), and pays sapstones. With Overload it becomes an endgame activity.

## Fairness and numbers (to tune in the balance pass)
- The breather before wave 1 is long enough to build 2 tier-1 wards from the starting sap.
- A leak takes 5–15% of the Wardheart (by size). It has 100% to spend, so a clean run is possible
  but not required.
- No wave spawns before its lanes have pulsed for 3 s. Never two maws at once in wave 1 (teach,
  then combine: hazard rule 4).
- On Hard: +1 wave, walkers +20% speed, the heart gets one more move.

## Siege measurements (step 429)
All three sieges played headless by `tools/siege_run.gd` and summed up by `tools/siege_report.py` (69 runs; medians, range in brackets).
These numbers are from before the lane fix and the retune (below). The bot stands by the Wardheart, gathers sap, buys wards and fights what comes, with a Cindrel longblade. "Skilled damage"
is the share of what hit the bot that a player who dodges and guards still takes. Normal is played at the level a player arrives with: Saltmere Lv 5
(walkers 3), Gloamfen Lv 18 (walkers 16), Aetherworks Lv 43 (walkers 30); 18 and 43 were measured by playing the fields. Hard is Lv 58 / 64 / 70 (58 and 70 are estimates).

| Case (expected build, 4 runs) | Win, s | Wardheart left % | Leaks | Skilled damage, waves / heart, % HP | Sap earned / spent / left over | Heart HP | Heart fight, s | Phases, s |
|---|---|---|---|---|---|---|---|---|
| Saltmere, Normal | 178 (175-182) | 97 (82-100) | 0 | 27 / 4 | 140 / 160 / 20 | 2,432 | 4.2 (3.3-5.0) | 1.6 / 1.4 / 1.3 |
| Saltmere, Hard | 223 (208-236) | 88 (70-100) | 2 | 88 / 4 | 190 / 190 / 40 | 29,696 | 8.0 (7.0-8.9) | 3.0 / 2.3 / 2.7 |
| Gloamfen, Normal | 208 (198-214) | 97 (88-100) | 0 | 114 / 15 | 280 / 250 / 74 | 8,640 | 8.6 (8.1-10.4) | 3.0 / 2.4 / 3.4 |
| Gloamfen, Hard | 223 (212-233) | 94 (91-100) | 1 | 279 / 26 | 400 / 250 / 194 | 48,230 | 13.0 | 5.2 / 4.0 / 3.6 |
| Aetherworks, Normal | 258 (246-264) | 95 (84-100) | 1 | 7 / 0 | 266 / 275 / 26 | 12,614 | 8.5 (6.1-9.8) | 2.2 / 4.5 / 1.5 |
| Aetherworks, Hard | 278 (271-280) | 58 (32-90) | 6 | 82 / 7 | 346 / 350 / 53 | 46,725 | 16.0 (12.1-18.8) | 4.1 / 8.1 / 4.0 |

| Thin / strong build (3 runs each) | Win, s | Wardheart left % | Heart fight, s | Phases, thin | Phases, strong |
|---|---|---|---|---|---|
| Saltmere, Normal | 189 / 172 | 100 / 100 | 5.9 / 4.0 | | |
| Gloamfen, Normal | 223 / 205 | 74 / 85 | 14.2 / 7.8 | | |
| Aetherworks, Normal (Door Core) | 258 / 237 | 90 / 82 | 8.2 / 8.8 | 2.6 / 3.4 / 2.1 | 1.8 / 5.9 / 1.5 |
| Aetherworks, Hard (Door Core) | 286 / 262 | 21 / 90 | 18.7 / 7.9 | 6.3 / 6.9 / 5.6 | 2.3 / 3.4 / 1.9 |

What it says:
- **Every siege was won on the first try**, with every build on both modes. (One loss in all: a Hard Lockdown with the lane fix below tried out.) Without a single ward they are
  still won on Normal: 94 / 61 / 70% of the Wardheart left (3 runs each). The Lockdown is meant to be "a bit harder than the Blight Siege" but costs the player 7% HP against 114%: its walkers are Lv 30 and the player arrives at 43.
- **The hearts die too fast.** 4 to 9 s on Normal, with phases of 1 to 3 s, against 10-14 s nonstop for a mini-boss (Sluiceguard 12, Thornwarden 14, Custodian 10). Most
  phases show one or two moves. The Door Core's phase 2 only lasts because it is held (`_owes_move`) until its Reboot is done.
- **Lane jam (a bug; fixed in step 437: `SiegeLane.rejoin_index` never picks a point behind the walker).** A ward's hit made a far walker leave its lane; `Enemy._lane_step` then rejoined at the *nearest* point, which could lie behind it. It walks back into the next
  walker and the lane stands still until the player goes out to it. 7 / 16 / 20 walkers jam in a Normal win; none without wards. So wards hold lanes partly by accident.
- **Gloamfen Hard** hands out 150 sap more than the bot can spend; Normal spends nearly all of it.

Tried from the tool only (`--rejoin`, `--heart-hp`, `--siege-lv`; 3 runs each, Normal), so the game is unchanged:

| Trial | Jams | Wardheart left % | Heart fight, s | Skilled damage, waves % |
|---|---|---|---|---|
| Lane fix alone: Saltmere / Gloamfen / Aetherworks | 0 | 94 / 80 / 45 (20-100) | - | - |
| Lane fix alone, Aetherworks Hard | 0 | 71; won on try 2, 1, 1 | - | - |
| Heart HP x2: Saltmere / Gloamfen / Aetherworks | as now | 100 / 76 / 77 | 9.3 / 18.8 / 15.9 | - |
| Heart HP x3: Saltmere / Gloamfen / Aetherworks | as now | 100 / 80 / 77 | 12.1 / 28.4 / 21.2 | - |
| Fix + heart x3, Saltmere | 0 | 100 (94-100) | 12.5 | 26 |
| Fix + heart x2, Gloamfen | 0 | 76 (60-78) | 18.3 | 87 |
| Fix + heart x2 + walkers 8 levels up, Aetherworks | 0 | 82 (70-85) | 16.2; phases 4.6 / 7.2 / 4.0 | 20 |

Not measured: people playing, replays, Very Hard and Nightmare, tier 3 ward forks, the walk to a plinth to build, other forms and weapons. The Wardheart figure swings a lot
between runs (three or four runs a case), so read differences under about 20 points as noise.

### After the lane fix (step 437) and the retune (step 442)
The tables above are from **before** both. The owner approved: Saltmere's heart x3 health, the Blightheart x2, the Door Core x2 (`RotHeart.STRETCH`, `BLIGHT_STRETCH`, `CORE_STRETCH`; the
spore sacs keep their old health), and on Normal the Lockdown's walkers and heart 8 levels up (`AetherworksField.SIEGE_LEVELS`; from Hard up they already stand 8 above the player).
Same bot; medians, range in brackets; expected build unless named.

| Case | Runs (fix only / retune) | Won on try, retune | Wardheart left %: before, fix only, retune | Heart fight s: before, fix only, retune | Phases s, retune | Skilled damage in waves %: fix only, retune |
|---|---|---|---|---|---|---|
| Saltmere, Normal | 4 / 3 | 1, 1, 1 | 97, 94, 100 | 4.2, 4.6, 14.0 (12.0-14.2) | 6.0 / 4.2 / 3.6 | 26, 26 |
| Saltmere, Hard | 4 / 3 | 1, 1, 1 | 88, 91, 58 | 8.0, 7.9, 23.9 (23.0-25.6) | 8.5 / 7.4 / 8.0 | 124, 111 |
| Saltmere, Hard, thin | - / 3 | 1, 1, 1 | -, -, 82 (40-94) | -, -, 35.3 | 13.6 / 11.0 / 10.6 | -, 205 |
| Gloamfen, Normal | 4 / 3 | 1, 1, 1 | 97, 72, 82 | 8.6, 8.9, 18.0 (17.5-18.7) | 6.5 / 6.1 / 5.8 | 114, 107 |
| Gloamfen, Hard | 4 / 7 | 3, then 1 six times | 94, 82, 50 | 13.0, 12.8, 24.0 (22.7-25.7) | 8.9 / 7.7 / 7.4 | 257, 241 |
| Gloamfen, Hard, thin | - / 3 | 1, 2, 1 | -, -, 40 (35-68) | -, -, 40.3 | 14.9 / 14.1 / 11.6 | -, 361 |
| Aetherworks, Normal | 4 / 3 | 1, 1, 1 | 95, 82 (15-100), 90 | 8.5, 10.7, 20.6 (18.1-25.0) | 5.3 / 9.7 / 5.4 | 7, 21 |
| Aetherworks, Hard | 4 / 3 | 1, 1, 1 | 58, 32, 28 (19-80) | 16.0, 15.3, 27.3 (27.0-32.0) | 7.6 / 12.8 / 8.2 | 82, 82 |
| Aetherworks, Hard, thin | 3 / 3 | 1, 3, 1 | 21, 53, 33 (4-41) | 18.7, 22.0, 37.2 | 13.8 / 12.6 / 10.3 | 196, 227 |

- Lanes no longer jam: 0 walkers in a typical win, 2 at most, against 7 / 16 / 20 before.
- Every case is won; on Hard 20 of 22 runs within two tries (12 of 13 with the expected build on the first). The Lockdown on Hard has the least room left.
- **Kept on purpose:** Gloamfen hurts far more than its neighbours (107% of max HP in the waves on Normal, against 26% and 21%), much of it poison. The owner chose to leave the siege's poison as it is (23 Dec 2026): don't propose a cut again in a balance pass.
- Gloamfen's Hard siege leaves the bot over 200 sap, but the bot never buys a tier 3 fork (50 sap each, five plinths): with `--forks` (step 471) it still ends with about 45 of the 450 it earned, so there is no surplus.

### Walkers drawn off their lanes (step 500)
The walkers that seemed to stop were ones that had left the lane to fight: any loss of health (a ward's too) drew them, and they only came back after 4 s clear of you.
Traced on every lane before and after: the other stalls are columns waiting at a raised fence. One run a case, so read leaks loosely:

| Case | Leaks before | after |
|---|---|---|
| Saltmere expected / thin / chase / no wards / Hard | 0 / 1 / 10 / 0 / 4 | 0 / 2 / 8 / 1 / 3 |
| Gloamfen (4 runs) / Aetherworks | 4, 4, 7, 0 / 5 | 5, 10, 4, 8 / 6 |

A few more walkers arrive (most in Gloamfen). Not retuned.

### Siege offers, measured (step 471)
Hard sieges, expected build, `siege_run.gd --forks --offer <id>`, the deal taken as soon as it is offered. First try only; medians. Leaks are the steadiest figure.

| Deal | Lockdown (Lv 70): won, leaks, sap earned | Gloamfen (Lv 64): won, leaks, sap earned |
|---|---|---|
| None | 10/14, 11, 362 | 8/8, 4.5, 450 |
| Overcharge, walkers +15% (old) | 6/10, 14, 398 | 4/4, 5.5, 467 |
| **Overcharge, walkers +10%** | 8/10, 8.5, 378 | 3/4, 7.5, 449 |
| Thrifty Roots | 4/4, 8, 372 | 4/4, 4, 454 |
| Rich Sap | 4/4, 7.5, 500 | 4/4, 5, 553 |
| Mended Stone (taken from wave 3-5) | 2/4, 13, 358 | 4/4, 5, 460 |
| Long Reach | 3/4, 4.5, 410 | 4/4, 4.5, 448 |
| Slow Tide, 8 s, heart +20% (old) | 10/10, 6, 557 | 4/4, 2.5, 595 |
| Slow Tide, 6 s, heart +20% (tried) | 2/10, 18, 428 | 4/4, 2.5, 573 |
| **Slow Tide, 8 s, heart +35%** | 3/4, 8.5, 547 | 4/4, 4, 561 |
| Second Prize | 3/4, 9, 366 | 4/4, 6, 446 |
| Golden Lanes | 2/4, 12.5, 338 | 4/4, 4.5, 403 |
| Lone Hunter | 2/4, 10, 346 | 4/4, 4.5, 432 |

- **Changed:** Overcharge's walkers +15% → **+10%** (the old speed cancelled the damage: walkers died sooner and got just as close). Slow Tide's final heart
  +20% → **+35%** (it was the best deal by far; the heart fight goes from 26-31 s to 35 s).
- **Don't shorten Slow Tide's 8 s.** At 6 s the Lockdown was lost on 8 of 10 first tries, worse than no deal, in two separate batches. Why is not known.
- The other seven stay: none was a clear free win or a trap at four runs a case, which can't show small differences. Golden Lanes and Second Prize pay in loot,
  and Lone Hunter in your own hits, so those need a person's judgement.
- Not measured: Saltmere, Normal, Very Hard and Nightmare, two deals at once.


## Build plan (for the steps in the roadmap)
1. **Step A: the siege core.**
   - `GateSiege` node: state machine (dormant → breather → wave → … → heart → won / lost);
   - `SiegeLane`: a polyline from the field's text map (lane chars `1`–`4`, maws `M`, plinths `P`,
     Wardheart at `w`);
   - lane-walker behaviour in `Enemy`: follows the lane, aggro only when blocked or hit;
   - the Wardheart's HP, sap pickups, a HUD panel, the save flag `siege_<dungeon>`;
   - Saltmere's Spire gate gets 3 maws.
2. **Step B: wards.** The six wards, tiers and forks as data (`WardDef`); build, sell and upgrade at
   plinths (interact prompt, sap cost); ward models (Blender, `creature-model` kit) and sounds (`sfx`).
3. **Step C: the heart wave, rewards and replays.** The heart mini-boss (GDD 18 rules), rot caches,
   sapstones and grafting at the Forge; replay offer.
4. **Checks.** Unit tests for lane paths, wave budgets, ward effects and the save flag. Teach the bot
   to build a fixed layout and win (the smoke run must still reach the Spire). Run a balance pass on
   Normal and Hard.

Skills: `field-area` (lanes in the map), `enemy-kind` (lane walkers, the heart), `creature-model`
(wards, the Rotbloom), `sfx`, `verify-and-ship`.

## Sources
- [Blight (game mechanic), PoE Wiki](https://www.poewiki.net/wiki/Blight_(game_mechanic)) and
  [Blight quick guide](https://pathofexile.fandom.com/wiki/Guide:Blight_quick_guide): lanes from
  portals to a pump, towers from collected currency, a scout tower where two lanes join.
- [Tower, PoE Wiki](https://pathofexile.fandom.com/wiki/Tower): tower types and upgrades.
- [PC Gamer, Blight announcement](https://www.pcgamer.com/path-of-exiles-next-update-mixes-tower-defense-with-fungal-alchemy):
  monsters only attack foes directly in their path; oils from towers' leftovers.
- [Official Blight page](https://www.pathofexile.com/blight).
