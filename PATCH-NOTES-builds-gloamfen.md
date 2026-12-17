# ShardFall patch notes: The Builds Update and Gloamfen (Dec 16–17, 2026)

This covers everything since the Playtest 1 notes (`PATCH-NOTES-playtest-1.md`; a recap is at the end).
- **Part 1** is what's **in the game now**.
- **Part 2** is the **builds overhaul** still being built: passive skill trees, ascendancy, weapon perks, Prime choices, Distorted dungeons and element trees. Its decisions are settled; the numbers marked *(proposal)* may change.

---

# Part 1: In the game now

## Why the builds overhaul
Power used to come almost entirely from weapon grade and tech, while everything you *chose* was a small flat number, so every character ended up alike.

The new rule is that **grade sets the size of the numbers and your build decides what happens.** Build pieces now give **% bonuses and triggered effects** instead of flat stats, so they keep scaling as your gear improves. They also speak **one shared language** of triggers and statuses, so pieces combine.

## The shared language: triggers, statuses and reactions
- **Triggers** that gear, relics and (soon) tree nodes react to: on hit, crit, finisher, charged blow, parry, guard, kill, spell cast, spell hit, taking a hit, disk use, dodge, and every Nth attack.
- **Every weapon family now applies a status** at a low chance:

  | Status | Families |
  |---|---|
  | Bleed | Longblade 8%, Spear 8%, Flail 8%, Talons 15%, Honed Axe 25%, Scattergun 5% per pellet |
  | Poison | Twinblades 6%, Lobber 8% |
  | Weaken | Greatblade 8%, Double-Head Axe 8%, Launcher 8%, Gauntlets 8%, Warhammer 10% |
  | Exposed | Thin Axe 8%, Mace 8%, Handcannon 8%, Breakers 8%, Rifle 25% on crit, Rapier 35% on crit |
  | Shock | Lance 6% |
  | Burn | Burner 30% |

- **Element infusion:** an elemental weapon applies its element's status on 20% of hits. Fire → Burn, Water → Chill, Thunder → Shock, Dark → Poison and Ground → Weaken.
- **How reactions work:** the first status on an enemy sits as an aura (one icon). Landing the matching second status uses up both and sets off a **reaction**:

  | Reaction | Pair | Effect |
  |---|---|---|
  | **Shatter** | Chill + Burn | A big ice-and-steam hit; half of it splashes to enemies within 2.5 m |
  | **Conduct** | Shock + Chill | Arcs through every Chilled enemy within 6 m and Numbs them |
  | **Blight Flare** | Poison + Burn | A 3 m burst that Burns and Poisons everything in it, never you |
  | **Sunder** | Weaken + Exposed | +30% damage taken for 4 s and a 1.2 s stagger |
  | **Arc Bleed** | Shock + Bleed | The bleed jumps to 2 nearby enemies |

- **Reaction limits:**
  - **Cooldown:** an enemy that just reacted can't react again for about 3 s.
  - **No chains:** statuses made by a reaction can't set off another.
  - **Bosses and mini-bosses** take the damage but not the stagger or Numb; it fills their break gauge instead.
- **Looks and sounds:** each reaction has its own shape (ice spikes, zigzag bolts, a swelling cloud, a slammed X, curved slashes) and its own sound, never colour alone.
- **Compendium:** a new page explains statuses and reactions.

## Chips (reworked)
- **Stat chips give %:**

  | Chip | Alpha | Beta | Gamma |
  |---|---|---|---|
  | Power (weapon damage) | +4% | +8% | +12% |
  | Ward (DEF) | +5% | +10% | +16% |
  | Focus (spell power and healing) | +5% | +10% | +16% |
  | Haste (attack and run speed) | +2% | +4% | +6% |

  All Haste chips together stop at +20%. Resist, Keen (crit) and Leech work as before.
