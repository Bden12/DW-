# Two new evolutions for Cindrel: Flarelock (guns) and Ashveil (spells)

**Status: both models are done (row F3, step 503; row A3, step 521); nothing is playable yet.** The owner approved the direction on 23 Dec 2026. Names, numbers and node lists are proposals until the owner
picks them (rows F1 and A1). Facts are from the code on `main` at step 499.

**24 Dec 2026 (step 508): casting gets its own weapons.** The owner added a **staff** and a **wand** to the Ashveil half: sections 9 to 11, rows SP1 to SP7.

Both are **Advanced** forms beside Pyrefang and Magmaul: Cindrel chooses one of four, for good. Flarelock is built and played first.

## 1. Why
- The six gun families are split between two forms whose trees never mention shooting. Pyrefang has the Handcannon, Rifle, Scattergun and Burner, but its
  tree is dodge, Bleed and crits. Magmaul has the Launcher and Lobber, but its tree is charged blows, guard and stuns.
- Spells have part of Pyrefang's Flame hub and one Cindrel arm. No form is built around casting.

## 2. Decided by the owner

| Topic | Decision |
|---|---|
| Existing characters | **No re-pick.** A character that is already Pyrefang or Magmaul stays so; the new forms are for characters that are still Cindrel |
| Guns in two groups | **Shared.** Flarelock specialises in all six gun families; Pyrefang and Magmaul keep theirs, so nobody loses the x2 tech. Changes step 399's "one group each" |
| Second form | A caster |
| Order | Flarelock first |
| Flarelock's kit (24 Dec 2026) | Section 3's draft, **a bit tougher and slower** to match the broad body; its weak spots stay |
| Playtest stops (24 Dec 2026) | **None:** build straight through on this plan's defaults and our own balance tests; the owner plays both forms at the end |
| Casting weapons (24 Dec 2026) | A **staff** and a **wand**, the staff first. Ashveil specialises in them |
| When players get them | Built early but held back until Ashveil opened (row A4, step 542): now anyone finds and buys them |

## 3. Flarelock, the marksman
A broad fox with chimneys of cooling slag on its shoulders and a tail like a powder keg: the owner's pick of three looks ("Cannoneer", step 503, [flarelock.md](art/creatures/flarelock.md)).
The numbers below are the draft made sturdier for that body (owner, 24 Dec 2026): DEF 90 to 100, still under Pyrefang's, and SPD 90 to 80.

| | Proposal |
|---|---|
| Archetype | Marksman |
| Base HP / MP / STR / DEF / SPI / WIS / SPD | 185 / 85 / 110 / 100 / 65 / 90 / 80 (Pyrefang 200 / 80 / 95 / 105 / 65 / 70 / 105) |
| Growth | 16 / 5 / 4 / 3 / 2 / 4 / 2 |
| Resistances | Fire +200, Water -50 |
| Group | "Gunner's arms": Handcannon, Rifle, Scattergun, Launcher, Lobber, Burner |
| Spells | Ember Bolt, Flare Burst |
| Gate | Lv 15, **150** tech in **Shot or Blast** (row F0), a Drowned Spire clear in any mode |
| Signature trait | **Ember Load:** every 5th shot bursts in fire for all its damage. Counted per shot, never per pellet |
| Minor traits (pick 1) | **Last Cartridge:** a kill fully charges your next shot · **Soot Cloak:** a fifth of the hits you take raise a barrier worth 4% of max HP · **Marker Round:** a quarter of crits apply Exposed |
| Ascendancy | **Pyre Marshal**, 10 nodes (row F2) |

**The gate, measured (row F0, 24 Dec 2026).** Cindrel's x2 tech covers blades only. Time of landed hits on one enemy of the player's level until 300 tech, against a Longblade's:
Scattergun 1.4x, Burner 1.5x, Handcannon 2.0x, Rifle 2.9x, Launcher 3.5x, Lobber 3.7x. When the blade has 300, the guns have 104 to 233. So the gate is 150, which is also the Beta grade's.
Worked out from `TechProgress`, not played: it counts every shot as a hit and gives blasts no credit for hitting groups.

**Tree: Flarelock's battery** (the usual web: 3 either/or hubs, 6 paths, 3 keystones, 34 nodes)

