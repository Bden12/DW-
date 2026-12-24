# The first ten minutes: a falling star, a villager and your first armor (plan; T1 to T7 built, T8 waits for the watch test)

Owner's ask (22 Dec 2026): plan the first ten minutes. It builds on [GDD 21 §6](gdd/21-polish.md) and roadmap Phase 3. **The owner answered the
first draft's questions the same day** (section 1), and this version is written round those answers. Facts about today's game are read from the
code on `main` at step 437. **Times, names and spoken lines are proposals: nothing here has been played.**

**The aim:** a new player is moving within half a minute, has fought, guarded and stepped out of a red circle, is wearing armor they won, knows
where the Compendium is, and walks into camp knowing the one next thing to do.

## 1. The owner's calls

| Question | Decided |
|---|---|
| Where a new game starts | **A small intro zone of its own.** The star lands, you come up out of it and start moving |
| Who teaches | **A villager who sees it happen**, is amazed, then guides you through the rest |
| How you learn to fight | **A couple of real enemies turn up** and you defend yourself. (This replaces the practice ring and its dummy) |
| First armor | **Those enemies drop your first core and board** (not bought, not a gift) |
| Explaining it | **The game pauses with boxes** about armor and gear, then points you to the Compendium |
| The Compendium | **Finding your way to it is part of the tutorial**, and it gets a **new player section** with all they need to start |
| Devices you can't use yet | **Dark, with a line saying when they wake** |
| Saltmere's first enemies | **Left alone.** The new zone does the teaching |
| The story | **Yes**, the sky falling as shards |

## 2. What a new player gets today

| Moment | In the code today |
|---|---|
| New Game | a 4 s camera sweep over the camp, then you stand among five endgame devices; only the Deep's shaft looks shut |
| First words | one 10 s message with four jobs in it: stalls, bag, portal, Spire |
| Armor | none, and nothing says so |
| Teaching | a Controls list (H). Guard, parry, charge and red circles are never taught |
| The Compendium | 11 sections, starting with "Trees, traits and ascendancy". Good reference, no beginner's page |

## 3. The ten minutes, beat by beat

| Time | Beat | The player learns |
|---|---|---|
| 0:00-0:25 | **The star falls.** Three lines on black, a streak crosses the sky, it lands | who you are |
| 0:25-1:00 | **You come up out of the crater** and climb the lip | move, camera, jump |
| 1:00-1:40 | **Pell** saw it all, can't believe it, and calls you over | talk |
| 1:40-2:40 | **Something else was drawn to the light:** one Gristlehop | strike, guard |
| 2:40-4:00 | **Two more** | step out of red, charge, (parry) |
| 4:00-5:30 | **They drop a core and a board.** The game pauses, boxes explain, you put them on | armor, rarity, comparing |
| 5:30-6:30 | **"It's all in the book."** You open the menu and find the Compendium's new player section | where help lives |
| 6:30-7:00 | **The road out**, the camp's lights below | the way on |
| 7:00-8:00 | **The camp**, quiet: one lit portal, everything else asleep or a shop | where things are |
| 8:00-10:00 | **Saltmere**, as it is today | using all of it |

## 4. The zone: Firstlight Dell (working name)
A small bowl of meadow in the hills above the camp. One way through, about 60-70 m from crater to road, no side paths, no map to read.

`crater -> lip (a low jump) -> Pell's spot -> the clearing (both fights) -> road -> camp`

- **Built as a `FieldArea`** from a text map, so cliffs, grass, trees, water sounds and shadows come with it. It is a one-off place like the Long Wager's
  arena: not in the Realm Portal, never visited again.
- **The star** grows out of the shard meteor (`FieldArea._meteor`): a streak, a flash, a ring of flattened grass, a glowing crater with crystal spikes.
- **Light: night, turning to dawn** as you reach the road, so the star is the brightest thing in the picture and the camp is met at first light.
  AGENTS.md says region 4 alone is lit by night, so **the owner sees a render before anything else is built on it** (as with the Deep).
- **The way out only opens when the lessons are done** (or skipped): Pell stands on the road and walks you down.

## 5. Pell, the villager (working name)
A new person built with the camp's people (`build_people.py`), a forager out before dawn. Pell walks ahead, stops and waits, and never fights. Afterwards
Pell lives in camp and is someone to talk to. Plain text, no voice.

**On black** (any button skips):
> The sky is falling. It has been for years.
> Where its light lands, things wake up.
> This time, it's you.