- **Trigger chips** (new; 25% of chip drops). Weapons take only weapon chips, armor only armor chips, and stat chips go in either:
  - **Weapon:**
    - **Rend:** finishers Bleed.
    - **Mark:** crits Expose.
    - **Crush:** charged blows Weaken.
    - **Bloodrush:** kills Hasten you.
    - **Riposte:** a parry gives +20/30/40% damage for 4 s.
    - **Static:** every 5th/4th/3rd hit Shocks.
  - **Armor:**
    - **Brace:** being hit Fortifies you.
    - **Bulwark:** a blocked blow heals you.
    - **Salvage:** kills heal you.
    - **Aegis:** being hit gives you a ward.
    - **Last Stand:** being hit below 35% HP heals you.
    - **Aether Tap:** using a disk restores MP.
- **Chip fusion** (Shardkeeper > Fuse chips): two different chips plus shards (400 / 1,500 / 4,000) make a fusion-only trigger chip:
  - **Keen + an Element chip:** crits apply that element's status (5 chips: Burn, Chill, Shock, Poison, Weaken).
  - **Power + Keen = Executioner:** a crit gives extra damage for 3 s.
  - **Leech + Ward = Lifeguard:** being hit heals you.

  Fusing 3 copies to grade a chip up still works, and the chip keeps its trigger.
- **Gear affixes:** stat affixes now roll "+x% of that stat" instead of a flat number. Resistance and crit affixes are unchanged.
- **Old saves convert automatically:** chips keep their family and grade, and flat affixes turn into their nearest % version. Nothing is lost.

## Relics (reworked)
- **You choose your relics.** Auto-relic and relic tiers are gone. Every relic of a type is a trade-off, not an upgrade.
- **Slot 1 (type-locked):** relics that reshape your weapon. Each weapon remembers the one you gave it.

  | Type | Relics |
  |---|---|
  | Slash | Echo Edge · Wind Seam · *Reaper's Fang* |
  | Blunt | Quake Brand · Drumroll · *Undertow Maul* |
  | Shot | Split Chamber · Deadeye · *Ricochet Rig* |
  | Pierce | Gale Tip · *Stormneedle* · *Bare Hands Brand* |
  | Crush | Fault Stone · Gravestone · *Sinkhole Seal* |
  | Blast | Cluster Cap · Short Fuse · *Bounce Core* |
  | Force | Twin Pulse · Static Charge · *Arc Lattice* |

  Italic relics are challenge rewards.
- **Slot 2 (universal):** opens after your first Spire Leviathan kill and works with any weapon:
  - **Parry Ember:** a parry gives +25% damage for 5 s.
  - **Bloodtithe:** a kill heals 4% of max HP.
  - **Warding Knot:** being hit has a 20% chance to give a ward of 6% max HP.
  - **Disk Surge:** using a disk Hastens you for 5 s.
  - **Charge Siphon:** a charged blow restores 5% MP.
  - **Hex Echo** (reward): a spell hit rings once more at 60%.
  - **Hunter's Lens** (reward): hits on enemies under 25% HP strike again at +50%.
- **Fixed:** Hex Echo and Hunter's Lens used to do nothing; they now work on spells.
- **Menus:** the menu and HUD show both slots. Locked relics show what unlocks them.

## Spells from gear
- **Your form keeps its elemental attack spells.** Utility spells now come from gear:
  - **Guard Up:** +25% DEF for 20 s.
  - **Quickstep:** +20% speed for 20 s.
  - **Root Snare:** binds enemies in a 3 m area for 2 s.
  - **Purge:** clears every negative status from you.
  - **Frost Breath** (new): a 6 m cone of water damage that Chills.
- **How you get them:** armor can carry a spell, granted while you wear it, and Sage Boards roll one. A new Spells picker lets you choose. If you take the item off, that slot goes back to a spell your form knows. Shops never sell spell armor.

