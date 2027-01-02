# 06 · Equipment & items

## Equipment slots
| Slot | What goes there | Notes |
|---|---|---|
| **Weapon** | One weapon | Tech-gated. Carries 0–5 chip slots |
| **Armor Core** | Main armor | Big DEF/SPI and resistances. Carries 0–5 chip slots |
| **Armor Board** | Sub-armor | Smaller stat bonus. Boards are the only slot that accepts **ROMs** |
| **Relic** | Attack modifier | 2 slots: type-locked slot 1; universal slot 2 after the first Leviathan clear |
| **Quick slots ×4** | Disks | Usable in combat |

## Chips
- Socket into **weapon** or **armor core** chip slots (and boards).
- Grades: **Alpha → Beta → Gamma** (later: Delta). Alpha is sold in town. Beta and Gamma drop on Hard and Very Hard or come from upgrading at the Shardkeeper.
- Chip slots by rarity: Common 0–1, Rare 1–2, Epic 2–3, Legendary 3–4, Mythic 4–5.
- Chips can be removed for free and reused.

**Step 152 (Builds B3, GDD 22): stat chips are shares.** They scale with the build instead of a flat number, and Power/Focus apply where damage is dealt (`Equipment.power()`, `focus()`, `stat_pct()`, `total_stats()`), never inside the stat block.

| Chip family | Alpha | Beta | Gamma | Delta |
|---|---|---|---|---|
| Power | +4% weapon damage | +8% | +12% | +16% |
| Ward | +5% DEF | +10% | +16% | +21% |
| Focus | +5% spell power and healing | +10% | +16% | +21% |
| Haste | +2% attack and run speed | +4% | +6% (all Haste chips together stop at 20%, `CHIP_HASTE_CAP`; the Scout Board adds on top) | +8% |
| Resist (per element) | +40 res | +100 res | +200 res (stays flat) | +260 res |
| Element (weapon only, 1 per weapon) | Hits deal that element (Fire, Water, Thunder, Dark or Ground) | + 5% damage | + 10% damage | + 14% damage |
| Keen | +3% crit | +6% | +10% | +13% |
| Leech | 1% of damage healed | 2% | 4% | 5% |
| **Trigger** (drop; 25% of chip drops) | one rule each, grade sets the chance or size | | | |

- **Delta chips (step 433):** upgrade only: 3 Gamma copies and 9,000 shards at the Shardkeeper, once Aether Faults are open (`PlayerProgress.overload_open`, `Shardkeeper.chip_upgrade_lock`). They never drop and no shop sells them. A trigger chip takes the next step of its row; one that already works every time at Gamma (Rend, Mark, Crush, Bloodrush, Static, the crit chips) has its status or buff last 25% longer (`long`). Glass at Delta: Power 32%, Focus 40%, Haste 16%, Keen 26%. Two Delta chips can still be fused (9,000 shards). Upgrading and grafting go through `ChipDef.at_grade`, so trigger, glass and graft are always kept.
- **Chip levels (step 436, `ChipLevels`):** a Delta chip rises to +5 at the Shardkeeper (Raise Delta chips), worn or in the bag. Each level is worth 5% of its Delta value. A trigger chip grows in one thing only: how long it lasts if it always fires, else its chance, else its size. Each Aether Fault closed inside the clock pays one attempt that remembers its tier (`PlayerProgress.chip_attempts`): 80% when the tier is at least twice the level wanted, 20% less for each tier short. A failure costs only the attempt, and the game saves at once. A levelled chip is its own stack, keeps its graft, and can't be fused.
- **Special sockets (step 515, owner; `SocketMods`, `Tuning.SOCKET_MODS`, `SOCKET_MOD_CHANCE`):** a weapon or armor piece above Epsilon can drop with **one** special socket: 20% of Zeta pieces, 35% of Omega ones that have a slot. **Surge** (half of them): the chip in it is 50% stronger. **Spark** (30%): a trigger chip in it is 75% stronger. **Tempered** (20%): a glass chip in it costs half its extra damage taken. A boost works like a chip level (a trigger chip grows in its one thing; the Haste cap, trigger caps and "always" still hold) and multiplies with it; Surge raises a glass chip's cost too, and grafts are never boosted. The modifier belongs to the gear (`GearItem.socket_mods`), so chips come out plain. One Surge is worth about 5-8% (weapon damage or DEF) on a finished build. Saves carry `socket_mods`; older saves have plain sockets.

- **Old Haste** added SPD (a sliver of run speed and block chance); the new one is real attack and run speed, so it is capped. Old chips keep their family and grade, so they simply become the % version.
- **Gear affixes are shares too:** a stat affix rolls "+x% of that stat" (`Tuning.AFFIX_PCT_BASE` x `AFFIX_PCT_GRADE_MULT`), applied to the total after form, bought stats and flat gear. Resistance and crit affixes are unchanged. **Old saves:** a flat `stat` affix converts on load to the nearest `pct` one, keeping its roll quality (`SaveService._affix_from`); the kind itself is the marker, so nothing converts twice. Sapstone grafts stay flat (open: B10).
- **Chips in armor (step 723, PLAN-armor-links AL2).** Power, Keen, Haste and Focus chips work at **half** (`Tuning.ARMOR_CHIP_AWAY`) in armor not made for them, so the same six Power chips are no longer right for every build. Full in every
  weapon, and here (`ARMOR_CHIP_HOME`): **Power** Cinder, Bloodrust (Siege too until step 724) · **Keen** Storm, Scout, Longsight · **Haste** Storm, Gloam, Scout · **Focus** Tide, Sage, Catalyst. Ward, Resist, Leech and trigger chips are full everywhere. A glass
  chip's cost halves with it. The chip itself never changes: `GearItem.as_worn` works it out on a copy, like a special socket. The card, the socket page and the chip's own text say so.
