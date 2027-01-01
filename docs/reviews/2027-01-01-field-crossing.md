# Is crossing the fields worth it? (1 January 2027)

All five reviewers and the harsh critic looked at this separately, then the advisor tested the combined plan. Nothing in the game was
changed, and **the owner has since chosen all four stages in order** (steps 719-722; verdicts in `.claude/skills/studio-review/verdicts.md`). Written against `main` 2b9d3d3.
Labels: **Read** (in the code), **Seen** (in a render), **Sum** (worked out), **Measured** (an earlier measured run), **Guess**.

The owner's words: "I find our endgame modes and stuff really fun and they have a purpose and there is stakes on the line. Progressing through
the areas through to the dungeons seems less rewarding in some way. Also a lot of random events give you basically nothing in small amounts of
shards and stuff too. I want players to feel like traversing the areas is worth it."

## The short version
You are right about the events, and it is a fault in the numbers: their pay never grows, so **from region 2 on, finishing one pays less than one ordinary kill**.
But the fields as a whole are not poor. They pay about what their dungeons do, nearly all of it from kills and the siege. So "more rewards
everywhere" is the wrong cure. Fix what an event is worth, then give a crossing **one thing that builds up, can be lost, and pays out at the gate**.

Score from the critic: **4/10** (things to do on the way 8, total pay 6, variety 5, event pay 3, stakes 3, reason to cross again 2).

## What to keep
- **The Bounty** (three of the six named it): you pick the risk, see the pay, and it grows while you wait. The model for everything below.
- **The Ordeals**: a real test, with a prize only the field has. They simply run out.
- **Pace.** The critic expected dead walking and did not find it: no quiet stretch over 42 m (Measured, 3 trips a field).
- **The burst when an event ends** is big enough already. Don't make it louder.

## Findings, worst first

### 1. An event pays less than one kill
A plain enemy pays 4 shards x its level; an event pays a fixed number in every region and mode (Read: `field_fights.gd:9-16`, `bloom_surge.gd:20`, `test_arena.gd:991, 2053`). Sum, on Normal:

| Worth, in plain kills | Saltmere (Lv 3) | Gloamfen (22) | Aetherworks (38) | Skyreach (54) |
|---|---|---|---|---|
| One plain enemy, shards | 12 | 88 | 152 | 216 |
| Bloom surge, 70 shards | 5.8 | 0.8 | 0.5 | 0.3 |
| Colour pack, 45 | 3.8 | 0.5 | 0.3 | 0.2 |
| Burrow ambush, 25 | 2.1 | 0.3 | 0.2 | 0.1 |
| Uncovering the whole map, 75 | 6.3 | 0.9 | 0.5 | 0.3 |

Finishing an event gives no XP either (the kills inside it do). In Gloamfen, events, waysides and crystals are about 5% of the trip's shards at most. Dungeon events have the same fault: they grow by mode, never by level.

**Fix:** price every finish in kills at the field's level: surge 6, meteor 5, colour pack 4, rockslide and burrow 3, a whole wayside 2, a bloom 1, the
hunt's heart 6. Saltmere on Normal stays about as it is; a Gloamfen surge goes from 70 to 528. Gold stays alone. Dungeon events use the same rule. Size M.
**Done when:** a test shows every finish worth 2 to 6 kills in every region and mode.

### 2. Nothing on the way adds up, and nothing is at stake
| | You push | You can lose |
|---|---|---|
| Long Wager | waves | the whole pot |
| Aether Fault | the clock | the tier gain |
| The Deep | depth | half your deepglass |
| **A field** | **nothing** | 10% of carried shards, and the trip |

The field has the downside without the upside. Nothing in the siege or the dungeon knows what you did on the way (Read).

**Fix: the gate chest.** Every event you finish lights a lamp, shown on the HUD. One chest at the dungeon gate gets better with each lamp: a real prize at 3, the best at 5.
- One **better** piece, not more items. It replaces some of the field's standing chests (5 / 5 / 9 / 10 a field) and the whole-map chest, which today appears back at the portal home.
- A knock-out or going home puts the lamps out. Arriving by waystone is still allowed, with no lamps.
- A failed event never lights one. The trader and the well don't either: they ask nothing of you.
- In regions 1 to 3 it pays once the gate is open, so the first siege is the last risk, and later walks pay on arrival.
- The linked waysides already approved (ROADMAP, "More fun ways to cross the fields") can light lamps too.
- Capped at 5 of 7 so it is a choice, not a checklist.