| Hub | Pick one |
|---|---|
| Sight | **Far Eye** (gun hits beyond 8 m +15%) or **Sure Footing** (move 30% faster while aiming) |
| Powder | **Wide Bore** (blasts 25% wider, Ember Load's too) or **Hot Barrel** (gun hits on Burning enemies +15%) |
| Point-blank | **Muzzle Flash** (gun hits within 5 m +20%) or **Backblast** (shots within 5 m push regular enemies back 1 m; never bosses) |

| Keystone (own one) | Effect | Drawback |
|---|---|---|
| Sight x Powder: **Long Watch** | each aimed hit on the same enemy +6%, up to +30%; lost when you stop aiming or change target | +18% damage taken while aiming |
| Powder x Point-blank: **Powder Keg** | enemies you kill with a gun burst in fire (4 m) | -10% max HP |
| Point-blank x Sight: **Snap Shot** | for 2 s after letting go of Aim, shots are sure crits, at most every 4 s | aimed shots 10% weaker |

| Path notable | Effect |
|---|---|
| Sight to Powder: **Marked Target** | a third of aimed hits apply Exposed |
| Powder to Sight: **Slow Fuse** | charged shots Burn |
| Powder to Point-blank: **Bank the Fire** | kills speed up your next charge by half |
| Point-blank to Powder: **Chain Reaction** | a Burning enemy you kill passes its Burn to the nearest one |
| Point-blank to Sight: **Fall Back** | 30% of the hits you take make you Hastened for 3 s |
| Sight to Point-blank: **Holdout** | 10% less damage taken from enemies within 5 m |

**As built (step 529).** Differences from the tables above, all so that every gun gets the same deal: Marked Target counts shots, not pellets; Ember Load goes by the whole shot's damage, Powder Keg by the killing hit's (step 540);
Backblast pushes Elites half as far; Bank the Fire speeds up every charge for 4 s after a kill; Last Cartridge waits 6 s. **Pyre Marshal's arms:** Cold sights, Bore sight, Measured fire; Dense powder, Tracer, Fire for effect;
Marching order, New position, Point defence; capstone Rolling barrage.

**Rules for its content**
- **Every hub works for all six guns.** The Burner reaches 5.5 m and the Scattergun is short too, so distance may only reward one hub.
- **Distance bonuses say "gun hits".** Otherwise Muzzle Flash is +20% for every melee weapon.
- **Safety is the balance risk.** In step 183 one bot run took almost no damage only because it had picked up a Handcannon. Flarelock gets low DEF and
  drawbacks that hurt at range, not more safety.
- **Voltail** (the planned Thunder starter) also specialises in Shot. Flarelock is fire, blasts and one target at a time; fast chaining shots stay Voltail's.

## 4. Ashveil, the caster
A slight fox whose mane and tail stream back as smoke: the owner's pick of three looks ("Smoulder", step 521, [ashveil.md](art/creatures/ashveil.md)).

| | Proposal |
|---|---|
| Archetype | Caster |
| Base HP / MP / STR / DEF / SPI / WIS / SPD | 175 / 120 / 65 / 90 / 95 / 115 / 80 |
| Growth | 15 / 8 / 2 / 3 / 3 / 4 / 2 (WIS 5 until step 543) |
| Resistances | Fire +150, Dark +75, Water -50 |
| Group | **Staff and Wand** (section 10), x2 tech like every other form's group |
| Spells | Ember Bolt, Flare Burst and **Inferno Pillar** (new: a line of fire; GDD 05 had it for the Apex stage) |
| Gate | Lv 15, **150** Cast tech (measured below), a Drowned Spire clear in any mode |
| Signature trait | **Warm Ink:** every 4th weapon hit restores 3% of max MP (less with a fast weapon: a wand 1.6%, so both earn the same a second) |
| Ascendancy | **Ash Oracle**, 10 nodes (row A2) |

**What makes it the caster:** its group trains Cast x2 with every staff or wand hit, it has the most WIS and MP, and its tree. It no longer has to make up for
weak spells: rows SP2 and SP4 to SP6 do that for everyone who holds a casting weapon. A fire spell already trains Cast x2 for every fire form (GDD 05); for Ashveil
every spell counts as matching, gear spells too.

**Tree: Ashveil's script** (numbers after the balance pass, step 543)

| Hub | Pick one |
|---|---|
| Brand | **Cinder Script** (Burn from spells lasts 40% longer) or **Fanned Embers** (spells hit Burning enemies 10% harder) |
| Omen | **Twin Verse** (15% of spell hits apply Weaken) or **Loose Thread** (reactions you set off hit 25% harder) |
| Well | **Borrowed Breath** (your weapon hits give back 60% more MP) or **Deep Draught** (spells cost 8% less) |

| Keystone (own one) | Effect | Drawback |
|---|---|---|
| Brand x Omen: **Carried Flame** | a reaction your spell sets off leaves the enemy Burning | -15% weapon damage |
| Omen x Well: **Blood Ink** | a spell you can't afford takes the missing MP from your HP, never your last | healing 25% weaker |
| Well x Brand: **Full Well** | spells hit 15% harder above 70% MP | spells hit 15% weaker below 30% MP |

**Picked by the owner (row A1, step 538): the "Weaver", who mixes weapon hits and spells;** the body stays as drafted.

| Path notable | Effect |
|---|---|
| Brand to Omen: **Ember Hex** | a fifth of spell hits on Burning enemies leave them Exposed |
| Omen to Brand: **Last Word** | a reaction makes your next damaging spell 20% stronger |
| Omen to Well: **Unwritten** | a reaction restores 3% of max MP |
| Well to Omen: **Dry Quill** | below half MP, your weapon hits 15% harder |
| Well to Brand: **Kept Embers** | a Burning enemy that dies restores 4% of max MP |
| Brand to Well: **Smoke Veil** | casting makes you take 10% less damage for 3 s |

**Minor traits (pick 1):** every 5th spell makes you Hastened for 4 s · a quarter of the hits you take Weaken the attacker · above 70% MP you take 8% less damage. Names in row A2.

**The gate, measured (step 538),** the way Flarelock's was: when a Longblade has 300 tech, a staff has 148 Cast and a wand 174. Spells add next to nothing to it (a blade that also throws an Ember Bolt every 5 s has 23), so the gate means
"fought with a staff or wand". Cindrel must therefore be able to get one well before Lv 15: row A4's drops and shop.

**For row A2:**
- **Borrowed Breath changed** from "finishers restore 4% of max MP": a staff's held spell restarts the combo, so a staff caster never lands a finisher (step 536). 60% more MP from hits is worth about the same (4% of the form's MP a second in place of 2.5%).
- **Check Warm Ink by weapon:** every 4th hit comes far sooner with a wand than with a staff. If the gap is big, count by time as MP from hits does.
- **Refunds:** MP from a reaction a spell set off counts toward that spell's refund cap (half its cost), like Spark Well. A Burn that kills on its own pays in full.
- **Blood Ink:** a spell short of its whole cost takes 7% of max HP for Ember Bolt and 11% for Flare Burst (`Tuning.BLOOD_CAST_HP`); refused, not free, if that would kill you; heals always need MP. The HUD still shows only the MP price: show the HP too.
- **Kept Embers** needs two rules, `kill` and `dot_kill`, both with `enemy_has` Burn.

