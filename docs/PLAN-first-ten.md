# The first ten minutes: practice ring, first-time prompts, a story opening (plan, not built)

Owner's ask (22 Dec 2026): plan the first ten minutes. It builds on [GDD 21 §6](gdd/21-polish.md) (O1 ring, O2 field prompts, O3
evolution explainer) and roadmap Phase 3. Facts in section 1 are read from the code on `main` at step 437. **Times and text are
proposals: nothing here has been played.** Section 6 lists the choices that are the owner's.

**The aim:** a player who has never seen the game is fighting within a minute, has guarded, parried and stepped out of a red circle before
the first real pack, always knows the one next thing to do, and ends minute ten wanting the Spire.

## 1. What a new player gets today

| Moment | In the code today | Trouble |
|---|---|---|
| New Game | a 4 s camera sweep, "FRONTIER CAMP / The last light before the Shardfall" (`IntroSequence`) | says nothing about who you are or what the Shardfall is |
| Spawn | on the camp's north terrace, facing the Realm Portal (`FrontierCamp.SPAWN`) | the five devices round you (Distortion Engine, Fault gate, Mode Stone, Long Wager, Deep shaft) are all for later; only the shaft looks shut |
| First words | one message, 10 s: gear up at the stalls, check your bag, take the portal, cross to the Spire | four jobs at once, in the log, then gone |
| Goal line | "Hunt: Gristlehop 0 / 10" (the first unfinished goal) | not the next thing to do |
| Kit | Longblade, Double-Head Axe, Handcannon, 3 HP disks, a Gate Disk, 200 gold, **no armor** | nothing says armor is missing; a Common core starts at 120 gold |
| Teaching | the Controls list (H) | guard, parry, charge and weapon swap are never taught |
| Arrival in Saltmere | an event spot on the track **20 m** from the portal home; 7 of 9 spots are filled each trip | on 27% of trips it is a straight fight (Elite pack, rockslide, burrow or colour pack), on 40% counting a bloom surge or a guarded scout (simulated from the roll), before the first normal pack |
| First pack | about 45 m from arrival: 3 Gristlehops and a Mirebulb at Lv 3; you are Lv 1 | 40% of the time a Warcaller leads it and brings a Warden or a Mender |
| Also possible | a hunt (25%), a Rampager by a pack (20%), a bounty post | systems on top of systems on trip one |

**So the biggest problem is not a missing tutorial; it is that the first trip rolls the same dice as the fiftieth.** That is also the cheapest part to fix.

## 2. The ten minutes, beat by beat

| Time | Beat | The player learns |
|---|---|---|
| 0:00-0:25 | **You wake.** Black, three short lines, light gathers into your creature on the ring's floor | who you are |
| 0:25-3:00 | **The practice ring** with Wren: six lessons, each done by doing it | move, hit, charge, guard, parry, get out of red |
| 3:00-4:30 | **The camp, one errand:** buy a core at the Armory, put it on, go to the lit portal | shop, equip, where the portal is |
| 4:30-5:15 | **Saltmere:** the Spire on the horizon; a lost traveller gives you disks | talk, quick slots, the long goal |
| 5:15-6:30 | **The first pack**, always without a commander | a real fight; a weapon drop; a level |
| 6:30-9:00 | **On down the track:** the chasm bridge, a bloom, a chest, a bag prompt for the new weapon | gathering, comparing gear, swapping weapon |
| 9:00-10:00 | **The hook:** past the bridge Wren calls: the Spire has started to hum | why to go on |

## 3. The practice ring (O1)

**Place.** The camp's free south-east corner, about `ORIGIN + (19.5, 0, 13.5)`, radius 6 m: a low alloy ring with a gate. One lamp moves.
It stays in camp for good: come back any time to try a weapon.

**The Practice Frame.** A camp automaton on a post: slow, big tells, can't be killed, can't take you below 1 HP. Only one lesson card shows at a time,
with the player's real bound button. A lesson ends when it is *done*, with a chime and a tick.

