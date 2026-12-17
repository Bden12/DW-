# 06 · Equipment & items

## Equipment slots
| Slot | What goes there | Notes |
|---|---|---|
| **Weapon** | One weapon | Tech-gated. Carries 0–5 chip slots |
| **Armor Core** | Main armor | Big DEF/SPI and resistances. Carries 0–5 chip slots |
| **Armor Board** | Sub-armor | Smaller stat bonus. Boards are the only slot that accepts **ROMs** |
| **Relic** | Attack modifier | 1 slot at the start, a 2nd slot unlocks in the endgame |
| **Quick slots ×4** | Disks | Usable in combat |

## Chips
- Socket into **weapon** or **armor core** chip slots (and boards).
- Grades: **Alpha → Beta → Gamma** (later: Delta). Alpha is sold in town. Beta and Gamma drop on Hard and Very Hard or come from upgrading at the Shardkeeper.
- Chip slots by rarity: Common 0–1, Rare 1–2, Epic 2–3, Legendary 3–4, Mythic 4–5.
- Chips can be removed for free and reused.

**Step 152 (Builds B3, GDD 22): stat chips are shares.** They scale with the build instead of a flat number, and Power/Focus apply where damage is dealt (`Equipment.power()`, `focus()`, `stat_pct()`, `total_stats()`), never inside the stat block.

| Chip family | Alpha | Beta | Gamma |
|---|---|---|---|
| Power | +4% weapon damage | +8% | +12% |
| Ward | +5% DEF | +10% | +16% |
| Focus | +5% spell power and healing | +10% | +16% |
| Haste | +2% attack and run speed | +4% | +6% (all Haste chips together stop at 20%, `CHIP_HASTE_CAP`; the Scout Board adds on top) |
| Resist (per element) | +40 res | +100 res | +200 res (stays flat) |
| Element (weapon only, 1 per weapon) | Hits deal that element (Fire, Water, Thunder, Dark or Ground) | + 5% damage | + 10% damage |
| Keen | +3% crit | +6% | +10% |
| Leech | 1% of damage healed | 2% | 4% |
| **Trigger** (drop; 25% of chip drops) | one rule each, grade sets the chance or size | | |

- **Old Haste** added SPD (a sliver of run speed and block chance); the new one is real attack and run speed, so it is capped. Old chips keep their family and grade, so they simply become the % version.
- **Gear affixes are shares too:** a stat affix rolls "+x% of that stat" (`Tuning.AFFIX_PCT_BASE` x `AFFIX_PCT_GRADE_MULT`), applied to the total after form, bought stats and flat gear. Resistance and crit affixes are unchanged. **Old saves:** a flat `stat` affix converts on load to the nearest `pct` one, keeping its roll quality (`SaveService._affix_from`); the kind itself is the marker, so nothing converts twice. Sapstone grafts stay flat (open: B10).
- **Trigger chips** (`Tuning.TRIGGER_CHIPS`, `ChipTriggers`, family `TRIGGER`): each is a BuildEvents rule while socketed. **Weapon chips (offence):** Rend (finishers Bleed), Mark (crits Exposed), Crush (charged blows Weaken), Bloodrush (kills Hasten you), Riposte (parry: +20/30/40% damage for 4 s), Static (every 5th/4th/3rd hit Shocks). **Armor chips (defence):** Brace (taken: Fortified), Bulwark (blocked blow heals), Salvage (kills heal), Aegis (taken: a ward), Last Stand (below 35% HP, taken: heal), Aether Tap (disk: MP). Weapons take only weapon chips, armor only armor chips; stat chips go in either. New effects: `damage_buff`, `barrier`.
- **Fusion** (Shardkeeper > Fuse chips): two different chips plus shards (400 / 1500 / 4000 by the lower grade) make a **fusion-only** trigger chip of that lower grade. Recipes (`Tuning.CHIP_RECIPES`): Keen + Element(X) = crits apply X's status (Burn, Chill, Shock, Poison, Weaken), Power + Keen = Executioner (crit: +damage for 3 s), Leech + Ward = Lifeguard (taken: heal). Fusing 3 copies to grade up stays, and keeps the trigger.
- Glass (trade-off) chips are plan row B11.

