# 22 · Builds: making choices matter (design, step 147)

**Status: designed (Dec 17 2026), nothing built yet.** Build order: [PLAN-builds.md](../PLAN-builds.md).
The Decisions table is the owner's (a planning round). Details marked **(proposal)** were filled in while writing and are open until a build step or the owner settles them.

## Why
A review of the systems (step 147) found that power comes almost entirely from **weapon grade and tech**
(Alpha 20 → Omega 420 attack, ×2.5 from tech), while everything a player *chooses* is a small flat number:
- weapon affixes roll only stat / resistance / crit; chips and Sapstone grafts are flat stats;
- the single relic is auto-picked (`PlayerController.auto_relic`) and reward relics strictly outrank starters;
- Prime +6 is "+20% crit damage" for every type, and every Prime effect fires "every 4th attack";
- the Shardkeeper's per-stat price makes spreading shards evenly cheapest, so every character converges;
- three spells, all from the form; statuses mostly hurt the player; elements are reactive (resistances);
- switching weapon type costs hundreds of hits with no way back;
- the two Cast relics (Hex Echo, Hunter's Lens) look inert: `RelicDef.active_for` needs the held weapon's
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
| Ascendancy | **Each evolved form is an ascendancy**: a small elite sub-tree (8-12 strong nodes); points from boss and dungeon feats, not shards |
| Respec | **Both**: refund a node for part of its cost in shards, or use a rare **respec item** for a full refund |
| Form traits | Each form has a **signature trait**, and on evolving you **pick 1 of 3 minor traits** |
| Spells | The form keeps its **elemental attack line**; **utility spells come from gear** (Sage boards, relics, drops) |
| Prime | At +3, +6 and +10, **choose 1 of 2 family-specific effects** |
| Trade-offs | **Both**: "glass" chips and perks with real downsides drop from Hard; an **early, lighter corruption** at the Forge (reroll / twist, no shatter); full corruption stays endgame (GDD 11) |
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

**Triggers** (fired by one `BuildEvents` bus on the player; names to settle in step B2):
on hit · on crit · on finisher · on charged blow · on parry · on guard (blow blocked) · on kill ·
on spell cast · on spell hit · on taking a hit · on disk use · on dodge (light weapons) · every Nth attack.

**Conditions:** enemy has status X · enemy is Elite+ / boss · you are above/below an HP or MP share ·
standing still · within / beyond N m · after a parry (window) · stacks of X on you.

**Effects:** apply status · +% damage (to this hit or for N s) · extra strike (wave, ring, echo, arc) ·
heal / ward / MP · buff yourself (Fortified, Hastened) · shove / pull · detonate a status.

### Statuses as currency
- **Every weapon family applies one status by default** at a low chance (Talons and Honed Axe Bleed already;
  e.g. Warhammer Weaken, Rapier Exposed on crit). (owner: one each at a low chance; which status per family is step B2's design).
- **Element infusion:** a weapon with an element applies its status: Fire → Burn, Water → Chill,
  Thunder → Shock, Dark → Poison, Ground → Weaken.
- **Reactions** (proposal; first set, settled in B2): Chill + Burn → **Shatter** (a burst, removes both);
  Shock + Bleed → **Arc Bleed** (the bleed jumps); Poison + Burn → **Blight Flare** (a small poison cloud);
  Weaken + Exposed → **Sunder** (a short break bonus). Each needs its own on-body cue (GDD 16: colour never
  the only signal).
- Statuses on the player keep working as now (GDD 03); reactions are player-side only at first.

## Pieces
### Chips
- **Stat chips go to %**: Power +X% weapon damage, Ward +X% DEF, Focus +X% spell power, Haste +X% attack and
  run speed, Resist (flat resistance stays, it is already a ratio), Keen (crit), Leech.
- **Trigger chips**: speak the shared language ("finishers apply Bleed", "on parry +20% damage for 4 s").
  Weapon chips lean offensive, armor chips defensive.
- **Glass chips** (Hard+): a big upside with a real downside ("+30% damage, +20% damage taken").
- **Fusion**: fixed recipes at the Shardkeeper (e.g. Keen + Element(Fire) → "crits apply Burn").
- **Fusing 3 copies to grade up** stays.

### Weapon perks
- **Mastery perks:** each family has 3-4 fixed perks unlocked at tech thresholds of its type (proposal: 150 / 400 /
  800 / 1300); you pick which one is active on each weapon: **one**, and an Epic or better drop rarely has a second slot (owner).
- **Rolled perk:** every *dropped* weapon rolls one perk from its family pool, like armor (`ArmorPerks`
  pattern). Shop weapons have none.

### Relics
- **Slot 1 (type-locked):** reshapes the weapon (waves, splits, rings, echoes). 3-4 per type, each a trade-off
  with the others, not a tier above them. `auto_relic` goes; each favourite weapon remembers its slot-1 relic.
- **Slot 2 (universal):** trigger relics any weapon can use (on parry, on kill, on spell…). Opens after the
  first Leviathan clear.
- Reward relics from goals stay rewards, re-pointed to the new slots. The two Cast relics become universal.

### Passive trees (per form) and ascendancy
- **One tree per form**: small stat nodes (a few % here and there) between notable nodes and a few
  build-defining **keystones**. Bought with **shards**; costs climb as the tree fills. Size and layout come from
  research (step B1: Path of Exile, Last Epoch, Grim Dawn and others).
- **Evolution** opens the new form's tree; every earlier form's tree **stays active and open**, so a late form
  stacks Base + Advanced + Apex (+ Mythic).
- **Ascendancy:** each evolved form (Advanced and up) has its own elite sub-tree of 8-12 strong nodes.
  Ascendancy points come from **boss and dungeon feats** (first clears, mode clears, Distorted clears), not shards.
- **Respec:** refund a node for about 70% (proposal) of its shard cost, or use a **respec item** (rare: goals, bosses) for a
  full refund of a whole tree.
- **Shardkeeper stat buying is retired**; saves get those shards back.

### Form traits
- Every form has **one signature trait** in the shared language (e.g. Pyrefang: crits extend Burn;
  Magmaul: stuns build Fortify).
- **On evolving, pick 1 of 3 minor traits** for that form. The choice is permanent, like the branch.

### Spells
- The form's elemental attack line stays (GDD 05).
- **Utility spells** (Guard Up, Quickstep, Root Snare, Purge and new ones) come from **Sage boards, relics and
  drops**. An item with a spell grants it while equipped; the 2 spell slots stay.

### Prime
- +3, +6 and +10 each offer **2 family-specific effects**; you choose one (proposal: switchable at the Forge for a fee).
  Every family's six options are distinct, written in the shared language.

### Crafting and targeting
- **Forge reroll:** reroll one perk or affix on an item (Sapstones or components); the rest locks.
- **Early corruption** (region 1 on): a lighter gamble, reroll or twist, **never shatter**. Full corruption
  (GDD 11) stays endgame.
- **Targeted rewards:** goal chests and a rotating vendor offer gear with a chosen perk family or status theme.

### Catch-up tech
Tech gain for any type below your highest is multiplied by ×1.5 (owner) until it reaches about half of your
best. Specialty ×2 stays. Tune in `Tuning`.

## Distorted dungeons (challenge system)
- At a device in the camp, **distort** a dungeon you have cleared: choose a mode (**Hard or higher**) and the
  game rolls **modifiers** that make the run harder and less predictable.
- **Modifiers** change enemies, hazards and layout events (examples to research: enemies leave hazards on
  death, hazards pulse faster, elites share auras, rooms shuffle their waves).
- **Curses on the player** (e.g. healing halved, a status on you that never clears, disks cost HP).
- **Super Elites are more common** and **can spawn in the boss room**.
- More modifiers and curses raise rewards: shards, the chance of the rare element material, ascendancy points.
- The boss drops an **Aether Core** of its element at a rare chance (the element trees' material).

## Element trees
- Five trees (Fire, Water, Thunder, Dark, Ground), each with powerful nodes with **striking effects**
  (spectacle is the point: they must look and sound like big moments; art README §7, skill `sfx`).
- **One primary** tree can be completed; **one secondary** only to its first tier.
- Nodes cost **many shards plus Aether Cores** of that element. Premium on purpose.
- They build on element infusion and the status reactions (e.g. a Fire keystone: Burn stacks and detonates).

## Old saves
Convert on load, never lose anything: flat chips and affixes map to their nearest new version; shards spent on
Shardkeeper stats are refunded; relics owned stay owned; new fields read with defaults (AGENTS.md).

## Open questions (for the steps that build them)
- **Shard economy:** shards now fund trees, respecs, rerolls, element trees and chip fusion. Step B15's
  economy pass sets income and prices so no sink starves the others.
- Tree sizes, node counts and the camp UI for a tree (research B1, UI GDD 16).
- Which status each family applies, and the reaction numbers (B2).
- Distorted modifier list and reward curve (research B1, design B13).