Size L; **prototype in Saltmere only** (M). This is a design **Guess**: five of the six proposed some form of it, but they shared a brief and read the same roadmap row, and nobody has played it.

### 3. After the first siege win there is no reason to walk
One siege win opens the gate waystone for good, on every mode (Read: `test_arena.gd:459, 1272`). No job or Ledger goal mentions an event, a bounty or exploring. Keep the hop; the walk needs to be the other good choice. Finding 2 does most of it; job-board counts ("finish 4 field events") are a small extra. Size S.

### 4. The prizes look like pocket change
Seen: [img/field-prizes.jpg](img/field-prizes.jpg). 18 shards and 70 shards are the same crystal, and 70 gold is one thin coin. Read: the surge's crystal **shrinks** when you win, 1.8x to 1.0x (`field_event_kit.gd:112, 194`), and dropped shards stop at 6 pieces.
**Fix:** crystal size follows what is inside, the won one stays big, gold spills as several coins, the hidden chest gets its own shape. Size M.

### 5. The screen never talks about your trip
- The HUD box in a field shows the **dungeon's** record. Nothing shows events done or how much you have explored.
- Events open with the danger and never the prize, and end with only "Event complete: <name>".
- **Fix:** that box reads "Saltmere Flats, events 3 of 7, explored 50%"; an event names its prize at the start and what you got at the end. Only after finding 1, or it advertises small change. Size M.

### 6. You never see where you are going
Seen: [img/field-places.jpg](img/field-places.jpg). Standing 14 m from the Spire, the Hollow, the Crucible and the Dawn Sanctum, the screen shows only ground. The Skyreach citadel already has the cure: a camera that sinks and pulls back as you arrive. Top right is the same idea tried at the Spire. Size M for the gates.

### 7. Smaller things
- Most event fights can't be done well or badly: breaking the Elite's banner or ignoring it pays the same. One shown "clean" goal each. Size M.
- On Normal the last pack of a field is no higher level than the first. Size M.
- Gloamfen and the Skyreach have no events of their own; traveller and scout, and rockslide and burrow, are near copies. Size M to L.
- A won Ordeal's landmark doesn't stay lit, and nothing in the first three fields changes when the boss falls. Size S to M.

## Plain faults (found on the way, all Read)
| Fault | Where |
|---|---|
| The hoard escapes, or the wisp goes out, and the game says "Event complete" with the success chime | `field_event_kit.gd:318-320, 335-339`, `test_arena.gd:1689` |
| "Enter the Spire?" never shows your best time: it asks for `best`, the save holds `best_time` | `test_arena.gd:1363` |
| The portal and Tamsin say to touch the gate waystone once. In regions 1 to 3 touching it starts the siege, and it only attunes on a win | `game_menus.gd:3216`, `gate_siege.gd:314` |

## Build order
| Stage | What | Size |
|---|---|---|
| A | The three plain faults | S |
| B | Event pay in kills (1). Judge it in **Gloamfen**: Normal Saltmere is the one place the old pay worked | M |
| C | Prizes that look their size (4), and the trip on screen (5) | M + M |
| D | The gate chest, **Saltmere only** (2). Play it on Normal and Hard. Not walking by choice after that? Then it is wrong: don't build it in the others | M |
| E | Later: gate views (6), jobs (3), the smaller things (7), the other fields | L |

B cures "basically nothing". Only D answers "worth traversing".

## For the owner to decide
1. Which stages to build (default: A to D in order).
2. Where the event pay comes from: ordinary field packs paying a fifth less, so the total stays level (default), or let field income rise a little.
3. Is losing the lamps on a knock-out the kind of stake you want (default: yes), or should they be safe?
4. Should the waystone attune on the first touch, as the text promises, or should the text change (default: the text)?

## Where the reviewers disagreed, and how it was settled
- **Event pay.** The systems designer's formula (shards x level / 8) leaves a burrow under one kill, failing its own test of two. The critic's prices in kills are used.
- **A Gloamfen kill** is 88 shards, not the 64 in the systems designer's table, which left out `*_LEVEL_BONUS`. The pay is worse than that report says.
- **Dungeon boons, or carrying the chest in for the boss to pay:** left out. They touch dungeon balance retuned today (steps 710, 715), and the critic doubted the choice was real.
- **Seven lamps for the best prize:** lowered to five, or it asks you to do everything.

## Not known
- Nobody timed a crossing against a dungeon, so there is no "pay per minute" here.
- Field income on Very Hard and Nightmare was never measured. The Normal and Hard figures are step 573's bot runs.
- Nobody played it. The Skyreach has several doors and no siege, so where its chest would stand is open.