**As built (step 539);** the shrine offers it since step 542:
- **Inferno Pillar:** 4.0 x, 40% of the form's MP (5.4 x and 32% until step 543), 4 s cooldown, 0.65 s cast. Seven pillars rise 0.05 s apart along 9 m, 1.3 m to a side; each enemy is hit once and always Burns; a wall ends the line. Charged with a staff it is a third longer and wider.
- **Renamed:** the Brand hub is *Fanned Embers*, because the wand has a perk called Afterglow. **Minor traits:** *Rising Smoke*, *Bitter Ash*, *Full Inkwell*.
- **Ash Oracle:** an arm for casting, one for reactions and kills, one for staying alive; capstone *Second telling*. Presets for all eight build kinds.
- **Blood Ink's price shows:** the HUD reads "12 MP", "3 MP + 40 HP" or "52 HP" (`PlayerController.spell_price`).
- **Far too strong as built, settled in step 543 (below).** Casting and swinging with real MP, against Pyrefang's sword build (target 90-110%):

| | Aetherworks | Skyreach | Nightmare |
|---|---|---|---|
| Staff | 138% | 226% | 247% |
| Wand | 150% | 204% | 218% |

  Left out one at a time at Nightmare (staff): without its tree it does 37% of its damage, without Inferno Pillar 71%, without its ascendancy 83%. In the tree Ember Hex is worth the most (without it 79%), then the keystone (86%) and Twin Verse
  (88%); the rest is small bonuses multiplying each other. `power_table.gd -- spells form=ashveil without=tree` (or `asc`, `pillar`, a node id) repeats it.
- **Also settled there:** late in the game a staff does as much only casting as mixing, so the Weaver has no reason to swing (at the Aetherworks mixing is 8% better; with a wand it is 29% better at Nightmare).

**Balance pass (step 543, row A5).** Casting and swinging with real MP, against Pyrefang's sword build at the same stage; the range covers every slot-1 relic, with Inferno Pillar or Flare Burst in the second slot:

| | Aetherworks | Skyreach | Hard | Very Hard | Nightmare |
|---|---|---|---|---|---|
| Staff | 101-104% | 107-119% | 75-92% | 95-105% | 94-105% |
| Wand | 96-101% | 105-110% | 89-103% | 98-116% | 112-124% |