- **Trigger chips** (`Tuning.TRIGGER_CHIPS`, `ChipTriggers`, family `TRIGGER`): each is a BuildEvents rule while socketed. **Weapon chips (offence):** Rend (finishers Bleed), Mark (crits Exposed), Crush (charged blows Weaken), Bloodrush (kills Hasten you), Riposte (parry: +20/30/40% damage for 4 s), Static (every 5th/4th/3rd hit Shocks). **Armor chips (defence):** Brace (taken: Fortified), Bulwark (blocked blow heals), Salvage (kills heal), Aegis (taken: a ward), Last Stand (below 35% HP, taken: heal), Aether Tap (disk: MP). Weapons take only weapon chips, armor only armor chips; stat chips go in either. New effects: `damage_buff`, `barrier`.
- **Fusion** (Shardkeeper > Fuse chips): two different chips plus shards (400 / 1500 / 4000 by the lower grade) make a **fusion-only** trigger chip of that lower grade. Recipes (`Tuning.CHIP_RECIPES`): Keen + Element(X) = crits apply X's status (Burn, Chill, Shock, Poison, Weaken), Power + Keen = Executioner (crit: +damage for 3 s), Leech + Ward = Lifeguard (taken: heal). Fusing 3 copies to grade up stays, and keeps the trigger.
- **Glass chips and perks** (step 169, B11; `GlassPerks`, `ChipDef.glass`, `Tuning.GLASS_*`): from **Hard** up, a chip drop is glass 8% / 12% / 16% of the time (Hard / Very Hard / Nightmare), and a dropped weapon or armor rolls a glass perk **instead of** its family's perk at the same odds. Normal never drops glass. A glass chip (Power, Focus, Haste or Keen) is worth about twice a plain one but makes you **take extra damage**, 50-60% of its upside (e.g. Gamma Power: +24% damage, +14% taken); it stacks apart, doubles its price, can be upgraded (stays glass) and is **not fusion material**. Glass perks: Glass Edge (weapon, +25% damage, +15% taken), Glass Fury (weapon, +10% crit, +6% taken), Glass Mind (armor, +25% spell power and healing, +15% taken), Glass Stride (armor, +8% haste, +5% taken). The downside is damage taken (`Equipment.glass_taken`, applied in `PlayerController.modify_incoming`; healing and nothing else is exempt) and shows in the item text. Saves: chips carry `glass`, gear carries `warped`, both read with defaults; a glass perk id is saved in `perk` / `wperk`, an unknown or wrong-slot one loads as none.
- **Early corruption, "Stir" in the game** (the word Corrupt is only for Blightseeds, step 705; the camp's **Blightwell**, `Corruption`; once per item; it left the Forge at step 398, owner's call: the Forge's work is certain, corruption is its own gamble): gold (`Tuning.CORRUPT_GOLD`) plus Sapstones (`Sapstones.cost`: 1 / 3 / 9 by grade). Rolls reroll 45% (one random perk or affix changes, via `Reroll.roll_new/apply`), twist 40% (the perk becomes a glass perk) or none 15% (price spent, item stays open). It **never destroys, shatters or locks** the item, and marks it `warped` so it can't be corrupted twice. The page calls it **Stir an item** since step 406, beside full corruption with a Blightseed (GDD 11), which can ascend a piece or shatter it.

**ROMs** |
| **Relic** | Attack modifier | 2 slots: type-locked slot 1; universal slot 2 after the first Leviathan clear |
| **Quick slots ×4** | Disks | Usable in combat |

## Chips
- Socket into **weapon** or **armor core** chip slots (and boards).
- Grades: **Alpha → Beta → Gamma** (later: Delta). Alpha is sold in town. Beta and Gamma drop on Hard and Very Hard or come from upgrading at the Shardkeeper.
- Chip slots by rarity: Common 0–1, Rare 1–2, Epic 2–3, Legendary 3–4, Mythic 4–5.
- Chips can be removed for free and reused.

Chip numbers are the % table under Step 152 above (one table; the old flat +STR / +DEF values are gone).

**ROMs** (boards only) are rarer and carry bigger effects, e.g. "+15% XP", "+25% shard pickup", "Auto-use HP Disk at 25% HP".

## Weapon perks (step 154, plan row B4)
Written in the shared trigger → effect language of GDD 22 (`WeaponPerks`, rules in `BuildEvents` format, source `wperk`).
- **Rolled perk:** every weapon that *drops* rolls one of its family's 3 perks (`GearItem.perk`, shown after the name, e.g.
  "Rapier · Needle"); shop weapons have none. Like armor: saved by id, an unknown id loads as none, an old dropped
  weapon rolls once on load (`wperk` key), an old bought one stays plain.
- **Mastery perks:** each of the 23 families has 4 fixed perks that unlock at **150 / 400 / 800 / 1300** tech of the
  weapon's type (`Tuning.MASTERY_TECH`; settled). A weapon has **one** mastery slot; an **Epic or better drop has a 12%
  chance** (`Tuning.MASTERY_SECOND_CHANCE`) of a second. You pick the active perk per slot (weapons page: **P** / pad
  Select, or the "Mastery perks" row on a bag weapon); a slot with no pick, or whose pick is not unlocked, uses the first
  unlocked perk not in use, so a fresh slot is never dead. The same perk can't fill two slots. Picks are saved in `mastery`.
- **Deep perks (step 676):** seven fixed perks, found only on Lantern Deep gear, sit in the rolled perk's place and can't be rerolled (`DeepGear`; GDD 20 "Deep gear").
- **Boss powers (step 735):** a boss Mythic's own power sits in the same place and is as fixed. `FixedPower` is the one question the Forge, the Blightwell, the loot filter, cards and saves ask about both kinds.
- Perks express the family: Rapier's Counterpoint (a dodge leaves the attacker Exposed), Lance's Skewer Deep (charged
  blows Shock), Spear's Skewer (charged blows stack Bleed), Flail's Spin Up (every 4th swing hits harder), and so on.
  They use only existing effects (statuses, damage buff, ward, heal, Hastened/Fortified) and so react with GDD 22's reactions.
- The weapon page lists the rolled perk and all four mastery perks with their gate; the Compendium has a "Weapon perks" table.