## Armor
- **Archetypes:** each core is a trade-off, not a straight upgrade.
  - **Bark** takes about 15–25% less from blows than Tide.
  - **Tide** takes about as much less from specials.
  - **Each family's affixes lean its way:** half of a family's stat affixes roll one of its own stats, and half of its resistance affixes roll its own element. The Scout Board always gives haste.
- **Armor perks:** every armor piece that **drops** rolls one perk. Shop armor has none. Perks show in the item name and the Compendium.

  | Family | Perks |
  |---|---|
  | Bark Plate | Rooted · Thornbark · Last Stand · Bulwark Stance · Deep Roots · Groundbreaker |
  | Tide Mail | Ebb · Undertow · Tidewall · Still Water · Riptide · Cleansing Flow |
  | Cinder Coat | Kindle · Flashpoint · Overheat · Firebrand · Stoke · Ember Trail |
  | Sage Board | Arcane Echo · Leyline · Quickcast · Mana Shield · Spellweave · Wellspring |
  | Bulwark Board | Second Wind · Bloodwell · Lifebloom · Overflow · Heartguard · Endurance |
  | Scout Board | Slipstream |

  Dropped armor from old saves rolls a perk once when the save loads.

## Weapons and tech
- **Catch-up tech:** a weapon type below half of your best type's tech earns ×1.5 tech per hit until it reaches half. Switching weapons no longer means starting over.
- **Grades look different:** each grade adds trim, finish and a tier part. **Omega** weapons glow with aether haze and drifting motes that trail your swings.
- **Launcher:**
  - **Bigger blast:** a 3.4 m burst with a fireball, and more damage (atk 1.8).
  - **Shrapnel:** an enemy it kills has a 40% chance to burst, hitting enemies within 5 m for 0.6× the shot. Shrapnel kills don't chain.

## New region: Gloamfen
- **Unlock:** Gloamfen opens in the Realm Portal once you clear the Drowned Spire. Until then it shows as LOCKED and says why.
- **The field:** a swamp around the Stilthome hub (Scout Wren and a cleansing shrine).
  - **Bloom Idols:** three of them, each behind a jump course of lily pads, roots and caps. Lighting all three raises the causeway to the dungeon.
  - **Dangers:** a Leechling nest, toxic pools, spore traps, grasping roots and 8 field events.
  - **Look:** murky water, fog and low mist, glowcaps and stilt huts.
- **Blight Siege:** a 4-lane defence with a flooding lane, a burrow column and leech latches. The boss is the **Blightheart**, which has a Leech Tether and 1.5× the Rotbloom heart's HP. Winning opens the dungeon.
- **Blightroot Hollow (dungeon):**
  - **Layout:** a central Ring, three vat stages worked by valves, rot bulbs and vine walls, bloom plates, and a Rot Key door. It also has the Rot Shaft and a combination crossing room.
  - **Extras:** 3 shrines and secrets, including the Swarm and Rot trials and a Hard-only Elite room.
  - **Puzzles you solve stay solved for the run**, and the stairs ask before you take them.
- **New hazards:** toxic pools (half speed and Poison), grasping roots (Bind) and spore hiss, each warning 0.8 s before it hurts.

## Dungeon events
Dungeons roll **4 of 6 events** a run:
- **Hatching clutch:** smash 3 egg clusters within 20 s or they hatch.
- **Rot bloom:** hold a ring for 25 s through spore pulses.
- **Cocooned delver:** clear a Rootstalker pack, then cut the cocoon open.
- **Rot tide:** a flood rises; climb the crates.
- **Stump circle:** one stump holds a cache, one an ambush, one nothing.
- **Mycel hermit:** a trader selling Cure disks and Dark chips at half price.

Rewards scale by mode.