- **Why MP never ran out:** *Smoke Veil* raised a barrier with every cast, and Cindrel's *Mana Coal* takes 25% off spells while one is up. It now cuts the damage you take instead. No cast of Ashveil's may raise a barrier at full HP (`test_step539`).
- **Mixing pays:** with a staff 0-49% over only casting (least at Nightmare, where Flare Burst instead of the Pillar just breaks even), with a wand 2.2 to 3.4 times. Only swinging is weak on purpose (44-69% with a staff, 35-48% with a wand).
- **The wand** adds its ATK to spells 1.2 times, not twice (`Tuning.SPELL_ATK_SHARE_WAND`): it casts nearly twice as often as a staff. For other forms it now does: Pyrefang 54-72%, Magmaul 45-65% (target 60-80%; both are low on Hard).
- **Trimmed:** WIS growth, Inferno Pillar, seven tree notables or keystones, five small nodes, *Two inks* and *Long verse*.
- **Bot, Hard Spire:** 8:15 against Pyrefang's 6:33, both bosses down. It casts an Ember Bolt every few seconds and never charges one, so a person should be faster. It took about 1.4 times the damage, measured in max HP.
- **Watch in play:** a very strong staff kit at the Skyreach does 153%; groups were not measured; Nightmare is an estimated stage.

**Known problems**
- **Two spell slots.** Three form spells plus gear spells share two slots. Keep two; row SP3 gives each its own button. A third slot is still its own decision.
- **Refunds stack.** Warm Ink, Borrowed Breath and MP from staff hits all give MP back. Together they must stay under what the spells cost, or Blood Ink and
  Deep Draught do nothing (section 9, rule 3).

## 5. What the engine lacks

| Piece | For |
|---|---|
| Conditions: enemy beyond / within N m, aiming, a gun hit | Sight, Point-blank, Marked Target, Holdout |
| A "first hit of this shot" event, so pellets and multi-bursts count once | Ember Load |
| Modifiers: speed while aiming, blast width | Sure Footing, Wide Bore |
| Effects: a damage stack tied to one target, a knock-back, a crit window after aiming | Long Watch, Backblast, Snap Shot |
| Gate type: N tech in any of several types | Flarelock's gate |
| For Ashveil (**built in step 538**): MP conditions, reaction damage, HP for MP, a reaction that keeps the Burn, "from a spell", healing, MP from hits, a readied spell | its hubs, keystones and paths |

With no rule using them, every hook must read as today (a unit test, as in step 241).
**Already built (step 511, for the Longsight Board):** conditions `enemy_within` / `enemy_beyond`, `gun`, `shot_first`, `shot_full_hp`; trigger `shot_hit` (first hit of a shot; `every` counts them); effect `push`;
modifier `aim_speed`; and `PlayerController.pay_hp` for HP costs (GDD 22 "Added in step 511"). **Row F1 (step 527) added the rest:** `aiming`, `aimed`, `aim_end`, `blast_width`, `focus`, `next_shot` and the `TECH_ANY` gate.

## 6. Places that name the forms by hand
A new form is missed wherever a list is typed out. Prefer `SliceContent.FORM_IDS` over a longer list.
- **Content:** `SliceContent` (form, `FORM_IDS`, `evolutions`), `PassiveTrees.for_form`, `Ascendancy.tree_for`, `FormTraits`, `BuildPresets`.
- **UI and codes:** `CompendiumPages` (`_FORMS` and the evolved-only list), `FaultCode._form` (3-letter tags must differ), the shrine page's text for the
  branches that close (now three, not one).
- **Looks:** `ModelLibrary` (`IDS`, a rig function, `WEAPON_SCALE`), `build_creatures.py`, `hitbox_audit.gd`, `anim_sheet.gd`, `model_sheet.gd`, `coat_sheet.gd`.
- **Balance tools:** `build_stages.gd`, `build_table.gd`, `build_dump.gd`, `power_table.gd`, `fault_ceiling`.
- **Tests:** `test_step399` (Pyrefang and Magmaul still split every family; Flarelock shares), `test_evolution`, `test_step350`, `test_step8`, `test_compendium`.
- **The evolution film:** one scene per form (GDD 21 "The evolution films"); Flarelock's is `EvolutionBattery`. Ashveil's is `EvolutionWick` (step 541): it plays when you choose Ashveil.

Saves need no new field: `form_id`, trees, traits and ascendancy are already kept by form id. An evolved save has no way back to Cindrel, so "no re-pick"
needs no code, only a test.

## 7. Build rows (one session each; claim a step number when starting)