**ROMs** |
| **Relic** | Attack modifier | 1 slot at the start, a 2nd slot unlocks in the endgame |
| **Quick slots ×4** | Disks | Usable in combat |

## Chips
- Socket into **weapon** or **armor core** chip slots (and boards).
- Grades: **Alpha → Beta → Gamma** (later: Delta). Alpha is sold in town. Beta and Gamma drop on Hard and Very Hard or come from upgrading at the Shardkeeper.
- Chip slots by rarity: Common 0–1, Rare 1–2, Epic 2–3, Legendary 3–4, Mythic 4–5.
- Chips can be removed for free and reused.

| Chip family | Alpha | Beta | Gamma |
|---|---|---|---|
| Power | +8 STR | +20 STR | +45 STR |
| Ward | +10 DEF | +25 DEF | +55 DEF |
| Focus | +8 WIS | +20 WIS | +45 WIS |
| Haste | +6 SPD | +15 SPD | +32 SPD |
| Resist (per element) | +40 res | +100 res | +200 res |
| Element (weapon only, 1 per weapon) | Hits deal that element (Fire, Water, Thunder, Dark or Ground) | + 5% damage | + 10% damage |
| Keen | +3% crit | +6% | +10% |
| Leech | 1% of damage healed | 2% | 4% |

**ROMs** (boards only) are rarer and carry bigger effects, e.g. "+15% XP", "+25% shard pickup", "Auto-use HP Disk at 25% HP".

## Weapon perks (step 154, plan row B4)
Written in the shared trigger → effect language of GDD 22 (`WeaponPerks`, rules in `BuildEvents` format, source `wperk`).
- **Rolled perk:** every weapon that *drops* rolls one of its family's 3 perks (`GearItem.perk`, shown after the name, e.g.
  "Rapier · Needle"); shop weapons have none. Like armor: saved by id, an unknown id loads as none, an old dropped
  weapon rolls once on load (`wperk` key), an old bought one stays plain.
- **Mastery perks:** each of the 21 families has 4 fixed perks that unlock at **150 / 400 / 800 / 1300** tech of the
  weapon's type (`Tuning.MASTERY_TECH`; settled). A weapon has **one** mastery slot; an **Epic or better drop has a 12%
  chance** (`Tuning.MASTERY_SECOND_CHANCE`) of a second. You pick the active perk per slot (weapons page: **P** / pad
  Select, or the "Mastery perks" row on a bag weapon); a slot with no pick, or whose pick is not unlocked, uses the first
  unlocked perk not in use, so a fresh slot is never dead. The same perk can't fill two slots. Picks are saved in `mastery`.
- Perks express the family: Rapier's Counterpoint (a dodge leaves the attacker Exposed), Lance's Skewer Deep (charged
  blows Shock), Spear's Skewer (charged blows stack Bleed), Flail's Spin Up (every 4th swing hits harder), and so on.
  They use only existing effects (statuses, damage buff, ward, heal, Hastened/Fortified) and so react with GDD 22's reactions.
- The weapon page lists the rolled perk and all four mastery perks with their gate; the Compendium has a "Weapon perks" table.

## Relics
Relics change **how an attack behaves**. Each one belongs to a weapon type and only works while you wield that type. There are a few per type.

| Type | Relic | Effect |
|---|---|---|
| Slash | **Echo Edge** | Combo finishers repeat once at 50% damage |
| Slash | **Wind Seam** | Charge attack sends a slash wave forward: 120% damage, pierces every enemy, 2.5 m wide, 11.7 m long, light shove (Quake Brand: 70% in a 4.5 m ring) |
| Blunt | **Quake Brand** | Charge attack releases a shockwave ring |
| Blunt | **Grudge Iron** | Each staggered enemy adds +5% damage for 5 s (stacks ×5) |
| Shot | **Split Chamber** | Every 3rd shot splits into 3 |
| Shot | **Ricochet Coil** | Shots bounce to 1 extra enemy at 60% damage |
| Pierce | **Gale Tip** | Charge thrust sends a piercing gust down the line: 120% damage, 2.5 m wide, 14.3 m long, light shove |
| Crush | **Fault Stone** | Charge blow splits the ground in a ring |
| Blast | **Cluster Cap** | Every 3rd round splits into 3 |
| Force | **Twin Pulse** | Combo finishers strike again at 50% damage |

