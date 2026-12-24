# ShardFall patch notes: armor that makes a build

Armor used to help you block, parry, burn, run, cast or stay alive. Nothing helped crits, Poison, reactions, guns or charged blows.
Now six new families do, and Scout Boards have five more perks to roll. The numbers were checked in test fights; nobody has played
these builds for long by hand yet, so your notes will move them.

## Six new armor families
They turn up after your **first Spire Leviathan clear**: in drops, the Armory, chests, Fault caches and at the Curio Trader. A new game starts
with the six families you know.

| Armor | Slot | At Alpha | Built in | For |
|---|---|---|---|---|
| **Storm Harness** | Core | +4 STR, +6 DEF, +10 SPI, +4 SPD, +60 Thunder resistance | Crit chance +4% (10% at Omega) | Crits |
| **Gloam Shroud** | Core | +25 HP, +6 DEF, +12 SPI, +60 Dark resistance | | Poison and Bleed |
| **Bloodrust Cage** | Core | +16 STR, +4 DEF, no resistance | | Low HP and charged blows |
| **Catalyst Board** | Board | +6 SPI, +4 WIS | Statuses you apply last 10% longer (16% at Omega) | Reactions |
| **Siege Board** | Board | +6 STR, +3 DEF | Charging 8% faster (18% at Omega) | Charged blows |
| **Longsight Board** | Board | +5 STR, +3 SPD | Move 20% faster while aiming a gun | Guns |

Each region drops two families three times as often as the rest: **Saltmere** Siege and Scout, **Gloamfen** Gloam Shroud and Catalyst,
**the Aetherworks** Storm Harness and Longsight, **the Skyreach** Bloodrust and Sage.

## New perks
| Armor | Perk | What it does |
|---|---|---|
| Storm Harness | Live Wire | Crits on Shocked enemies arc to 2 more for 40% |
| | Overcharge | Every 5th crit strikes again at full damage |
| | Static Skin | An enemy that hurts you is Shocked |
| Gloam Shroud | Festering | Your Poison and Bleed last 40% longer |
| | Contagion | A Poisoned enemy that dies passes it on to the nearest one within 6 m, even when the Poison killed it |
| | Harvest | A finisher deals all the Poison that is left at once |
| Bloodrust Cage | Red Line | Under 40% HP, weapons and spells hit 25% harder |
| | Blood Price | Each charged blow costs 5% of your HP, never your last point, and hits 35% harder |
| | Cornered | A kill under 40% HP gives you a ward worth 10% of your HP |
| Catalyst Board | Volatile | Your reactions' bursts reach 6 m instead of 4 |
| | Chain Lab | An enemy you made react can react again after 2 seconds instead of 3 |
| | Residue | After a reaction, your next blow within 4 seconds hits 40% harder |
| Siege Board | Braced | 25% less damage taken while you hold a charge |
| | Breaker | Charged blows hit bosses and mini-bosses 25% harder |
| | Aftershock | A kill with a charged blow readies the next one |
| Longsight Board | Steady Hand | A shot at an enemy with full health hits 40% harder |
| | Point Blank | Shots within 5 m push the enemy back 1 m (Elites half as far, bosses never) |
| | Spotter | A shot from beyond 8 m has a 15% chance to leave the enemy Exposed |
| Scout Board | Afterimage | +5% dodge; a dodge makes your next blow within 3 seconds a sure crit |
| | Tailwind | +10% dodge while Hastened |
| | Hit and Run | A finisher makes you Hastened for 2 seconds |
| | Momentum | After running for 2 seconds, your next blow hits 25% harder |
| | Skirmisher | 15% less damage taken while you move |

The three new cores can also roll **Insulated**.

## Items and menus
- Once you have cleared the Spire and opened Hard, the Armory asks whether you want **cores** or **boards** before it shows the list.
- The Compendium's armor page lists every family, its built-in bonus and which region drops it most.

## Fixed: charged blows
- "Charged blows ..." effects now work on **charged blows only**. Before, your first charged blow of a session switched them on for
  every blow after it. About 30 perks, relics and tree nodes are affected, most of them on heavy weapons and in Magmaul's tree, so a build that mixed
  charged and normal blows will feel weaker than it did.

## Fixed: guns and "every Nth attack"
Effects that count your attacks ignored guns. Now every shot you fire counts, hit or miss:
- **Quick Draw** (Handcannon): every 6th shot makes you Hastened for 3 seconds.
- **Overwatch** (Rifle): every 5th shot gives +25% damage for 3 seconds.
- **Winding Up** (Pyrefang's tree): every 4th attack makes your blows hit 20% harder for 1.2 seconds.
- **Apex Hunter** (Pyrefang's ascendancy): every 5th attack makes your blows hit 40% harder for 2 seconds.