## New enemies
- **Gloomtoad:** a brute that leaps onto a red shadow and belly-flops into a toxic pool. It also has a tongue lash.
- **Leechling:** a small swarmer that hops on and **latches** to your back, up to 3 at once. Guard to stop it.
- **Rootstalker:** travels underground as a root ridge, then snares you where you stand.
- **Egg clusters:** smash them before they hatch Leechlings.
- **Evolved kinds:**
  - **Sporewing:** dives that drop spore bombs.
  - **Hollowstump:** a poison spit and a root lane.
  - **Bogmarshal:** a spore field, and a Burrow order that sends its squad underground to surface in a ring around you.
- **Elites** are a little more common, and **Super Elites** about four times as common.

## New bosses
- **Thornwarden (mini-boss):**
  - **Bark front:** its front 140° takes half damage.
  - **Attacks:** thorn lines and a binding root ring.
  - **Uproot:** a charge that always ends stuck in the mud for 2.5 s, open from every side for +50% damage.
- **Gloam Matriarch (boss):**
  - **Leap:** she croaks over a red shadow, leaps and belly-flops (unblockable). She then sinks for 3 s and takes ×1.5 damage, ×2 to her break gauge.
  - **Tongue lash:** the root pillars cut it short. A miss lodges it for 2 s.
  - **Venom sac:** worth 12% of her HP. Bursting it stops the poison rain.
  - **Phase 2 at 65% HP:** the mere rises, spores bloom and poison rain falls.
  - **Phase 3** is in progress (see Part 2).

---

# Part 2: The builds overhaul, still being built

## Passive skill trees *(in progress)*
- **One tree per form, about 35 nodes:**
  - **About 20 small % nodes** in short clusters, each saying a concrete effect, like "+6% damage on finishers".
  - **About 10 notables** that change how you play (trigger and status effects).
  - **3–4 keystones** on the outer ring. **You can own only one keystone per tree**, so the choice is the trade-off.
- **Bought with shards:** costs climb as the tree fills. A form's tree is sized so you can take about 20–25 nodes before you outgrow the form.
- **Paths and rings:** you buy nodes next to ones you own, starting from the middle. The keystone ring also needs a total spend in that tree.
- **Trees stack across forms:** evolving opens the new form's tree, and **earlier trees stay active**, so a late form stacks Base, Advanced, Apex and Mythic.
- **Respec:**
  - **Refund one node** for about 70% of its cost *(proposal)*.
  - **Respec item:** a rare one from goals and bosses gives a full refund of a whole tree.
- **Shardkeeper stat buying is retired:** saves get every shard spent there back.
- **Layout:** a radial tree that fits one screen on pad and mouse.

## Ascendancy and form traits *(planned)*
- **Ascendancy:** every evolved form (Advanced and up) gets an elite sub-tree of about 10 strong nodes.
  - **Points:** up to 6 per form, from boss and dungeon feats (first boss clear, Hard clears, Distorted clears, feat goals), never shards.
  - **You can't take everything,** so every character ends up different.
- **Form traits:**
  - **Signature trait:** each form has one, such as Pyrefang's "crits extend Burn" or Magmaul's "stuns build Fortify".
  - **Minor trait:** on evolving, you **pick 1 of 3** for that form. The choice is permanent.
- **First trees:** Cindrel, Pyrefang and Magmaul, with ascendancy for Pyrefang and Magmaul.

## Weapon perks *(in progress)*
- **Mastery perks:** each family has 3–4 fixed perks that unlock as that type's tech rises (*proposal:* 150 / 400 / 800 / 1,300).
  - **One active per weapon:** you pick which one.
  - **Second slot:** an Epic or better drop rarely has one.
- **Rolled perks:** every dropped weapon rolls one perk from its family's pool, like armor. Shop weapons have none.

## Prime choices *(in progress)*
- **Two options per tier:** at +3, +6 and +10 you **choose between 2 family-specific effects**, so every family has six distinct Prime options.
- **Switching:** you can change your pick at the Forge for a fee *(proposal)*.
- **Existing Primes** keep their current effect as one of the options.