**Pell** (first draft):
- *At the crater:* "It landed. It landed, and it... stood up. You stood up!"
- *Coming closer:* "I've seen a hundred of those come down. They never look back at me."
- *First enemy:* "Behind you! They always come for the light. You've got a blade, use it!"
- *After the fights:* "You're really on our side, aren't you? Look, they dropped something. Put it on."
- *On the road:* "That's the camp. They'll want to meet you. The Spire's been humming since the moment you landed."

**Premise behind it** (fits GDD 01 and [PLAN-knellborn](PLAN-knellborn.md)): the Zenith Sovereign took the sky and it has fallen as shards ever since. Most of what wakes, wakes sour. You
didn't. The rest of the chain (gate, siege, Spire, closing beat, quest log) is roadmap step 11 and not in this plan.

## 6. The two fights
Real Gristlehops at level 1, not the field's level 3. It is the right first enemy: its **bite can be guarded** and its **pounce is a red circle**.
One small **lesson card** at a time, low in the middle, with the player's real bound button. A lesson ends when it is *done*, with a tick and a chime.

| Fight | Lesson | Card | Done when |
|---|---|---|---|
| 1: one, never pounces | Strike | "[Attack] to strike. Keep going for a combo." | 3 hits land |
| | Guard | "Hold [Block]. A guard takes most of a blow." | one bite guarded |
| 2: two, one pounce at a time | Red | "Red goes through your guard. Get out of it." | one circle avoided |
| | Charge | "Hold [Attack], let go when it's full." | one charged blow lands |
| | Parry (a bonus) | "Press [Block] just as it lands." | one parry, or the fight ends |

- **Slower bites here:** the wind-up is 0.35 s in the field; about 0.7 s in the dell.
- **An enemy waits for its lesson.** It can't be killed until the lesson it teaches is done; after 20 s without success it lets go, so nobody is stuck.
- **You can't lose.** Fight 1 never takes you below 1 HP. A fall in fight 2 wakes you at the crater with nothing lost. Below half HP a card shows the HP Disk.

## 7. The boxes, the armor and the book
**Boxes** are a new small panel that pauses the game: a title, a picture or icon, two sentences at most, one button. Four of them, never two in a row
without the player doing something in between.

| # | When | Box | Then the player |
|---|---|---|---|
| 1 | the pieces are picked up | **Armor.** "A core takes the hits. A board adjusts your stats. You wear one of each." | presses [Menu] |
| 2 | the menu opens | **Your gear.** "Everything you wear is under Equipment. Green means better than what you have." | goes Equipment > Core, puts it on, then the board |
| 3 | both are on | **Reading gear.** "Colour and pips show rarity. The Greek letter is its grade. Higher is better." | sees the stats move, goes back |
| 4 | back on the menu | **The Compendium.** "Every rule in the game is in this book. Start with New players." | goes Compendium > New players and opens a page |

- **Pointing, not locking:** the right row glows and has an arrow. The others still work; the pointer just waits. If they close the menu, Pell says where to go.
- **The drops are fixed:** a Common Alpha **Bark Plate** (HP, DEF) and a Common Alpha **Scout Board** (SPD): one of each kind, so box 1 is true on sight.

**New players: the Compendium's first section.** Seven short pages, 80 words at most each, with the player's own button names. Open to everyone, from the title screen too.

| Page | Says |
|---|---|
| 1 Moving and fighting | move, combo, charge, spells, swapping weapon |
| 2 Staying alive | guard, parry, red means move, blue is safe, disks |
| 3 Your gear | weapon, core, board; rarity and grade; what green and coral numbers mean |
| 4 Getting stronger | you get better at a weapon by using it; levels; evolving is for good |
| 5 Shards and gold | what each buys, banking, what a knock-out costs |
| 6 The camp | who does what, in one line each |
| 7 Where to go | the portal, Saltmere, the Gate, the Spire, the goal line |

"How to build your character" is tagged START HERE today, and the Trees section's blurb opens with "Start here". Both words move to the new section.

## 8. The camp and after
**Sleeping devices.** Dark, off the map, with a line that says when they wake, as the Deep's shaft does now. Each lights up when it opens.

| Device | Its line |
|---|---|
| Distortion Engine, Blightwell | "Asleep. It wakes when a dungeon is cleared." |
| Mode Stone, The Long Wager | "Asleep. It wakes when the Zenith Sovereign falls." |
| Aether Fault gate | "Asleep. It wakes when the Sovereign falls on Nightmare." |

