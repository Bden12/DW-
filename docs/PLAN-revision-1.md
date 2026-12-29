# Revision 1: fights, fields, combos (owner's playtests, 28 Dec 2026)

**Status: done (steps 562-574 and 577), waiting for the owner to play it. Apex (A1-A4) is shelved.** Approved by the owner on 28 Dec 2026. Written against `origin/main` at `85201577` (step 560). Causes below were
read from the code and worked out from its numbers, not reproduced in play, unless a line says "measured".

What the owner and other playtesters said:
1. **Fights:** attacks land together, so parrying feels bad and holding block works better. Keep the token system; improve the AI round it.
2. **Fields:** some stretches are just running. Fix them with events and jumping, not only more enemies.
3. **Status combos:** great to use, but their effects and sounds don't pay off. Each needs its own moment, Shatter first.
4. **Skill tree** (added after approving): shards were never scaled back when gold was, and "you can just buy all the skill tree nodes and you
   don't really feel like you have to work for it". Tie the strong nodes to challenges, as Path of Exile's ascendancy trials do, without being as arduous.
5. **The siege's last stage** (added after approving): "it does feel like you're just spamming the attack until it goes away". It "doesn't need to be
   hard", nobody should fail there, but you should "have to do a little bit of movement".

Step 561 teaches players that the combos exist (cards, tips, a goal). Nothing here repeats it.

## What was found
**Fights**
- **Chained parries are impossible.** Blows are spaced `GroupTactics.BEAT` = 0.3 s apart. A parry window lasts `Tuning.PARRY_WINDOW` = 0.28 s and
  the next can't open until `PARRY_COOLDOWN` = 0.6 s after the last one opened, even after a success (`PlayerController.guard_up`).
- **Only basic melee blows keep the beat:** `book_beat` is called from `Enemy._begin_windup` alone. Specials, shots and guard breaks ignore it.
- **One special token can bring three circles:** `_pounce` calls up to two `_relay_mates` for free; `_dive` and `_combo_into_gap` call partners. All aim at where the player stands.
- **Enemies without a token have no job:** they circle or stand still (`_circle`, `_pattern_brute`).
- **Tokens are the same on every mode** (3 melee, 2 ranged, 2 special, plus one for Press and for an opening). Later modes scale by crowd size (`Encounter.BUDGET`).

**Fields** (measured roughly from the text maps, siege ground included; F1 replaces this with a proper tool)

| Field | Longest quiet stretches on the main path | Open ground 25 m or more from any marker |
|---|---|---|
| Saltmere | 70, 55, 50 m | 31% |
| Gloamfen | 40, 35, 30 m | 44% |
| Aetherworks | 70, 30, 30 m | 28% |
| Skyreach | not measured (the path needs tools) | 23% |

At 6 m/s, 70 m is about 12 s. Saltmere has no jump course.

**Combos:** `Reactions.run` plays `ReactionFx` shapes and two sounds. It has no hit pause, camera kick or light of its own, leaves no mark, and a kill looks like any other kill.