| Row | Work | Skill | Check | After | Status |
|---|---|---|---|---|---|
| F0 | **Measure:** when a guns-only Cindrel reaches 300 tech against a blade player; Cast tech at Lv 15 for a caster; gun builds on today's two forms as the baseline | `balance-pass` | report only | - | gun gate **done** (section 3); the caster's waits for the staff (SP5), the baseline for F5 |
| F1 | **Owner picks** Flarelock's notables and numbers, then the **engine pieces** of section 5 (not Ashveil's) | `item-economy` | unit + `--smoke` | F0 | **done** (step 527) |
| F2 | **Content:** form data, gate, traits, tree, ascendancy, presets, the lists of section 6. Not offered at the shrine yet | `ui-feature` | unit | F1 | **done** (step 529) |
| F3 | **Model:** three looks for the owner, then the chosen one built, rigged and holding all 21 weapon families | `creature-model`, `creature-animation` | sheets, `hitbox_audit.gd` 0 flagged | - | **done** (step 503) |
| F4 | **Open the branch:** in `evolutions()`, shrine page with three rows, its evolution film, Compendium, GDD 02 and 22, patch note | `ui-feature`, `menu-fit` | unit + `--late` | F2, F3, step 502 | **done** (step 530) |
| F5 | **Balance:** against F0's baseline and both older forms, at range and up close; then the owner plays it | `balance-pass` | power table + bot | F4 | **done** (step 540: GDD 22 "Flarelock's balance pass"); the owner's playtest is next |
| SP1 | **Measure honestly:** `power_table.gd` counts spells and stops its fights slowing each other (section 9); restate its targets, change no enemy | `balance-pass` | power table | - | done: step 509 |
| SP2 | **Spell damage and MP** for every form (section 9) | `item-economy`, `balance-pass` | unit + `--smoke` + power table | SP1, CB1 | done: step 512 |
| SP3 | **A button for each spell** (section 9) | `ui-feature`, `menu-fit` | unit + `--smoke` | CB1 | done: step 516 |
| SP4 | **Cast as a weapon type,** and the held-back list (sections 10 and 11). Nothing new to see in play | `item-economy` | unit + `--late` | SP2 | done: step 517 |
| SP5 | **The staff** (section 10), then the owner plays it | `weapon-family`, `sfx` | unit + `--smoke`, sheets | SP3, SP4 | done: step 528; the owner still has to play it |
| SP6 | **The wand** (section 10) | `weapon-family`, `sfx` | unit + `--smoke`, sheets | SP5 played | done: step 535; the owner still has to play it |
| SP7 | **Cast's relics and Prime effects,** and the perks of both weapons | `item-economy` | unit + `--late` | SP6 | done: step 536; the owner still has to play it |
| A1 | **Owner picks** Ashveil's notables, minor traits and gate; its engine pieces | `item-economy` | unit + `--smoke` | F5, SP5 | **done** (step 538) |
| A2 | **Content**, as F2, plus the Inferno Pillar (spell, effect, sound) | `ui-feature`, `sfx` | unit | A1, SP7 | **done** (step 539) |
| A3 | **Model**, as F3, holding the staff and wand too | `creature-model`, `creature-animation` | sheets, `hitbox_audit.gd` | - | **done** (step 521); SP5 and SP6 check their grips |
| A4 | **Open the branch**, as F4 (four rows at the shrine; its film is made, step 541), and **let staves and wands drop and sell** | `ui-feature`, `menu-fit` | unit + `--late` | A2, A3 | **done** (step 542) |
| A5 | **Balance:** against section 9's targets, then the owner plays it | `balance-pass` | power table + bot | A4 | **done** (step 543); the owner plays it next |

F0 can start now; SP1 is built (step 509). The SP rows don't wait for Flarelock, and the armor plan's row CB1 that SP2 and SP3 waited for is on `main` (step 507).
`SliceContent.flarelock()` holds the body and the proposed stats; F2 fills in the rest and adds it to `FORM_IDS`.

## 8. Done when
- A new character can become any of the four forms, and the shrine shows each one's tree, traits and closing branches before the choice.
- An old Pyrefang or Magmaul save loads unchanged, keeps its x2 on guns, and is not offered the new forms.
- Flarelock beats today's gun builds, and with a melee weapon it is no better than the form made for that weapon.
- Each of the six guns has a tree route worth taking: no family is more than 25% behind the median on `build_table.gd`.
- Ashveil with a staff or a wand meets section 9's targets. With any other weapon it is no better than the form made for that weapon.
- A staff-only Cindrel can become Ashveil at Lv 15.

## 9. Spells for every form (rows SP1 to SP3)