**First steps on the goal line**, before the hunts: *Reach the Frontier Camp*, *Step through the Realm Portal*, *Beat your first pack* (30 shards each).

**Saltmere stays as it is.** One thing to watch in the test, not to change now: an event spot 20 m from the arrival portal is a straight fight on 27% of
trips, and a commander leads 40% of first packs. If new players still fall there in armor, we talk about it then.

**A few later cards** use the same lesson card, once per save: the first bloom, the first better drop, a second weapon worth drawing, and evolution when a branch is about 75% met (its page already previews both forms, step 350).

## 9. Skipping, saving, old saves
- **Skip:** a "Skip the opening" row in the pause menu, asked once. You arrive in camp wearing the same core and board, so skipping costs nothing. On a computer that has finished it before, New Game offers the skip up front.
- **Saving:** nothing is saved until you reach camp. Quit in the dell and New Game starts it again (about six minutes at most).
- **Old saves never see it,** and count the First steps goals as done.

## 10. Catches found while planning
1. **A `FieldArea` rolls events, a hunt, a Rampager and a bounty post by itself** and expects a portal home. The dell must turn all five off.
2. **The R key reloads the scene** (`TestArena._process`), and F1-F4 spawn test enemies. With no save yet, R in the dell would drop the player into camp half taught. Both should be dev-only.
3. **Bots start fresh too.** The opening may only run when the game came from the title (`IntroSequence.pending`), or every smoke, balance and screenshot run changes.
4. **The Gate Disk is in the starting kit** and would leave the dell: refuse it there, as the Wager does.
5. **The menu pauses the game,** so the pointer and Pell's reminder have to work while paused, with mouse, keyboard and pad.
6. **`quests_done` can hold the flags and `Goals` already reads it,** so no new save field is needed.
7. **`test_compendium` checks every section.** The new one needs its own check: no page over 80 words, and every button name comes from the bindings.
8. **GDD 03 says the parry window is 0.2 s; `Tuning.PARRY_WINDOW` is 0.28.** The page is out of date. *(Fixed, step 450.)*

## 11. Rows
One row, one session.

| Row | What | Main files | Skill | Check |
|---|---|---|---|---|
| T1 | ✅ step 448. **The dell's look:** map, crater, night into dawn. **Stop for the owner's OK on the renders** | new `scripts/opening/firstlight_dell.gd`, `world_look.gd` | `field-area` | unit, 3 renders |
| T2 | ✅ step 455. **The star and the start:** the lines, the fall, coming up out of it, the way into camp, skip, quit, no save (needs T1) | new `scripts/opening/opening.gd`, `intro_sequence.gd`, `test_arena.gd` | `field-area` | unit, a bot that walks it through, `--smoke` |
| T3 | ✅ step 469. **Pell and the two fights:** model, walking ahead, lines, lesson cards, waiting enemies (needs T2) | new `scripts/opening/lessons.gd`, `pell.gd`, `build_people.py`, `hud.gd`, `enemy.gd` | `creature-model`, `enemy-kind`, `ui-feature` | unit, the bot finishes every lesson, 2 renders |
| T4 | ✅ step 450. **New players in the Compendium** (stands alone: helps every player today) | `compendium_text.gd`, `compendium_pages.gd`, `compendium.gd` | `ui-feature`, `menu-fit` | unit, one render |
| T5 | ✅ step 473. **The armor, the boxes and the pointer** (needs T3, T4) | new `scripts/ui/tip_box.gd`, `menu_screen.gd`, `game_menus.gd`, `lessons.gd` | `ui-feature`, `menu-fit` | unit on pad and keyboard, 2 renders |
| T6 | ✅ step 454. **The quiet camp** (stands alone): sleeping devices, First steps, the shorter first message | `frontier_camp.gd`, the device scripts, `goals.gd` | `ui-feature` | unit, `--smoke`, one render |
| T7 | ✅ step 481. **The later cards,** and a Tips on / off option (needs T3) | `lessons.gd`, `option_rows.gd` | `ui-feature`, `settings-option` | unit |
| T8 | **The watch test:** `user://first_ten.log` (✅ step 488), then **the owner watches three new players**; fixes, sounds, docs after that | `opening.gd`, GDD 03, 09, 15, 16, 21, ROADMAP | `playtest-round`, `sfx`, `docs-sync` | section 12 |

**T1 done (step 448); the owner approved the look on 23 Dec 2026: keep it.** `FirstlightDell`, `WorldLook.apply_dell` / `leave_dell`, `tools/screenshot_dell.gd` (views `crater`, `clearing`, `road`, `wide`, `top`; `walk` walks it with the real controls).

