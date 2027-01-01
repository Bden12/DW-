# The critic on difficulty (1 January 2027, step 700)

Report by `harsh-critic` (skill `studio-review`, `critic.md`), his first. The owner picked findings 1, 2 and 3; built in steps 702-704 (results: GDD 09 "The critic's first three"). 4, 5, 6 and the sacred cows are not judged yet.
**Since step 712 (owner) no number of falls is a goal:** read every "falls N times or fewer" below, and its stopping point, as information only.
A "fall" is a knock-out. "% of max HP" above 100 means healed damage counts too. The fights were played by the balance bot, not a person.

## Checked afterwards, by the session that asked
- **Confirmed** from the raw runs and the code: the boss table, the Leviathan's falls (25 and 32 on Nightmare, 44 of 57 from a blow of a full bar or more; 9 and 9 on Very Hard), the whole-dungeon falls, the disk's flat 450 HP, and who stands in the Sluiceguard's room.
- **Too strong: "their Elites do the killing".** True for Patient Nine (67% of the damage). In Zero's room Elite Gristlehops do 38%. In the Custodian's the floor does most (34%) and his Elites about 30%.
- **Finding 3, the Sluiceguard:** his helpers do most of the damage, but he himself landed 4 of the 5 knock-outs. Taking the Elite out may lower the falls less than hoped.
- **Finding 5 rests on one run.** Its 39 falls in one room look like the 49-fall run step 651 set aside as a bot loop. Play more runs before changing anything for it.
- **Finding 6 disagrees with GDD 22,** which calls Lv 41 and 51 "measured arrivals". His 26-28 is a sum, but the three Hollow clears did end at 19-20. A real save settles it.
- **Finding 1 asks to lower numbers the owner chose** (3.5 and 4.5). They were set without a measuring run; this is the first.

## The report

**THE SHORT VERSION:** Normal peaks at its first mini-boss, goes soft for the whole next dungeon, and up to the third region's final boss the hired help hits two to five times harder than the boss. Above Hard it stops being difficulty: the Nightmare Leviathan killed skilled hands 25 and 32 times in one fight, mostly from full health. First: take the Leviathan off one-shot kills, then make the bosses the danger in their own rooms.

**SCORE: 4/10** (bot)

| Part | Score | Why | What earns +2 |
|---|---|---|---|
| Normal's curve | 4 | First mini-boss beats the next nine bosses on falls | Finding 3 |
| Bosses, regions 1-3 | 4 | Their Elites do the killing | Finding 2 |
| Bosses, region 4 | 6 | The Royals own their fights | Teach the bot to see their moves, remeasure |
| Hard | 6 | Costs about 1.3-1.4x Normal; you wanted 1.5-2.5x | Findings 2 and 4 |
| Very Hard, Nightmare | 2 | One-shots, lottery rooms, no healing | Findings 1, 4, 5 |
| Price of losing | 8 | 10% of carried shards, back to a shrine | Spent disks don't come back; fix that |
| Who it's for | 3 | New and skilled players get the same Normal | Sacred cow 1 |

**The curve.** Normal, one boss alone, average hands, 3 runs each. A "fall" is a knock-out; the bot stands up and fights on.

| Boss, in order met | Damage, % of max HP | Falls | Runs without a fall | Boss's own share | Biggest blow: boss / its helpers |
|---|---|---|---|---|---|
| **Sluiceguard** | **390** | **1.7** | **0 of 3** | 28% | 24 / 38% |
| Leviathan | 268 | 0.3 | 2 | 86% | 65 / 14% |
| Thornwarden | 254 | 0.7 | 1 | **13%** | 10 / 47% |
| Matriarch | 162 | 0 | 3 | 71% | 22 / 4% |
| Patient Nine | 225 | 0.3 | 2 | **20%** | 13 / 45% |
| Custodian | 249 | 1.0 | 1 | 28% | 11 / 44% |
| Specimen Zero | 308 | 1.3 | 0 | **18%** | 19 / 47% |
| Solarch | 253* | 0.3 | 2 | 94% | 28 / 24% |
| Lunarch | 380 | 0.7 | 1 | 43%, floor 42% | 23 / 25% |
| Astrarch | 194* | 0 | 3 | 79% | 23 / 21% |
| Sovereign | 628* | 2.3 | 0 | 80% | 31 / 11% |

*The bot may be blind here: 60%, 41% and 66-81% of this damage came from moves it saw no mark for. I don't judge the Sovereign on it. Falls swing 0-3 a run, so treat neighbours as tied.

## FINDINGS

**1. On Nightmare the first dungeon's boss kills you from full health, again and again.**
- **Proof:** Measured. Skilled hands, estimated "expected" build, 2 fights a mode: **25 and 32 falls on Nightmare, 9 and 9 on Very Hard**. 44 of the 57 Nightmare falls were blows worth a full bar or more.