| # | Lesson | Card | Done when |
|---|---|---|---|
| 1 | Move | "Walk into the light." | you reach the lit spot |
| 2 | Hit | "[Attack] to strike. Keep going for a combo." | one full combo lands |
| 3 | Charge | "Hold [Attack], let go when the ring fills." | one charged blow lands |
| 4 | Guard | "Hold [Block]. A guard takes most of the blow." | two blows guarded |
| 5 | Red means move | "Red goes through your guard. Step out of it." | two red circles avoided |
| 6 | Parry | "Press [Block] just as it lands." | one parry |

- **Red before parry:** specials go through a guard, so this is the lesson that keeps a new player alive. It isn't in O1's list; it should be.
- **Nobody gets stuck.** Parry is a 0.28 s window. After four misses the Frame slows down; after eight Wren says "It comes with time" and the gate opens.
- **Weapon swap** (in O1's list) moves to the field, when a second weapon is worth drawing.
- **Skipping:** the gate can always be used. It asks once ("Leave without practising?") and then ends every ring lesson.

## 4. Prompts, the camp and the field

**The lesson card.** One small card, low in the middle above the use prompt, never in the message log. One at a time, never during a boss, siege or
menu. Shown once per save. An option **Tips: On / Off**.

**First-time prompts in the field (O2)**

| Prompt | Shown when | Text |
|---|---|---|
| Disks | below 50% HP with an HP disk | "[Disk 1] drinks an HP Disk." |
| Shooter | the first enemy shot in the air | "Guard stops shots too." |
| Bloom | 8 m from the first aether bloom | "Aether bloom: [Use] gathers shards." |
| New gear | the first drop better than what you wear | "[Bag]: something better than you're wearing." |
| Swap | two favourites and a kill with one | "[Swap] draws your other weapon." |
| Tech | the first tech gain that opens something | "You get better at what you use." |
| Knocked out | the first fall | "You lose some carried shards. Banked ones are safe." |

**The camp goes quiet.** A device you can't use yet is dark, off the map and says when it wakes, the way the Deep's shaft already does
("Boarded up..."). Each lights when it opens, which makes every unlock something you can see in camp.

| Device | Wakes with |
|---|---|
| Distortion Engine | the first cleared dungeon |
| Mode Stone, Long Wager | the first Zenith Sovereign kill |
| Aether Fault gate | the Sovereign on Nightmare |
| Blightwell | the first cleared dungeon (proposed) |

**First steps on the goal line.** Four small goals come before the hunts: *Leave the ring*, *Wear a core*, *Step through the Realm Portal*,
*Beat your first pack* (30 shards each). They use the ledger as it is.

**The gentle first trip.** Until the first pack is beaten (so a knocked-out player gets it again):
- no hunt, no Rampager, no bounty post, and no commander in the first pack;
- the spot by the portal is always the **lost traveller** (2 HP disks and an MP disk); the others roll only quiet kinds (meteor, well, cairns, trader; not the satchel, whose false trails can spring an ambush);
- the first pack always drops one weapon better than the starting ones, of a type you own;
- enemy levels stay at 3-8 (the owner's step 209).

## 5. The story opening

**Premise** (fits GDD 01 and [PLAN-knellborn](PLAN-knellborn.md)): the Zenith Sovereign took the sky, and it has been falling as shards ever since. That is the
Shardfall. Where shards pool, something wakes. Most of it wakes sour. You didn't, and the camp would like to know why.

**On black, over the light gathering** (about 12 s, any button skips):
> The sky is falling. It has been for years.
> Where its light lands, things wake up.
> Last night, in the yard behind the camp, it was you.

**Wren, in the ring** (plain text and the existing `Npc` talk; no cutscene, no voice):
- *Waking:* "You're up. And you're not trying to bite me. That's new."
- *After the ring:* "You'll do. Get a core on before you go, the Armory's across the plaza. Then the portal."
- *The hook, past the first bridge:* "Wren here. The Spire's humming again, louder. It started when you woke up."

That last line gives the Drowned Spire a reason. The rest of the chain (gate, siege, Spire, closing beat, quest log) is roadmap step 11 and **not in this plan**.

## 6. The owner's choices

| | Question | Default | The other way |
|---|---|---|---|
| **Q1** | Where does a new game start? | in the ring, in camp | a small glade of its own outside: stronger first picture, but a new area to build and light |
| **Q2** | Devices you can't use yet | dark, with a line saying when they wake | hidden until they open: calmer, but the terrace looks empty |
| **Q3** | First enemies | keep Lv 3, take the commander out | Lv 1-2 on the first trip: safer, but levels then jump |
| **Q4** | The first core | bought with your own gold | a gift from Wren: quicker, but doesn't teach the shops |
| **Q5** | The premise | as in section 5 | your own words; only F5 depends on it |

## 7. Catches found while planning
1. **The Frame has to be an `Enemy`.** `PlayerController.receive` only guards and parries hits that come from one. So it must be kept out of what enemies
   touch: XP, tech (GDD 09 says the yard gives none), drops, kill counters, the Compendium's met list (`Records.scan` reads the scene) and the
   parry count, or the ring farms "Parry 10 hits".
2. **Event spots are listed from the top of the map,** so the one by the portal is the *last* entry of `forced_events`, not the first.
3. **`forced_rampager` isn't passed on.** `TestArena.build_field` hands over events, hunt and bounty only.
4. **Bots start fresh too.** The opening may only run when the game came from the title (`IntroSequence.pending`), or every smoke, balance and
   screenshot run changes.
5. **Old saves must never see it.** Only a new game sets the opening flag; a save without it counts as done. `quests_done` can hold the flags, so no new save field.
6. **Quitting mid-ring:** the camp autosaves, so a load has to put you back in the ring at the first lesson not done.
7. **GDD 03 says the parry window is 0.2 s; `Tuning.PARRY_WINDOW` is 0.28.** The page is out of date.

## 8. Rows
One row, one session. F1 and F2 help every new player even if nothing else is built.

| Row | What | Main files | Skill | Check |
|---|---|---|---|---|
| F1 | **Gentle first trip:** the opening flags, forced quiet events, no commander, the sure weapon drop | new `scripts/opening/opening.gd`, `test_arena.gd`, `field_area.gd` | `field-area` | unit (200 first trips built: no fight before the first pack), `--smoke` |
| F2 | **The quiet camp:** sleeping devices, First steps goals, the shorter first message | `frontier_camp.gd`, the device scripts, `goals.gd` | `ui-feature` | unit, `--smoke`, one render |
| F3 | **The lesson card** and the Tips option, with real button names on keyboard, Xbox and PlayStation | new `scripts/opening/lessons.gd`, `hud.gd`, `option_rows.gd` | `ui-feature`, `settings-option`, `menu-fit` | unit, one render |
| F4 | **The ring and the Practice Frame:** place, model, moves, six lessons, the gate (needs F3) | new `scripts/opening/practice_ring.gd`, `practice_frame.gd`, `build_props.py` | `enemy-kind`, `creature-model`, `sfx` | unit (nothing in catch 1 leaks), a bot that finishes the ring, two renders |
| F5 | **The story opening:** the three lines, waking in the ring, Wren, the call past the bridge (needs F4) | `intro_sequence.gd`, `npc.gd`, `test_arena.gd` | `ui-feature` | unit, one render |
| F6 | **Field prompts** (needs F3) | `lessons.gd`, `test_arena.gd` | `ui-feature` | unit, `--smoke` |
| F7 | **Evolution, when it's close (O3):** the forms page already previews both branches (step 350); add one card at about 75% of a branch, pointing there | `lessons.gd`, `evolution_service.gd` | `ui-feature` | unit |
| F8 | **The watch test:** `user://first_ten.log` (local only: a time per beat, falls, lessons missed), fixes from it, docs | `opening.gd`, GDD 03, 15, 21, ROADMAP | `playtest-round`, `docs-sync` | the test below |

**Order:** F1, F2, F3, F4, F5, F6, F7, F8. F1-F6 all touch `test_arena.gd`, so one after another, not side by side.

## 9. How we know it worked
Watch **three people who have never played**, say nothing, and don't help. It passes when all three:
- land a hit within 60 s of New Game;
- leave the ring having guarded and avoided a red circle, within about 4 minutes;
- reach the portal without asking where to go;
- beat the first pack in at most two tries;
- can say at minute ten what they're heading for.

Then ask one question: "Do you want to keep going?" If a beat fails for two of the three, fix that beat before adding anything.