## Relics
**Step 153 (builds plan row B5, GDD 22): chosen by hand, in two slots, no tiers.** The game never picks a relic for you.
- **Slot 1 (type-locked, weapon-shaping).** Works only with its weapon type. Each weapon remembers the slot-1 relic you gave it (`GearItem.relic_id`, saved with the weapon), so favourites keep their own. A weapon with no memory keeps the relic you already wear if it fits its type, otherwise the slot is empty ("No relic chosen for X weapons"). The relics of a type are trade-offs, not upgrades.
- **Slot 2 (universal trigger relic).** Any weapon, shared by all of them, a plain `BuildEvents` rule (GDD 22). It opens after the **first Spire Leviathan kill** (`RelicDef.slot2_open`, read from the `leviathan` goal counter, so old saves have it); until then the menu shows "Locked" and the HUD "Relic 2 locked: Leviathan".
- The gear menu and the HUD show both slots. The relic menu for slot 1 lists only the held weapon's type, plus locked rewards of that type with "To unlock: <goal>".

**Slot 1** (starters free; rewards are owned the moment their goal is done: a save that already did it owns the relic, there is no save field):

| Type | Relics |
|---|---|
| Slash | **Echo Edge** (finisher repeats at 50%) · **Wind Seam** (charge: 120% slash wave, 11.7 m) · *Reaper's Fang* (+60% under 25% HP; Spire Hard clear) |
| Blunt | **Quake Brand** (charge: shock ring) · **Drumroll** (finisher hits again at 40%) · *Undertow Maul* (charge drags enemies in; 50 parries) |
| Shot | **Split Chamber** (every 4th shot splits in 3) · **Deadeye** (+40% under 25% HP) · *Ricochet Rig* (shots jump on twice; 25 chests) |
| Pierce | **Gale Tip** (charge: 120% gust, 14.3 m) · *Stormneedle* (charge arcs through 3 more; Spire in 12 min) · *Bare Hands Brand* (+90% under 25% HP; Leviathan, no disk) |
| Crush | **Fault Stone** (charge: ground ring) · **Gravestone** (+45% under 25% HP) · *Sinkhole Seal* (charge drags enemies in; Crowned No More) |
| Blast | **Cluster Cap** (every 4th round splits) · **Short Fuse** (+40% under 25% HP) · *Bounce Core* (a bomblet to the nearest other enemy; Very Hard clear) |
| Force | **Twin Pulse** (finisher strikes again at 50%) · **Static Charge** (charge: 90% pulse, 10 m) · *Arc Lattice* (charge arcs through 4 more; Nightmare clear) |
| Cast | **Twin Chime** (finisher strikes again at 50%) · **Kindled Rim** (every 4th weapon hit: your next damaging spell +25%) · *Answering Star* (a damaging spell: your next weapon hit +60%; Hollow Hard clear) |

(Bold = starter, italic = reward.) Effects: **Execute** (+power damage under 25% HP), **Chain arc**, **Vortex** (bosses resist the pull), **Ricochet**.

**Slot 2** (rules in `SliceContent.relics()`, `RelicDef.rules()`; opens after the first Leviathan kill):

| Relic | Rule | Source |
|---|---|---|
| Parry Ember | on parry: +25% damage for 5 s | starter |
| Bloodtithe | on kill: heal 2% of max HP | starter |
| Warding Knot | on taking a hit, 20%: a ward of 6% max HP | starter |
| Disk Surge | on disk use: Hastened 5 s | starter |
| Charge Siphon | on charged blow: +5% MP | starter |
| Hex Echo | on spell hit: rings once more at 60% (never from an echo) | Level 20 |
| Hunter's Lens | on hit or spell hit, enemy under 25% HP: +50% extra strike | Nothing Hidden (all secrets) |

