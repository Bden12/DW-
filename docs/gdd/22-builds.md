# 22 · Builds: making choices matter (design, step 147)

**Status: built (Dec 17 2026), rows B0-B14; prices set in step 172 (Economy targets below); build-variety check open.** Build order: [PLAN-builds.md](../PLAN-builds.md).
The Decisions table is the owner's (a planning round). Details marked **(proposal)** were filled in while writing and are open until a build step or the owner settles them.

## Why
A review of the systems (step 147) found that power comes almost entirely from **weapon grade and tech**
(Alpha 20 → Omega 420 attack, ×2.5 from tech), while everything a player *chooses* is a small flat number:
- weapon affixes roll only stat / resistance / crit; chips and Sapstone grafts are flat stats;
- the single relic was auto-picked and reward relics strictly outranked starters (fixed in step 153: you choose, no tiers);
- Prime +6 is "+20% crit damage" for every type, and every Prime effect fires "every 4th attack";
- the Shardkeeper's per-stat price makes spreading shards evenly cheapest, so every character converges;
- three spells, all from the form; statuses mostly hurt the player; elements are reactive (resistances);
- switching weapon type costs hundreds of hits with no way back;
- the two Cast relics (Hex Echo, Hunter's Lens) were inert (fixed on spells in step 151, plan row B0): `RelicDef.active_for` needs the held weapon's
  type to be CAST, which no weapon is.

Armor perks (GDD 06, steps 129-133) are the model to follow: they change *how* you play.

**The goal:** a build is a set of pieces that talk to each other. Grade still sets the size of the numbers;
the build decides what happens.

## Decisions (the owner's answers)
| Topic | Decision |
|---|---|
| Power curve | Keep grade and tech. Build pieces give **% bonuses and triggered effects**, never flat stats, so they scale with grade |
| Synergy language | **Triggers + statuses**: one shared tag set every piece reads and writes |
| Relics | **Mixed**: slot 1 type-locked (weapon-shaping), slot 2 **universal** (trigger relics). Chosen by hand, no tiers |
| Relic slot 2 | Opens after the **first Spire Leviathan clear**. Each favourite weapon remembers its slot-1 relic; slot 2 is shared |
| Weapon perks | **Both**: mastery unlocks fixed family perks as tech rises, and every dropped weapon also rolls a random perk |
| Chips | **% stat chips + trigger chips**; weapon and armor take different lists; **chip fusion recipes** |
| Passive tree | **One tree per form**, bought with **shards**. Evolution opens the next form's tree; **earlier trees stay active** and can still be bought into |
| Ascendancy | **Each evolved form is an ascendancy**: a small elite sub-tree (8-12 strong nodes); points from Ordeals and dungeon feats, not shards (step 571) |
| Respec | **Both**: refund a node for part of its cost in shards, or use a rare **respec item** for a full refund |
| Form traits | Each form has a **signature trait**, and on evolving you **pick 1 of 3 minor traits** |
| Spells | The form keeps its **elemental attack line**; **utility spells come from gear** (Sage boards, relics, drops); eight more are **learned** from the main dungeons (step 548, [05](05-spells.md)) |
| Prime | At +3, +6 and +10, **choose 1 of 2 family-specific effects** |
| Trade-offs | **Both**: "glass" chips and perks with real downsides drop from Hard; an **early, lighter corruption** at the Blightwell (reroll / twist, no shatter); full corruption stays endgame (GDD 11) |
| Weapon lock-in | **Mild catch-up tech** for types below your best (see Catch-up tech) |
| Statuses | **Apply + payoff + reactions**: every family applies something, pieces pay off on statused enemies, some statuses combine |
| Elements | **Infusing a weapon with an element makes its hits apply that element's status**, plus a premium **element skill tree** |
| Element trees | Five trees. **One primary** can be completed; **a second** only to its first tier. Costs many shards **and** a rare boss material |
| Rare material | Dropped by bosses in **Distorted dungeons** (below); harder modifiers raise the chance |
| Targeting builds | Forge **reroll** of one perk or affix; **targeted** goal chests and a rotating vendor; **chip fusion** |
| Old saves | **Convert and refund**: old chips and affixes become their nearest new version; shards spent at the Shardkeeper come back |
| Mastery perks active | **1 per weapon**; an Epic or better drop **rarely** rolls a second mastery slot |
| Family statuses | **Every family applies one status by default** at a low chance; gear and nodes raise it or add more |
| Glass gear | **Real but survivable**: downside about half to two-thirds of the upside (e.g. +30% damage, +20% taken) |
| Catch-up tech | **×1.5** for types below your best, until they reach **half of your best** |
| Order | **Foundations first** (see the plan) |

## The shared language
Every build piece (chip, perk, relic, tree node, trait, Prime effect, element node) is written as
**trigger → effect** or **condition → bonus**, from one list, so pieces combine.

**Triggers** (fired by one `BuildEvents` bus on the player, `scripts/combat/build_events.gd`; **settled in step 150**):
on hit · on crit · on finisher · on charged blow · on parry · on guard (blow blocked) · on kill ·
on spell cast · on spell hit · on taking a hit · on disk use · on dodge (light weapons) · every Nth attack.

**Conditions:** enemy has status X · enemy is Elite+ / boss · you are above/below an HP or MP share ·
standing still · within / beyond N m · after a parry (window) · stacks of X on you.

**Effects:** apply status · +% damage (to this hit or for N s) · extra strike (wave, ring, echo, arc) ·
heal / ward / MP · buff yourself (Fortified, Hastened) · shove / pull · detonate a status.

**Built in B2 (step 150).** `BuildEvents.fire(trigger, ctx)` emits one `fired` signal and runs **rules**, plain
data: `{trigger, chance, every, conds[], effect{}, source}`. Triggers: `hit crit finisher charged parry guard kill
spell_cast spell_hit taken disk dodge attack` (per-hit ones carry the enemy and the hit; "every Nth" is the rule's
`every` against the trigger's counter). Conditions built: `enemy_has`, `boss`, `elite`, `unblocked`, `hp_below/above`,
`stacks_on_you`. Effects built: `apply_status`, `buff_self`, `heal`, `mp`; the rest (extra strike, detonate, shove) arrive
with the pieces that need them. Family and element statuses are the first real rules; `ArmorPerks` keep their own code
and are not migrated. Kills by DoT do not fire `kill` yet.

**Added in step 507** (for the new armor, [PLAN-armor-builds.md](../PLAN-armor-builds.md)). Triggers: `dot_kill` (a status you applied killed an enemy;
never counts as `kill`) and `run` (each 2 s of unbroken running). Condition: `moving`. Effects: `next_hit` (your next weapon blow is stronger or a sure crit, once; several add up)
and `spread_status` (a dying enemy passes a damaging status on at full strength). Modifiers: `burst_radius` and `react_cd` (a reaction's reach, and its pause per enemy).
New armor perks are rules (`ArmorPerks.rules`), so `build_table.gd` prices them; a family can also have a built-in bonus (`ArmorDef.bonus`, `Tuning.ARMOR_BONUS`: crit, status length, charge speed).

**Added in step 511** (guns and HP costs). Trigger: `shot_hit` (a gun shot's first unblocked hit: once per pull, however many pellets). Conditions: `gun`, `shot_first` (the shot's first round
on this enemy), `shot_full_hp` (the enemy was at full health when the shot reached it, so every pellet agrees), `enemy_within` / `enemy_beyond` (metres to its edge). Modifiers: `aim_speed`,
`charge_cost` (a share of max HP per charged blow, paid once; `PlayerController.pay_hp`). Effect: `push`. A shot is the rounds of one pull; its after-effects (ricochets, bomblets, fire pulses,
shrapnel) are not part of it.
**Added in step 527** (Flarelock's pieces, `docs/PLAN-new-forms.md` row F1; nothing uses them yet). Trigger: `aim_end` (you let go of Aim with a gun). Conditions: `aiming` (you are aiming a gun now), `aimed` (this shot was
fired while aiming, wherever you look when it lands); a lens is not a gun. Modifier: `blast_width` (a share of a gun's blast radius, ring on the ground included, and of any `nova` marked `"blast": true`). Effects: `focus` (+v on
your hits on one enemy, one step a shot up to `max`; gone when you stop aiming or shoot only others) and `crit_window` (step 540; it was `next_shot`, one shot only: every pull of the trigger within `secs` is a sure crit for all its pellets;
the window can open again `cd` seconds after the first shot fired in it, and an unused one costs no pause). A gate can ask for tech in any one of several types (`EvolutionRequirement.Kind.TECH_ANY`).
**Added in step 538** (Ashveil's pieces, `docs/PLAN-new-forms.md` row A1; its tree and traits use them since step 539). Conditions: `mp_above` / `mp_below` (a share of max MP; a spell goes by what you had as you cast it, before paying) and
`by_spell` (a spell's hit, or a status or reaction that came straight from one). `enemy_has` on `dot_kill` also counts the status whose last tick killed. Modifiers: `react_dmg` (all a reaction does), `healing` (heals, leech and Lifebloom),
`hit_mp` (MP from weapon hits); lock `blood_cast` (HP pays for missing MP: never the last HP, never for a heal). Effects: `next_spell` (your next damaging spell is stronger, once; different pieces add up, *Kindled Rim* too) and
`apply_status` with `"of_reaction": true` (sized by the reaction that set it off, and starts no other). MP from a reaction your spell set off counts toward that spell's refund cap. A form whose arms are casting weapons trains Cast at
the fast rate with every spell (`CreatureFormDef.trains_spell`).
**Guns fire `attack` (step 520, the owner's call).** One a pull of the trigger, hit or miss, charged or not. Until then only melee blows did, so the Handcannon's Quick Draw, the Rifle's Overwatch and Pyrefang's
Winding Up (+20%) and Apex Hunter (+40%) did nothing with a gun in hand. Measured on a strong Hard-start Pyrefang that owns Apex Hunter: Handcannon +12%, Rifle +9%, Scattergun +10%, Launcher +14% damage.
**"Charged" means that blow only (fixed in step 511).** Until then the mark stayed on after your first charged blow, so every piece that says "charged blows" worked on every blow.

### Statuses as currency
- **Every weapon family applies one status by default** at a low chance (Talons and Honed Axe Bleed already;
  e.g. Warhammer Weaken, Rapier Exposed on crit). (owner: one each at a low chance; which status per family is step B2's design).
- **Element infusion:** a weapon with an element applies its status: Fire → Burn, Water → Chill,
  Thunder → Shock, Dark → Poison, Ground → Weaken.
- **Reactions: aura + consume** (owner, step 148). The first status on an enemy is its **aura** (one icon over
  it); landing the matching second status **consumes both** and fires the reaction. Order does not matter.
  Builds pair an *applier* (a status they put on often) with a *detonator* (the status that cashes it in).
- **First set** (owner chose all five; **settled in step 150**, numbers in `Tuning.REACTIONS`, code in `Reactions`):

| Reaction | Pair | Effect | Leaves (step 234) |
|---|---|---|---|
| **Shatter** | Chill + Burn | Ice-and-steam burst: a big hit on the target, half of it to enemies within 2.5 m | Exposed on the target **(proposal)** |
| **Conduct** | Shock + Chill | The shock arcs through every Chilled enemy within 6 m and Numbs them | Numb |
| **Blight Flare** | Poison + Burn | The poison ignites: a 3 m fire-and-poison burst that Burns and Poisons every enemy in it (never you; built as an instant burst, not a lingering field) | Burn + Poison |
| **Sunder** | Weaken + Exposed | The enemy staggers and is **Sundered**: +30% taken for 4 s | Sundered |
| **Arc Bleed** | Shock + Bleed | The bleed jumps to 2 enemies nearby | Bleed |

- **Limits** (owner): after a reaction, that enemy can't react again for about 3 s (like the stun guard).
  **Bosses and mini-bosses** never take a reaction's control part (stagger, Numb); its damage still lands, and
  it fills the **break gauge** (GDD 18) instead.
- **Built details (step 150):** reactions fire only through `PlayerController.inflict`, so enemy fields and hazards never
  set one off; statuses a reaction makes cannot react (no chains: one Blight Flare in a pack is one reaction). Numb does
  not count as Chill. Damage is a multiple of the triggering hit (or STR × 1.5 when the status came without a hit) and goes
  through `receive`, so Exposed, wards and a boss's break gauge all see it. Sunder is +30% taken for 4 s plus a 1.2 s
  stagger (a boss gets the +30%, not the stagger; since step 234 the +30% is the Sundered status). Shapes: Shatter ring of ice spikes, Conduct zigzag bolts, Blight
  Flare swelling cloud, Sunder an X slammed down, Arc Bleed curved slashes (`ReactionFx`); sounds `react_*` (`SfxSynth`). Since step 565 Shatter has its own
  moment (`ShatterFx` on `ImpactFeel`, `docs/PLAN-vfx.md`): ice locks and cracks, bursts 0.1 s after the damage, spikes run to each
  enemy hurt, an enemy it kills breaks apart and a boss is cracked, not frozen.
- **Family defaults (settled, `Tuning.FAMILY_STATUS`)**: Longblade Bleed 8%, Twinblades Poison 6%, Greatblade Weaken 8%,
  Double-Head Axe Weaken 8%, Honed Axe Bleed 25%, Thin Axe Exposed 8%, Spear Bleed 8%, Rapier Exposed 35% on crit, Lance
  Shock 6%, Warhammer Weaken 10%, Mace Exposed 8%, Flail Bleed 8%, Handcannon Exposed 8%, Rifle Exposed 25% on crit,
  Scattergun Bleed 5% (per pellet), Launcher Weaken 8%, Lobber Poison 8%, Burner Burn 30%, Gauntlets Weaken 8%, Talons
  Bleed 15%, Breakers Exposed 8%, Staff Weaken 8%, Wand Shock 5% (step 542). Element infusion: 20% per hit; if it gives the status the family already applies, one roll.
- **Every reaction leaves a status (step 234).** Sunder's +30% taken is the status **Sundered** (`Enums.Status.SUNDERED`,
  `Tuning.STATUSES`, 4 s, ×1.3 taken, multiplies with Exposed; it was a hidden meta multiplier before). Only Sunder applies
  it; bosses and mini-bosses get it (it is not control). It shows as a split-shield-and-X glyph (`UiIcon` `st_sundered`) in
  amber over the enemy's head (the one debuff in that row, next to its buffs), three turning X marks on the body (`StatusFx`,
  first in `PRIORITY`) and a Compendium page. **Shatter leaves Exposed** on the target and **Overload leaves Weaken** on
  everything in its blast (`Tuning.REACTIONS` `leaves`; **(proposal)**: the owner may swap them). A left status never
  sets anything off when it lands (no chains) and is never one of its own reaction's pair; once the 3 s reaction pause ends
  it is an ordinary aura, so Shatter then Weaken is a Sunder, and Overload then Exposed is one too. `Reactions.LEAVES` lists
  what each reaction leaves (the Compendium's "Leaves" row).
- **Overload (step 219, R3-04):** a sixth reaction, Shock + Burn: a 3 m arc blast (`Tuning.REACTIONS`); robots in it lose a plate and short-circuit for twice as long. The robot/experiment family rules (plates, half Poison/Bleed, short-circuit at full Shock, wrecks that an Overseer reboots, Burn x1.5 on experiments) are `RobotRules` / `RobotWreck`, numbers in `Tuning.ROBOT`; see `docs/PLAN-region3.md`.
- **Every pair reacts (step 597; the owner's table).** Seven statuses you put on enemies, 21 pairs; the fifteen that did nothing now react. The first six are unchanged and go first when an enemy holds several statuses (the order of `Reactions.PAIRS`).

  | Reaction | Pair | Effect | Leaves |
  |---|---|---|---|
  | **Cauterize** | Burn + Bleed | ×0.6, and all the damage both still had to deal, at once | Weaken |
  | **Slag** | Burn + Weaken | ×1.0, 70% of it to enemies within 3 m | Exposed |
  | **Immolate** | Burn + Exposed | ×2.2 on the target | Weaken |
  | **Black Ice** | Chill + Poison | ×0.8, Poison on the 3 nearest within 5 m | Numb |
  | **Frostbite** | Chill + Bleed | ×0.8 and the Bleed still to come, at once | Bind (1.5 s) |
  | **Deep Freeze** | Chill + Weaken | ×1.0, Numbs everything within 3 m | Numb |
  | **Brittle** | Chill + Exposed | ×1.6, ×1.5 more on a reeling enemy | Bleed |
  | **Neurotoxin** | Shock + Poison | ×0.9, no new attacks for 1.5 s | Blind |
  | **Short Out** | Shock + Weaken | ×0.9, a 1 s stagger | Exposed |
  | **Lightning Rod** | Shock + Exposed | ×1.4, 70% of it to the 2 nearest within 6 m | Weaken |
  | **Septic** | Poison + Bleed | ×0.5 and all the damage both still had to deal; Poison on the 2 nearest within 5 m | Weaken |
  | **Wither** | Poison + Weaken | ×0.6, Poison jumps to full stacks | Poison |
  | **Blister** | Poison + Exposed | ×1.0, 70% of it within 3 m; robots lose a plate | Weaken |
  | **Exsanguinate** | Bleed + Weaken | ×1.0, heals you for 20% of it (at most 5% of max HP) | Exposed |
  | **Rupture** | Bleed + Exposed | ×1.6, Bleed on everything within 3 m | Bleed |

  Bosses and mini-bosses never get the Numb, Bind, Blind or stagger. The payouts (`owed_dot`) are there so a reaction never costs a Bleed or Poison build the damage it had coming; they count the status landing now too.
  A single weapon with an Element chip now nearly always reacts with itself; the 3 s pause per enemy is the limit. **Looks and sounds:** Cauterize (a seam drawn shut, steam straight up), Septic (two heartbeats, then it all runs down) and Rupture (a held breath, then a crown of blades to 3 m) have their own since step 599; Immolate (two sparks, then one narrow pillar of gold fire), Frostbite (frost runs in, ice teeth shut on the legs and hold as long as the Bind) and Exsanguinate (threads stream to the player who set it off, wherever they move) since step 600; Slag (it melts from the top down, then gold pools spread and crust over), Black Ice (dark crooked seams run along the floor to those it Poisons) and Deep Freeze (one quiet bank of frost to 3 m; what it passes goes pale, faintest on a boss) since step 605; Brittle (one straight cut, a held beat, the top half slides off; bolder on a reeling enemy), Neurotoxin (sparks climb in jerks and fire as filaments at the head) and Short Out (two stutters and a pop, then dark from the head down, and smoke) since step 606; Lightning Rod (a rod of light stands up, the bolt finds its tip, high arches leap overhead to two others), Wither (a stalk per Poison stack closes over it, then bows to the floor and dries) and Blister (three clear bubbles swell and pop, small ones pop outward to 3 m) since step 608. No reaction borrows any more.
  **Measured** (`power_table.gd`, damage a second, before and after): crit builds -3 to +20% (the most at the very start), a burn Longblade +7 to +16%, Poison Twinblades nothing (they hold one status).
  A payout counts each status for its normal length at most: with gear-stretched Burns, Cauterize alone had put a late burn build 31% up. A Pyrefang that lives on Burn and Bleed together (Talons with the executioner kit) loses 3 to 17%:
  Cauterize uses both up every 3 s and its perks look for them. Left as it is; the levers are `cauterize.mult` and that kit.
- **Region 3 loot and build pieces (step 223, R3-18):** two lab chips, *Grounding* (armor: Shock on you shorter, 35/50/65%) and *Plate Breaker* (weapon: +30/60/90% damage to robot plates), read by `Equipment.lab_chip`; they, Fire/Thunder resistance chips and Lab Scrap (`Tuning.LAB_SCRAP`, robot kills) drop only from the lab band (`LootFactory.make(..., lab)`: robots and experiments), and the Chip Shop stocks Thunder resist, Grounding and Plate Breaker once a robot or experiment has been met (`PlayerProgress.lab_open`). Armor perk *Insulated* (first laser hit every 8 s halved, `Tuning.PERK`) rolls on the three cores. Three slot-2 relics ride two new BuildEvents triggers (`status`, `reaction`): *Arc Coil*, *Meltdown Cell*, *Scrapper's Hook*; four boss uniques wait for their bosses (Specimen Zero x2, Patient Nine, Custodian). **Schematics** (`Schematics`, saved set `PlayerProgress.schematics`, Forge page): 8 fixed-perk armor pieces crafted for `Tuning.SCHEMATIC_COST` Lab Scrap and shards at `Tuning.SCHEMATIC_GRADE`; R3-09/13/14 place the pickups with `Schematics.unlock`.
- **Reaction bursts (step 285, playtest 3 R1):** every reaction also bursts on the enemies within `Tuning.REACTION_BURST_RADIUS` (4 m) of its target for `REACTION_BURST_SHARE` (50%) of its damage, skipping enemies the reaction already hit (Shatter and Overload splash, Conduct's chilled links). Sunder staggers and Conduct Numbs the burst's victims; bosses and mini-bosses take the damage only. The burst is damage through `receive` and never applies a status, so it cannot chain. It fires the BuildEvents trigger `reaction_burst` (ctx: enemy, reaction, base, hit = enemies damaged) for tree nodes and chips. Each reaction has its own ground shape at the burst radius (`ReactionFx.burst`: ice spikes, four bolts, blobs, an X, three curved slashes, a double ring) and a heavier layered sound (`react_burst_<id>`, played with the reaction's own).
- **How a player learns of them (step 561):** see GDD 21; the words come from `Reactions.PAIRS`. Since step 597 (owner) a card names only the status it applies; its **Reactions** key (R / D-pad right, `on_reacts`) opens that status's Compendium page, which lists all it reacts with.
- Each reaction has its own shape on the body and a sound (`Sfx.play` on the contact), never colour alone (GDD 16).
- Statuses on the player keep working as now (GDD 03); reactions are player-side only at first.

## Pieces
### Chips (settled in step 152, plan row B3; details in GDD 06)
- **Stat chips go to %**: Power +X% weapon damage, Ward +X% DEF, Focus +X% spell power, Haste +X% attack and
  run speed, Resist (flat resistance stays, it is already a ratio), Keen (crit), Leech.
- **Trigger chips**: speak the shared language ("finishers apply Bleed", "on parry +20% damage for 4 s").
  Weapon chips lean offensive, armor chips defensive.
- **Built (step 152):** the % values (Power 4/8/12, Ward 5/10/16, Focus 5/10/16, Haste 2/4/6 capped at 20%), 12 drop trigger chips + 7 fusion-only ones, three fusion recipe families, affixes as shares, and old-save conversion are in GDD 06. Chips of every old save keep family and grade (they just read as %), flat stat affixes convert to the nearest share. The Shardkeeper stat refund belongs to B6.
- **Glass chips** (Hard+, **settled**, step 169, B11): a big upside with a real downside (damage taken at 50-60% of the upside). Chips and a glass perk on dropped gear; see GDD 06.
- **Fusion**: fixed recipes at the Shardkeeper (e.g. Keen + Element(Fire) → "crits apply Burn").
- **Fusing 3 copies to grade up** stays.

### Weapon perks
- **Mastery perks (settled in step 154):** each family has **4** fixed perks unlocked at **150 / 400 / 800 / 1300** tech of its type; you pick which one is active on each weapon: **one**, and an Epic or better drop has a **12%** chance of a second slot (owner). Details in GDD 06.
- **Rolled perk:** every *dropped* weapon rolls one of its family's **3** perks, like armor (`ArmorPerks`
  pattern; `WeaponPerks`). Shop weapons have none. **Built in step 154.**

### Relics (settled, built in step 153, B5; details in GDD 06)
- **Slot 1 (type-locked):** reshapes the weapon (waves, splits, rings, echoes). 3-4 per type, each a trade-off
  with the others, not a tier above them. `auto_relic` goes; each favourite weapon remembers its slot-1 relic.
- **Slot 2 (universal):** trigger relics any weapon can use (on parry, on kill, on spell…). Opens after the
  first Leviathan clear.
- Reward relics from goals stay rewards, re-pointed to the new slots. The two Cast relics became universal (slot 2), as rules with a new `extra_strike` effect and an `enemy_hp_below` condition. Each weapon (not only favourites) remembers its slot-1 relic. 3-4 slot-1 relics per type; seven slot-2 relics.

### Passive trees (per form) and ascendancy
**Settled in step 158 (row B6): the framework** (`PassiveTree`, `PassiveTrees`, `Tuning` "Passive trees"). Tree
*content* is row B7; the one tree shipped now is a small **test tree** for Cindrel (11 nodes: stat nodes, two
notables, two keystones). What is built, all numbers provisional until B15:
- **Data:** a node is `{id, name, kind (start|small|notable|key), pos (-1..1, start in the middle), links, pct {stat: share}, rule (a BuildEvents rule), text}`. Stat nodes feed `Equipment.total_stats` as a % on top of the gear's; rule nodes join the player's `BuildEvents` bus under the source `tree`.
- **Buying:** a node next to one you own (the free start counts); the price is `TREE_COST[kind] × (1 + TREE_CLIMB × nodes owned in that tree)` (since step 573 small 600, notable 1,500, keystone 3,000, climb 0.75); a keystone also needs 10,000 shards spent in its tree, an Ordeal won (step 571, below) and only one may be owned. Spending takes carried shards first, then banked ones.
- **Refund:** a node returns 70% of what was actually paid, to the bank. It is allowed only if every node left still joins the start and every keystone still has its spend, so a refund never strands a deeper node (the Last Epoch rule from the research).
- **Respec stone** (`items_held.respec_stone`): refunds a whole tree in full. Two goals pay one for now (Crowned No More, The Spire Harder); more sources are for B7/B13.
- **Earlier forms' trees stay active:** every owned node counts after you evolve, and a form's tree stays buyable (`PassiveTrees.lineage`). Pyrefang and Magmaul have no tree until B7.
- **Shardkeeper stat buying is retired.** An older save (no `tree_aware` key) gets every shard it spent there back, in the bank, on load; its bought stats are dropped. A node a later version removes from a tree is refunded at 70% on load. New field: `passive_trees` (form → {node → shards paid}), read with a default.

**Tree content built (step 164, row B7 part 1).** Cindrel, Pyrefang and Magmaul each have **35 nodes**: the free start,
four arms (4 small + 1 side small, 2 notables and 1 keystone each) and 2 bridge notables joining neighbouring arms: 20 small,
10 notables, 4 keystones (`PassiveTrees`). A keystone sits at the end of its arm, so reaching one means buying the whole
arm. Identities: **Cindrel** (the plain first tree): HP, STR, DEF and WIS arms with the simplest triggers (kill heal,
Burn on hit, crit Exposed, barriers); **Pyrefang**: speed, crits, bleeding and spells (Predator and Fox fire strike again,
Hastened from kills and dodges); **Magmaul**: bulk and charged blows (Fortified, guard and parry rewards, Landslide
strikes again after a charged blow, Numb and Weaken). No notable or keystone name repeats across trees (a test). The old
test tree's node ids are gone; a save that held them gets 70% back on load (as for any dropped node).
**Ordeals (step 571, revision 1 O1; `Ordeals`, `Ordeal`; what each one is: GDD 09 "Ordeals").** One optional challenge a region, at a landmark in its field.
- **Keystones:** no form tree sells a keystone until you have won **any one** Ordeal, the earlier forms' trees included; it still costs its shards and its ring spend. Small nodes, notables and
  element trees never ask for one. The refusal says where the first Ordeal is.
- **Points:** each Ordeal pays `ORDEAL_POINTS` (1) ascendancy point and its Hard version `ORDEAL_HARD_POINTS` (1) more, once each; a first win on Hard counts as both. `MAX_POINTS` stays 6.
  The three feats that were only a boss kill (Spire Leviathan, Gloam Matriarch, Unit Zero) are gone, eight are left.
- **Old saves** lose nothing: on the first load without an `ordeals` field, the boss feats' points already earned are kept beside the rest (`old_feat_points`) and a save that owns a
  keystone keeps them open (`keystones_kept`). Saved: `ordeals` (id -> 1 won, 2 Hard too) and those two.
- **Losing is free:** no shards, no walk, no run or One Life ended; you are at the door with the HP, MP and disks you came with. A new region's Ordeal is a row in `Ordeals.LIST` and a subclass of `Ordeal`.
- You hear of them once: a tip near the first landmark, a line in the quest log, a Compendium entry, the ascendancy page.

**Ascendancy, signature and minor traits built (step 170, row B7 part 2: B7 done).**
- **Ascendancy** (`Ascendancy`, `AscendancyPage`): Pyrefang's *Ember Stalker* and Magmaul's *Slag Colossus* each have 10 nodes (three arms of three out from the start, a capstone joined to all three arm ends) in B2's rule format; some are plain % stats. A node costs 1 point and must touch a node you own. Points are **worked out, not stored**: `min(6, feats done)` over nine feats (Spire Leviathan, Crowned No More, Spire Hard, Quick Tide, Bare Hands, Gloam Matriarch, Hollow Hard, a Distorted Spire clear, a Distorted Hollow clear), so old saves have their points on load and three feats always stay spare. Points are per form (the sibling branch is locked, so one save holds one ascendancy). Saved: `ascendancy` (form -> node ids spent), plus `ascendancy_earned` for information; unknown ids are dropped.
- **Respec:** a respec stone on the ascendancy page empties that sub-tree and gives the points back; shards never change (the form tree's own stone refunds shards, as before). No single-node refund.
- **Signature traits** (always on, earlier forms' too): Cindrel *Smouldering hide* (every 4th hit Burns), Pyrefang *Fang-fire* (crits add 2 s to a Burn already on the enemy: new effect `extend_status`), Magmaul *Slagbound will* (each stun builds a Fortified stack: new trigger `stun`, fired by **weapon** stuns only, not parries, reactions or bursts; `buff_self` takes `add_stack`).
- **Minor traits** (`FormTraits`, save `minor_traits`: form -> id): 3 per evolved form, one picked at the shrine, permanent. Pyrefang: Keen nose, Cinder pelt, Hunter's rest. Magmaul: Slag plate, Tremor, Molten calm. Compendium > More > "Form traits and ascendancy".
- **Flarelock** (content step 529, evolvable since step 530; full tables in `docs/PLAN-new-forms.md`). Tree *Flarelock's battery*: hubs Sight, Powder and Point-blank, each useful to all six guns; keystones Long Watch,
  Powder Keg, Snap Shot. Signature *Ember Load* (every 5th shot that lands bursts for all its damage and Burns). Minor traits: Last Cartridge, Soot Cloak, Marker Round. Ascendancy *Pyre Marshal*: aim, powder, nerve, capstone
  Rolling barrage. "Every Nth shot" and bursts go by the shot (`shot_hit`, `nova` with `"whole_shot": true`), so a gun with many pellets is neither favoured nor cheated.
  Powder Keg alone goes by the killing hit (step 540).
- **Flarelock's balance pass (step 540, plan row F5).** Tool: `tools/gun_table.gd` (guns near, far, aimed, let go, against groups that die; `pieces` = each node alone). Damage a second, Hard start, expected kit;
  a Pyrefang's Longblade does 4,602 near and 3,492 against a group, a Magmaul's charged axe 3,098 and 5,913. Pyrefang with the same gun / Flarelock:

  | Gun | near (Sight, aimed) | far (Sight, aimed) | group (Powder, aimed) |
  |---|---|---|---|
  | Handcannon | 3,208 / 4,339 | 2,265 / 2,985 | 5,031 / 7,508 |
  | Rifle | 2,574 / 4,593 | 2,006 / 3,342 | 2,940 / 5,461 |
  | Scattergun | 7,924 / 12,430 | 4,269 / 6,599 | 9,795 / 16,358 |
  | Launcher | 1,891 / 2,900 | 1,798 / 2,600 | 6,075 / 7,205 |
  | Lobber | 1,547 / 2,089 | 1,518 / 2,006 | 4,633 / 5,784 |
  | Burner | 6,331 / 10,642 | 6,432 / 10,755 | 9,909 / 19,308 |

  Changed: **Snap Shot** from one sure crit and -15% to a 2 s window and -10% (alone it cost damage; now its kit is the best one for shooting on the move). **Powder Keg** from the whole shot's damage to the killing hit's (a Scattergun
  did 35,195 against a group, 73,257 charged). **Ember Load** from half the shot's damage to all of it (in the Aetherworks and Skyreach, Pyrefang was the better gunner). **Called shot** became **Bore sight**, +10% crit chance when aimed (its +25% after
  a crit did nothing beside the Rifle's own mastery perk, and a Handcannon perk has the old name). Long Watch is worth +26% on one enemy and stays. Bot, Hard Spire, never aiming: 438 and 478 s, Pyrefang 411 s; boss 32 s for both.
  **Still open, for every form:** the Scattergun and Burner do 2-4 times what the other guns do, and a strong Prime Launcher or Handcannon kit does 4-7 times a thin one's (target 3).
  The owner wanted the six guns left as they are for every form (24 Dec 2026), then **reopened the Scattergun and Burner only** (1 Jan 2027, step 708): every Scattergun hit ×0.7 (was ×1), every Burner hit ×0.62 (was ×0.765), in every form.
  The table above is from before it: take 30% off the Scattergun's row and 19% off the Burner's. They are still the two strongest guns (a live pack on Hard: 7.1 and 7.5 s, a Handcannon 7.9, a Longblade 9.8). The other four stay as they are.
- **Ashveil** (content step 539, evolvable since step 542). Tree *Ashveil's script*: hubs Brand, Omen and Well; keystones Carried Flame, Blood Ink, Full Well. Signature *Warm Ink* (every 4th weapon hit restores MP; an
  `mp` effect with `"by_pace": true` pays by the weapon's swing time, so a wand and a staff earn the same a second). Minor traits: Rising Smoke, Bitter Ash, Full Inkwell. Ascendancy *Ash Oracle*, capstone Second telling.
  **Balance pass (step 543):** mixing swings and spells does 94-119% of a Pyrefang's sword from the Aetherworks on with a staff (75-92% entering Hard), 89-124% with a wand; tables in `docs/PLAN-new-forms.md` section 4. A piece that raises a barrier with
  every cast also keeps *Mana Coal* (spells 25% cheaper) on for good: don't add one.
- The trigger count is now 14 (`stun`).
- **Radial map (step 255, T4):** each tree opens as a one-screen radial map (GDD 16 "The passive tree page"); the list stays one button away.
- **One tree per form**, about **35 nodes** (owner, step 148): about 20 small % stat nodes in short clusters,
  about 10 **notables** (effects in the shared trigger/status language) and **3-4 keystones**. A form's tree is
  sized so you can afford about 20-25 nodes by the time you outgrow the form. Bought with **shards**; costs
  climb as the tree fills. Layout and research: [Research: passive trees](#research-passive-trees-step-148).
- **Gating: paths + spend rings.** You buy a node adjacent to one you own (a path from the tree's start), and
  the outer ring, where the keystones sit, also needs a total shard spend in that tree.
- **Keystones: pick one per tree.** Each tree has 3-4 build-defining keystones; you may own only one at a time
  in each tree. No built-in drawback: giving up the others is the trade.
- **Evolution** opens the new form's tree; every earlier form's tree **stays active and open**, so a late form
  stacks Base + Advanced + Apex (+ Mythic).
- **Ascendancy:** each evolved form (Advanced and up) has its own elite sub-tree of **about 10 strong nodes**.
  You earn **up to 6 ascendancy points per form** from **Ordeals and dungeon feats** (step 571: an Ordeal, its Hard version, a Hard clear,
  Distorted clears, a feat goal; no longer a plain boss kill), never shards, so you always leave some nodes untaken (owner, step 148).
- **Respec:** refund a node for about 70% (proposal) of its shard cost, or use a **respec item** (rare: goals, bosses) for a
  full refund of a whole tree.
- **Shardkeeper stat buying is retired**; saves get those shards back.

**Tree rework (owner, step 231 plan; `docs/PLAN-tree-rework.md`).** The form trees become webs: 3 hubs, each an
either/or pair of notables, 6 paths and 3 keystones with drawbacks where two themes meet; earlier forms' trees locked on
evolving until step 576 (owner: you can still buy into them); a hub swap costs gold. **Engine built (step 241, row T1):** `BuildEvents` also holds standing **modifiers**
(rules with `mod` instead of `trigger`, read with `mod(key, ctx)`: hit damage, crit chance and damage, damage taken,
dodge on any weapon (capped at `Tuning.DODGE_CAP`), guard strength, parry window, charge speed, spell cost, damage and
crits, status duration, damage and slow), **keystone locks** (no barrier, a held guard that blocks nothing, a combo cap),
new conditions (enemy at full HP, you have a barrier, enemy stunned, charging, a charged blow, a spell, enemies near
with a status) and effects (timed mods, a stacking damage buff, reflect, detonate a status, an area nova). With no
mod rules nothing changes. **Framework built (step 241, row T2):** hub (either/or) nodes and a hub swap (600 gold, 1,500 from step 257), nodes
with several rules, and saves carry `tree_version` so a
new layout refunds every form-tree shard. Content, the radial page and balance are rows T3-T5.

### Form traits
- Every form has **one signature trait** in the shared language (e.g. Pyrefang: crits extend Burn;
  Magmaul: stuns build Fortify; Flarelock: every 5th shot bursts in fire).
- **On evolving, pick 1 of 3 minor traits** for that form. The choice is permanent, like the branch.

### Spells
- The form's elemental attack line stays (GDD 05).
- **Settled in step 155 (row B8).** Armor carries the spell (`SpellGrants`), relics via `SpellGrants.RELIC`; details in GDD 05.
- **Utility spells** (Guard Up, Quickstep, Root Snare, Purge and new ones) come from **Sage boards, relics and
  drops**. An item with a spell grants it while equipped; the 2 spell slots stay.

### Prime
- +3, +6 and +10 each offer **2 family-specific effects**; you choose one. **Settled in step 160 (row B9).**
  Every weapon type's six options are distinct (`PrimeEffects`, scripts/items/prime_effects.gd; "family" = weapon type, as
  GDD 04 had it). Option 1 of each tier is a B2 rule (`{trigger, every, chance, conds, effect, source: &"prime"}`, registered with
  the chips' rules in `_sync_chip_rules`); option 0 is the old effect: every 4th attack, crit damage (+40% since step 727), the bigger version.
  The pick is `GearItem.prime_choice` (−1 / 0 / 1 per tier; saved as `prime_choice`, read with a default, so every Prime that
  existed before keeps its old effects and nothing is charged). **Forge:** under the weapon, one line per unlocked tier; the
  first pick of a tier is free, each later switch costs gold (`Tuning.PRIME_SWITCH_FEE` 400 / 1000 / 2500). The +10 "grows
  the +3 effect" needs that effect, so taking the +3 alternative moves +10 to its alternative too (and blocks picking the old one).

### Crafting and targeting
- **Forge reroll** (**settled**, step 165, B10): reroll one perk or affix on an item (Sapstones plus gold, rising per reroll); the rest locks; pay, see old vs new, keep either. See GDD 06.
- **Early corruption** (**settled**, step 169, B11; GDD 06 `Corruption`): a lighter gamble, once per item: reroll or twist into a glass perk, **never shatter**. Full corruption
  (GDD 11) is endgame: see the next point.
- **Top-tier layers** (**settled**, steps 405-420, GDD 11 and 06): an ascended piece's **implicit** and a Mythic's **unique** (half strength) are rules in this page's shared
  language (`Implicits.rules`, `source: &"implicit"`), registered with the chips' in `_sync_chip_rules`, so they react with statuses, chips and trees. Aetherforged and
  Pure-cut only raise a piece's own numbers; Prime Imprint moves a Prime's level and picks to another weapon of its type.
- **Targeted rewards** (**settled**, step 165, B10): goal chests let you pick a status, weapon family or armor family; the Curio Trader restocks on a new theme at every return to camp. See GDD 06. B11's early corruption builds on `Reroll` but has its own device, the Blightwell (step 398).

### Catch-up tech
Tech gain for any type below your highest is multiplied by ×1.5 (owner) until it reaches about half of your
best. Specialty ×2 stays. Tune in `Tuning`.

## Distorted dungeons (challenge system)
- At a device in the camp, **distort** a dungeon you have cleared: choose a mode (**Hard or higher**).
- **Rolled, shown, rerollable** (owner, step 148): the device rolls a set of modifiers and curses and shows
  them, with their **distortion** value, before you enter. You can reroll once for a few shards. Harder rolls pay
  more (Last Epoch and Diablo IV: tougher modifiers raise rewards; you see them before you commit).
- **Curses are fixed for the run** (owner): priced into the reward, never lifted mid-run.
- **More Elites and Super Elites** on every Distorted run, and **Super Elites can spawn in the boss room**.
- The boss drops an **Aether Core** of its element at a rare chance (the element trees' material); distortion
  raises the chance, shards and ascendancy-point feats.

**Modifier pool** (owner chose every family, plus "more Elites and so on"; the lists are proposals for B13):

| Family | Examples |
|---|---|
| Enemy empowerment | packs Hastened or Fortified; more Rares and Elites; Elites share one trait with their pack; every enemy has an elemental affinity (GDD 17 B); Volatile deaths; shielded packs |
| Spawns | Elite and Super Elite odds doubled; an Elite leads every ambush; a Rampager roams the dungeon |
| Hazard twists | hazards pulse faster; hazards spread a cell each cycle; a second dungeon's hazard set mixes in. **Warnings are never shortened** (GDD 14) |
| Layout and events | waves reshuffled between rooms; an extra sealed ambush; darkness with a lantern radius; a dungeon event at every spot |
| Boss twists | the boss starts with its phase 2 arena; it gains a move from another phase; it brings an Elite guard; a Super Elite in the boss room |
| Curses (player, fixed) | healing −25%; disks cost 5% HP; guard lets 45% through (not 30%); MP regen halved; one status on you never fully clears (Weaken) |

**Rules** (from the research below):
- **No modifier or curse may switch off a whole build type** (Diablo IV pulled affixes such as resource drain
  for this; PoE players single out reflect and "no regen" maps). So: no reflect, no "can't leech", no "spells
  cost double".
- Every modifier is readable in the room: a sign on the enemies, the floor or the HUD, never a hidden number.
- Each roll has at most one modifier per family, so a run is varied, not stacked in one direction.

**Built (step 161, plan row B13a).** `Distortion` (`scripts/world/distortion.gd`) holds the roll; numbers in
`Tuning` "Distorted dungeons".
- **The Distortion Engine** (`DistortionEngine`) stands at the west end of the camp's north terrace (step 417). It is an
  aether-violet device, not a stall. It lists the dungeons you have cleared (listed regions only) and the modes
  from Hard up that are open for that dungeon. Then it shows the roll: the value, the reward multiplier, the
  core chance, each modifier and curse with its points. **Reroll** once for 40 carried shards, then **Arm it**.
- **Arming only readies the roll.** You still walk to the dungeon through its field (dungeons are reached on
  foot). The next build of that dungeon takes the roll's mode and modifiers; the field keeps story mode. Arming
  drops a parked Gate Disk run, which was built without the roll. The door's "Enter?" question lists the roll
  again, and the run panel shows `Distortion N · names` all run.
- **Not saved.** Quit and reload and the dungeon is a normal run again. Curses hold only while you are inside
  the dungeon (`PlayerController.distortion`, set from the zone each frame), so every way out lifts them.
- **Per roll:** Hard 3 modifiers + 1 curse; Very Hard 3 + 2; Nightmare 4 + 2. Value = the mode's base
  (2 / 4 / 6) + each pick's points. Every enemy's shards, XP and gold ×(1 + 0.04 × value). The boss drops an
  **Aether Core** of the dungeon's element (Spire: Water; Hollow: Dark) at 15% + 2.5% per point, capped at 60%.
  It goes into `inventory.materials` as `aether_core_<element>`, so no new save field. A clear counts
  `distorted_<dungeon>` (the ascendancy feat B7 reads) and keeps `distort_best_<dungeon>`, both in `kills`.
- **Always:** Elite and Super Elite odds ×1.5 (Elite surge makes it ×3), and the `VARIANT_CAP_*` caps still hold.

| Family | Built modifiers (points) | Cue |
|---|---|---|
| Enemy empowerment | Hastened (3), Shielded (2), Volatile (2), Warded (2): every non-boss enemy gains that Elite trait | trait name on the nameplate, shield mesh |
| Spawns | Elite surge (2); Elite vanguard (2): each ambush wave's first enemy is at least an Elite | Elite nameplates |
| Hazard twists | Restless floor (1): hazards rest ×0.67; warnings unchanged | run panel line |
| Layout and events | Restless halls (1, dungeons with event spots): an event at every spot, the backtrack spots included; kinds may repeat | the events themselves |
| Boss twists | Champion's court (3): a Super Elite in the boss room; Honour guard (2): two Elites. The guard is a regular kind from the dungeon's own rooms, added to the boss room's first wave (no boss code) | the guard on its nameplate |
| Curses | Frail mending (2): healing ×0.75; Blood price (1): 5% max HP per disk, never lethal; Thin guard (2): guard lets 45% through (perks scale with it); Dim mind (1): MP regen ×0.5 | run panel line |

**Built (step 166, plan row B13b).** New rows in `Distortion.MODS` / `CURSES`; the hooks are in `DungeonBase`,
`SpireLeviathan`, `StatusEffects` and the scene.

| Family | Built modifiers (points) | Cue |
|---|---|---|
| Spawns | Roaming Rampager (3): an Elite brute of one of the dungeon's own kinds (`Rampage.make`) waits on a corridor cell 30 m or more from the mouth, wakes when a player nears and tears into other enemies | "A Rampaging ..." message, red nameplate |
| Hazard twists | Creeping floor (2): corridor hazards grow copies (GDD 14); Borrowed floor (2): the other dungeon's hazards on corridor cells (GDD 14) | the hazards themselves, run panel line |
| Layout and events | Lanternlight (2): the dungeon's ambient and sun light ×0.3 and a warm lantern (15 m) follows you; warnings are unlit decals and stay red and bright; Shuffled halls (1): plain waves dealt between rooms again (GDD 09) | the dark; run panel line |
| Boss twists | Roused boss (3): the Leviathan starts in its Storm phase, the Matriarch in her Bloom; Borrowed fury (2): the Leviathan adds the tide cross in phases 1-2, the Matriarch the root lines (GDD 18) | the phase message; run panel line |
| Curses | Lingering weakness (2): a trace of Weaken (-8% damage dealt) that no cure, Purge, rest or expiry clears; a real Weaken (-20%) replaces it while it lasts. It shows as a Weaken icon that never drains | the status icon |

- A `DUNGEONS` entry has `boss_twists` (the boss can take a twist) and `mix` (that dungeon's own hazard kinds).
  Both dungeons have `boss_twists: true` (row 138 merged during this step, so the Matriarch's twists were built
  here and the planned row B13c is not needed).
- Numbers: `Tuning` "Distorted dungeons" (`DISTORT_SPREAD_*`, `DISTORT_MIX_COUNT`, `DISTORT_DARK_LIGHT`,
  `DISTORT_LANTERN_*`, `DISTORT_WEAKEN_RESIDUE`).
- **Left:** the reward curve tuned in B15, and a better Engine model. A bot route through a Distorted run is not built: the
  unit tests and `tools/distort_check.gd` cover the hooks.

## Element trees
- Five trees (Fire, Water, Thunder, Dark, Ground), each with powerful nodes with **striking effects**
  (spectacle is the point: they must look and sound like big moments; art README §7, skill `sfx`).
- **One primary** tree can be completed; **one secondary** only to its first tier.
- Nodes cost **many shards plus Aether Cores** of that element. Premium on purpose.
- They build on element infusion and the status reactions (e.g. a Fire keystone: Burn stacks and detonates).

**Built (step 167, plan row B14).** `ElementTree` is a `PassiveTree` (same node data, climbing price, 70% refund,
respec stone and save), so the five trees live in `tree_nodes` under `el_fire`, `el_water`, `el_thunder`, `el_dark`
and `el_ground`; `ElementTrees` holds the content. Pages: Shardkeeper > **Element trees** (GDD 16).
- **Shape (all five alike, 9 nodes):** start, three tier-1 nodes (two small stat nodes and a notable that sets up the
  element's status: half your hits apply Burn / Chill / Shock / Poison / Weaken), four tier-2 nodes (two small, two
  build-defining notables), and one tier-3 **keystone**, the spectacle. Links: start-a1-a2-NA, start-b1-b2-NB, start-N1; NA and NB both join the keystone.
- **Price:** shards (since step 573 small 600 / notable 1,500 / key 3,000, climbing 75% of that per node owned in that tree; the keystone also needs
  3500 spent in the tree) **and** Aether Cores of the element (1 / 2 / 4). A full primary costs 5 cores (step 172: smalls cost none, notables 1, the keystone 2; was 14); the first tier
  of a secondary 1. Cores come from B13's Distorted-dungeon bosses (`inventory.materials.aether_core_<element>`). Prices set in step 172 (see Economy targets).
- **Primary and secondary:** the first element tree you buy into becomes your **primary** (`PlayerProgress.element_primary`,
  the one new save field, read with a default). A second tree is the **secondary** and stops at tier 1; a third stays shut
  ("only one primary and one secondary"). Give up the primary's last node (or respec it) and it empties; a lone
  secondary then leads. Element trees never touch the form trees: they are separate lists, both always active, and a tree's
  `rule` nodes feed the same BuildEvents bus (source `tree`).
- **Refund:** a node returns 70% of its shards and **all** its cores; a respec stone returns everything.
- **The five keystones** (`ElementBurst`, effect `element_burst`; numbers in `Tuning.ELEMENT_BURSTS`; each has a
  per-burst pause; none chain or react; bosses take the damage but never the control part):

| Tree | Keystone | Trigger | What it does | Shape and sound |
|---|---|---|---|---|
| Fire | Pyre Heart | each hit on a Burning enemy builds its heat; at 4 | detonates: 3x the hit to everything within 4 m, sets them Burning | pillar of fire, ring, embers; `elem_pyre` |
| Water | Tidal Surge | every 6th hit | a wave: 1.6x the hit within 5 m, Chills, heals you 4% | ring wave, leaping droplets; `elem_tide` |
| Thunder | Stormcall | 35% of crits | lightning on the enemy, forks to 3 more: 2.2x, Shock | bolt from the sky, forks, flash; `elem_storm` |
| Dark | Void Maw | 50% of kills | implosion where it fell: 1.4x within 4.5 m, Weaken, heals you 5% | black core, rim, inward motes; `elem_maw` |
| Ground | Quake | each finisher | shockwave: 2x within 5.5 m, staggers (not bosses) | two shockwaves, rock slabs; `elem_quake` |

Left for later: B15 retunes prices against shard and core income; a drawn radial map for the trees (with B7's).

## Old saves
(Passive trees: done in step 158, see above.) Convert on load, never lose anything: flat chips and affixes map to their nearest new version; shards spent on
Shardkeeper stats are refunded; relics owned stay owned; new fields read with defaults (AGENTS.md).

## Research: passive trees (step 148)
Plan row B1, part 1. Read in full: the Wikipedia Path of Exile article, Kotaku on FFX's untangled Sphere
Grid, and three Game Developer articles. Everything else came from search results that agreed with each other.
The PoE wiki answers bots with 403, and the guide sites (maxroll, grimdawn.com) could not be fetched from this
session, so details marked *(search)* are unverified. Re-read them when those hosts can be fetched.

| Game | How the tree works | What we take | What we leave |
|---|---|---|---|
| Path of Exile | One shared tree, each class starting in its own trunk; 2,268 passives in all; at most 123 points (99 from levels, 24 from quests) ([Wikipedia](https://en.wikipedia.org/wiki/Path_of_Exile)). Notables "guide players to build on a macro level"; keystones change how a character plays, often with a drawback *(search: [official tree page](https://pathofexile.com/passive-skill-tree), [Chris Wilson interview](https://maroonersrock.com/2012/02/interview-chris-wilson-path-of-exile-part-1-of-3))* | notables as the real choices; keystones that change play; a start position per character | the size (players call it "95% passive stats", *search: [Steam thread](https://steamcommunity.com/app/238960/discussions/0/1743353164094403726)*); travel nodes that only connect |
| PoE ascendancy | 3 per class, chosen after the first Labyrinth; up to 8 points out of a 12-14-node sub-tree ([Wikipedia](https://en.wikipedia.org/wiki/Path_of_Exile)); points from trials, 2 at a time *(search: [PoE2 trials guide](https://maxroll.gg/poe2/getting-started/trials-of-ascendancy))* | a small elite sub-tree with fewer points than nodes; points from feats, not grinding | the Labyrinth itself (we use feats and Distorted clears) |
| PoE 2 weapon sets | some points apply only while a given weapon set is held; they can't take keystones *(search: [PC Gamer](https://pcgamer.com/games/rpg/path-of-exile-2-weapon-set-skill-points))* | a later idea for favourites | not now: one more layer to learn |
| Last Epoch | a base class tree, then a mastery tree after 20 points; rows unlock by points spent in the tree; few points, so the devs made each one "impactful and build shaping"; respec at an NPC for gold, never removing points that deeper nodes need *(search: [Last Epoch forum](https://forum.lastepoch.com/t/passive-skill-systems/1270), [progameguides](https://progameguides.com/last-epoch/how-to-respec-passives-and-skill-tree-points-in-last-epoch/))* | spend rings; few points, each one build-shaping; refunds can't strand deeper nodes | multi-rank nodes (they turn into stat sliders) |
| Grim Dawn devotion | constellations need affinity, which you earn by completing other constellations and never spend; the further out, the stronger and the higher the requirement; the strongest grant no affinity; 55 points in all *(search: [official guide](https://www.grimdawn.com/guide/character/devotion))* | a gate that makes you plan a route through other choices; a model for the element trees (step B14) | the five-colour affinity bookkeeping on top of our trees |
| Diablo IV paragon | boards of normal, magic, rare and legendary nodes; one legendary node per board; glyph sockets boost the nodes in their radius; rare nodes often beat the legendary *(search: [Maxroll](https://maxroll.gg/d4/resources/paragon-boards), [Fextralife](https://fextralife.com/diablo-4-paragon-system-guide/))* | (none) | radius maths and stat-heavy boards that are hard to read |
| FFX Sphere Grid | 828 nodes that look branching but are mostly linear; real choice came from 2-3 rare warps ([Kotaku](https://kotaku.com/final-fantasy-x-was-less-complex-than-it-seemed-5766535)) | a warning: a big-looking tree can hide very few real choices | (none) |

**Design rules** (read in full):
- A choice is interesting when its options are **different, balanced, limited and clear**. A node says its
  concrete effect, never just "+X to a stat" ([Doucet](https://www.gamedeveloper.com/design/upgrades-equipment-and-skill-trees)).
- Gating makes diving one branch cost more than dabbling (same source).
- Check every option for one that is always best or always useless. Sub-optimal is fine; false choice is not.
  A permanent choice needs a way back ([Bycer](https://www.gamedeveloper.com/design/examining-false-choice-in-game-design)).
- Respec is good because play preferences change; balance mastery against choice paralysis
  ([Hedlund](https://www.gamedeveloper.com/design/the-future-of-the-arpg)).

**What this means for EvoShard's trees:**
- Every few nodes, one changes how you play; no node exists only to connect two others (ours are 35, not 2,000).
- Small nodes are **%**, written as a concrete effect ("+6% damage on finishers", not "+6 Finesse").
- Keystones are exclusive within a tree (owner), so no keystone may be best for every build. Each one is
  tested against the others with the bot (B15).
- The tree must fit one pad screen: a radial layout, start in the middle, keystones on the outer ring.
- Old trees stay active, so later trees' small nodes must not just repeat earlier ones' stats: otherwise
  power stacks with no new choices.

## Research: reactions and Distorted modifiers (step 148)
Plan row B1, part 2. Read in full: [Kotaku on Hades' endgame](https://kotaku.com/everything-you-need-to-know-about-hades-endgame-1845239105),
[Engadget on Breath of the Wild's GDC talk](https://www.engadget.com/2017/03/12/breath-of-the-wild-gdc-talk/) and
[a Game Developer round-up of its lessons](https://gamedeveloper.com/design/5-design-lessons-learned-from-i-the-legend-of-zelda-breath-of-the-wild-i-).
The rest came from search results that agreed with each other (*search*): Genshin's guide sites, the PoE 2 wiki,
maxroll and Last Epoch support could not be fetched from this session.

| Game | What it does | What we take |
|---|---|---|
| Genshin Impact *(search: [Destructoid](https://www.destructoid.com/genshin-impact-elemental-reactions-basics-explained/), [Genshin wiki](https://genshin-impact.fandom.com/wiki/Element_Durability))* | the first element sits on the target as an aura; a second triggers a reaction and consumes it; amplifying reactions multiply the trigger hit, transformative ones make a new effect | aura + consume; one icon per enemy; applier and detonator roles |
| Breath of the Wild (read) | a "chemistry engine" of rules for state changes, for "multiplicative" play where the player creates solutions | statuses as rules that combine, not one-off effects; world fields left for later |
| Path of Exile ailments *(search: [PoE wiki](https://pathofexile.fandom.com/wiki/Ailment))* | damaging (ignite, bleed, poison) vs non-damaging (chill, freeze, shock) ailments; most start at 0% chance and gear adds it | a base chance from gear and nodes; keep damage and control apart |
| Monster Hunter *(search: [Kiranico](https://mhworld.kiranico.com/en/guide/status))* | each time a monster succumbs, its tolerance rises | no chain-locks: a per-enemy reaction cooldown; bosses take break gauge, not control |
| Hades Pact of Punishment (read) | 15 conditions, each rank adds 1-2 Heat; Heat gates bounties; you must clear Heat N before N+1 pays | a visible difficulty value that sets the reward; climbing it is the endgame |
| Diablo IV Nightmare Dungeons *(search: [Ginx](https://www.ginx.tv/en/nightmare-dungeon-sigil-affixes-effects), [Dot Esports](https://dotesports.com/?p=919344))* | sigils with affixes you see before entering; more negative affixes at higher tiers; some affixes removed for being unfun | shown before entry; never a build-killer |
| Last Epoch echoes *(search: [Last Epoch support](https://support.lastepoch.com/hc/en-us/articles/46361853651867-What-are-Echo-Modifiers))* | modifiers make an echo harder and more rewarding; tougher ones pay more | distortion value raises rewards |
| Dead Cells *(search: [PCGamesN](https://www.pcgamesn.com/dead-cells/update-final))* | its one-hit curse became something you outlast for a reward; Boss Cell difficulty steps were smoothed | curses priced into the reward; small, even steps |

## Economy targets (step 172, plan row B15)
**Measured** (3 `--full` bot runs, medians; `balance_run.gd` economy table; pickups and field rewards only, no
dismantling, no Distorted runs, bot has no tree or chip, so it is a floor):

| Stage | Gold | Shards |
|---|---|---|
| Field (Saltmere) trip | 533 | 729 |
| Normal Spire clear | 4,027 | 5,340 |
| Hard Spire clear | 14,370 | 17,742 |

Hard pays ~3.3x Normal although mode rewards are unchanged: more enemies per wave (+1), higher enemy levels
(shards, gold and XP scale with level), variants and grade+1 loot (dismantle value). Very Hard and Overload are not measured.
Evolution opens at Lv 15 + 300 tech + one Normal Spire clear (`SliceContent.evolutions`), so a player evolves around the
start of Hard; there is no second evolution yet.

**Full prices** (`tools/tree_cost.gd`, one keystone, 8% climb): a form tree 15,150 shards (base sum only 6,000; the climb
is the main knob); an element primary 10,935 shards + 5 cores; a secondary's tier 1 about 2,200 + 1 core.

**Targets (kept):**
| Sink | Target | Check against income |
|---|---|---|
| Form tree (15,150) | the whole tree by the end of the first Hard clear (field + Normal + Hard about 23,800 shards), about 64% of that income | leaves ~8,600 shards for the rest |
| Chip upgrade 500 / 3,000, fusion 400 / 1,500 / 4,000 | one fusion or upgrade per run at any stage, the top one about a quarter of a Hard clear | fine |
| Element primary (10,935 shards) | shards about 0.6 of a Hard clear; **cores are the gate**: about 14 Distorted clears | see below |
| Respec / refund | 70% refund, so a rebuild loses about 30%; a stone is the free way | unchanged |
| Gold sinks (rerolls 150-3,500 climbing to 5x, corruption 200-4,500, Prime switch 400 / 1,000 / 2,500, Curio 2.5x) | a Hard clear (14,370 gold) buys a few rerolls on one top item; a Normal clear covers early rerolls and a first Prime switch | unchanged |

**One change:** `ETREE_CORES` 1/2/4 to 0/1/2 (a primary 14 to 5 cores, a secondary's tier 1 4 to 1). With a boss core chance of
0.15 + 0.025 x value (about 0.35 at a typical Hard run), 14 cores meant about 40 Distorted clears, far beyond "a late sink";
5 cores is about 14. Shard prices were left alone: the measured income matches the targets above.

**Selling (step 198).** The report now prints what selling every dropped piece of gear would add (3 `--full` runs, medians):
Field 1,539 gold, Normal Spire clear 5,274 (1.3x its pickup gold of 4,181), Hard clear **48,300 (3.1x its 15,397)**, from about
35 Hard pieces, mostly Rare and Epic Gamma. Gold sinks on Hard are far smaller (a Gamma shop weapon 1,200, a first Delta reroll
1,000), so gold stopped mattering after the first Hard clear. **Target: on Hard, selling adds about 2x the pickup gold; Normal
stays near today's (playtest 1 asked for +50% sell).** Change: Gamma and up sell for 30% instead of 37.5% (`SELL_RATIO_HIGH`), and
selling uses its own rarity curve 1/2/3/4/6 (`SELL_RARITY_VALUE`; Common and Rare unchanged). Worked out on the same runs' loot:
Field 1,275, Normal 4,534 (-14%), Hard 32,564 (2.1x pickups). Enemy XP, shards and gold per level moved to `Tuning`
(`ENEMY_*_PER_LEVEL`, unchanged 10 / 4 / 3). Left open: gold sinks that feed builds (Sapstones and components for gold at the Forge).

**Grind pass (step 203).** Owner: "it should feel like a grind". Pace (the agent's default, the owner gave none): **the form
tree takes about 6–8 Hard clears, not one.** `TREE_COST` x2 (240 / 600 / 1,200) and `TREE_CLIMB` 0.08 to 0.30: a form tree
15,150 to **80,580** shards (about 64% of field + Normal + 6 Hard clears at ~19,100 shards each); the first nodes stay cheap
(240, 312, 384, ...: about 10 after the first Normal clear, was about 20) and the late ones cost ~3,000. The climb is shared,
so an element primary goes 10,935 to **19,225** shards (cores still gate it). Ring spends scale with it (2,500 / 5,000, still
about six nodes before a keystone); a keystone bought before step 203 under today's ring spend is grandfathered (refunds around
it only check the path). Refunds return what was paid, so old saves gain nothing. Rarity is scarce again (GDD 07); with it the
Hard selling haul fell to about 20,600-24,500 gold a clear (**1.5x** the ~14,000 picked up; under step 198's 2x).
**Normal selling fell too** (5,274 to 2,564-4,023 a clear: total gold ~9.5k to ~7.2k), against step 198's "Normal stays near
today's". **Owner's call (Dec 18 2026): keep it** (the grind wins over playtest 1's "+50% sell").
Dismantle shards and Weapon Parts fall with rarity too, on purpose. The `_early` preset (3 arm nodes) now costs ~936.

**Gold sink (step 205).** After step 203 a Normal clear brings ~7,000 gold (pickups + selling) and a Hard clear ~35,000.
Target: **Mk 10 on one Gamma piece costs about 2-3 Hard clears; the first Mks fit a Normal clear.** Masterwork (GDD 06): +2% own
stats a Mk (+20% at Mk 10, under one grade step, so grade still sets the size of the numbers), gold 0.6 x grade price x 1.5^Mk:
Alpha 6,800, Beta 27,000, Gamma 81,600, Delta 204,000 to Mk 10 for a weapon; three worn pieces at Gamma about 250,000 (7 Hard
clears). The Forge also sells Sapstones for gold (Weapon Parts never: step 706). The bot never masterworks, so balance runs can't see it.

**Gold pass (step 261).** Owner: "you still generate too much gold on a run". Gold income had drifted above step 205's targets
(a Normal clear ~7,000, a Hard clear ~35,000; pickups + selling every dropped piece). Measured (3 `--full` runs, medians) and after:

| Stage | Pickups before | Selling before | Total before | Total after (worked out) | Total after (1 run) |
|---|---|---|---|---|---|
| Field | 1,228 | 1,166 | 2,394 | ~1,800 | 1,994 (1,089 + 905) |
| Normal clear | 5,157 | 5,249 | 10,406 | ~7,800 | 7,086 (4,940 + 2,146) |
| Hard clear | 17,587 | 24,223 | 41,810 | ~34,800 | 35,544 (15,431 + 20,113) |

Changes: `ENEMY_GOLD_PER_LEVEL` 3 to 2.5 (enemy kills are nearly all pickup gold; event gold is tens), and one sell share of 25%
(`SELL_RATIO` 0.375, `SELL_RATIO_HIGH` 0.3; Normal drops are all Alpha/Beta, so the low-grade share carried Normal's overshoot).
Dismantle and loot-filter gold follow (shares of the sell price); shards, XP, buy prices and every sink are unchanged. Sinks still
read true: a Normal clear covers early rerolls, a first Prime switch and a hub swap (1,500); Mk 10 on a Gamma piece (81,600) is about
2.3 Hard clears. One run's selling swings with its loot (Normal 2,146 here vs ~3,500 worked out); the bot's
`shardkeeper sold a tree node` FAIL predates this step (all 3 baseline runs). `--full` plays region 1 only: regions 2-3 fall by the same shares but were not measured.

**The gear shops gamble (step 731).** Owner: the Arms Dealer and the Armory should stay useful, as gold sinks where you pick the piece and its rarity rolls. A Gamma try is 1,800-1,950 gold, so a Hard clear (~35,000) is about 19 tries: about 4 Rares and
1 Epic of the exact family you want, and a Legendary or better about every 4 clears (1.4%, ~129,000 gold; near a Mk 10 at 81,600). Per Rare-or-better that is 5.4x the Common price against the Curio Trader's 5x for one you can see first, so the Curio stays the sure buy and this the targeted one.
The average try sells back for 34% of an Alpha's price, 23% above: a loss by design (`test_step731` keeps it under 40%). Worked out, not measured: the bots don't gamble.
**Delta (step 737, owner):** from Hard, 8,000 a try, so a Hard clear is about 4 tries: a Rare or better nearly every clear, an Epic or better about every 3, a Legendary or better about every 16. The average try sells back for 13%.
**Epsilon (step 739, owner):** from Very Hard, 20,000 a try; the average one sells back for 11%. What a Very Hard clear pays in gold has not been measured.

## Build variety and GDD 09 re-measure (step 183, plan row B15 part 2)
**Tools.** `BuildPresets` (data: tree arm, ascendancy, primary element tree, chips, perk, relics) puts a named build on the
player at the start of any bot run: `-- --spire --build cindrel_crit` (also `_parry`, `_burn`, `_tank`, `_caster`; `_early` = the
kit a player has entering the Normal Spire: 3 arm nodes, 2 Beta chips, no element tree; `_probe_etree|echip|arm|chips|perk|relic2` =
one piece alone). Same 5 builds exist for Pyrefang and Magmaul but the bot only plays Cindrel, so those are judged from
`build_table.gd` only. `--normal-only` stops a run after the Normal Spire. `build_compare.py` tabulates runs per preset (medians, Hard
columns from finished Hard runs only, `*` = 25% from the median of the builds), `tree_cost.gd build=<id>` prices a preset (full kit 13,180 shards
+ 5 cores; early kit 600), `build_table.gd` works each piece out alone from the data (damage, sustain, uptime), `distort_income.gd` prices Distorted runs.
Presets are written straight on the player, relic slot 2 only opens after the Leviathan so it acts in Hard only; the bot never
guards, parries or dodges, so parry/guard/dodge rules are inert for it (the `parry` build reads as its stats and chips).
**Run at most 3 bot runs at once** (12 at once on 4 cores gave Normal room numbers 3x off: concurrency is a confounder).

**Clean baseline (`none`, 4 runs, 3 at a time)**, Normal dodger per room against step 172: A 46% (was 29, target 53), B 37% (44, 40),
C 74% (71, 110); Normal boss at a person's pace 413% skilled (551, target ~140%). Same story as before: A and B on target, C easier,
the boss far harder than its target; unchanged, a boss design question (not tuned here).

**Builds, full kit (equal size: arm + primary element tree + 4/2/2 Gamma chips + both relics), 2 runs each, medians:**
| Build | Normal run s | Normal boss s | Hard boss s | N taken % | H taken % | H skilled % |
|---|---|---|---|---|---|---|
| none | 286 | 41 | 42 | 806 | 3,963 | 1,386 |
| crit (Dark) | 230 | 23 | 17 | 241 | 244 | 137 |
| burn (Fire) | 242 | 19 | 16 | 183 | 319 | 160 |
| caster (Water) | 239 | 18 | 25 | 225 | 363 | 191 |
| tank (Ground) | 241 | 36 | 23 | 108 | 233 | 136 |
| parry (Thunder) | 267 | 26 | 22 | 616 | 1,845 | 772 |
Every full kit is about 3x faster and takes 3-15x less damage than the bare bot, and four of five sit within 25% of each other; **parry is
the weak one only because the bot never parries** (its riposte chip, Parry Ember and Counter flare never fire). No build is always best: tank
takes least, crit/burn kill fastest. Cost of the full kit (13k shards, 5 cores, ~12 Distorted clears) is the late-game sink, so a big gap to
`none` is intended.
**Entry kits (`_early`, Normal only, 2 runs):** Normal boss 34-43 s and rooms within the run-to-run noise of `none` (crit 1,164%, burn 662%,
`none` 806% in room-sum damage taken); one `tank_early` run took ~0 damage because the bot had picked up a Handcannon. **The bot's own weapon pickups
swing damage taken more than a small build does**, so only large kits are measurable by it.
**One piece alone (probes, 2 runs):** element tree alone: Normal taken 510% (1 clean run); arm alone, chips alone, perk alone, relic 2 alone: no
change outside noise (taken 810-1,000% vs 806); the element weapon chip alone: no change. The big gain comes from the primary element tree
together with the chips.

**Pieces worked out alone (`build_table.gd`, Longblade swing 0.30 s = 3.3 hits/s, crit 15%, 0.3 kills/s, 0.5 hits taken/s):**
no piece is useless (all do something under the model). Keystones lie between 0 and 30% extra damage or 0.5-1.5% max HP/s sustain: no
outlier. **Always on:** damage buffs triggered by attacks or hits (Kindled Fang 20%, Winding up 20%, Apex hunter 40%, Run-down 25%,
Breaker 30%, Fuel on the fire 15%, Live wire 20%, Executioner G2 30%, and about 15 weapon perks) cover 95-100% of the time at a fast weapon's swing rate, so they are
a permanent stat, not a window; Apex hunter (+40% for 4 s every 5th attack) is the biggest. Shatter reaction 30-60% of damage (cooldown limited) tops the reactions.
Slot-1 relics: within a type the Shot/Blast family spreads 33% (Split Chamber / Cluster Cap, upper bound: all three rounds hit) to 10% (Deadeye, Short Fuse).
**No Tuning change was made**: nothing was flagged both by the table and by clean runs (the bot cannot play Pyrefang, so Apex hunter and Winding up
were not checked in a run; the rule is two signals, not one). Open for the owner: whether attack-triggered buffs should be windows (shorter
duration or longer period) and whether Split Chamber / Cluster Cap need a cut.

**GDD 09 targets with builds active:** the targets are for the skilled player with a normal kit; a full kit (above) is about 3x easier, which is meant
for the endgame, so room and boss targets are judged on `none` and the entry kits (no measurable change). `hits_table.gd` still prints 0 below minimum
(weapon damage unchanged). WEAPON_DAMAGE_MULT / REGULAR_DMG left as they are.

**Distorted runs (`distort_income.gd`, 40 seeded rolls per mode, plain Hard clear 17,800 shards / 13,400 gold):** Hard value 10 (8-11), reward x1.40,
boss Aether Core chance 0.40 (2.5 clears per core, a primary tree's 5 cores about 12 clears); Very Hard value 13, x1.52, core 0.47; Nightmare value 18, x1.72,
core 0.60. A Distorted Hard clear pays about 24,900 shards and 18,800 gold, more than the whole primary element tree costs (10,935), so once
cores are the gate (12 clears) shards are a flood; the shard sinks do not stop that. Not tuned (design call: more shard sinks or lower
`DISTORT_REWARD_PER_POINT`). Bot Distorted runs, Very Hard and Overload income: still open.

## Open questions (for the steps that build them)
- **Armor for crits, damage over time, reactions, guns and low HP:** planned in [PLAN-armor-builds.md](../PLAN-armor-builds.md).
- **Shard economy:** set in step 172, build variety re-measured in step 183 (above); open: the Distorted shard flood.
- The camp tree page is a list since step 158 (GDD 16); a drawn radial map and the node contents per form are B7.
- Distortion values per modifier and the reward curve (B13).

## Step 183 follow-up: the three design calls, decided
- **Always-on buffs shortened** (window, not a stat): Apex hunter 4 to 2 s, Run-down 4 to 2.5, Kindled Fang 4 to 2.5, Winding up 2 to 1.2, Breaker 4 to 2.5,
  Fuel on the fire 4 to 2.5, Live wire 3 to 2, Executioner chip 3 to 1.8 s. Weapon perks with the same shape (about 15) are not touched yet. Re-run `build_table.gd` to see the uptimes.
- **Split Chamber / Cluster Cap:** every 3rd to every 4th shot (about 25% less extra damage; was 33% against a type median of 10%).
- **Distorted rewards:** `DISTORT_REWARD_PER_POINT` 0.04 to 0.03 (a Hard Distorted clear x1.30 instead of x1.40, about 23,100 shards).

**Shard pass (step 573, revision 1 E1).** Owner: "I really scaled down the gold ... but we never really dialed back the shards", and players "can just buy all the skill tree nodes and you
don't really feel like you have to work for it". First income in every region, with step 570's extra enemy in, two runs each; then the prices.

**Measured** (`tools/shard_income.py`: the bot plays each part with every enemy at a quarter of its HP, so a run is short; pay doesn't depend on that). *Floor* is every crystal that isn't a
kill's: events, waysides, blooms. *Dismantled* is every weapon and armor piece found. Beside step 172's: field 729, Normal Spire 5,340, Hard Spire 17,742 (enemies on Hard follow your level since step 276).

| Once through | Kills | Siege | Floor | Dismantled | **Normal** | Kills | Siege | Floor | Dismantled | **Hard** |
|---|---|---|---|---|---|---|---|---|---|---|
| Saltmere field | 1,420 | 760 | 333 | 168 | **2,680** | 48,000 | 19,800 | 3,000 | 2,200 | **73,000** |
| Drowned Spire | 6,620 | | 34 | 328 | **6,980** | 66,300 | | 600 | 2,000 | **68,800** |
| Gloamfen field | 12,100 | 4,690 | 870 | 380 | **18,100** | 49,500 | 28,200 | 4,200 | 2,100 | **84,100** |
| Blightroot Hollow | 12,900 | | 140 | 270 | **13,400** | 75,300 | | 400 | 2,600 | **78,300** |
| Aetherworks field | 30,400 | 13,200 | 2,480 | 910 | **47,000** | 76,900 | 28,000 | 3,100 | 2,200 | **110,200** |
| The Crucible | 46,000 | | 130 | 790 | **46,900** | 126,800 | | 400 | 2,100 | **129,300** |
| Skyreach field | 20,700 | | 1,630 | 440 | **22,800** | 49,800 | | 2,100 | 1,500 | **53,400** |
| Dawn / Moonwell / Starfall | 14,400 / 15,900 / 20,800 | | 590 / 190 / 390 | 430 / 290 / 250 | **15,500 / 16,400 / 21,400** | 20,800 / 34,600 / 34,600 | | 290 / 260 / 0 | 690 / 790 / 700 | **21,800 / 35,600 / 35,300** |
| Orrery Citadel | 34,000 | | 220 | 600 | **34,900** | 67,800 | | 0 | 1,100 | **68,900** |
| Goals, story, a first job (from their tables, first time only) | | | | | **2,700 / 2,600 / 3,200 / 8,500** by region | | | | | **600 / 800 / 1,100 / 1,800** |

- **The cause:** a kill pays 4 shards a level, so the same body pays 20 in the first field and over 200 in the Skyreach, while a node cost the same everywhere. A whole Normal playthrough pays about **263,000** shards; a form tree cost about 57,000.
- **Steady field numbers.** Two runs of one field differ by a third with how many Elites they roll (Gloamfen Normal: 5,056 to 10,927 over 30 trips). So a field's kills here are the bodies the bot beat (steady to a few) times
  `tools/shard_census.gd`'s mean pay for a body there, over 30 built fields (20 for Hard Skyreach). The bosses' parts still swing: Hard Crucible 112,000 and 147,000, Hard Citadel 54,000 and 84,000.
- Not measured: Very Hard and up, Distorted runs, Faults, the Deep. The bot fights everything on its road; a player who runs past packs gets less, one who repeats a trip gets more.

**Prices.** The curve alone reaches the plan's targets, so **no income changed** and chips, fusion and schematics keep their prices (they were never the problem, and now compete with nodes for shards).

| `Tuning` | Before | After |
|---|---|---|
| `TREE_COST` small / notable / keystone | 240 / 600 / 1,200 | **600 / 1,500 / 3,000** |
| `TREE_CLIMB` (of the base price, a node owned in that tree; shared with element trees) | 0.30 | **0.75** |
| `TREE_RING_SPEND` (still about 6 nodes before a keystone; the Ordeal is asked on top) | 2,500 | **10,000** |
| `ETREE_COST` small / notable / keystone (left alone they would be cheaper than a form's) | 480 / 1,200 / 2,400 | **600 / 1,500 / 3,000** |
| `ETREE_RING_SPEND` (still about 5 nodes) | 5,000 | **10,000** |
| 5 nodes / 10 / 20 / a whole form tree (28 a player can own: 18 small, 9 notables as each hub is either/or, a keystone) | 2,500 / 8,300 / 32,900 / 57,300 | **9,750 / 39,100 / 176,000 / 317,000** |
| An element primary | 19,225 + 5 cores | **45,225** + 5 cores (0.66 of a Hard Spire clear; step 172's target 0.6) |

**How fast both trees fill** (`tools/shard_income.py fill`): once through each region, nine tenths of region 1's shards and three quarters of the rest spent on trees, the first form's tree until you evolve halfway
through Gloamfen, then the new form's, then the first one's rest (decision 13). Hard counts no sieges, as a gate stays open.

| After | Income | Before: first tree / form tree | After: first tree / form tree |
|---|---|---|---|
| Region 1, Normal | 12,400 | 11 / 0 | **5 / 0** |
| Gloamfen | 34,000 | 18 / 13 | **7 / 5** |
| Aetherworks | 97,100 | 27 / 28 (full) | **7 / 15** |
| Skyreach: end of Normal | 119,400 | 28 / 28 (both full) | **7 / 20** |
| Saltmere, Hard | 122,700 | | **7 / 25** |
| Gloamfen, Hard | 135,000 | | **14 / 28 (full)** |
| Aetherworks, Hard | 212,600 | | **24 / 28** |
| Skyreach, Hard | 216,700 | | **28 / 28 (both full)** |

Spending half instead of three quarters gives 17 of 28 at the end of Normal, spending everything 24. **Saves:** banked shards, owned nodes and what was paid for them stay; a refund and a respec stone go by the price paid, so
an old tree that is respecced buys fewer nodes back. `BuildStages` budgets now follow this table; the kill times in `power_table.gd` moved by a few percent only, as each stage holds about as many nodes as it was balanced with.
**If trees still fill too fast or too slowly:** `TREE_CLIMB` moves the late nodes, `TREE_COST` all of them. If shards should also be scarce for chips, the lever is `ENEMY_SHARDS_PER_LEVEL`: paying less a level above about 10 would
flatten income across the regions, and the prices would then have to come down with it.

## Tree rework balance pass (step 257, plan row T5)
Trees from steps 241, 250, 251, 255 (webs, hubs, mods, keystone locks). Tools: `tree_cost.gd`, `build_table.gd` (now reads
node rules given as arrays and scores standing modifiers: hit damage, crit, damage taken, dodge; modifiers are a rough model).
| Measure | Before | Now |
|---|---|---|
| Cindrel form tree, every node, one keystone (18 small, 12 notables, 3 keystones) | 80,580 shards (step 203) | 85,295 (+6%; the shape changed, `TREE_COST` and `TREE_CLIMB` untouched) |
| Notable median / keystone median (table) | n/a | 15% damage, 1.2%/s sustain / 25%, 0.59%/s |
| Flagged TOP or USELESS among tree pieces | n/a | none (the three flags in the table are old weapon perks and the Shatter reaction, unchanged) |
**Changes (two):** Bloodied Edge crit damage on wounded enemies 20% to 35% (the weakest notable: 1.5% extra damage in the model, 5-6x
under the notable median); `TREE_HUB_SWAP_FEE` 600 to 1,500 gold (9% of a Normal clear's ~7,000 gold was no choice at all; now about a
fifth of one, level with the Prime switch prices). Unit tests and `--smoke` green.
**Still open:** only the table was used (two signals are needed to cut or buff anything bigger); the bot plays Cindrel only and never
guards, parries or dodges, so Ashen Grit, Mana Coal, Ember Skin, the dodge nodes and the hub pairs have no clean-run reading. Pyrefang
and Magmaul trees are not yet built on the new layout.

## Build progression (step 369)
Owner: "a build progresses and gets stronger and we don't do a great job of accounting for that." The three later region fixtures all wore
the Lv 5 starter kit with only the level raised, so regions 2-4 were judged against a player who never progressed.

**The table** is `tools/build_stages.gd` (tools only, the game never reads it): the player as they ENTER the Spire, Gloamfen, Aetherworks,
Skyreach, Hard, Very Hard and Nightmare, in three tiers. `thin` plays on and never builds, `expected` uses what a normal clear pays for,
`strong` hunts upgrades. A cell sets grade, rarity, tech, chips, shards spent on trees (bought at real prices), element tree, ascendancy,
masterwork, Prime and perk. Levels are the measured arrivals (5, 13, 41, 51); Hard and up (58, 85, 99) are **estimates**, and so are the
shard budgets after the Spire and most tech values (Hard's is the owner's own, below). Replace them with real saves.

**The report** is `tools/power_table.gd` (about 35 s): each cell is a real fight with a training enemy, so triggers, statuses and Prime waves count.
`form=magmaul` (plays charged blows), `kind=burn|tank|...`, `save=<file> at=<stage>` puts a real save on the table, `write=fixtures` rewrites the region fixtures from
`expected` (run it after changing that tier; a unit test compares them). `stage=<key>` runs one stage in seconds. It leaves out parries, kill triggers and movement. Reruns print the same numbers.

**Corrected in step 509.** The table had read builds 1.5 to 1.9 times too weak: every hit freezes the whole game for a moment, so its 21 fights kept slowing each other. Reactions
also paused by the wall clock, so their number hung on how busy the computer was. Both are fixed. **No enemy, weapon or build changed**, only what the tool prints, so don't
compare seconds from before step 509 (GDD 09's boss notes, GDD 20's balance pass, `PLAN-faults-2`) with new ones. Comparisons inside one old table still hold.

**Spells** (`-- spells`, a minute): weapon against spells for each stage, on one target. Cast tech is taken as high as the weapon's (`casttech=`) until a real caster is measured.
Step 512 rebuilt spell damage and MP (GDD 05). Pyrefang line, expected tier:

| Entering | Spells only, of a weapon build | A caster build that casts, of the same build only swinging | A weapon build: one cast in 5 s / nonstop, of only swinging |
|---|---|---|---|
| Spire, Lv 5 | 9% → 18% | 88% → 105% | 109% / 101% |
| Gloamfen, Lv 13 | 15% → 27% | 79% → 116% | 99% / 95% |
| Aetherworks, Lv 41 | 31% → 27% | 47% → 113% | 112% / 107% |
| Skyreach, Lv 51 | 30% → 26% | 59% → 126% | 96% / 89% |
| Hard, Lv 58 (est.) | 20% → 18% | 42% → 99% | 100% / 93% |
| Very Hard, Lv 85 (est.) | 18% → 22% | 42% → 100% | 97% / 90% |
| Nightmare, Lv 99 (est.) | 18% → 27% | 43% → 98% | 96% / 88% |

Magmaul: 12-46% spells only, 114-132% for its caster build, 95-107% with one cast in 5 s. A few points either way is noise. The page prints `!` when a caster build loses by casting, one cast in
5 s costs a weapon build, nonstop casting costs it over 15%, or spells alone pass 50%. `tools/hits_table.gd` lists casts to kill: one plain cast kills only Leechlings, Splicerlings and drones; a few armoured kinds in the first field take 2 bolts, one under their minimum of 3.

**Provisional targets** (`BuildStages.TARGETS`, wide enough that the accepted Spire passes; the owner has not set them; seconds restated in step 509): regular dead in 0.6-2.5 s
and 8-35 plain blows survived for `expected`, and `strong` at most 3x `thin`.

| Entering, crit build | Pyrefang: regular dies in (thin / expected / strong) | blows survived (expected) | Magmaul, charged: regular dies in | blows (expected) |
|---|---|---|---|---|
| Spire (Cindrel) | 1.0 / 0.8 / 0.7 s | 33 | | |
| Gloamfen (Cindrel) | 3.0 / 1.8 / 1.4 s | 27 | | |
| Aetherworks | 2.2 / 1.6 / 1.0 s | 27 | 3.7 / 2.1 / 1.4 s | 40 |
| Skyreach | 1.9 / 1.1 / 0.7 s | 20 | 2.4 / 1.3 / 0.9 s | 32 |
| Hard start (est.) | 1.4 / 1.0 / 0.5 s | 18 | 1.9 / 1.3 / 0.6 s | 35 |
| Very Hard start (est.) | 2.0 / 1.2 / 0.7 s | 22 | 3.0 / 1.3 / 1.0 s | 39 |
| Nightmare start (est.) | 2.3 / 1.6 / 0.8 s | 17 | 2.7 / 1.9 / 1.1 s | 32 |

**Tech anchor (steps 370, 373, 487):** the owner beat the Zenith Sovereign on Normal at **about 530 tech** in the main weapon, so Hard starts on Gamma weapons
(400), which the owner likes. The faster gain of steps 373-374 and 487 (GDD 04) makes that about 810, opens Delta (800) about 90% through the Skyreach (the first
Delta weapon still drops on Hard), and ends Hard near 1,120 and Very Hard near 1,430 (Epsilon opens late in it). Worked out from the curve, not played.

**What it shows** (step 509's numbers): a charging Magmaul's strong tier is about 3x its thin one at Hard and Very Hard. The Leviathan at Hard start dies in about
15-30 s of nonstop hits (expected and strong). Neither is tuned.

## Armor builds (step 519, plan row CB6)
What the six new families and 23 new perks (five on the Scout Board) do ([PLAN-armor-builds.md](../PLAN-armor-builds.md)). **The table:** `power_table.gd -- armor` swaps one armor piece at a time on the same Hard-start kit; three fights of 30 s a row,
in shares of Bark Plate + Bulwark Board without perks. Rows wander by about 5%, up to 10% where charged blows are mixed in. "Blows" = plain blows survived.

**Older than step 724**, which changed Bark, Bloodrust, Bulwark, Siege, Blood Price, Breaker and Braced: their current numbers are in [PLAN-armor-links.md](../PLAN-armor-links.md) §5.

| Pair | Damage | Blows (Bark + Bulwark: 18.5) |
|---|---|---|
| Storm Harness: Live Wire + Scout: Hit and Run | 121% (one enemy, so the arcs don't count) | 11.8 |
| Storm Harness: Overcharge + Longsight: Steady Hand | 125% | 11.8 |
| Bloodrust Cage + Siege Board, plain swings | 122% | 11.9 |
| Gloam Shroud: Harvest + Catalyst: Volatile | 106-110% (one enemy: no spreading, no bursts on others) | 12.8 |
| Longsight Board alone, Rifle / Scattergun | 105% / 109%; Spotter +2 points on the Rifle | 15.8 |
| *Already in the game:* Cinder Coat: Stoke + Scout: Slipstream (140% since step 723, a finisher spends Stoke) | **151%**; magmaul at the settings below **141%** | 12.3 |
| Magmaul, a boss, every 4th blow charged, held at 35% HP (Bark: 34.6 blows): Blood Price + Breaker | 152% | 23.8 |
| the same with Red Line + Breaker | 158% | 23.8 |

- **Nothing changed.** The new pairs pay a third of their toughness for 21-25% damage, and pass 150% only on charged blows against a boss. The old Cinder + Scout pair reads as high, but at its best: nothing hits back in the table, and Stoke is lost when you are hit.
  `build_table.gd` flags no armor perk. Spotter reads dear there (+20%) and small in the fights (+2 points), so the two signals disagree.
- **The stacks the plan asked about.** Red Line and Blood Price are both core perks, so only one is ever worn. Storm's crit chance reaches 51% at a strong Hard start and 54% on Nightmare with a Longblade (8% weapon, 29-32% gear, 14% tree
  and perks); a Rapier adds 10 points. Tailwind and Afterimage are both Scout perks, one at a time; Pyrefang's dodge nodes with one keystone (35%) and a light weapon (15%) already reach `DODGE_CAP` (50%), so there their dodge adds nothing.
  Festering with the Catalyst Board holds Poison about 9 s instead of 6, worth 1-3% on one enemy: you keep refreshing it anyway.
- **A Ground chip is the best element on a single enemy**, +25% over Dark or Thunder on the same kit, because its Weaken meets any Exposed as Sunder (+30% taken). Not an armor matter and not changed; it lifts the executioner and tank presets.

**The bots** (`balance_run --stage hard --spire --normal-only`, medians of two runs; single runs of one build differ by up to half, boss times by up to 13%):

| Build | Whole run | Leviathan | Max HP |
|---|---|---|---|
| Pyrefang, no build / crit in plain defensive armor | 325 / 384 s | 32 / 31 s | 1693 / 1779 |
| Pyrefang crit in Cinder: Stoke + Scout: Slipstream (today's best damage armor) | 265 s | 21.8 s | 1450 |
| **Pyrefang storm** | 264 s | 18.4 s | 1397 |
| **Pyrefang plague** | 346 s | 25.5 s | 1577 |
| Magmaul, no build / crit in plain defensive armor | 424 / 322 s | 48.6 / 36.3 s | 2320 / 2111 |
| Magmaul crit in Cinder + Scout | 310 s | 24.1 s | 1782 |
| **Magmaul executioner** | 270 s | 20.7 s | 1889 |

- **Like for like, the new builds are within 25%.** Against crit in today's best damage armor, storm runs as fast and kills the boss 16% faster, and executioner is 13-14% faster (its Ground chip helps). Against the crit *preset*, which wears
  defensive armor, storm is 31% faster over a run and both are over 40% faster on the boss: that is what any damage armor does, old or new.
- Plague is the slow one, within 10% of the crit preset but 30% behind crit in damage armor: Poison counts for little on enemies that die in a second. Watch it in play before touching it: the table has nothing against its perks.
- The bot never guards or parries, and plays no guns: Longsight, Red Line and Static Skin are judged from the table only. These runs are from before spell damage changed in step 512.
