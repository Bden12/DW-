# Materials and item progression (1 January 2027)

Four reviewers looked at this separately (`systems-designer`, `new-player-advocate`, `ui-designer`, `harsh-critic`), then the advisor
tested the combined plan. Nothing in the game was changed, and the owner has not judged the findings yet.
"A clear" is one run of a dungeon. Labels: **Read** (in the code), **Seen** (in a render), **Sum** (worked out), **Estimate** (rests on old or guessed inputs).

## The short version
The gear ladder is good: a new grade is a jump you feel. The materials around it are not. By the end of Normal you can hold **35 kinds** of
upgrade material that do about four jobs; eight kinds of reward in the game buy nothing; and the one page that explains them sits under "The endgame".
Cut Normal's 35 to **4**, give each material **one job**, and say what it is for where you pick it up and where you spend it.

Score from the critic: **4/10** (grades 7, endgame road 6, upgrading before the endgame 3, aiming for an item 3, materials 3).

## What to keep (all agreed)
- Grades lead: one grade is x1.4 to x2.25 ATK; a whole Masterwork is x1.2, so drops stay exciting.
- Upgrades never fail, and chips come out free. Only Ascension can destroy a weapon, and it says so.
- Prime's picks at +3, +6 and +10: the only permanent upgrade that asks you a question.
- The endgame layers (Aetherforge, Pure Cut) are single, certain steps, hidden until Nightmare is beaten.
- Marrow's shop and the Blightseed page: what you hold, the price, where more comes from. Copy them.

## Every material today, and what should happen to it

| Material | Where from | Used for | Proposal | Old saves |
|---|---|---|---|---|
| Weapon components, **23 kinds** | dismantling that weapon family; Forge, 1,000 gold each | Prime levels; weapon rerolls | **Merge into one: Weapon Parts.** Any weapon gives them. They replace feeding weapons too | each becomes a few Parts (3 to 5, set when built) |
| Spire Core | Spire Leviathan, 2 if its crown breaks | Prime +3, +6, +8, +10; Imprint | **Merge into one boss material**, from every main boss. Not named "Core" | 1 for 1 |
| Gloam, Zero, Sun, Moon, Star, Zenith Cores, **6 kinds** | the other main bosses | **nothing** | same as above | 1 for 1 |
| Sapstones, **3 kinds** | sap left after a Gate Siege; Forge | rerolls, stirring, Masterwork Mk 5 and 10, chip grafts | **Merge into one**, with one job: *changing* an item (reroll, stir). No new grafts | 1 / 3 / 9; grafts you have stay |
| Bog spore | dungeon blooms | **nothing**; no screen shows it | **Delete** | drop it |
| Lab Scrap | Aetherworks robots | lab schematics | **Keep.** One source, one use. Explain it at pickup | none |
| Aether Cores, 5 kinds | Distorted dungeon bosses, Hard | element trees | **Keep.** You choose where to run | none |
| Blightseeds, 10 kinds | bosses Lv 50+ from Hard; weekly Fault | Ascension | **Keep**, one row that opens to its kinds | none |
| Faultglass | timed Fault, tier 6+ | Aetherforge | **Keep** | none |
| Pure Cut | timed Fault, tier 9+ | top rolls on a Mythic | **Keep** | none |
| Chip attempts | timed Faults | Delta chip levels | **Keep** | none |
| Targeted chest, Fault cache | goals, every 5th job; every 10th timed Fault of tier 6+ | gear in a theme you pick | **Keep, one "Chests" row; fix the chest's grade** | unopened ones pay better |
| Respec stone, Bell Shard | goals; second floors | respec; instant tech | **Keep** | none |
| Deepglass, Glowmoss | the Lantern Deep | Marrow's shop, trips | **Keep**, a closed loop | none |
| Wagermarks | the Long Wager | **nothing** yet | Keep; their vendor is planned (GDD 23) | keep the balance |
| Gold, shards | everywhere | see below | **Keep** | none |