### Reward relics (Step 113, M9)
The eight relics above are free. Ten more are won by goals in the Shardkeeper's ledger and are owned the moment the goal is done (a save that already did it owns the relic; there is no separate save field). The relic menu lists locked ones greyed with "To unlock: <goal>". A reward ranks above a starter for the same type (`RelicDef.tier`), so a weapon swap picks it automatically.
New effects: **Execute** (+power damage to enemies under 25% HP), **Chain arc** (a charged blow jumps through up to N more enemies), **Vortex** (a charged blow drags enemies in, bosses resist), **Ricochet** (a shot or burst jumps to the nearest other enemy).

| Relic | Type | Effect | Goal |
|---|---|---|---|
| Reaper's Fang | Slash | Execute | The Spire, Harder (Hard clear) |
| Stormneedle | Pierce | Chain arc | Quick Tide (Spire in 12 min) |
| Bare Hands Brand | Pierce | Execute | Bare Hands (Leviathan, no disk) |
| Undertow Maul | Blunt | Vortex | Wall of Aether (50 parries) |
| Sinkhole Seal | Crush | Vortex | Crowned No More |
| Ricochet Rig | Shot | Ricochet | Treasure Trove (25 chests) |
| Bounce Core | Blast | Ricochet | Very Hard clear |
| Arc Lattice | Force | Chain arc | Nightmare clear |
| Hex Echo | Cast | Echo finisher | Level 20 |
| Hunter's Lens | Cast | Execute | Nothing Hidden (all secrets) |