## Targeting and trade-offs *(planned)*
- **Forge reroll:** reroll one perk or affix on an item with Sapstones or components. The rest stays locked.
- **Targeted rewards:** goal chests and a rotating vendor offer gear with a chosen perk or status theme.
- **Glass chips and perks** (Hard and up): a big upside with a real downside, such as +30% damage and +20% damage taken.
- **Early corruption** at the Forge: a lighter gamble that rerolls or twists an item but **never shatters it**. Full corruption stays endgame.

## Distorted dungeons *(in progress)*
- **Setup:** a camp device lets you **distort** a dungeon you've cleared, on **Hard or higher**.
- **Rolled and shown:** it rolls modifiers and player curses and shows them with a **distortion value** before you enter. You can reroll once for a few shards. Harder rolls pay more.
- **Modifier families:** each roll has at most one modifier per family.

  | Family | Examples |
  |---|---|
  | Enemy empowerment | Hastened or Fortified packs, elemental affinities, Volatile deaths, shielded packs |
  | Spawns | Elite and Super Elite odds doubled, an Elite leads every ambush, a roaming Rampager |
  | Hazard twists | faster or spreading hazards, a second dungeon's hazards mixed in. **Warnings are never shortened** |
  | Layout | reshuffled waves, an extra sealed ambush, darkness with a lantern radius |
  | Boss twists | starts in its phase 2 arena, borrows a move from another phase, brings an Elite guard |
  | Curses (on you, fixed for the run) | healing −25%, disks cost 5% HP, guard lets 45% through, MP regen halved |

- **Rules:**
  - **Never a build-killer:** no reflect, no "can't leech", no "spells cost double".
  - **Every modifier is visible** in the room.
- **Rewards:**
  - **More Elites and Super Elites**, and Super Elites can appear in the boss room.
  - **Aether Cores:** bosses drop them at a rare chance; higher distortion raises it.
  - **More shards and ascendancy feats.**

## Element trees *(planned)*
- **Five premium trees:** Fire, Water, Thunder, Dark and Ground, with big, showy effects built on infusion and reactions. For example, a Fire keystone where Burn stacks and detonates.
- **Limits:** **one primary tree can be completed**, and **one secondary** only to its first tier.
- **Cost:** nodes cost many shards **plus Aether Cores** of that element.

## Also coming
- **Gloam Matriarch phase 3:** Rot Tide, tide valves, root lines, a double leap, brood, rewards, goals and records.
- **Economy and balance pass:** shard income tuned against every new sink (trees, respecs, rerolls, fusion, element trees), plus a build-variety check.

---

# Recap: Playtest 1 (Dec 15)
Full notes are in `PATCH-NOTES-playtest-1.md`.
- **New features:**
  - **Compendium:** a full in-game reference.
  - **Nightmare mode** (×2.8 HP and damage), and Very Hard unlocks after a Hard Leviathan clear.
  - **Gun aim mode.**
  - **Weapon favourites** with quick swap.
  - **10 challenge relics.**
  - **Colorblind mode.**
  - **Camera recenter.**
- **Combat:**
  - **Lance:** skewers along the thrust line.
  - **Wind Seam and Gale Tip:** bigger waves.
  - **Finishers:** bigger effects.
  - **Weapon speed** by weight.
  - **Light weapons:** a 15% passive dodge chance.
  - **Burner:** toned down.
- **Menus:**
  - **Selling:** sell prices ×1.5, and you can lock items.
  - **Dismantling:** from the bag anywhere, with a disk chance.
  - **Sorting** and **fast scrolling.**
  - **Shop:** compare arrows and buying several at once.
  - **Disks:** carry up to 10 of each.
  - **Bag size:** grows with each mode unlocked.
- **HUD:** enemy nameplates, an overhead HP bar, bigger damage numbers, a compass, a Gate Disk return portal and pad-specific button prompts.
- **Performance:** every scene now averages over 60 fps. For example, the dungeon went from 53 to 104 fps.