Normal: 23 + 7 + 3 + spore + scrap = 35 kinds, down to 4. Crafting materials with the endgame's: 52, down to 21 (15 of those are seeds and Aether Cores).

### One material, one job
| You want to | You spend |
|---|---|
| Raise a Prime weapon | **Weapon Parts**: dismantle any weapon |
| Reach a Prime milestone (+3, +6, +8, +10), or move a Prime | **the boss material**: beat any main boss |
| Change a perk or an affix | **Sapstones**: win a Gate Siege |
| Masterwork, shop | **Gold** |
| Trees, chips | **Shards** |

What that means: rerolls stop taking parts, Masterwork stops needing stones, and **the Forge stops selling Parts**, or gold would buy Prime levels outright.

## Findings, worst first

**1. A Prime level asks for the same spare weapons twice.** (systems, critic, new player; UI saw the symptom)
- Sum: +10 needs 17,354 fodder points **and** 24 parts of that one family. A fed weapon gives no parts; a dismantled one gives no points.
- Estimate: both run out after about 6.5 Hard clears, so one of them is only a second lock. The parts cost 24,000 gold, under one Hard clear.
- Fix: dismantling pays Parts worth the weapon's fodder value ÷ 10, and +10 costs about 1,735. Same grind, one verb. Selling gives gold; dismantling gives Parts and shards, no gold.
- Side effect: a whole +10 also pays about 8,700 shards on the way, which feeding never did. Under half a Hard clear's worth, over six or more clears.

**2. Six of the seven main bosses pay you in souvenirs.** (all four)
- Read: nothing spends those cores. Breaking the boss's part, the skilled play, pays a second useless one. No planned evolution names one (checked), and boss kills are already counted if one ever should.
- Fix: one boss material. The price stays 1 per milestone: Parts are the real gate, and one lever moves at a time.

**3. The chest that lets you choose pays scrap.** (critic; a bug)
- Read, `build_targets.gd:82`: Alpha on Normal, Beta on Hard, Gamma from Very Hard on. Drops reach Gamma, Delta, Epsilon and Zeta. GDD 06 promises "your highest open grade".
- Fix: pay the best grade you can hold, up to your mode's top. Every 5th job pays a chest, so check the pace. The Curio Trader reads the same function: split them and leave it as it is.

**4. You pick something up, get its name, and can't find it again.** (new player, UI)
- Read: "Got Spire Core." for six seconds. The bag lists only components, 15 rows down. The full table is four choices deep in the Compendium.
- Fix: a pickup line with a purpose ("Spire Core, you have 3: raises a Prime weapon at the Forge"), and a **Materials** page in place of Components: what it is for, where more comes from, how many you have.

**5. The Forge is arranged by machine, not by weapon.** (UI, and all four on the missing row)
- Seen: with no Prime weapon, nothing says what Prime is. The help row written for that **can never appear** (`game_menus.gd:2386` waits for an empty list that never is).
- Seen: the top line shows no gold, though most services cost gold. A missing part is hidden behind the first shortage. "Needs" never says where from.
- Read: eight separate gear lists. Masterwork then reroll on one weapon means finding it twice.
- Fix, small: gold in the header, a Prime row that always shows, every cost as have / need / from. Fix, large: pick the weapon first, then see everything it can take.

**6. Prime is really for Slash weapons.** (critic)
- Read: the only sure Prime is an Alpha Longblade, and Imprint stays inside a weapon type. Flarelock and Ashveil favour no Slash weapon.
- Estimate: a random Prime of one chosen type is about 27 Hard clears.
- Fix: the owner's call, below.

**7. Your work dies with the weapon.** (systems, critic)
- Read: Imprint refuses a target that is already Prime, so your luckiest drop can't take your +10. Masterwork is always lost (81,600 gold for Mk 10 on a Gamma). **Shattering a weapon refunds more than dismantling it.**
- Fix: Imprint onto a lower-level Prime, and dismantling pays at least the shatter refund. Carrying Masterwork over is the owner's call.

