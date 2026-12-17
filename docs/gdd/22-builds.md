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
  You earn **up to 6 ascendancy points per form** from **boss and dungeon feats** (first boss clear, a Hard clear,
  Distorted clears, a feat goal), never shards, so you always leave some nodes untaken (owner, step 148).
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

**What this means for ShardFall's trees:**
- Every few nodes, one changes how you play; no node exists only to connect two others (ours are 35, not 2,000).
- Small nodes are **%**, written as a concrete effect ("+6% damage on finishers", not "+6 Finesse").
- Keystones are exclusive within a tree (owner), so no keystone may be best for every build. Each one is
  tested against the others with the bot (B15).
- The tree must fit one pad screen: a radial layout, start in the middle, keystones on the outer ring.
- Old trees stay active, so later trees' small nodes must not just repeat earlier ones' stats: otherwise
  power stacks with no new choices.

## Open questions (for the steps that build them)
- **Shard economy:** shards now fund trees, respecs, rerolls, element trees and chip fusion. Step B15's
  economy pass sets income and prices so no sink starves the others.
- The camp UI for a tree on pad and mouse (B6, GDD 16), and the node contents per form (B7).
- Which status each family applies, and the reaction numbers (B2).
- Distorted modifier list and reward curve (research B1, design B13).