Saves: `equipped.relic` is slot 1 (the worn weapon's), `equipped.relic2` slot 2, and each weapon's `relic` in its gear entry; all read with defaults. An old save keeps its single relic in slot 1 (the weapon adopts it); an equipped Cast relic from an old save moves to slot 2. Later: relic rarity scaling is dropped for the trade-off design.

- **Boss uniques (step 206, grind pass).** Each boss guards unique slot-2 relics, each a new trigger + effect pair (no tiers:
  none is a stronger copy of another relic): Spire Leviathan, Tidecaller Pearl (every 6th hit strikes again for 80%) and Drowned
  Crown (under half HP, kills ward 10%); Gloam Matriarch, Mire Heart (hits on Poisoned enemies 25% to Weaken) and Brood Fang
  (crits on Elites heal 3%); Sluiceguard, Sluice Cog (charged blows hasten 4 s); Thornwarden, Thorn Ring (a guard wards 8%).
  A kill (never one that pays nothing) drops one you don't have with `Tuning.BOSS_UNIQUE_CHANCE` 6 / 10 / 14 / 18% by mode
  (mini-bosses half), +2% per miss on that boss until one drops; once a boss's are all found it stops rolling (no duplicates).
  Hard Leviathan: about 6 clears for the first, ~15 for both. Owned once found (`PlayerProgress.relics_found`, with the pity in
  `unique_pity`; both saved, default empty). The Compendium's "Boss uniques" page is the collection (found / chance now).
  Code: `BossUniques`, `SliceContent.relics` (`_unique`), the kill in `TestArena._on_enemy_died`.

## Boss Mythics (step 735, [PLAN-boss-mythics](../PLAN-boss-mythics.md))
Gear one boss drops and nothing else does, always Mythic, from Hard up (odds: GDD 07). Each is an existing family with a fixed **power** in place of the rolled perk
(`BossMythics.ROWS`; a piece is one when `GearItem.perk` is an id from there). Built so far: the Spire Leviathan's six, the Gloam Matriarch's six and Specimen Zero's six (step 742; `MythicPlay` runs the Leviathan's, `MythicGloam` and `MythicZero` theirs, all through `MythicSet`'s hooks). Each has **a model of its own** (step 740), never its family's: `MythicLooks`, art README.
- **Big blow:** a finisher, a charged blow or spell, and every 5th shot of a gun (`BOSS_MYTHIC_SHOT`), as a gun has no finisher.
- **What a power makes sets nothing off** (`MythicPlay`, `pc.myth`): its damage is no hit, crit, kill or finisher, and the status its text names fires no STATUS event and no reaction.
- A blocked blow still lays a well or a pool; the ninth wave and a lit tile wait for a clean one.
- What lies on the floor (`MythicSpot`) goes when its weapon leaves your hand, when you fall, and when you are 60 m away. The oldest makes room.
- The ninth wave's count is a glyph with its number after your statuses on the HUD.
- **Numbers (`Tuning.BOSS_MYTHIC`) were measured in step 742** with `tools/mythic_table.gd`: used well, a power is worth 5 to 12% over the best perk the piece could have rolled (the table is in the plan, section 9).
- **Take it home (step 741):** beat a piece's own boss with it worn or in hand and it rises to that mode's best grade, for certain and for nothing: Hard Delta, Very Hard
  Epsilon, Nightmare Zeta, Overload 5 and up Omega (`BOSS_MYTHIC_OMEGA`). Each affix keeps its roll quality at the new size; the roll, perks, chips and layers stay. What you can't
  use at the next grade yet is owed (`PlayerProgress.mythic_rises`, on the piece's page) and comes within a second of your being able to. Code: `BossMythics.owe` / `settle` / `raise`.
- Debug builds: F6 drops every boss Mythic at your feet at the best grade you can use.

## Loadouts (step 382, UI polish U7)
- Three slots (`Loadouts`, `PlayerProgress.loadouts`). Each saves what you wear: weapon, Armor Core, Armor Board, relic 1, relic 2 and both spells. Chips stay in the gear they are socketed in and are never moved.
- Wearing one goes through the same equip functions as doing it by hand, gear before spells, so tech and level requirements, the relic 2 lock, relic types and gear-granted spells all hold. A slot that was empty when saved is emptied. The weapon remembers the loadout's relic 1.
- A piece that is gone, or can't be used now, is skipped and named in one message; what you wear in its place stays, and the rest still applies.
- Selling, dismantling or destroying a piece in a loadout says so in the question; selling one with no chips now asks because of it. Nothing is blocked. The Forge's "Dismantle spare weapons" never marks a loadout piece; you can still mark it by hand.
- Saved as `loadouts` (bag indexes, plus each piece's name so a gone one can still be named); older saves have none.

## Disks (consumables)
| Disk | Alpha | Beta | Gamma |
|---|---|---|---|
| HP Disk | +450 HP | +1800 HP | +5400 HP |
| MP Disk | +400 MP | +1600 MP | +4800 MP |
| Buff Disk (STR/DEF/SPD) | +15% for 60 s | +25% | +40% |
| Cure Disk | Remove statuses | n/a | n/a |
| Purge Disk Alpha | Remove one stack of each debuff (step 33) | n/a | n/a |
| **Gate Disk** | Opens a portal to camp from anywhere outside a boss fight or a sealed ambush; a blue portal in camp leads back to the exact spot with the run intact (cleared rooms, doors, keys, checkpoint). Any other way out drops the return point | n/a | n/a |

## Shards and the Shardkeeper
- Every enemy drops **aether shards** (more for variants). Shards are vacuumed up within a short radius.
- At the **Shardkeeper** in town you spend shards to:
  - **Buy passive tree nodes** (step 158, GDD 22): % stat nodes, notables and keystones in one tree per form. This replaced stat buying (+10 HP / +5 MP / +1 per purchase, `20 × (n + 1)^1.5`), which is retired: old saves get the shards back.
  - **Fuse chips** (step 152): two different chips make a trigger chip (see Chips).
  - **Upgrade chips**: fuse 3 copies of a chip plus shards into one chip a grade higher. Alpha → Beta costs 500 shards, Beta → Gamma 3000, Gamma → Delta 9000 (once Aether Faults are open).
  - **Identify** hidden evolution requirements (costs scale with stage).
- You lose 10% of carried (unbanked) shards if knocked out. Shards spent or **banked** at the Shardkeeper are safe.

## Shops (hub town)
- **Disk Shop**: HP, MP and Gate disks (Alpha, plus Beta once Hard is unlocked).
- **Arms Dealer and Armory: a gold gamble (step 731, owner: "gamble gold sinks").** You pick the exact piece (a Gamma Longblade), and its rarity rolls when you pay: **Common 72%, Rare 21%, Epic 5.6%, Legendary 1.3%, Mythic 0.1%**
  (`Tuning.GAMBLE_WEIGHTS`), any of the five on any mode, Mythic on Normal too. The rest rolls as a drop's does (stat roll, affixes, perk, a granted spell on armor, a Mythic's unique), with at least one chip slot; never Prime, and never for Weapon Parts
  (step 706: gold must not buy Prime levels). No bad-luck protection, and tries don't feed the drops' own. A try costs the grade's Common price x `Tuning.GAMBLE_PRICE`: x1 at Alpha (100 / 120, a new player's first swap), x1.5 above (Beta 600 / 675, Gamma 1,800 / 1,950), and **Delta a flat 8,000 a try, weapon or armor** (step 737, owner; `Tuning.GAMBLE_GOLD`).
  Every weapon family is stocked, and every armor family your save can find, Alpha and Beta, Gamma and Delta once Hard is open. The shelf card says "Rarity ?", the odds, and how a plain Common compares. After paying you see the piece, with *Try again*, *Put it on* and *Sell it back* beneath (Epic and up asks first);
  a Rare or better comes with a burst of rays, more the rarer. Code: `Shop.roll`, `GameMenus._gamble_page`.
- **Chip Shop**: Alpha chips.
- **Forge**: Prime weapon upgrades, salvage (break items into materials), and reroll. It never gambles.
- **Blightwell** (`Blightwell`, step 398): the device on the Services street, across from the Forge, where gear is corrupted: early corruption, and full corruption with a Blightseed ([11](11-endgame.md), steps 405-406). `GameMenus.open_corruption`.
- **Prime choices (step 160, GDD 22):** a Prime's +3 / +6 / +10 effects each have two options for its weapon type (`PrimeEffects`); the Forge page of the weapon lists the unlocked tiers, first pick free, later switches cost 400 / 1000 / 2500 gold. Option 0 is the old effect (every 4th attack, +40% crit damage, the bigger version), option 1 a trigger rule (e.g. Slash +6: crits make you Hastened). Saved as `prime_choice` on the gear (missing = nothing chosen = the old effects).
- **Forge reroll (step 165, GDD 22):** reroll ONE rolled perk or ONE affix on a worn or bagged item (stats recompute at once); everything else on it is locked. Pay Sapstones (1 for Alpha, 3 for Beta, 9 from Gamma up: `Tuning.SAPSTONE_COST`) plus gold (`REROLL_GOLD` by grade). Each reroll on the same item costs 0.5x more (cap 5x; `GearItem.rerolls`, saved, default 0). You pay, see old and new side by side, and keep either; the price is spent both ways. A perk never rerolls to the one it has. A plain piece from before step 731's shops has no perk or affix, so it can't be rerolled. Code: `Reroll`; Forge pages in `GameMenus`.
- **Materials say what they are for (step 705, `Materials`):** one row a material (name, use, source). The pickup line ("Got Prime Heart (you have 3). It raises a Prime weapon at the Forge."), and every price at the Forge, the Blightwell and the Schematics read it: have / need, and where more comes from. The Forge shows your gold and always starts with the Prime weapons (or how to get one); a blocked Prime level lists everything it is short of.
- **Targeted goal chests (step 165):** five goals (Through the Spire, The Spire Harder, Treasure Trove, Bare Hands, Veteran) also pay a targeted chest (`items_held[target_chest]`). At the Forge, open one and pick a theme: a status (every weapon family with a perk that applies it), a weapon family, or an armor family. It rolls Rare+ gear (15% Epic) of the best grade you can use (step 705, `BuildTargets.chest_grade`: your tech in that weapon type, or your level for armor, up to the top grade your hardest open mode drops) inside the theme, with a perk. Code: `BuildTargets`.
- **Prime Imprint (step 420; lower Primes and Masterwork, step 706):** the Forge uses up a bagged Prime weapon to lift another weapon of the same type (Slash, Shot ...), for one Prime Heart: one that is not Prime, or a Prime of a lower level, so a luckier drop never costs you your levels. The level and effect picks move over and the chips come back. Its Mk can come along for the gold between what those Mks cost on the two weapons (nothing when the new one is a lower grade; the higher of the two Mks is kept), or be left behind; affixes and layers are lost. Neither weapon may be ascended (`PrimeUpgrade.imprint`, `carry_gold`).
- **Masterwork (step 205, grind pass):** at the Forge any piece, worn or bagged, goes up one Mk at a time to Mk 10. Each Mk adds 2% to the piece's own ATK or armor stats (Mk 10: +20%, under one grade step; GDD 22). Mk L to L+1 costs the grade's shop price x 0.6 x 1.5^L gold (a Gamma piece about 82,000 to Mk 10, 2-3 Hard clears; Alpha Mk 1-3 a few hundred): gold alone since step 706. It never fails, never changes the buy, sell or dismantle price (no gold loop), and leaves with the piece unless a Prime Imprint carries it over; dismantling a masterworked piece asks twice. Shown as "Mk N" after the name (never "+N", the Prime level). Saved per piece (`masterwork`, default 0). Code: `Masterwork`, `GearItem.masterwork_mult`; numbers `Tuning.MASTERWORK_*`.
- **Forge stock (step 205):** the Forge sells Sapstones at 1,500 gold (`Shop.forge_stock`, type "material"), dear enough not to replace the Gate Siege. Never Weapon Parts (step 706): gold would buy Prime levels. `Shop.buy` refuses a type it can't hand over before taking gold.
- **Four materials on Normal (step 706):** Weapon Parts (raise a Prime), Prime Hearts (from main bosses, GDD 07: +3, +6, +8, +10 and an Imprint), Sapstones (from a won siege: rerolls and Stir) and gold (Masterwork). They replace 22 family components, 7 boss cores, three Sapstone grades and the Bog Spore nobody could use. Older saves convert once on load (`Materials.convert_old`): a component is 4 Parts, a core a Heart, Rough / Clear / Radiant 1 / 3 / 9 Sapstones, and 10 left-over fodder points a Part. Bag > **Materials** lists what you have met, with what each is for, where it comes from and your next use of it. Grafting is gone; a chip grafted before keeps its graft.
- **The Forge, piece first (step 707):** the first page is what you wear and your Primes (the weapon in hand on top, a tag says how many works you could pay for now), then *Another piece from the bag*. A piece's page (`GameMenus._forge_piece`) has every work it can take, each with its price or what it is short of, and where more comes from: raise the Prime, Masterwork, reroll, Imprint (from either end), and for a Mythic in the Overload the Aetherforge and Pure Cut. Chests, caches and schematics show only once you have one. Each material has its own icon (`Materials.icon`), the bag's Materials page says each one's source on its row, and the Compendium's material table is under *Forge, shops and money*.
- **Curio Trader (step 165):** a camp stall beside the Mode Stone. Every return to camp is a new visit (`PlayerProgress.curio_visit`) with a new theme (a status, a weapon type or an armor family) and four Rare+ pieces with perks at 2.5x the normal price (`Tuning.CURIO_PREMIUM`), one of each. Its grade follows your modes but stops at Gamma (`BuildTargets.grade_for`). The stock is a pure function of the visit number, so a reload shows the same stall; sold slots are saved (`curio_sold`, both default empty).

## Slice numbers (step 6)
- **Bag:** 60 weapons and armor pieces, +15 for each difficulty mode unlocked (60 / 75 / 90 / 105; the highest unlocked counts, never the current mode; `PlayerProgress.bag_size`, `Tuning.BAG_PER_MODE`). A one-time HUD line announces the new size. Chips and disks stack and don't count toward the cap. Equipped gear stays in the bag and can't be sold. A Prime weapon (the first clear's one-time reward) goes in even over the cap, so it is never left behind.
- **Dismantling (step 78):** in the bag, open any weapon and choose Dismantle. It is destroyed for **Weapon Parts** (`PARTS_BY_GRADE` 1 / 2 / 4 / 8 / 16 / 32 / 64 for Alpha to Omega, times the rarity value 1 / 2 / 4 / 8 / 16) and shards (5 / 10 / 20 / 40 / 80 / 160 / 320, times the same). No gold since step 706: **gold comes from selling, Parts from dismantling**, so the choice means something. A Prime also gives back every Prime Heart, its Faultglass and a quarter of the Parts put into it (`Dismantle.refund`, the same as a shatter). Always asks first; Delta or better, Epic or better, or any Prime asks twice. Never the equipped weapon, never armor; chips socketed in it go back to the bag. **Bulk (step 194):** Bag > Mark to sell or dismantle runs the same sell and dismantle rules over every marked item (GDD 16). **Loot filter (step 208, playtest 2 M2):** two options, *Auto-dismantle rarity* (Off / Common / Rare or below / Epic or below) and *Auto-dismantle grade* (Off / Alpha … Zeta or below), set in Bag > Loot filter or title Options (`GameSettings` `loot_rarity`, `loot_tier`, Off by default). **One rule (step 372, playtest 4 M4):** a gear drop must fit both (an unset one reads *Any* and doesn't limit; both unset is Off), so rarity alone takes that rarity at every grade, grade alone every rarity at that grade. A matching drop is dismantled the moment it is picked up and never takes a bag slot: weapons pay a normal dismantle (Weapon Parts, shards, disk chance), armor an eighth of its sell price and a quarter of a dismantle's shards (`Tuning.LOOT_FILTER_ARMOR_GOLD`, `LOOT_FILTER_ARMOR_SHARE`; minimal, since there is no interaction); socketed chips go to the bag; a short HUD line says what you got. Never Primes, chips, disks, keys or boss materials; shop, locked and equipped gear never comes through a pickup (`LootFilter`). **Rules of your own (step 588, owner: pick weapon, core and board types, and recolour drops the way Last Epoch does):** Loot filter also holds up to 16 rules (`LootRules`, saved in `GameSettings` `loot_rules`), read from the top; the first that fits a gear drop decides, and the rarity / grade pair above is what happens to everything else. A rule does one of three things: **Dismantle** (on pickup, paid as above), **Recolour** (the drop, its beam and its name take one of 12 colours on the ground, with a ◆ either side of the name; optionally *Stand out*, a Legendary's beam and a bigger name) or **Keep** (as it is). Recolour and Keep also protect a drop from every rule below them and from the pair. It fits by weapon families (a whole type at once or one by one), Armor Core and Armor Board families, a rarity range, a grade range, a least number of chip slots, and any one of the chosen bonuses; what isn't set doesn't limit. A dismantle rule never takes a Legendary, a Mythic or a Prime, whatever its range. New Recolour and Keep rules join the top, new Dismantle rules the bottom and start at Commons only. Changing a rule recolours what already lies on the ground.
- **Selling:** any shop buys gear for 37.5% of its grade's price (30% from Gamma up), times a sell rarity curve ×1 / 2 / 3 / 4 / 6 (Common … Mythic) and ×3 for a Prime (step 198; `Tuning.SELL_RATIO`, `SELL_RATIO_HIGH`, `SELL_RARITY_VALUE`). Buy prices, Weapon Parts and dismantle shards keep the full rarity values (×1 / 2 / 4 / 8 / 16). Chips socketed in it go back to your bag.
- **Prices (gold):** weapons 100 / 400 / 1200 by grade (Alpha / Beta / Gamma); armor 120 / 450 / 1300; chips 150 / 900 / 4000; every disk 500, Gate Disk 2000 (the bag holds 10 of each). Drops are worth more by rarity (×1, ×2, ×4, ×8, ×16) and Prime triples the price.
- **Armor in the slice** (stats at Alpha; ×2 at Beta, ×3.5 at Gamma, then ×5.5 / 8 / 11 / 15; a family's own resistance grows more gently: ×1.4 at Beta, ×1.9 at Gamma, then ×2.5 / 3.2 / 4 / 5, `Tuning.ARMOR_RES_MULT`):

| Piece | Slot | Alpha stats | Archetype |
|---|---|---|---|
| Bark Plate | Core | +30 HP, +22 DEF (26 until step 724), +2 SPI, +50 Ground res; **signature** | The wall: blows hurt far less, specials don't |
| Tide Mail | Core | +6 DEF, +18 SPI, +8 WIS (+15 MP, +24 SPI and no WIS until steps 732-733), +60 Water res; **signature** | The ward: specials and spells hurt far less, blows don't |
| Cinder Coat | Core | +5 STR (10 until step 732), +10 DEF, +6 SPI, +60 Fire res; **signature** | The striker: hits harder, guards middling |
| Scout Board | Board | +8 SPD, **Haste +2%** swing and run speed (3 / 3 / 4 / 4 / 5 / 6% by grade, `Tuning.ARMOR_HASTE`; 5 to 12% until step 733; stacks with the weapon's archetype bonus); **link** | Speed |
| Sage Board | Board | +15 MP, +8 WIS; **link** | Spells |
| Bulwark Board | Board | +32 HP (40 until step 724), +5 DEF; **link** | Health |
| Storm Harness (step 510) | Core | +4 STR, +6 DEF, +10 SPI, +4 SPD, +60 Thunder res, **Crit +2%** (2 to 5% by grade; 4 to 10% until step 732); **signature** | Crits, quick blows |
| Gloam Shroud (step 510) | Core | +25 HP, +6 DEF, +12 SPI, +60 Dark res; **signature** | Damage over time |
| Catalyst Board (step 510) | Board | +6 SPI, +4 WIS; **link** (until step 733 statuses also lasted 10 to 16% longer) | Reactions |
| Siege Board (step 510) | Board | +2 STR (6 until step 724), +3 DEF, **charging 8% faster** (8 to 18%); **link** | Charged blows |
| Longsight Board (step 511) | Board | +2 STR (5 until step 733), +3 SPD, **moving while aiming a gun +20%** (every grade); **link** | Guns |
| Bloodrust Cage (step 511) | Core | +6 STR (16 until step 724), +4 DEF, no resistance, no gear spell; **signature** | Low HP, charged blows |

- **Where the later families come from (step 510, `ArmorPool`).** Everything after the first six opens with the first Spire Leviathan clear, as relic slot 2 does: drops, the Armory,
  goal chests, Fault caches and the Curio Trader. From then on a region's armor drops lean 3 to 1 to its own two (`RegionDef.armor`): Saltmere Siege and Scout, Gloamfen Gloam Shroud and
  Catalyst, Aetherworks Storm Harness and Longsight, Skyreach Bloodrust and Sage. Past 24 rows the Armory asks for cores or boards first. The Curio Trader is about armor as often as before.
- All 12 families are built (steps 507 to 511) and measured (step 519: GDD 22 "Armor builds"; no number changed).
- **Armor links (steps 724, 732 and 733, PLAN-armor-links AL3 and AL4).** The core makes something (its **signature**), the board decides what you do with it (its **link**). Fixed on every piece of the family, shop pieces too; the rolled
  perk comes on top. Numbers in `Tuning.ARMOR_LINK`, words and rules in `ArmorLinks`, the fight in `LinkPlay`. A board answers to `BuildEvents.SIGNATURE`, never to a named core, so the other families join by getting a row and firing it.

  | Piece | What it does (shares of max HP) | Key stat: what it raises |
  |---|---|---|
  | Bark Plate | a guarded blow raises a ward of 3% (once a second at most, after the blow), a parry 6%, up to 9% | DEF: the ward and its limit |
  | Bloodrust Cage | a charged blow or shot costs 5% (never your last), hits 15% harder and Bleeds at a third of full strength | HP: the harder blow and the Bleed |
  | Tide Mail (732) | a parry catches the attacker and everything within 5 m for 5 s: dragged in by 2.5 m (a boss stays), Chilled, and your blows, shots and spells hit it 15% harder | SPI: the extra damage |
  | Cinder Coat (732) | a finisher, charged blow or charged shot sears what it hits for 25% of its damage again over 3 s, and Burns at a third of full strength | STR: the searing |
  | Storm Harness (732) | every 5th blow, shot or spell that lands calls a bolt worth 14% of all that those five dealt; half of it leaps to one more enemy within 7 m; both are Shocked | SPD: the bolt |
  | Gloam Shroud (732) | every 5th blow, shot or spell that lands leaves venom worth 16% of all that those five dealt, over 6 s, and a stack of Poison at a third | HP: the venom |
  | Bulwark Board | the signature also adds a ward of 4% (a parry 8%), with room for 12% more; a finisher or charged blow that lands spends up to 8%, +7% damage for each 1% | DEF: the blow |
  | Siege Board | the signature fills 20% of your next charge and makes that blow 15% harder (a parry, or two signatures: twice both); raising the guard keeps the charge you hold | STR: the blow |
  | Scout Board (733) | the signature Hastens you for 3 s (a parry 6 s); while Hastened, by this or anything else, +5% crit chance and +10% crit damage | SPD: both crit bonuses |
  | Sage Board (733) | a spell that hits sets off the core's signature, at most every 4 s (Tide gathers round the target, Bloodrust asks no blood); each signature makes your next damaging spell 30% harder (a parry 60%) | WIS: the spell |
  | Catalyst Board (733) | after a signature, your next reaction makes the blow, shot or spell after it 90% harder (a parry: the next two reactions) | SPI: the blow |
  | Longsight Board (733) | the signature marks what it touches for 6 s; your shots and wand bolts hit marked enemies 18% harder | SPD: the shots |

  - **Key stat:** only that piece's own % affixes count (no chips, no other piece), so the card can say its own number. An average roll adds 45% at every grade (Bulwark 75%), +100% at most.
  - **Order:** a charged blow spends the old ward first and raises the new one after, so paying blood leaves a ward up. A miss spends no ward. Everything one blow strikes gets the same bonus.
  - **Input:** a fresh press never starts fuller than 70%, so a tap stays a tap; attack held all through a guard goes on where it was.
  - **A blow (step 732)** is one swing that lands, one pull of a trigger, one throw of a wand or one cast, however many enemies or pellets; echoes never count. Searing and venom are not statuses:
    a reaction can't use them up, and they are sized by the blows that made them, so a jab and a charged blow are both fair.
  - **Limits, said on the card:** a gun sears only with its charged shots, and a staff only with its finishers; a gun spends the ward only on its charged shot; a staff's held attack lets a spell go, which is no charged blow; Kindled Fang allows no ward.
- **Armor archetypes (step 128).** Picking a core is a trade, not a straight upgrade: at the same grade Bark takes about 15-25% less from blows than Tide, and Tide about as much less from specials than Bark (measured against a form's own DEF/SPI at the level that grade is worn). A family's bonus affixes lean to it: a stat affix rolls one of its lean stats half the time (`SliceContent.ARMOR_LEAN`: Bark HP/DEF, Tide MP/SPI, Cinder STR, Bloodrust HP/STR, Scout SPD, Sage MP/WIS, Bulwark HP/DEF) and a resistance affix its own element half the time (`Tuning.AFFIX_FAMILY_LEAN`), so rare pieces sharpen the archetype instead of blurring it.
- **Granted spells (step 155, row B8).** Armor can carry one utility spell (`GearItem.spell`, `SpellGrants`); it is granted while worn, shown on the item page ("Grants spell") and in the Spells picker, saved by id (unknown or wrong-family ids load as none, old saves have none). The Armory's pieces roll one like a drop (step 731).
- **Armor perks (step 129).** Every armor piece that **drops** rolls one perk from its family's list (`ArmorPerks.POOLS`, numbers in `Tuning.PERK`); so does what the Armory rolls (step 731). A perk a family no longer rolls stays on the pieces that have it and still works (`ArmorPerks.RETIRED`, step 732: Deep Roots, Ember Trail, and Insulated on Storm, Gloam and Bloodrust). Core and board perks both work. The perk shows after the item's name ("Bark Plate Beta · Thornbark"), on its page and in the Compendium (Armor perks). Saved by id on the item (`perk`); an unknown id loads as none, and a dropped piece from a save made before perks rolls one once on load (bought pieces stay plain).

| Family | Perks it can roll |
|---|---|
| Bark Plate | **Rooted** (guard lets 20% through, not 30%; shoves and the Shock jolt halved) · **Thornbark** (a guarded blow from within 3.5 m hurts the attacker back for 35% of it, unblockable) · **Iron Bark** (named Last Stand until step 718, like the chip) (under a third of your HP: Fortified 6 s; 20 s cooldown) · **Bulwark Stance** (guard held 1 s: the next blow, even a guard break, is held and the attacker is Exposed; 3 s cooldown) · **Deep Roots** (no longer rolls since step 732) (standing still, no blow or cast, grows a root every 1.5 s, up to 3, each −8% damage taken; moving drops them; each root shows its count and a ring at your feet) · **Groundbreaker** (a charged blow's 3.5 m shockwave knocks regular enemies down for 0.8 s) |
| Tide Mail | **Ebb** (a parry heals 6% of max HP) · **Undertow** (the signature reaches 2.5 m further, drags 2.5 m more and holds 3 s longer; until step 732 it was the drag itself) · **Tidewall** (living through a telegraphed special puts up a ward of 12% of max HP; 8 s cooldown) · **Still Water** (MP regen ×2) · **Riptide** (after a parry, the next blow within 4 s is unblockable and +30%) · **Cleansing Flow** (debuffs on you last half as long; an HP or MP disk also takes off one stack) |
| Cinder Coat | **Kindle** (the signature sears 50% harder; until step 732 finishers burned) · **Flashpoint** (finishers and charged blows +30% on burning enemies) · **Overheat** (+15% to bosses and mini-bosses, so break gauges fill faster) · **Firebrand** (a crit Weakens) · **Stoke** (each blow you land +5% damage, up to 5 times; your finisher or charged blow uses it up, a gun on every fifth shot; getting hit puts it out. Step 723: it used to hold at +25%) · **Ember Trail** (no longer rolls since step 732) (for 4 s after a kill, your steps drop embers every 0.35 s that last 2 s; an enemy within 1.1 m of one burns) |
| Scout Board | **Slipstream** (a kill: Hastened 3 s) · **Afterimage** (+5% dodge with any weapon; a dodge makes the next blow within 3 s a sure crit) · **Tailwind** (+10% dodge while Hastened, any weapon) · **Hit and Run** (a finisher that hits: Hastened 2 s) · **Momentum** (2 s of unbroken running: the next blow within 3 s +25%) · **Skirmisher** (−15% damage taken while moving) (step 507). Haste stays built in on every Scout Board |
| Sage Board | **Arcane Echo** (every third spell costs no MP) · **Leyline** (spells cast with MP over 80% hit +25%) · **Quickcast** (spell cooldowns ×0.75) · **Mana Shield** (while MP is over half, 25% of a hit is paid in MP at 2 HP per MP, never below half) · **Spellweave** (a spell hit: the next weapon blow within 4 s is +30%) · **Wellspring** (a kill restores 6% of max MP) (step 133) |
| Bulwark Board | **Second Wind** (a hit that would knock you out leaves 1 HP; 120 s cooldown) · **Bloodwell** (healing from disks and spells +30%) · **Lifebloom** (after 5 s unhit, 1% of max HP a second) · **Overflow** (healing past full HP becomes a ward, up to 15% of max HP) · **Heartguard** (an HP disk also Fortifies you for 5 s) · **Endurance** (−15% damage taken while over 75% HP) (step 133) |
| Storm Harness | **Live Wire** (a crit on a Shocked enemy arcs to 2 more within 7 m for 40%) · **Overcharge** (every 5th crit strikes again at full damage) · **Static Skin** (an enemy that hurts you is Shocked) (step 510) |
| Gloam Shroud | **Festering** (your Poison and Bleed last 40% longer) · **Contagion** (a Poisoned enemy that dies, also of the Poison, passes it to the nearest one within 6 m at full strength) · **Harvest** (a finisher deals the Poison left at once) (step 510) |
| Catalyst Board | **Volatile** (reaction bursts reach 6 m, not 4) · **Chain Lab** (an enemy you made react can again after 2 s, not 3) · **Residue** (a reaction: the next blow within 4 s +40%) (step 510) |
| Siege Board | **Braced** (−15% damage taken while charging; 25 until step 724) · **Breaker** (charged blows +15%, 25 until step 724, on bosses and mini-bosses, so gauges fill faster) · **Aftershock** (a charged kill: a charge started within 4 s is full at once) (step 510) |
| Longsight Board | **Steady Hand** (a shot at a full-health enemy +40%, all its pellets) · **Point Blank** (a shot within 5 m pushes the enemy back 1 m, once a shot; Elites half, bosses never) · **Spotter** (15% a shot to Expose the first enemy it hits, from beyond 8 m). Guns only (step 511) |
| Bloodrust Cage | **Red Line** (under 40% HP: weapons and spells +25%) · **Blood Price** (on top of the signature, each charged blow or shot costs 3% more of max HP, hit or miss, never your last, and hits 15% harder; until step 724 it was 5% and 35% alone) · **Cornered** (a kill under 40% HP: a ward of 10% of max HP) (step 511) |

  Steps 129-130 built the first ones. Steadfast (an early idea) was dropped: there is no player knockdown to resist; Rooted covers shoves and jolts. Ember Trail uses its own ember spots, not `FieldEffect` (enemy fields only, with red danger rims).
- **Armor level gates:** Beta needs Lv 8, Gamma Lv 18 (then 30, 45, 60, 75).
- **Disks:** one shared cooldown after any disk, on every way of using one (quick slot, bag, menu key): 60 s after a Gate Disk, 20 s after an HP Disk (step 651, owner; was 8 s), 8 s after the others. The HUD slots show a sweep and the seconds left in large figures, and a bright edge as the wait ends; pressing early plays a soft "not yet". A saved Gate return point keeps the spot and run clock, keys and checkpoint, but the region's rooms are rebuilt fresh after a quit. Keys 1-4 use quick slots directly; on a pad, D-pad down picks a slot and B uses it. The Gate Disk doesn't work while an ambush room is sealed.
- **Pickups:** shards and gold fly to you within 3.5 m. Items stay under a light beam in their rarity color until you walk over them. If your bag is full they stay on the floor. An item that lands inside something solid slides out to open floor on your side (step 444, `Pickup.open_spot`; `tools/loot_reach.gd` measures it in the Spire's wells).
- **What an item drop turns into:** weapon 47%, armor 32%, chip 15%, disk 6% (disks were 10% until the step 31 balance pass). Chip drops are Alpha on Normal; Hard and Very Hard add Beta and Gamma.
- **Starting kit:** Longblade, Double-Head Axe and Handcannon (Alpha, 1 chip slot each), 3 HP Disks, 1 Gate Disk, 200 gold.