| Share of max HP | Breach | Volley, each | Sweep | Lunge |
|---|---|---|---|---|
| Hard | 48% | 54% | 73% | 88% |
| Very Hard | 66% | 75% | 100% | 121% |
| Nightmare | 105% | 118% | 158% | 190% |

- **Why it happens:** `LEVIATHAN_MODE_DMG` (`tuning.gd:1981`) multiplies on top of the mode's own damage, for 12.6x in total on Nightmare.
- **Best defence:** you chose 3.5 and 4.5 yourself. But they were set without a measuring run, and this is the first one.
- **Fix:** `[1, 2.5, 3.5, 4.5]` -> `[1, 2.5, 2.5, 2.1]`. By the formula, that gives both modes Hard's blow sizes.
- **Breaks:** GDD 09's Very Hard lines; Overload, which starts from Nightmare.
- **Skill:** balance-pass. **Size:** S. **Proven when:** no uncrit blow is over 90%, and skilled hands fall 3 times or fewer a fight on both modes.

**2. Region 3's final boss is a bodyguard for a rabbit.**
- **Proof:** Measured, table above.
  - An Elite Gristlehop, region 1's hopper, takes 43-47% of your health in one red attack. Specimen Zero's biggest blow on you takes 19%.
  - The Custodian has 7,445 HP; its Elite Cablestalker has 14,112.
  - New hands in the Crucible: rabbits caused 6 of 12 falls.
- **Why it happens:** helpers get the Elite x2, the late-region climb (`REGULAR_DMG_CLIMB`) and playtest 6's red x2 (`BLOW_RED_LATE`). Bosses get none of these.
- **Best defence:** you asked for the Elites, and the fights do hurt. Keep them. But what you learn is "kill the rabbit", not the boss.
- **Fix:**
  - First, a new `BOSS_ADD_DMG` of 0.5 (today effectively 1.0), for the Thornwarden's, Patient Nine's, the Custodian's and Zero's helpers only. Their red blow drops to about 22%.
  - Then, separately, raise the bosses' own blows about x1.5 (Zero: `SZ_DMG_MULT` on Normal 1.8 -> 2.7).
- **Breaks:** the scorecard's boss lines. Between the two changes these fights are too easy, so ship them together.
- **Skill:** enemy-kind, balance-pass. **Size:** M. **Proven when:** the boss and its room deal at least 60% of the damage, its biggest blow beats its helpers', and the total stays within 15%.

**3. The game gets hard, then forgets to for a whole dungeon.**
- **Proof:** Measured. New hands, whole dungeons on Normal:

| | Spire | Hollow | Crucible |
|---|---|---|---|
| Falls | 15 and 9 | 1, 0, 1 | 7 and 5 |

  - The Hollow is softer still for a real player: these runs enter at Lv 13, and shard income suggests about 23.
  - The Matriarch has no clean-run losses, 1.7 disks used, and no blow over 22%.
- **Why it happens:** the Sluiceguard is the parry lesson, but an Elite and a Rare stand in the lesson and do most of the damage. On Very Hard the room holds three of each.
- **Best defence:** skilled hands clear his room without falling, and a mini-boss should bite. He can, himself.
- **Fix:**
  - In `sluice_wave`, no Elite on Normal; from Very Hard, only the first two guards bring one.
  - Separately, a new Matriarch damage multiplier of 1.3.
- **Breaks:** the room's loot, and the `normal_sluice` and `gloamfen_boss` lines.
- **Skill:** dungeon, balance-pass. **Size:** S each. **Proven when:** average hands take 200-250% from the Sluiceguard, and fall about once in the Hollow.

**4. Healing disappears exactly when the game gets cruel.**
- **Proof:** Measured. An HP Disk is a flat 450 (`slice_content.gd:1333`), on a 20 s wait, 10 carried at most:

| | Spire | Hollow, arriving | Aetherworks | Hard | Very Hard | Nightmare |
|---|---|---|---|---|---|---|
| One disk heals | 121% | 94% | 38% | 28% | 18% | 16% |

  - Very Hard's Spire costs skilled hands about 3,100% of max HP (GDD 09). Ten disks return about 180%. Falling over is the real heal.
  - Very Hard isn't scarier blow for blow: a regular's red attack takes 28 / 23 / 28% on Hard / Very Hard / Nightmare. It is longer, with less healing.
- **Best defence:** you cut disks on purpose because they out-healed packs. True early on, and this leaves the early game alone.
- **Fix:** heal the larger of 450 or **35% of max HP**. Nothing changes below about 1,290 HP. Don't build GDD 06's +1,800 Beta disk: that is a full bar on Hard again.
- **Breaks:** the Deep, the Wager, Faults, and Bloodwell (+30% healing).
- **Skill:** item-economy. **Size:** S. **Proven when:** Very Hard falls drop. I expect only 1-3 a run, so this is support, not the cure.