**Skill tree** (prices worked out from `Tuning`; income from GDD 22's bot runs of region 1)
- (Step 573: 28, as each hub is one of two.) A form tree has 31 nodes you can own (18 small, 12 notables, 1 keystone) and costs 85,295 shards. The first 10, cheapest first, cost 5,640: about one
  Saltmere trip and one Normal Spire clear (729 + 5,340). The save on the owner's PC, level 15, holds 11,477 unspent shards.
- Step 203 already made the tree about five times dearer (15,150 to 80,580) and it still feels like clicking, so price alone isn't the answer.
- Shard income in regions 2-4 has never been measured. `tools/build_stages.gd` only estimates it. Enemy shards grow with level; tree prices don't.
- Ascendancy points (6 at most, `Ascendancy.FEATS`) already come from feats, but several are only "beat this boss", which the story makes you do.

**The siege's heart** (`RotHeart`: the Rotbloom Heart, the Blightheart, the Door Core; read from the code, not played)
- On Normal the Rotbloom Heart aims only one move at the player, the Spore Burst, and a burst needs a standing sac. Sacs break fast; with none left it throws a
  Taproot instead, which goes for a ward. From then until the next phase nothing is aimed at you.
- While it is open it doesn't attack at all (`_physics_process` counts `_gap` only while GUARDED): 6 s after a full break gauge, 3.5 s after every Taproot.
- It takes full damage from every side at any time (x1.5 while open), so standing still and swinging is the best answer.
- Only the Door Core makes sure each phase shows its move (`_owes_move`, step 424). The other two can be burst through.

**The Gloam Matriarch** (`gloam_matriarch.gd`; read from the code, not played or profiled)
- **One threat at a time, with long waits.** In her first phase a leap is 1.2 s of croak, 0.8 s in the air, 3 s sunk, 0.8 s getting up and 1.5 s of quiet
  (`ATTACK_GAP`): one attack every 7 s or so on Normal. Other bosses share that gap system, so change hers, not `BOSS_GAP`.
- **Her pools are only places not to stand.** The game has a fire-with-poison ground reaction (Flashfire, `GroupTactics.react`), but it joins `FieldEffect`s;
  her pools are `FloorHazard`s, so your fire does nothing to them. Every form can have fire: Ember Bolt is Cindrel's, and since step 575 evolving keeps it.
- **Freezes (owner, playing her): "effects ... really freeze up the game".** Not measured yet. Suspects: her tide, valves, mere, lily pads and flood are all
  built at the moment they appear, and nothing draws her effects once beforehand, as the evolution film does (`WARM_FRAMES`).

## What other games teach
| Source | What we take from it |
|---|---|
| [Kingdoms of Amalur, Game AI Pro ch. 28](http://www.gameaipro.com/GameAIPro/GameAIPro_Chapter28_Beyond_the_Kung-Fu_Circle_A_Flexible_System_for_Managing_NPC_Attacks.pdf) (read in full) | Enemies without permission leave the inner circle at once and stand in front of an empty slot: flanking for free. Shared cooldowns stop too many area attacks at once, even on the hardest mode |
| [Ghost of Tsushima, developer post](https://blog.playstation.com/?p=344024) (read in full) | Early combat became waiting for a parry. A parry must feed an attack, not replace it |
| Darksiders 3, [PC Gamer](https://www.pcgamer.com/uk/darksiders-3-review) and [GameSpot](https://gamespot.com/videos/darksiders-3-review/2300-6447434/) (search summaries only) | Good one on one; in groups the camera loses you. An enemy you can't see shouldn't swing first |
| [Breath of the Wild, translated talk notes](https://gist.github.com/idbrii/e39fe96279aa1670319bfa521d907399) (read in full) | Things of different pull, partly hidden, make players leave the path by choice |
| [Digimon World 4, user reviews](https://www.metacritic.com/game/digimon-world-4/) (search summary only) | Corridors and the same hordes: more enemies alone is not the answer |

God of War's combat talk could not be opened, so nothing here is credited to it. The 40 m goal for quiet stretches is our own number, not a sourced one.

## The owner's decisions
1. **Tokens stay as they are.** The gap between attacks scales by mode: 0.85, 0.80, 0.75, 0.70 s (Normal to Nightmare). Never under 0.70.
2. **Holding block keeps its 70%.** Parrying gets better instead.
3. **Enemy fences are a nuisance, not a trap:** a small hit and a slow for crossing; jump, break or walk round them. One at a time, two on Very Hard and up. None in boss fights or sieges.
4. **Jumping content is optional**, off the main track, and never blocks the way to a dungeon.
5. **The new field moments (waysides) add no enemies.**
6. **Shatter first;** the owner looks at it before V2 starts.
7. **One more enemy in every regular fight, on every mode** (added by the owner after approving; widened the same day from field packs to
   dungeon rooms and sieges: "apply it across the board and then dial it back later if necessary"). Spaced attacks make each exchange easier
   to read, so the crowd can grow. It comes in Z, after C3 gives waiting enemies something to do. Default: boss and mini-boss fights get no
   extra bodies (GDD 18, no padding adds). One number per place, so any of them can be dialled back alone.
8. **Ordeals: strong nodes are won, not bought** (the owner liked the idea on 28 Dec 2026; the numbers are defaults to try, not the owner's figures).
   - The first version of every Ordeal is **at least mildly difficult** (owner, after step 571: "I want this to be at least mildly difficult at first"): someone who has just learned what it tests should usually lose a few tries before the first win (step 583 for the Tide Bell; step 572 follows it).
   - One Ordeal a region: an optional 2-3 minute challenge at a landmark in the open field. Failing costs nothing and you restart at the door.
   - Shards still buy small nodes and notables. **Keystones of the form trees also need any one Ordeal won.**
   - Each Ordeal gives 1 ascendancy point, and its harder version on Hard and up 1 more (8 in all). The cap stays at 6, so nobody has to do every one.
     The owner's off-the-cuff figure was "maybe two more points" a region, not a decision. Two on the first win would fill the cap in three regions,
     before Hard; split like this it is still two a region and Hard has something to win. To be judged in play.
   - Beating a boss stops being an ascendancy feat (its goal still pays shards); feats of skill, Hard clears and Distorted clears stay.
   - **No save loses anything:** points already earned and keystones already owned stay.
   - Named Ordeals because the game already has Trials (Tide, Sparks, Swarm, Rot, the Starhook) and the Proving Range.
9. **Shards are measured before they are cut** (E1), and after the extra enemy, which adds shards too.
10. **The Apex Ordeal** (owner, 28 Dec 2026: "add that"). The next evolution stage is won in a trial that remixes the four regional Ordeals under harsher rules
   and ends in an uber boss of its own, well above every other Ordeal. The owner's "alpha forms" are
   the **Apex** stage of GDD 02 (Base, Advanced, Apex, Mythic), confirmed the same day; it isn't built yet. "Alpha" is already a weapon grade. The owner decided the remix, the
   harsher rules and the boss; everything else in Batch 5 is a default.
11. **The siege's heart asks you to move, not to survive** (S1). Defaults: its weak side moves round it, a slow root sweeps the ground while it is open, and on
   Normal its last stage can't lose the siege. It should last about as long as now.

12. **The Gloam Matriarch gets a fight worth remembering** (owner, 28 Dec 2026: "isn't quite interesting enough, so we could probably really work on that").
   Agreed the same day: **gloom pools that spread and that fire burns away**. Defaults: less waiting between her moves, never a shorter warning; fire is
   the best answer to the pools, not the only one, so no build is stuck.
13. **Earlier forms' trees stay open to buy** after you evolve (owner, step 576). A player now has two trees to fill, so E1 prices for both.

## How to run this
At most four sessions at once (Vulkan renders use a lot of memory). Each works in its own worktree from the latest `main`.

| Batch | Id | Session | Step | Owns these files | Waits for | Status |
|---|---|---|---|---|---|---|
| 1 | C1 | Attack timing | 562 | `enemy.gd`, `group_tactics.gd`, `enemy_profiles.gd` | - | ✅ step 562 |
| 1 | C2 | Parry payoff | 563 | `player_controller.gd`, `compendium_text.gd` | - | ✅ step 563 |
| 1 | F1 | Waysides: the system, two kinds | 564 | `field_area.gd`, new `wayside.gd` | - | ✅ step 564 |
| 1 | V1 | Combo impact, Shatter | 565 | `reaction_fx.gd`, `reactions.gd`, `fx_kit.gd`, `foley.py` | - | ✅ step 565 |
| 2 | C3 | Jobs for waiting enemies | 566 | the enemy files, new `zone_fence.gd` | C1 | ✅ step 566 |
| 2 | F2 | Saltmere's first jump course | 567 | `saltmere_flats.gd`, new `saltmere_courses.gd` | step 561, F1 | ✅ step 567 |
| 2 | F3 | Three more waysides, chains | 568 | `wayside.gd`, `field_area.gd` | F1 | ✅ step 568 |
| 2 | V2 | The other combos | 569 | as V1, plus `status_fx.gd` | V1 and the owner's verdict | ✅ step 569 |
| 2 | S1 | The siege's heart: a fight you move in | 574 | `rot_heart.gd`, the heart part of `gate_siege.gd` | a free place among the four | ✅ step 574 |
| 2 | B1 | The Gloam Matriarch: gloom pools, pace, freezes | 577 | `gloam_matriarch.gd`, new `gloom_pool.gd`, the `MATRIARCH_` block in `tuning.gd` | the first free place among the four | ✅ step 577 |
| 3 | O1 | Ordeals: the rules, Saltmere's Ordeal | 571 | `ascendancy.gd`, `passive_tree.gd`, `save_service.gd`, new `ordeal.gd`, `saltmere_flats.gd` | C1, C2, F2 | ✅ step 571 |
| 3 | O2 | The other three Ordeals | 572 | `ordeal.gd`, the other three field files | O1 and the owner's play, C3, F3, V2 | ✅ step 572 |
| 4 | Z | One more enemy, balance, speed | 570 | `encounter.gd`, `dungeon_base.gd`, `gate_siege.gd`, `tuning.gd` numbers | all of the above | ✅ step 570 |
| 4 | E1 | Shards, patch notes and a build | 573 | the tree prices in `tuning.gd` | Z | ✅ step 573 |
| 5 | A1 | Apex: design and boss concepts | next free | new `docs/PLAN-apex.md` | the owner's go-ahead, O2 | shelved |
| 5 | A2-A4 | The boss, the Apex Ordeal, the Apex forms | next free | set by A1 | the owner's picks in A1 | shelved |

`tuning.gd` is shared: add your own block with a heading, edit nobody else's lines, merge `main` before shipping.

## Batch 1

### C1 Attack timing
```
Use lean-session and session-sync. Your step number is 562; don't take another. Skill: enemy-kind. Plan: docs/PLAN-revision-1.md, item C1 (read "What was found" and "The owner's decisions" too). GDD 17 H is the design this changes.
Playtest note: enemies "all sequence together and end up making the parry system feel bad ... you'll have four AoEs hit you at the same time ... it feels better just to hold down the block button".
Cause: GroupTactics.BEAT is 0.3 s but a parry can't be repeated within Tuning.PARRY_COOLDOWN 0.6 s; only Enemy._begin_windup books a beat; relays, cross dives and gap pounces add circles for free, all aimed at where the player stands.
You own scripts/enemies/enemy.gd, group_tactics.gd and enemy_profiles.gd. Stay out of player_controller.gd (session C2 has it).
1) First build tools/parry_audit.gd (headless; model it on tools/balance_run.gd): crowd fights from real recipes of all four regions on all four modes with fixed seeds. Log the moment each regular enemy's attack lands on or at the player, and the live red circles covering the player. Report: share of neighbouring contacts between 0.12 s and the mode's gap apart, the most circles over the player at once, contacts per second, raw damage aimed per second. Save the BEFORE numbers in GDD 17 before you change anything: session Z balances against them.
2) Then turn the beat into a contact schedule every regular enemy attack books: blows, every string's first blow, specials (contact = tell plus travel), relays, dives, combo pounces, shots, guard breaks. A moving pattern (a Mirebulb trail) books the whole time it runs. The rule: two enemies' contacts on one player are within 0.12 s of each other (one parry answers both, for designed pairs such as the X-dive) or at least the mode's gap apart: a Tuning array per Enums.Mode, [0.85, 0.80, 0.75, 0.70]. Relay pounces keep that gap too.
3) Never shorten a tell. An attack that would need more than BEAT_MAX_HOLD of extra hold doesn't start: the enemy gives back its token and tries again shortly, so nobody waits holding one.
4) Mates in a relay, dive or combo count toward SPECIAL_TOKENS. No new circle centred within 3 m of another enemy's live circle on that player, outside designed combos: aim to cut off the path, or wait.
5) When tokens are short, an enemy on screen gets one before an enemy off screen; nobody starves for more than a few seconds.
Token counts, crowd sizes and damage stay. Bosses, mini-bosses and siege walkers hitting wards keep their own timing.
Done: the audit after shows 0% of contacts in the bad gap and never more circles than the special budget, on all modes; report contacts and damage per second before and after, and don't retune (Z does). A unit test that three attackers in a row can each be parried with fresh presses. Tests that pin this: test_step22, test_step42, test_step45, test_step69; change them to the new rule with the reason in the test. Update GDD 17 H and the enemy-kind skill (how a new special books its contact). Check: unit tests plus the run python3 tools/sh/scope.py names. Finish with verify-and-ship; hand off if you stop.
```

### C2 Parry payoff
```
Use lean-session and session-sync. Your step number is 563; don't take another. Skills: ui-feature (popups, tip), sfx (pitch only; no new recordings needed). Plan: docs/PLAN-revision-1.md, item C2 (read "What was found" and "The owner's decisions" too). GDD 03 "Guard and parry".
Owner's note: parrying should "feel like some kind of a rewarding experience"; today "it feels better just to hold down the block button".
You own scripts/player/player_controller.gd ("Guard and parry", line ~3207) and the guard block of tuning.gd. Session C1 is changing how enemies time attacks at the same moment: stay out of scripts/enemies/.
1) A successful parry readies the next at once (guard_up checks _window_age against PARRY_COOLDOWN; _parry doesn't reset it). A window that catches nothing still costs the full cooldown, so mashing stays bad. Each parry still needs a fresh press.
2) A chain: parries within 3 s of each other count up ("Parry x2"), pitch and shield flash rising. The third is a counterburst: nearby regular enemies stagger briefly and are left Exposed, then the chain starts again. Bosses and mini-bosses take the existing small counter and their break gauge, never the stagger. No damage nuke: it opens the crowd for the player's own attack. The chain ends when a hit gets through. Put the numbers in Tuning; use BuildEvents.PARRY so every perk, relic and tree node still fires once per parry; don't touch guard's 70%.
3) Red circles can already be parried (receive() checks the parry first), but nothing says so. AttackTelegraph already flashes its rim for the last FLASH_TIME 0.25 s: make that read as "now" for a circle that covers the player, with a shape or sound cue as well as colour, within "red means danger". Hazards (result.hazard) can't be parried and must not show it.
4) Tell players: one first-time tip through the existing later-cards system (scripts/opening/later_cards.gd; step 561 edits that file too, so add your own entry and merge main before shipping) and the Compendium's guard page (compendium_text.gd).
Done: unit tests for the ready-again parry, the mash penalty, the chain, bosses and perks firing once; a render of the cue and of the third parry from the game camera. Check: unit tests plus the run python3 tools/sh/scope.py names. Update GDD 03. Finish with verify-and-ship; hand off if you stop.
```

### F1 Waysides: the system and the first two kinds
```
Use lean-session and session-sync. Your step number is 564; don't take another. Skills: field-area, jump-course. Plan: docs/PLAN-revision-1.md, item F1 (read "What was found" and "The owner's decisions" too). GDD 09 "Field events".
Owner's note: "density may be a little bit low, so you may run through areas and find that you're kind of just running through. I don't think we need to fix that with just more enemies ... more events that could happen in wide open spaces ... we know the spawn points on each map, so we could have some of these in between zones ... more jumping areas".
You own scripts/world/field_area.gd. Stay out of saltmere_flats.gd (step 561 has it).
1) tools/quiet_audit.gd: for each field, walk the main route (route(), so Skyreach works too) and print every stretch with nothing to do (pack, event, chest, bloom, trip zone, course, NPC, puzzle, wayside), leaving siege ground out, plus the share of open ground 25 m or more from anything. Save the before numbers in GDD 09.
2) Waysides: small moments of 10-25 s that are not field events (no "!" on the map, no long message, they never take one of the 7 event spots). New scripts/world/wayside.gd: a kit with the same contract as FieldEventKit (set up, start, tick, done, pay), placed by code in the emptiest open ground, seeded per trip, 3 to 5 a trip, never the same kind twice in a row and remembered like EventStage.remember. Quiet stretches of the main route come first, a few metres off the track. Spots stay clear of pack and event cells, siege lanes and wards, hazards, course pools, NPCs, gates and the portal home (FieldArea.settle, open_at, on_track; expose a keep-out list courses can add to). Build them before the grass, so nothing grows through them. forced_waysides for tests and tools, as forced_events.
3) Two kinds, no enemies in either:
   - launch line: 2-4 launch pads (JumpPlatform launch, landings checked with the kit's rules and the ground under every arc) throw you across a meadow through a trail of shards.
   - gust lane: a visible wind that carries you faster along a line of lights, bending with the ground, each light a small pay.
   Each is dressed for its region, can be read from a distance, pays small (measure against a field event's pay: item-economy) and can be ignored for free.
Goal: no quiet stretch over 40 m on a main route in any field, siege ground aside. If waysides alone can't reach it, say where and by how much instead of crowding them.
Done: the audit before and after; field_audit.gd clean for all four fields; unit tests (placement on 50 seeds per field, keep-outs, pay once, the bot is never thrown off its route); a render of each kind in two regions from the game camera; bench.sh counts. Check: unit tests plus the run python3 tools/sh/scope.py names. Update GDD 09 and the field-area skill. Finish with verify-and-ship; hand off if you stop.
```

### V1 Combo impact, with Shatter as the pilot
```
Use lean-session and session-sync. Your step number is 565; don't take another. Skills: sfx-rework (CC0 sources, foley.py), sfx. Plan: docs/PLAN-revision-1.md, item V1 (read "What was found" and "The owner's decisions" too), and docs/PLAN-vfx.md sections 2 and "Built (step 179)".
Owner's note: "burn and chill creating shatters is awesome. But the special effect for it visually isn't amazing. The sound effect isn't great ... it doesn't give you that satisfying situation. I want a cool shatter effect that really is impactful, and I want this for each of these combination effects."
You own scripts/visuals/reaction_fx.gd, fx_kit.gd, scripts/combat/reactions.gd (Reactions.run only; step 561 edited other parts), tools/audio/foley.py and the react_* sound files. Stay out of player_controller.gd (C2) and enemy.gd (C1): if a kill needs a hook there, use a signal or a meta the effect reads.
1) New scripts/visuals/impact_feel.gd, a shared layer every combo will use: a short hit pause (through the same time_scale route as PlayerController._hitstop, HITSTOP_SCALE applied, overlapping pauses never leaving time slow), a camera kick through the camera_rig group (it already obeys the shake setting), one soft light flash (no full-screen white, no strobing), and a ground mark that stays about 2 s and fades. Rate-limited: in a crowd only the first combo in half a second gets the pause and kick.
2) Shatter, rebuilt: ice locks round the enemy for a beat; bright cracks race across it; it bursts into real chunks that fly, bounce, skid and melt; spikes run out along the ground to each enemy it hits; a frost sheet stays behind. An enemy killed by it breaks apart instead of falling. The burst lands on the damage, so the wind-up must be very short and gameplay timing, damage and radii don't change. A boss is cracked, not frozen.
3) Sound: react_shatter and react_burst_shatter as one event: ice tightening, a tiny silence, a heavy crack with a low thump, then falling glass that outlasts the picture. CC0 only, listed in docs/audio/README.md, raw files never in the repo. The owner lets sounds ship without review; still make the old-against-new listening page.
Rules: enemy tells under it stay readable, colour is never the only signal, red stays for danger, no glow except what the look rules allow.
Done: tools/fx_gallery.gd strips old against new (normal, kill, three splashed, a boss), saved in docs/art/fx/; triangle and draw counts; unit tests for the rate limit, time_scale always back to 1, the shake setting and unchanged damage. Check: unit tests plus the run python3 tools/sh/scope.py names. Merge when green, then END by showing the owner the strip and the sound page and asking for a verdict: V2 waits for it. Update PLAN-vfx.md. Finish with verify-and-ship; hand off if you stop.
```

## Batch 2

### C3 Jobs for waiting enemies
```
Use lean-session and session-sync. Your step number is 566; don't take another. Skill: enemy-kind. Plan: docs/PLAN-revision-1.md, item C3 (read "What was found", "What other games teach" and "The owner's decisions" too). Needs step 562 (C1) on main: check first, and read its contact schedule in group_tactics.gd.
Owner's note: "if they aren't an active attacker, they don't place a third AoE in the same spot as you. Maybe they try to push you to a certain point, or to a different position, by putting down some kind of fence that you would have to navigate."
You own the files in scripts/enemies/.
1) An enemy that wants a token and has none leaves the inner circle and takes a job by its pack_roles, handed out in one place (extend GroupTactics.assign/intent, which already moves people for pack plays; don't build a second director):
   - block: stand in the player's open escape arc, in front of an empty side, so a crowd spreads round instead of stacking;
   - herd: shooters land a shot beside the player, never within 3 m of them or of a live circle, on the side away from the enemy whose turn it is;
   - fence: a zoner raises a short barrier 3-4 m from the player.
   Commanders, bosses, siege walkers and running pack plays keep what they have.
2) scripts/enemies/zone_fence.gd: a telegraphed line (1 s warning), about 5 m long, standing about 4 s. Crossing it costs a small hit and a short slow, never Bind. It can be jumped, broken with a few blows, or walked round. Its own token: one per player, two on Very Hard and up. Region looks: brambles (Saltmere), roots (Gloamfen), a laser fence (Aetherworks; scripts/world/lane_fence.gd has the look), a line of stars (Skyreach). Colours follow the art README: red means danger.
3) There is always a way out: at any moment at least one gap of 90 degrees round the player with no fence, blocker or live circle in it. Never on a course, a bridge, a doorway or another fence.
Done: unit tests for each job, the way out (many seeds), the fence budget and "none in boss fights or sieges"; tools/parry_audit.gd still meets C1's rule on all modes; renders of a crowd with a fence from the game camera in two regions; bench.sh crowd counts. Check: unit tests plus the run python3 tools/sh/scope.py names. Update GDD 17 H, GDD 08 and the enemy-kind skill. Finish with verify-and-ship; hand off if you stop.
```

### F2 Saltmere's first jump course
```
Use lean-session and session-sync. Your step number is 567; don't take another. Skills: jump-course, field-area. Plan: docs/PLAN-revision-1.md, item F2 (read "The owner's decisions" too). Needs steps 561 and 564 (F1) on main: check first.
Saltmere is the first field and has no jump course, though Gloamfen needs jumping. Build one optional course, a broken aqueduct of the drowned kingdom, in new scripts/world/saltmere_courses.gd (model: gloamfen_courses.gd), in the largest empty meadow: roughly columns 33-41, rows 14-23 of SaltmereFlats.MAP (tools/quiet_audit.gd has exact numbers). Its chest can be seen from the track before you start. One idea in four beats on a path that turns and climbs, easy enough for a new player: static, sinking and one log at most, short falls that cost little, a way back after the chest.
It never blocks the route to the Spire, a pack, an event or a siege lane, and it adds itself to the waysides' keep-out list.
Done: validate() and shape_issues() both empty (unit test); the bot crosses it; field_audit.gd clean; the route test from C to E still passes; a render from the track and one on the course. Check: unit tests plus the run python3 tools/sh/scope.py names. Update GDD 09. Finish with verify-and-ship; hand off if you stop.
```

### F3 Three more waysides, and chains
```
Use lean-session and session-sync. Your step number is 568; don't take another. Skills: field-area, jump-course. Plan: docs/PLAN-revision-1.md, item F3 (read "The owner's decisions" too). Needs step 564 (F1) on main: check first and read scripts/world/wayside.gd.
Add three wayside kinds, none with enemies:
- hop trail: pads rise one after another toward a small chest, each sinking behind you (JumpPlatform with skin, raised = false, rise(), sink());
- stampede: a herd of harmless critters crosses the field; run with them and touch the golden one before they are gone (cheap: one MultiMesh, as AmbientLife);
- leaning ruin: a broken tower you climb as it crumbles, the prize on top; a fall costs little.
Then chains: finishing a field event sometimes (about one in three) starts a wayside, with a light that runs from the event toward unexplored ground (FieldArea and Minimap; never reveal the map early).
Done: tools/quiet_audit.gd still meets the 40 m goal; tools/field_audit.gd clean for all fields; unit tests for each kind and the chain; a render of each; bench.sh counts for the stampede. Check: unit tests plus the run python3 tools/sh/scope.py names. Update GDD 09. Finish with verify-and-ship; hand off if you stop.
```

### V2 The other combos
```
Use lean-session and session-sync. Your step number is 569; don't take another. Skills: sfx-rework, sfx. Plan: docs/PLAN-revision-1.md, item V2 (read item V1 and "The owner's decisions" too). Needs step 565 (V1) on main AND the owner's verdict on Shatter; the starting session puts that verdict above this prompt. If it isn't there, ask before building.
On V1's shared layer (scripts/visuals/impact_feel.gd), give each other combo its own moment in picture and sound, as strong as Shatter and unlike it in shape, rhythm and pitch:
- Conduct: a strike from above, then arcs crawling along the ground from enemy to enemy;
- Blight Flare: the body swells, a rolling green fireball, embers that drift and die;
- Sunder: a cleave that splits the ground while armour plates fly off and land;
- Arc Bleed: slashes that leap between enemies in a rhythm you can hear (rose, not red);
- Overload: everything pulls inward, then blasts out with bouncing sparks; robots lose plates.
Each needs a kill version. The two ground reactions in GroupTactics (flashfire, steam) get the same treatment; their red warning circle and timing don't change.
Also a quiet "primed" pulse on an enemy whose status the player's current weapon or ready spell can combo with (Reactions.pending has the pairs; scripts/visuals/status_fx.gd draws on the body): a shape, not only a colour, and at most three enemies at once.
No change to damage, radii or timing. Tells stay readable. Same sound rules as V1.
Done: gallery strips old against new for all of them, the listening page, counts, unit tests as V1. Check: unit tests plus the run python3 tools/sh/scope.py names. Update PLAN-vfx.md and docs/audio/README.md. Finish with verify-and-ship; hand off if you stop.
```

### S1 The siege's heart: a fight you move in
```
Use lean-session and session-sync. Your step number is 574; don't take another. Skills: enemy-kind, creature-animation. Plan: docs/PLAN-revision-1.md, item S1 (read "The siege's heart" under "What was found", and decision 11). GDD 19 (the final fight, steps 75 and 442) and GDD 18 (rules for bosses).
Owner's note: "at the end of the siege event ... it does feel like you're just spamming the attack until it goes away. There's not much interactivity ... it doesn't need to be hard. I don't want players to fail at that stage because that would be annoying. But I do want it to feel like you do have to do a little bit of movement."
You own scripts/world/rot_heart.gd and the heart stage of scripts/world/gate_siege.gd (_damage_heart, heart_phase). Stay out of scripts/enemies/ and the player's files.
1) A weak side: one side of the heart is bare and glowing, the rest is closed under its petals (the Door Core: its shutters). Blows on the bare side do what they do today; blows on the closed sides do clearly less, with a duller sound and a small sign that says why. After a few seconds, or a share of its health, the bare side moves a third of the way round, with a tell that shows where it is going. A shape and a sound mark it, not only colour. It must work for every weapon type: a gun or spell player walks round at their own range, and wards ignore the rule.
2) A reason to step while it is open: one thick root (the Door Core: a cable) sweeps slowly round it along the ground. Walk ahead of it or jump it. Being caught is a small hit and a nudge, never a knock-down or Bind. One at a time, readable from the moment it starts.
3) Something aimed at you in every phase, sacs or no sacs: a slow, single red circle with today's tell.
4) Each phase of all three hearts shows its own move before it can be burst past, as the Door Core already does (_owes_move).
5) Nobody fails here: on Normal the Wardheart can't fall below a small floor during the HEART state, so the siege can't be lost to it. Hard and up keep the risk. Nothing gets a shorter tell or more damage.
Length: about what it is now for a normal kit (measure with tools/siege_run.gd before and after, all three hearts); take the sting of the closed sides out of its health if it runs long. The step 442 rule stays: sacs break as fast as before.
Tests that pin this: test_siege_heart, test_rot_heart_attacks, test_step442, test_ward_heart, test_blight_siege, test_lockdown_siege, test_siege_offers, and the bot's siege in tests/smoke_arena.gd (it must learn to walk to the bare side); change them to the new rule with the reason in the test.
Done: unit tests for the weak side (every weapon type can reach it), the sweep, the phase hold and the floor; renders of the bare side and the sweep from the game camera for each heart, looked at; fight length before and after. Check: unit tests plus the run python3 tools/sh/scope.py names. Update GDD 19. Finish with verify-and-ship; hand off if you stop.
```

### B1 The Gloam Matriarch: gloom pools, pace and the freezes
```
Use lean-session and session-sync. Your step number is 577; don't take another. Skills: enemy-kind (bosses), benchmark, creature-animation, difficulty-mode. Plan: docs/PLAN-revision-1.md, item B1 (read "The Gloam Matriarch" under "What was found", and decision 12). GDD 18, the rules for bosses and her own section, step 391's rework included.
Owner's notes, while fighting her: she "isn't quite interesting enough, so we could probably really work on that"; some of her effects "really freeze up the game"; she needs less delay on her attacks "because there's not enough going on". Agreed idea: gloom pools that spread across the arena and only burn away with fire, so the fight teaches and rewards combos.
You own scripts/enemies/gloam_matriarch.gd, its tests, the MATRIARCH_ block in tuning.gd and a new scripts/world/gloom_pool.gd. Stay out of enemy.gd, group_tactics.gd and enemy_profiles.gd (C1, then C3), reactions.gd, reaction_fx.gd and fx_kit.gd (V1, then V2) and player_controller.gd (C2). If you need a hook there, keep it to a line and say so.
1) The freezes first, because they are a bug. Measure frame times through the whole fight on the real GPU: her entrance, each phase change, the flood, rain, spores, eruptions and the death, first time and second time. A hitch only the first time is a shader or a mesh being built: draw or build it beforehand, behind the arena's door or during her roar. A hitch every time is too much at once: build the pieces when the arena loads, or spread them over frames. Report the worst frame of each before and after. Goal: nothing over 33 ms.
2) Gloom pools, her signature. Her flops, blobs and rain leave gloom that lives longer and creeps outward toward its neighbours; pools that touch join up. Capped, so there is always a clear way across, and slow enough to read. Standing in it hurts as her pools do now.
   Fire burns it: a fire spell, a Burn from any source, or a fire weapon's blow lights a pool, and the fire runs through every pool joined to it. The bigger the web, the bigger the blaze; if she is standing or sunk in it, she takes a real hit and break gauge. So the player chooses: clear the floor early, or let it grow and lure her in. Flashfire already means fire on poison: use its look, sound and name so it reads as the same rule. Its circle warns you before it goes.
   No build is stuck: pools still dry up, only slower than now; heavy blows push a small one back; and the arena offers fire of its own (an ember bloom or a brazier that lights what you knock it into, as breakables do elsewhere).
3) Pace. Cut the dead air, never a warning: a shorter quiet between moves in each phase, less time getting up, and something small to answer while she recovers or is out of reach (a blob, a wave, frogs already on the way). Her openings stay generous: they are the reward. Two threats at once must be readable together and leave a way out. Measure seconds between threats before and after, each phase, on Normal and Hard.
4) Each phase asks something new of the gloom: Lily teaches it (one or two pools and a source of fire in plain sight, plus one tip), Bloom spreads it, Rot Tide sets it against the tide. Don't add moves for their own sake: she has plenty. Drop or merge one if the fight gets muddled, and say which.
Keep: her break gauge, sac, pillars, frogs, RoyalPressure's hold, the retry (clear_arena frees everything), both Distortion twists, Hard and up, and the fight length targets of GDD 09. She may get harder to stand still against, not harder to survive on Normal: compare damage taken and win rate with tools/boss_hits.gd and the balance run.
Tests: test_gloam_matriarch, test_blightroot, the region bot (tests/smoke_arena.gd --region gloamfen --at dungeon), which must learn to use fire or wait the pools out. Add: pools join and stay under the cap, there is always a clear path, fire clears a web, every form and weapon type can clear or outlast it, a retry leaves nothing behind.
Done: the tests; frame times and seconds between threats before and after; renders of a small pool, a joined web, the blaze and her caught in it, looked at from the game camera. Update GDD 18 and the Compendium page. Check: unit tests plus the run python3 tools/sh/scope.py names. Merge when green, then END by telling the owner what to try in the fight. Finish with verify-and-ship; hand off if you stop.
```

## Batch 3

### O1 Ordeals: the rules, and Saltmere's
```
Use lean-session and session-sync. Your step number is 571; don't take another. Skills: field-area, ui-feature, item-economy (old saves), enemy-kind. Plan: docs/PLAN-revision-1.md, item O1 (read "What was found" on the skill tree and decision 8 too). GDD 22 "Passive trees (per form) and ascendancy". Needs steps 562 (C1), 563 (C2) and 567 (F2) on main: check first.
Owner's note: "you can just buy all the skill tree nodes and you don't really feel like you have to work for it ... getting more nodes behind interesting gameplay challenges". On Path of Exile's ascendancy trials: "a little arduous, but it feels like something you work for".
1) The kit, scripts/world/ordeal.gd: a landmark in open field you can see from the track, a door that asks first (MenuScreen.ask) and says what the Ordeal tests and pays. A sealed ring, 2-3 minutes, a clear goal on the HUD. Falling or leaving puts you back at the door at once with the health you entered with: no lost shards, no walk back, as many tries as you like. A harder version on Hard and up. Wins are saved per region and version, read with a default. It joins the waysides' keep-out list (F1), and never stands on the route, a siege lane, a pack, an event or a course.
2) The rules (decision 8 has them in full): PassiveTree.buy_blocker refuses a form tree's keystone until any Ordeal is won, and says where to go; element trees are unchanged. Ascendancy points: +1 for each Ordeal, +1 for its Hard version, MAX_POINTS stays 6. The points per win are Tuning numbers, and the owner may change them after playing; a later region adds its Ordeal as a row of data, with no new rules code. Drop the feats that are only a boss kill (leviathan, matriarch, zero); keep the rest.
3) Old saves lose nothing. Points are worked out, not stored, so when a save without the new field loads, work out what the OLD feat list gives and keep it as a floor; a save that owns or has owned a keystone counts as having the keystone gate open. Test with saves from both sides.
4) Challenge Runs: Nothing Given has no trees; every other run follows the same rules. Tools and presets that buy keystones (build_stages, build_table, gun_table, build_dump, BuildPresets) must still work.
5) Saltmere's Ordeal tests parrying: a small arena where a crowd attacks in the rhythm of step 562, and what counts is parry chains, not kills. It can be won at the level and kit a new player has when they first cross the field, by someone who has learned to parry, and never by holding block. Hard's version is faster and mixes red circles in.
6) Players hear of it once: a tip through later_cards.gd, a line in the quest log, a Compendium entry, and the ascendancy page lists the Ordeals.
Tests that pin this: test_ascendancy, test_passive_trees, test_build_presets, test_tree_hubs, test_compendium, test_step529, test_step539; change them to the new rule with the reason in the test.
Done: unit tests for the rules, old saves, retries that cost nothing and the Ordeal's win; a render of the landmark from the track and of the arena; the bot's Saltmere route still passes. Check: unit tests plus the run python3 tools/sh/scope.py names. Update GDD 22, GDD 09 and the field-area skill. Merge when green, then END by asking the owner to play Saltmere's Ordeal: O2 waits for what they say. Finish with verify-and-ship; hand off if you stop.
```

### O2 The other three Ordeals
```
Use lean-session and session-sync. Your step number is 572; don't take another. Skills: field-area, enemy-kind, jump-course. Plan: docs/PLAN-revision-1.md, item O2 (read decision 8 too). Needs step 571 (O1) on main AND the owner's word on Saltmere's Ordeal; the starting session puts it above this prompt. If it isn't there, ask before building. Also needs 566 (C3), 568 (F3) and 569 (V2) on main.
Build three more on scripts/world/ordeal.gd, each with its Hard version, each 2-3 minutes, each dressed for its region:
- Gloamfen tests status combos: guardians whose shell only a combo cracks. The arena gives you what you need (blooms or braziers that put a status on whoever is hit beside them), so no build is locked out.
- Aetherworks tests movement: a run through moving laser fences and jumps (JumpCourse, lane_fence.gd), against the clock.
- Skyreach tests all three: parry a guardian open, combo it, cross to the next.
Failing costs nothing, as O1. Each can be won with a normal kit for its region, by every form and weapon type.
Done: unit tests for each win and for "every weapon type can finish it"; validate() and shape_issues() empty for the jumping parts; field_audit.gd clean; the region bot runs still pass; a render of each landmark and arena. Check: unit tests plus the run python3 tools/sh/scope.py names. Update GDD 09. Finish with verify-and-ship; hand off if you stop.
```

## Batch 4

### Z One more enemy, balance and speed
```
Use lean-session and session-sync. Your step number is 570; don't take another. Skills: balance-pass, benchmark. Plan: docs/PLAN-revision-1.md, item Z (read "The owner's decisions" too). Needs every item above it in the plan's table on main: check first.
1) Owner's request: spaced attacks make each exchange a little easier, so every regular fight gets one more enemy, on every mode, "across the board and then dial it back later if necessary". One Tuning table, EXTRA_BODIES, with a number per place (field pack, field event or ambush, dungeon wave, siege wave, Fault, Long Wager), all 1, so each can be turned down alone. The places: Encounter.pack and Encounter.waves (scripts/enemies/encounter.gd), DungeonBase._ambush and _trigger through _hard_mix (scripts/world/dungeon_base.gd), GateSiege.wave_entries (scripts/world/gate_siege.gd; the heart stage gets no extra runners or elites). Several dungeon triggers are built from Encounter.waves and then pass through _hard_mix: make sure a wave never gets the extra twice (unit test). Pick the body from the recipe's extras, or the wave's most common regular kind, so the fight keeps its idea; never a commander, Elite, mimic or underling. Boss and mini-boss waves get none (GDD 18). Raise what caps it (BUDGET is 11 on Normal, the SIZES bands). Timed rooms (the Trial of the Tide, 50 s, and the others) get time to match. Tests that pin counts: test_threat_points, test_step41, test_step45, test_step397, test_gloamfen, test_aetherworks_field, test_skyreach_field, plus the siege and dungeon tests.
2) Measure: tools/parry_audit.gd against step 562's saved BEFORE numbers, tools/balance_run.gd on a field with its siege and a dungeon, all modes. Say what the extra enemy does to shards, gold and XP a run too (more kills, more pay). If a skilled player now takes clearly less than before, raise regular damage or shorten cooldowns. Never shorten the gap between attacks or a tell. One small tuning diff with the numbers beside it in GDD 09.
3) Speed: bench.sh crowd, flock and a field with waysides, before and after. The crowd scenario was already near its budget; if the extra enemy goes over, say by how much and find the cheapest saving.
Check: unit tests plus the run python3 tools/sh/scope.py names. Finish with verify-and-ship; hand off if you stop.
```

### E1 Shards, patch notes and a build
```
Use lean-session and session-sync. Your step number is 573; don't take another. Skills: balance-pass, item-economy, playtest-round (section 3), docs-sync, setup (Windows build). Plan: docs/PLAN-revision-1.md, item E1 (read "What was found" on the skill tree and decisions 8 and 9 too). GDD 22 "Economy targets". Needs step 570 (Z) on main: check first.
Owner's note: "I really scaled down the gold that was generated because it was insane. But we never really dialed back the shards."
1) Measure first: shards from one trip and clear in every region on Normal, then Hard, by source (enemies, events, goals, dismantling), with the extra enemy in. GDD 22 only has region 1. Put the table beside GDD 22's old one.
2) Then set what a player can own as they enter each region. Since step 576 a tree stays open after evolving (decision 13), so count both trees. Default targets: about 5 nodes entering Gloamfen, about two thirds of a form tree at the end of Normal, the whole tree some way into Hard. Reach them with the smallest change: first the shape of the price curve (early nodes dearer, late ones cheaper: TREE_COST, TREE_CLIMB), then income. TREE_CLIMB is shared with the element trees, and chips and fusion spend shards too: check both. Shards already held or spent stay as they are.
3) Patch notes for players in PATCH-NOTES-revision-1.md, from what merged, with real numbers. Then docs-sync (README, ROADMAP, this plan's Status column) and a Windows build with tools/sh/export.sh. Give the owner the build and a short list of what to feel for: chaining parries, fences, waysides, each combo, the Ordeals, how fast the tree fills.
Check: unit tests plus the run python3 tools/sh/scope.py names. Finish with verify-and-ship; hand off if you stop.
```

## Batch 5: Apex (shelved for later)
**Shelved by the owner on 28 Dec 2026; kept in the roadmap.** Revision 1 is finished without it. Don't start A1 until the owner says so.

What it should be, before A1 fills it in. Defaults unless marked as the owner's.
- **Who it is for:** a player who has won all four Ordeals in their Hard versions and meets the form's own gate. GDD 02's Apex gates (Lv 35, tech 900-1,100,
  "Ashen Spire") are old drafts: players now enter Skyreach at about level 51, and that dungeon doesn't exist.
- **The gauntlet (owner: remix the regional Ordeals, harsher rules):** one run of about 8-10 minutes. Each room mixes two skills that were tested apart: parry chains
  between moving laser fences, combo-only shells on ground that falls away, and so on. No healing between rooms. A fall sends you to the first room. It still costs no shards.
- **The uber boss (owner):** its own fight, seen nowhere else, by GDD 18's rules: tells you can read, openings its own moves make, three phases that change the arena,
  no padding adds. The first phases each ask for one of the three skills, the last for all of them. Once you reach it, you can try it again from its door until you leave.
- **The payoff:** the boss falls and you evolve there in its arena, not back at the camp shrine. The Apex form brings its own tree, trait and ascendancy (GDD 22).
- **Double reactions** (owner, 29 Dec 2026, for later): one hit from an Apex form can set off more than one reaction when the enemy holds several statuses. Since step 597 all 21 pairs react, but a landing status makes only one (the first in `Reactions.PAIRS`), then the enemy has a 3 s pause (`Tuning.REACTION_CD`). A1 decides how many, whether every Apex form has it, and how the damage is kept in check.
- **Difficulty:** a huge step above the other Ordeals, from what it asks of you, not from health bars. It scales to your level, so it can't be out-levelled.

### A1 Apex: design and boss concepts
```
Use lean-session and session-sync; claim the next free step. Skills: research, enemy-kind (bosses), creature-model (looks). Plan: docs/PLAN-revision-1.md, decision 10 and "Batch 5". GDD 02 (evolution), GDD 18 (rules for every boss), GDD 22 (trees, ascendancy). Model for the document: docs/PLAN-new-forms.md. Needs step 572 (O2) on main and what the owner said after playing the Ordeals.
Owner's request: Apex form trials that remix the regional Ordeals under harsher rules, ending in a specific uber boss, "much more difficult" than the others; reaching the form should feel like the payoff.
Write docs/PLAN-apex.md, no game code:
1) Research how other games do a capstone trial and its boss (Path of Exile's Uber Lab and Izaro first), one search per game.
2) Three boss concepts that fit the world, each with a one-line idea, its look, its three phases and how each phase uses parrying, combos and movement. Recommend one.
3) The gauntlet room by room, on scripts/world/ordeal.gd; where its door stands; what it costs to fail.
4) The Apex forms: one for each of Pyrefang, Magmaul, Flarelock and Ashveil to start with, archetype, stats, trait, spell, weapon group, tree and ascendancy in outline, and gates that fit today's levels. Characters already evolved must be able to reach theirs. Say what order to build them in and what one form costs to make. Every design includes the double reactions above.
5) What the later stages need: how MAX_POINTS and the trees work with a second evolution, and what old saves read.
6) Prompts for A2 (the boss), A3 (the gauntlet) and A4 onward (a form each), each standing alone as in this plan.
END by asking the owner to pick the boss and the forms. Docs only: no unit tests needed. Finish with verify-and-ship.
```