**Rules 1 to 3 are built (step 512, row SP2);** the numbers as shipped are in [GDD 05](gdd/05-spells.md) and the before and after in [GDD 22](gdd/22-builds.md#build-progression-step-369).
What follows is the reasoning, with step 509's numbers.

**Why** (`tools/power_table.gd -- spells`, step 509). Damage a second on one target, `BuildStages`' expected build on the Pyrefang line, 30 s. "Weapon" is the crit build
swinging. "Spells" is the caster build only casting what its form has: Ember Bolt as Cindrel, Flare Burst too as Pyrefang.

| Entering | Weapon | Spells, real MP | Spells, endless MP | Both, casting whenever possible | MP first runs short |
|---|---|---|---|---|---|
| Spire, Lv 5 | 467 | 41 (9%) | 165 (35%) | 96% | 5 s |
| Gloamfen, Lv 13 | 613 | 93 (15%) | 178 (29%) | 73% | 12 s |
| Aetherworks, Lv 41 | 1,252 | 387 (31%) | 387 | 40% | never |
| Skyreach, Lv 51 | 1,831 | 546 (30%) | 546 | 43% | never |
| Hard, Lv 58 | 3,917 | 769 (20%) | 769 | 38% | never |
| Very Hard, Lv 85 | 6,264 | 1,153 (18%) | 1,153 | 37% | never |
| Nightmare, Lv 99 | 7,025 | 1,286 (18%) | 1,286 | 40% | never |

**"Both" is the worst news:** after region 2 every attack spell costs you damage, because the time was worth more swinging. A Magmaul's spells are weaker still (5% at Nightmare).
Kind to spells: Cast tech as high as the weapon's. Unkind: one target, so Flare Burst's area counts for nothing. The enemy never moved or hit back.

**1. Damage: a spell becomes a multiplier, not flat power** (proposal). Today it is `(power + WIS) x Cast tech x Focus`, and 40 or 70 power is nothing beside 414 WIS.
Adding a weapon's attack to that is not enough: at Nightmare it is worth about +45%, and the gap is 5.5x. So:

`(WIS + share x weapon ATK) x spell multiplier x Cast tech x Focus`

- **Share, as built:** any weapon's ATK once, a staff's **twice** and a wand's 1.2 times since step 543 (`Tuning.SPELL_ATK_SHARE_CAST`, `_WAND`; four times until step 528 measured it). ATK is small beside WIS, so "all of it against a quarter" would have made a
  staff worth only a third more. Twice makes them 1.2 (early) to 1.3 times (Nightmare) as hard, and the staff's own crit and its charged casts add the rest.
- **Multiplier:** for spells alone to match the weapon column on endless MP with a staff in hand, they need on average x3.6 at the Spire, x3.4 at Gloamfen, x3.0 at the Aetherworks,
  x2.9 at Skyreach, x4.2 at Hard, x3.9 at Very Hard and x4.0 at Nightmare (worked out from the table, not played). It stays within 2.9 to 4.2, so one number per spell fits the whole game, with
  staff swings, crit and perks making up the rest. Start at Ember Bolt x2.0, Flare Burst x3.4, and let SP2 measure.
- **Crit and speed, as built:** gear's crit chance and haste count for spells with any weapon. The weapon's own crit and on-crit effects need Hunter's Flame, or (row SP5) a staff or wand in hand.
- **Trap:** `DamageCalc.spell` is also what enemies hit you with (`enemy.gd`, `thornwarden.gd`, `sluiceguard.gd`). Change the player's side in `spell_strike`, never the shared formula.
  Minor Mend keeps its own formula, with 6% of max HP added in step 512 (its cost now grows, so its heal must). The Compendium prints the sum in three places.

**2. MP cost grows with you.** Today's costs are flat while MP grows about 9x from the Spire to Nightmare, so MP is a wall early and nothing later. Cost becomes a share of
the **form's own MP at your level, before gear**, so MP on gear still buys more casts.

**3. Weapon hits give MP back,** so every form mixes swings and spells. Pay by time, not by hit (`TechProgress.speed_factor`), or fast weapons win. As built: 2.5% of the form's MP for
each second of landing hits, a sixth of an Ember Bolt. The staff gives no more than other weapons (tried in step 528: too strong). **All refunds together stay under the cost of what you cast.** Spark Well (4% of max MP a cast) and Ebb and flow (3%) already
break that late: at the Skyreach Spark Well alone returns 14 MP on a 12 MP bolt.

**4. A button for each spell** (SP3, built in step 516). The swap button casts your second spell; the cast button always casts the first. Keep the action's id `spell_swap`, so saved key bindings
still work, and rename only its label. Also: the HUD's spell panel (both spells, both prompts), the Compendium's controls page, `test_compendium`.

**5. The tool** (SP1, step 509, built). `power_table.gd` read builds 1.5 to 1.9 times too weak, because its fights slowed each other. That is fixed and its targets restated; no enemy
changed ([GDD 22](gdd/22-builds.md#build-progression-step-369)). `-- spells` prints the table above; `tier=`, `form=`, `stage=` and `casttech=` change it. `weapon=Staff` puts the staff in hand and holds its spells into charged ones; `tap=1` taps them.

**Targets** (proposal, on one target, casting and swinging with real MP):

| Who | Against a weapon build of the same stage |
|---|---|
| Ashveil, staff or wand | 90-110% |
| Any other form with a staff or wand | 60-80% |
| Any other form with its own weapon | spells add to the weapon and never replace it: spells alone stay under about 50% |

## 10. The staff and the wand (rows SP4 to SP7)

| | **Staff** (first) | **Wand** |
|---|---|---|
| Feel | Two-handed, heavy, slow | One-handed, light, quick |
| Tap | Wide sweeps; the finisher plants the staff and a small burst goes off around it | A quick string of short bolts at one target |
| Reach | Melee, long | 8 m, well short of the Handcannon (14 m) and Rifle, or it is a better one |
| Hold | **Casts your spell charged:** bigger and stronger | A volley of bolts that spread over what is in front |
| Good at | A few huge spells, groups | Getting MP back, casting often, one target |

**Rules for both**
- **Basic attacks are weapon hits,** never spell hits or casts: they fire `HIT`, `FINISHER` and `CHARGED`. Otherwise a wand sets off Hex Echo, Quick Kindle and Twin Verse with every bolt.
- They cost no MP, train Cast, and use **WIS against the enemy's SPI** where others use STR against DEF (a branch in `weapon_strike`).
- Grades, tech gates (150 Cast for Beta and so on), chips, affixes and masterwork work as on any weapon. Cast tech is already saved, so old saves can hold what they have earned.

**The staff, as built (step 528):** a broken ring round a floating crystal, called **Staff**, Mythic **Hollow Moon** (the owner's picks). A caster build with it, swinging and casting, against the same form's weapon build:
Pyrefang 78% entering Gloamfen, 88% at the Skyreach, 79% at Nightmare; Magmaul 82% at Nightmare (before step 536; see below). The target is 60-80%, so it sits at the top of it and a little over at the Skyreach, an estimated stage. Ashveil (row A2) has to add
about a third from its own body and tree. Holding for a charged spell and tapping spells come out about level on one target; a charged spell does 1.8 times the damage for one spell's MP and reaches further, so holding is thriftier; groups are not measured.

**The wand, as built (step 535):** a crescent holding a star, called **Wand**, Mythic **Wandering Star** (the owner's picks). Three flicks and a big star that gives 2% of your MP back when it lands (`Tuning.WAND_STAR_MP`). A full hold
throws five bolts shared among everyone in front within 110 degrees, all at the one if there is one. It runs through `swing()`, not `shoot()`: `ranged` is true, but gun perks, the readied shot and aimed-shot rules never see it.
It doesn't charge spells; it casts them often. A caster build with it against the same form's weapon build: Pyrefang 86% entering Gloamfen, 80% at the Aetherworks, 76% at Nightmare; Magmaul 62% at Nightmare (before step 536; see below). At the Skyreach the
typical enemy is the Starshell Sentinel, whose shell stops shots, so a wand does as badly there as a Handcannon.

**Their build pieces (step 536),** the same for both weapons except the perks:
- **Relics (slot 1):** *Twin Chime* (finisher strikes again at 50%; the wand throws a second star), *Kindled Rim* (every 4th weapon hit readies your next damaging spell, +25%), *Answering Star* (a damaging spell readies your next weapon hit, +60%; from
  clearing Blightroot Hollow on Hard). Chime suits fighting with the weapon, the other two suit mixing it with spells.
- **Prime:** every 4th blow calls a star down on its target; or: spells give +20% weapon damage, every 4th blow gives +15% spell damage, every 4th spell hit rings again for 50%. **Perks:** seven each in `WeaponPerks`; the staff's look after a few big
  spells, the wand's after many small ones. **Seed:** Cast, from the Gloam Matriarch and the Solarch.
- **Nothing for a staff may hang on a finisher:** a held spell restarts the combo, so a caster never reaches one (measured: Kindled Rim did nothing until it counted hits).
- **Measured, a caster build with *Kindled Rim* against the same form's weapon build** (after taking ATK down, staff 1.0 to 0.8, wand 0.75 to 0.6, and the wand's bolts 0.75 to 0.6, to pay for the pieces above):

| | Gloamfen | Aetherworks | Skyreach | Nightmare | Magmaul, Nightmare |
|---|---|---|---|---|---|
| Staff | 76% | 96% | 89% | 76% | 78% |
| Wand | 83% | 80% | 32% (shell; 71% since step 539, with *Twin Chime*, against a foe that lets shots through) | 82% | 70% |

  Relics at Nightmare: staff 74 / 76 / 76%, wand 72 / 82 / 78% (Chime / Rim / Star). The staff is over 60-80% in the middle of the game: the weapon builds are weak there and the enemies have little SPI. Row A5 settles it with Ashveil in hand.

**The staff's hold**
- Let go of a full charge and it casts your **first** spell charged. Press the second spell's button while holding and it casts the **second** one charged.
- It pays that spell's MP and cooldown, and counts as a spell (`SPELL_CAST`, `SPELL_HIT`), not as a charged blow.
- Bigger: a wider burst or a thicker bolt, about 1.8x damage. Not enough MP, or a spell that does no damage (Minor Mend, Guard Up): the staff lets off its own blast instead, a normal charged blow.

**Out since step 542.** The split between families the game knows and families it gives out (step 517: `HELD_BACK`, `known_families()`, `cast_open()`, the `--held-weapons` option) is gone: `SliceContent.FAMILIES` is one list again, 23 long,
and `save_service.gd` drops any weapon whose family isn't on it. The Arms Dealer sells both from Alpha, so a Lv 1 Cindrel can start on Cast tech. Each got a default status like every family (staff Weaken 8%, wand Shock 5%; the staff's damage moved by 5% at most).

## 11. Places that skip Cast today (row SP4)
Cast was never a weapon, so much of the code leaves it out or loops "up to Cast".
**Done in step 517:** tech, saves and lists, the component, the archetype, the Compendium's sums and type page, `power_table.gd weapon=`. **Done in step 528:** finisher, sounds, `MoveSets`, `ModelLibrary`,
`CompendiumText.FAMILY_TEXT`, the Mythic name. **Done in step 542:** every `ashveil_*` preset holds a staff (or the wand in hand) and *Kindled Rim*. **Done in step 536:** Prime effects, slot-1 relics, `WeaponPerks`, the Cast seed (`BlightSeeds.TYPES`).
- **Tech:** `TechProgress.best_tech`, `dominant_type`, `catchup_mult`, `late_mult`. Keep `best_tech` without Cast: it is Pyrefang's and Magmaul's gate, and Ashveil's gate reads Cast itself.
  Give staff and wand **hits** the catch-up and late bonuses other weapons get; spells stay as they are.
- **Items:** `PrimeUpgrade.effect_texts`, slot-1 relics (none for Cast), `WeaponPerks`, `Implicits`, `SliceContent.FAMILY_COMPONENT`, `Tuning.ARCHETYPE_SPD`.
- **Feel:** the finisher and hit-sound matches on type in `player_controller.gd`, `SfxHits`, `MoveSets`, `ModelLibrary` (`TWO_HAND_GRIP`, `FAMILY_GRADE_TRIM`); all four forms must hold both.
- **Text:** the HUD's tech list, the Compendium's weapon type and family pages ("Not a weapon").
- **Tools:** `BuildStages.WEAPON`, `BuildPresets` (its caster kit still swings a blade), `power_table.gd`.
- **Tests:** `test_step27` (21 families), `test_relic_slots`, `test_prime_choices`, `test_progression`, `test_step399`, `test_combat`.

## 12. Still the owner's to decide

| # | Question | Default |
|---|---|---|
| 1 | How strong are spells for a form that isn't Ashveil and holds its own weapon? | **Decided (24 Dec 2026): under half of the weapon alone,** as in section 9's targets. **Casting must not cost you damage:** built in step 512 for a caster build. One cast in 5 s costs a weapon build nothing measurable; casting nonstop costs it up to 12% |
| 2 | The numbers in sections 9 and 10 | Starting values until SP2 and A5 measure them |
| 3 | Names and looks of the staff and wand | Staff **decided (24 Dec 2026):** the broken halo, "Staff", Mythic "Hollow Moon". Wand **decided (24 Dec 2026):** the star in a crescent, "Wand", Mythic "Wandering Star" |

**Prompt for any SP row:** `Use lean-session and session-sync. Build row SP<n> of docs/PLAN-new-forms.md: read sections 9 to 11 for it and the skill the row names. Claim the next free step. Finish with verify-and-ship; subject "Step N: ... (plan row SP<n>)".`