**5. Above Hard, one bad roll decides the run.**
- **Proof:** Measured, one Very Hard Spire, skilled hands: 53 falls, **39 in Ambush C**. It had rolled two Super Elites of 103,883 and 93,810 HP; the Leviathan has 143,405.
  - Chance of at least one Super Elite in that room: about 31% on Very Hard, 39% on Nightmare (from the spawn odds).
  - Earlier passes saw the same spike. Step 651 dropped a 49-fall Ambush C run as "a loop".
- **Why it happens:** a Super Elite has 15x HP, rolled per body, with no limit per room.
- **Best defence:** rare monsters are the thrill, and the bot is bad at reaching flyers; you would do better. But thin builds already lost 17 of 21 Very Hard field fights with one in them (step 431).
- **Fix:** at most one Super Elite a room. Then, separately, `SUPER_ELITE_MODE_HP` `[1, 0.7, 0.85, 1]` -> `[1, 0.7, 0.5, 0.5]`. This is health only: you left Very Hard's Elites alone, and I leave their damage alone.
- **Breaks:** Distorted runs, Overload's ceiling, and loot per minute (up).
- **Skill:** difficulty-mode. **Size:** S. **Proven when:** over 6 Very Hard Spires, no room takes more than 5 falls.

**6. Your mid-game balance tables test a player who doesn't exist.**
- **Proof:** Measured income, my sum. The tables put you in the Aetherworks at Lv 41. Three Hollow clears from Lv 13 ended at 19-20, and kill income from the whole game so far gives about 26-28.

| | Gloamfen | Aetherworks | Skyreach |
|---|---|---|---|
| You arrive at about | Lv 15-16 | 26-28 | 42-45 |
| Field enemies | 22-27 | 38-43 | 54-58 |

  - By the dungeon door you have mostly caught up in regions 2 and 3. So fields are the wall and dungeons the rest stop. At Lv 28, Aetherworks blows take 38% more than the tables say.
- **Best defence:** side content and repeats add levels, and your own save reached 66. Possible; nobody has logged a real arrival.
- **Fix:** no game change yet. In `build_stages.gd`, arrivals 41 -> 28 and 51 -> 45, plus a row for each dungeon door. Your "don't ease region 4" stands.
- **Breaks:** the region start saves and every region 3-4 baseline.
- **Skill:** balance-pass. **Size:** M. **Proven when:** one real save per region confirms or kills it.

## SACRED COWS
**1. Hard only after the whole campaign.**
- It fails its purpose for both ends. Skilled hands fall 0.5 / 0 times in the first two dungeons and must wait roughly 4 hours (the plans' own times, before sieges and deaths). New hands fall about 12 times in the first dungeon with no easier setting.
- **Try:** beating a region's final boss on Normal opens Hard for that region, with loot held at Gamma until the Sovereign falls. Add a gentler option: enemy damage x0.65, changeable at the Mode Stone.
- **Price:** the unlock chain, shop tiers, bag growth, and another set of numbers to keep balanced. Size L.

## WHAT SURVIVED
- **Crowds are fair.** On Normal, 0-0.7% of blows came too close together to parry (1 seed a region).
- **Losing is cheap and clear.** You can afford to be harder.
- **The Royals hold up across modes.** Solarch, Lunarch and Astrarch blows grow gently from Hard to Nightmare.

## THE PLAN
1. Leviathan numbers (1). Run 3 fights on each mode.
2. One Super Elite a room (5). Run 6 Very Hard Spires, then decide on their HP.
3. Disk share (4). Same 6 seeds.
4. Boss helpers down, bosses up (2). Same boss seeds, measured after each half.
5. Sluiceguard, then Matriarch (3).
6. Correct the arrival levels (6), then remeasure regions 3-4 before touching them.

Stop when average hands fall about once a dungeon after the Spire, and skilled hands 3 times or fewer on Hard and 5 or fewer on Very Hard. The last two are my proposal; Very Hard has no goal today, only a line that tolerates 23.8 falls.

## ASK THE OWNER
1. Play Patient Nine or Zero. What were you watching when you got hurt: him, or the rabbits?
2. Note your level on first entering the Aetherworks and the Skyreach.
3. Play one evening with the fight log on, so the bot can use your hands instead of guessed ones.

## WHAT I COULDN'T SEE
- No person's data. Every fall count is a bot that can't learn, bait or kite, so trust gaps between places more than levels.
- Hard and above use estimated builds. Very Hard's whole Spire is one fresh run; the Nightmare Spire was not run.
- Small sets: 3 runs a boss, 2-3 a dungeon. One Crucible run got stuck and is left out.
- Single-boss runs start at the top of each zone's levels, except the Sovereign's (Lv 51 against 65, harsher than a real arrival).
- Not judged: sieges, the Deep, second floors, Faults, or a field at the corrected level (I started that run but it ignored the level, so I dropped it).
- None of the fixes has been tried.