**8. The words collide.** (new player)
- "Core" is armor, boss drops, element drops and two weapon parts. Parts have three names. "Stir" becomes "Corrupt" on its own button, and "already corrupted" on a stirred item reads as if a Blightseed were barred too.
- Seen: shards and Spire Cores share an icon; six of ten Forge rows share another.
- Fix: Stir / "already stirred" everywhere, Corrupt only for Blightseeds; "weapon parts" everywhere; an icon per material.

### The two screens (sketches; prices are examples)
```
FORGE > Prime Longblade +2            2,400 gold       EQUIPMENT > Materials
  PRIME       +2 > +3    ATK 24 > 25                     Weapon Parts      x38
     Weapon Parts 38/58           SHORT 20             > Boss material     x1
     Boss material 1/1                  OK                 For:  Prime +3, +6, +8, +10; Imprint
     > dismantle any weapon                                From: every main boss, +1 if you break its part
  MASTERWORK  Mk 0 > 1   60 gold     READY                 Next: Prime Longblade +2 > +3
  REROLL      1 Sapstone + gold      READY               Sapstones         x2
  AETHERFORGE, PURE CUT  (after Nightmare)               Lab Scrap         x4
```

## Build order
| Stage | What | Size |
|---|---|---|
| A. Say it clearly | gold in the Forge header, the Prime row always shown, every shortage with its source, purpose at pickup, Stir / Corrupt words, chest grade. No save change | S to M |
| B. Merge | Parts, the boss material, Sapstones, spore, as **one** save conversion with one marker. Imprint onto a lower Prime; dismantle refund | L |
| C. New screens | the Materials page, the weapon-first Forge, icons | L |

C comes after B: built first, it would be designed around 23 parts and a feeding screen that are about to go.
Save note: adding old ids up and erasing them is safe to repeat; dividing each weapon's stored `prime_points` by 10 is **not**, so it needs the marker.

## For the owner to decide
1. **Merge the materials (stage B)?** Recommended: yes.
2. **A Prime for gun, staff and other users?** Recommended: the first Leviathan clear gives a Prime of the type you are holding. It doesn't help saves that already have the Longblade. The bigger option, Imprint across types, makes useful Primes about 8 times as common and reopens a rule accepted on 22 December.
3. **Masterwork carried over by Imprint?** Recommended: yes, paying the gold difference between grades. It weakens a gold sink, and you have asked for less gold.

## Where the reviewers disagreed, and how it was settled
- **Lab Scrap:** systems would merge it, the critic would refuse to. Kept: one source, one use.
- **Pure Cut into Faultglass** (systems): not taken. It is rated clear, and merging only re-prices the endgame.
- **Ten Blightseeds into one** (systems, as an option): not taken. Which boss to farm is a real choice.
- **Boss material at 1/2/3/4** (critic): not taken for now; see finding 2.
- **Remove stirring** (critic: the Forge's reroll is better for the same stone): not taken here; fix its words first.

## Checked afterwards, by the session that asked
- **Confirmed** in code or renders: the unused cores and spore, the chest grades and GDD 06's promise, the help row that can't show, the missing gold, the hidden second shortage, Imprint's limits, the fodder and parts sums, the Stir / Corrupt mix.
- **Estimates:** every "Hard clears" figure uses region 1's older drop counts (about 19 weapons a Hard clear). Nobody has measured Nightmare income.
- **Left out:** the critic would also lower the top grades' tech needs (1,300 / 1,900 / 2,600 to 1,150 / 1,550 / 2,000), since about 86% of Nightmare's weapon drops may be out of reach on arrival. That rests on guessed tech: it needs a real late save first.
- **Cost to know:** a Delta weapon reroll paid in bought material rises from about 6,000 gold (parts) to about 13,500 (Sapstones). Sieges pay them for nothing.
- **Not asked:** the combat and art reviewers. Nothing here is a fight or a model.