Cast relics (Hex Echo, Hunter's Lens): no weapon is Cast, so once earned they work on every spell hit, whichever relic is worn (Hex Echo: one echo at 60%; Lens: +50% under 25% HP). The menu and HUD say "on spells". Step 151; they move to the universal relic slot in builds plan row B5 (GDD 22).

The full game has 3–4 relics per weapon type and relic rarity tiers that scale their numbers.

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
  - **Raise base stats**: +10 HP, +5 MP, or +1 of any other stat per purchase. Cost = `20 × (n + 1)^1.5`, where `n` is how many times you've bought that stat. Each stat is tracked separately.
  - **Fuse chips** (step 152): two different chips make a trigger chip (see Chips).
  - **Upgrade chips**: fuse 3 copies of a chip plus shards into one chip a grade higher. Alpha → Beta costs 500 shards, Beta → Gamma 3000.
  - **Identify** hidden evolution requirements (costs scale with stage).
- You lose 10% of carried (unbanked) shards if knocked out. Shards spent or **banked** at the Shardkeeper are safe.

## Shops (hub town)
- **Disk Shop**: HP, MP and Gate disks (Alpha, plus Beta once Hard is unlocked).
- **Armory**: Alpha and Beta armor cores and boards; stock rotates on each return to town.
- **Chip Shop**: Alpha chips.
- **Forge**: Prime weapon upgrades, salvage (break items into materials) and, in the endgame, corruption.
- **Arms Dealer**: Alpha and Beta weapons of every slice family.

## Slice numbers (step 6)
- **Bag:** 60 weapons and armor pieces, +15 for each difficulty mode unlocked (60 / 75 / 90 / 105; the highest unlocked counts, never the current mode; `PlayerProgress.bag_size`, `Tuning.BAG_PER_MODE`). A one-time HUD line announces the new size. Chips and disks stack and don't count toward the cap. Equipped gear stays in the bag and can't be sold. A Prime weapon (the first clear's one-time reward) goes in even over the cap, so it is never left behind.
- **Dismantling (step 78):** in the bag, open any weapon and choose Dismantle. It is destroyed for gold (half its sell price), shards (by grade and rarity: 5 / 10 / 20 / 40 / 80 / 160 / 320 for Alpha to Omega, times the rarity value) and its family's **component** (grade 1 / 2 / 3 / 4 / 6 / 8 / 12, +0 / 1 / 2 / 4 / 6 by rarity, plus a Prime's level). Always asks first; Delta or better, Epic or better, or any Prime asks twice. Never the equipped weapon, never armor; chips socketed in it go back to the bag. Components are one kind per family (Blade Fragments for Longblade, Rifled Barrels for Rifle, ...: `SliceContent.FAMILY_COMPONENT`), stack in `Inventory.materials` (saved as `materials`, so old saves just start at zero), take no bag slots, and are listed under Bag > Components. Every number is in `Tuning` (`DISMANTLE_*`, `PRIME_COMPONENT_COST`).
- **Selling:** any shop buys gear for 25% of its price. Chips socketed in it go back to your bag.
- **Prices (gold):** weapons 100 / 400 / 1200 by grade (Alpha / Beta / Gamma); armor 120 / 450 / 1300; chips 150 / 900 / 4000; every disk 500, Gate Disk 2000 (the bag holds 10 of each). Drops are worth more by rarity (×1, ×2, ×4, ×8, ×16) and Prime triples the price.
- **Armor in the slice** (stats at Alpha; ×2 at Beta, ×3.5 at Gamma, then ×5.5 / 8 / 11 / 15; a family's own resistance grows more gently: ×1.4 at Beta, ×1.9 at Gamma, then ×2.5 / 3.2 / 4 / 5, `Tuning.ARMOR_RES_MULT`):

| Piece | Slot | Alpha stats | Archetype |
|---|---|---|---|
| Bark Plate | Core | +30 HP, +26 DEF, +2 SPI, +50 Ground res | The wall: blows hurt far less, specials don't |
| Tide Mail | Core | +15 MP, +6 DEF, +24 SPI, +60 Water res | The ward: specials and spells hurt far less, blows don't |
| Cinder Coat | Core | +10 STR, +10 DEF, +6 SPI, +60 Fire res | The striker: hits harder, guards middling |
| Scout Board | Board | +8 SPD, **Haste +5%** swing and run speed (6 / 7 / 8 / 9 / 10 / 12% by grade, `Tuning.ARMOR_HASTE`; stacks with the weapon's archetype bonus) | Speed |
| Sage Board | Board | +15 MP, +8 WIS | Spells |
| Bulwark Board | Board | +40 HP, +5 DEF | Health |

- **Armor archetypes (step 128).** Picking a core is a trade, not a straight upgrade: at the same grade Bark takes about 15-25% less from blows than Tide, and Tide about as much less from specials than Bark (measured against a form's own DEF/SPI at the level that grade is worn). A family's bonus affixes lean to it: a stat affix rolls one of its lean stats half the time (`SliceContent.ARMOR_LEAN`: Bark HP/DEF, Tide MP/SPI, Cinder STR, Scout SPD, Sage MP/WIS, Bulwark HP/DEF) and a resistance affix its own element half the time (`Tuning.AFFIX_FAMILY_LEAN`), so rare pieces sharpen the archetype instead of blurring it.
- **Granted spells (step 155, row B8).** Armor can carry one utility spell (`GearItem.spell`, `SpellGrants`); it is granted while worn, shown on the item page ("Grants spell") and in the Spells picker, saved by id (unknown or wrong-family ids load as none, old saves have none). Shops never sell them.
- **Armor perks (step 129).** Every armor piece that **drops** rolls one perk from its family's list (`ArmorPerks.POOLS`, numbers in `Tuning.PERK`); shop armor has none, so drops are worth chasing. Core and board perks both work. The perk shows after the item's name ("Bark Plate Beta · Thornbark"), on its page and in the Compendium (Armor perks). Saved by id on the item (`perk`); an unknown id loads as none, and a dropped piece from a save made before perks rolls one once on load (bought pieces stay plain).

| Family | Perks it can roll |
|---|---|
| Bark Plate | **Rooted** (guard lets 20% through, not 30%; shoves and the Shock jolt halved) · **Thornbark** (a guarded blow from within 3.5 m hurts the attacker back for 35% of it, unblockable) · **Last Stand** (under a third of your HP: Fortified 6 s; 20 s cooldown) · **Bulwark Stance** (guard held 1 s: the next blow, even a guard break, is held and the attacker is Exposed; 3 s cooldown) · **Deep Roots** (standing still, no blow or cast, grows a root every 1.5 s, up to 3, each −8% damage taken; moving drops them; each root shows its count and a ring at your feet) · **Groundbreaker** (a charged blow's 3.5 m shockwave knocks regular enemies down for 0.8 s) |
| Tide Mail | **Ebb** (a parry heals 6% of max HP) · **Undertow** (a parry drags regular enemies within 5 m up to 2.5 m in and Chills everything there) · **Tidewall** (living through a telegraphed special puts up a ward of 12% of max HP; 8 s cooldown) · **Still Water** (MP regen ×2) · **Riptide** (after a parry, the next blow within 4 s is unblockable and +30%) · **Cleansing Flow** (debuffs on you last half as long; an HP or MP disk also takes off one stack) |
| Cinder Coat | **Kindle** (combo finisher hits burn) · **Flashpoint** (finishers and charged blows +30% on burning enemies) · **Overheat** (+15% to bosses and mini-bosses, so break gauges fill faster) · **Firebrand** (a crit Weakens) · **Stoke** (each blow you land adds a stack, up to 5, +5% damage each, shown as "Stoke N" with sparks on the body; any unguarded hit puts it out) · **Ember Trail** (for 4 s after a kill, your steps drop embers every 0.35 s that last 2 s; an enemy within 1.1 m of one burns) |
| Scout Board | **Slipstream** (a kill: Hastened 3 s). Haste stays built in on every Scout Board |
| Sage Board | **Arcane Echo** (every third spell costs no MP) · **Leyline** (spells cast with MP over 80% hit +25%) · **Quickcast** (spell cooldowns ×0.75) · **Mana Shield** (while MP is over half, 25% of a hit is paid in MP at 2 HP per MP, never below half) · **Spellweave** (a spell hit: the next weapon blow within 4 s is +30%) · **Wellspring** (a kill restores 6% of max MP) (step 133) |
| Bulwark Board | **Second Wind** (a hit that would knock you out leaves 1 HP; 120 s cooldown) · **Bloodwell** (healing from disks and spells +30%) · **Lifebloom** (after 5 s unhit, 1% of max HP a second) · **Overflow** (healing past full HP becomes a ward, up to 15% of max HP) · **Heartguard** (an HP disk also Fortifies you for 5 s) · **Endurance** (−15% damage taken while over 75% HP) (step 133) |

  Steps 129-130 built all of them. Steadfast (an early idea) was dropped: there is no player knockdown to resist; Rooted covers shoves and jolts. Ember Trail uses its own ember spots, not `FieldEffect` (enemy fields only, with red danger rims).
- **Armor level gates:** Beta needs Lv 8, Gamma Lv 18 (then 30, 45, 60, 75).
- **Disks:** one shared cooldown after any disk, on every way of using one (quick slot, bag, menu key): 60 s after a Gate Disk, 8 s after the others. The HUD slots show a sweep and the seconds left; pressing early plays a soft "not yet". A saved Gate return point keeps the spot and run clock, keys and checkpoint, but the region's rooms are rebuilt fresh after a quit. Keys 1-4 use quick slots directly; on a pad, D-pad down picks a slot and B uses it. The Gate Disk doesn't work while an ambush room is sealed.
- **Pickups:** shards and gold fly to you within 3.5 m. Items stay under a light beam in their rarity color until you walk over them. If your bag is full they stay on the floor.
- **What an item drop turns into:** weapon 47%, armor 32%, chip 15%, disk 6% (disks were 10% until the step 31 balance pass). Chip drops are Alpha on Normal; Hard and Very Hard add Beta and Gamma.
- **Starting kit:** Longblade, Double-Head Axe and Handcannon (Alpha, 1 chip slot each), 3 HP Disks, 1 Gate Disk, 200 gold.