**T2 done (step 455).** `Opening` (beats `LINES`, `FALL`, `RISE`, `WALK`) runs over the dell; `TestArena.enter_dell` / `leave_dell` / `in_dell`. It plays only for a new game from the title or the pause menu (`IntroSequence.pending` with no save), so bots and tools still start in camp. Any button moves a beat on; the pause menu can skip it all, and once this computer has reached camp the story lines offer that too (`GameSettings` `opening_seen`). The crater has one ledge to jump (`LIP_R`, `LIP`). Nothing is saved before camp. **For T3:** Pell stands at `dell.pell_at`; the lanterns do the guiding until then. **For T5:** `Opening.grant_armor` puts on the core and board at camp where a slot is empty; keep it for skipping once the enemies drop them. **Check:** `tools/opening_bot.gd` (`walk`, `skip`, `again`; `shots <dir>` through `render.sh`).

**T3 done (step 469).** `Lessons` (parts `CLIMB`, `MEET`, `LEAD`, `ONE`, `BREATH`, `TWO`, `AFTER`, `ROAD`) runs under `Opening`; `LessonCard` shows Pell's words and one card at a time; `Pell` walks ahead and waits; `TaughtHop` is the level 1 Gristlehop with its own slowed profile (Saltmere's are untouched). `PersonModel` walks whenever its owner moves it. The road opens only when both fights are done. Pell also stands in camp (`FrontierCamp.FOLK`). **For T5:** the last hop of fight two is where the core and board drop (`Lessons._won`), then "Look, they dropped something. Put it on." **Check:** `opening_bot.gd walk` does every lesson by hand and is knocked out once; `film <dir>` photographs them; `person_strip pell walk`.

**T5 done (step 473).** `FirstArmor` (steps `DROPS`, `WEAR`, `READ`, `DONE`) runs in `Lessons`' new part `ARMOR`. `TipBox` stops the game for a box and ignores buttons for its first 0.4 s; `MenuScreen.pointer` puts a gold arrow and frame on the row that leads on, or says "go back" at the foot. Rows it can find carry an `id`. After 60 s of play without getting further it lets go, and the camp puts on what is missing (never a second copy). **For T7:** reuse `TipBox` and `Lessons.show_card`. **Check:** `opening_bot.gd walk` and `pad` follow the boxes and the pointer with real presses.

**T7 done (step 481).** `LaterCards` in the arena: four cards on the lesson card, once per save (`tip_*` in `quests_done`), 20 s apart and never within 3 s of a blow. `bloom` near an aether bloom; `better` when the bag holds gear that loses nothing against what you wear; `swap` after the first pack while only one weapon is a favourite; `evolve` when a branch lacks one need. The first three stop at level 12. Step 526 added two more, at any level: `chips` when a loose chip fits what you wear and nothing worn holds one, and `tree` in camp when you own no node and can pay for one. Options > Tips turns them off; the opening's own lessons always play.

**T8's notes done (step 488).** `FirstTenLog` writes the file from New Game on, for any game that saves: when you get control and first move, each part of
the dell, each lesson learnt or let go, knock-outs, the armor put on by hand, camp, the New players pages opened alone, the first portal, where you are at
ten minutes, then a yes / no list for section 12. It stops after 90 minutes or when the game closes. Times are real time, menus included. A new game adds to
the file; past 200 KB it starts over and keeps the old one as `.old`. Nothing is sent anywhere. `tools/opening_bot.gd` (`walk`, `pad`, `skip`, `again`) reads it back.

**Order:** T1 first, because its look needs an OK. T4 and T6 touch other files and can run beside it. Then T2, T3, T5, T7, T8.

## 12. How we know it worked
The game takes its own notes: on Windows, `%APPDATA%\Godot\app_userdata\ShardFall\first_ten.log`. Start each person with **New Game**, on a computer or
Windows account where the opening hasn't been finished (else it offers to be skipped).

Watch **three people who have never played**, say nothing, and don't help. It passes when all three:
- are moving within 40 s of New Game;
- finish both fights having guarded once and avoided a red circle;
- put on the core and the board without asking how;
- find the New players section on their own, and again an hour later when asked to;
- reach the portal without asking where to go;
- can say at minute ten what they're heading for.

Then ask one question: "Do you want to keep going?" If a beat fails for two of the three, fix that beat before adding anything.
