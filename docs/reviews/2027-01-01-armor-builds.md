# Armor cores and boards as a build system (1 January 2027)

All six reviewers looked at this separately (`systems-designer`, `combat-director`, `ui-designer`, `new-player-advocate`, `art-director`,
`harsh-critic`); this session measured first, checked their evidence and merged the answers. Nothing in the game was changed.
**The owner said yes to all three decisions on 1 January 2027; the plan is `docs/PLAN-armor-links.md`, and where the two differ the plan wins.** Labels: **Fought** (real fights in a test), **Sum** (the game's own formulas), **Read** (in the code), **Estimate**.

## The short version
Armor matters a lot for staying alive and very little for what your build *is*.
- Take all of it off and you lose 41-63% of the blows you can survive, and 0-1% of your damage (Sum).
- No core and board do more together than apart. Nothing in the code links them (Read, Fought).
- The biggest damage choice in the armor slots isn't armor: six shop-bought Power chips give **+40% damage on any core** (Fought).
- The menus hide the part that is about builds, and four boards show a giant "0 HP".

Critic's score: **4/10** (stats that matter 4, core + board 3, links with other gear 5, the chase 4, perk design 6, role against weapon and trees 5, endgame 3).

**Recommended direction: the core makes it, the board spends it.** Systems, combat and art each came up with this on their own.

## How much armor matters today
| Hard start, Pyrefang | Damage | Blows survived | Source |
|---|---|---|---|
| No armor | -0% | -55% | Sum |
| Best core swap (Bloodrust for Bark) | +16% | -25% | Fought |
| Best board swap (Scout for Bulwark) | +11% | -15% | Fought |
| Six Beta Power chips in any core + board (5,400 gold) | **+40%** | -13% | Fought |
| Cinder (Stoke) + Scout | +52% | -33% | Fought |
| Cinder (Stoke) + Scout with six Power chips | **+112%** | -42% | Fought |
| Bloodrust + Siege with six Power chips, plain swings | +70% | -44% | Fought |
| One average Gamma affix: STR / crit / DEF / HP | +2.7% / +1.7% / 0 / 0 | 0 / 0 / +3% / +6% | Sum |

On Nightmare the chips give the same +40% for -21% of the blows survived, and Stoke with chips +104%. The plain kit has two of its six armor slots empty, so part of the gain is filling them. One enemy that never dies or hits back, no parries; rows wander 5%.
Kills, spreads and arcs are not in it. Levels from Hard up are estimates.

## What to keep
- The toughness trade: every damage core costs 21-25% of the blows you survive.
- **Ebb + Overflow** (a parry heals; past full HP it becomes a ward) and **Blood Price + Breaker** (pay HP, hit the boss harder): the two real pairings that exist.
- Tide Mail's parry perks: you do something well and it pays at once.
- Grades set the size of numbers, builds decide what happens (GDD 22). Perk numbers that don't grow with grade are mostly shares, so they are fine.

## Findings, worst first
**1. Power chips drown every armor choice.** (critic; Fought) Only trigger and element chips care what they sit in, so the same six chips are right for every weapon
build. GDD 22's decision was "weapon and armor take different lists". Our own balance tables never had Power chips in armor.

**2. The start of a combo and its payoff fight for the same slot.** (systems, critic; Read) One piece has one perk, so Kindle (burns) can't be worn with Flashpoint
(hits burning harder), Static Skin with Live Wire, Blood Price with Red Line, or Hit and Run with Tailwind. Gloam Shroud has three Poison perks and makes no Poison.

**3. Stoke fits every build.** (systems; Fought) It is +25% on top of everything, and has nothing to do with fire. With chips it is the top row by 40 points.
The systems designer would make it need Burning enemies. That cancels itself once Cinder's finishers Burn, so this session suggests a finisher spends it instead.

**4. The menus say the wrong thing.** (UI, new player, critic; Read, Seen)
- The card's headline is DEF, or else HP: Scout, Sage, Catalyst and Longsight read **"0 HP"**. Scout is the second armor piece the game gives you.
- Comparing armor leaves out crit, speed, resistances, built-in bonuses, perks and spells. Swapping Live Wire for Overcharge shows no change at all.
- Of 55 perk texts, one gives a percentage. You pay Sapstones to choose between "hits harder" and "hits harder".

**5. Most perks don't change how you fight, and some pay for playing badly.** (combat; Read, Sum) 18 of 61 change what you do, 30 are background numbers, 7 pay for playing badly (being hit, nearly dead, or standing still).
Red Line needs under 40% HP, while one red special takes 28-60% on Hard. Guns have no finisher, so Kindle, Harvest and Hit and Run never fire with one, and nothing says so.
Raising your guard wipes a charge, so the charge build and the parry cancel each other.

**6. Affix rolls are noise.** (systems, critic; Sum) A perfect STR roll against a poor one is about 1.5 points of damage. No core gives WIS, so casters have no damage core.

**7. You can't see a build working.** (art; Read) Of 55 perks, 17 have a clear payoff, 20 a weak cue, 18 none. Stoke holds +25% with nothing on screen once full. Overcharge repeats a crit
at full strength and draws it small, because the repeat is marked "not a crit".

**8. Dud rolls.** (all) Insulated (lasers only) is 1 in 4 rolls on three cores. Ascended armor has 4 generic defensive powers against the weapons' 11.

## The direction: the core makes it, the board spends it
Every family gets one fixed **signature**, on shop pieces too. The rolled perk stays on top as the twist.
Signatures mostly reuse effects the game has, and lean on the reactions: since step 597 every pair of statuses reacts.

| Core | Makes | | Board | Spends |
|---|---|---|---|---|
| Bark Plate | a guarded blow adds 6% HP to a ward, a parry 12%, up to 18% | | Bulwark | a finisher or charged blow spends your ward and hits 50% harder |
| Tide Mail | a parry pulls enemies in and Chills them | | Catalyst | a reaction makes your next blow +40% |
| Cinder Coat | finishers (and charged shots) Burn | | Scout | when **your core's signature** fires: Hastened 2 s; +8% crit while Hastened |
| Storm Harness | every 5th hit Shocks | | Longsight | shots at an enemy carrying **your core's** status hit 15% harder |
| Gloam Shroud | every 5th hit Poisons | | Sage | a spell hit makes your next blow +30% |
| Bloodrust Cage | charged blows cost 5% HP, hit 15% harder and Bleed | | Siege | guard and parry keep your charge; charged blows +25% on bosses |

The idea and most of the table are the systems designer's. This session changed six entries so more pairs meet, and those are **untested**: Bark (a parry pays double, because it must beat
holding block; the ward stacks to a cap, which `gain_barrier` doesn't do by default), Cinder (charged shots, since guns have no finisher), Bloodrust (Bleed), Scout (no core made Hastened), Longsight (no core made
Exposed), Siege (combat's kept charge). Scout and Longsight answer to your **core**, not to "any status": every weapon family already applies one, so "any status" would be on for everybody.

**Stats that matter: key stats (the idea is settled, the size is not).** Each signature has a key stat (Bark DEF, Tide SPI, Cinder STR, Storm SPD, Gloam HP, Bloodrust HP; Bulwark DEF, Scout SPD,
Sage WIS, Catalyst SPI, Siege DEF, Longsight SPD), and that stat on your armor makes the signature stronger. Same affixes, same saves, and SPD gets a job again.
- **Target:** one on-build affix moves its own build 5-10%, and other builds about 0.
- **The systems designer's rate misses it:** 4% stronger per 1% of the stat takes the Wall build from 111% to 118% with *four* DEF rolls, under 2 points each. Try about 12% per 1%, still capped at double, from lower starting signatures.
- **Some signatures have nothing to scale yet** (Siege keeping a charge, Tide's pull, "every 5th hit"). Each needs a number first: how long, how strong, how often.
- The two-pair prototype should settle this. If it can't reach the target, use the critic's build lines instead (affixes such as "parry window" or "crit damage", 35% of rolls).

**What pays for it, so nobody just gets stronger** (old → new; all to be measured)
| Lever | Old | New |
|---|---|---|
| Power, Keen, Haste, Focus chips in armor that doesn't lean that way | full | half (Ward stays full everywhere). Narrows the problem, doesn't end it: Bloodrust + Siege still takes six at full strength. **Stricter option:** no Power or Keen chips in armor at all, which is what "different lists" said |
| Stoke | +5% a blow, held at +25% until you are hit | same build-up, but **your finisher spends it** (a gun: every fifth shot) |
| Catalyst's longer statuses | 10-16% | removed |
| Burn and Poison from a signature | - | a third of normal strength |
| Deep Roots, Ember Trail | in the pools | no longer roll; owned pieces keep them |
| Alpha stats | Cinder STR 10, Bloodrust STR 16, Siege STR 6, Longsight STR 5, Bark DEF 26, Bulwark HP 40 | 5, 8, 3, 2, 22, 32 |
| Scout's haste, Storm's built-in crit | 5-12%, 4-10% | halved |
| Blood Price | +35% | +15%, as Bloodrust's signature |
| Tide Mail | SPI 24, WIS 0 | SPI 18, WIS 8 (the caster's core) |

### Four builds, before and after
"Today" is measured without Power chips. "After" is the systems designer's **sum for that reviewer's own table**, not for the edited one above, and nobody has fought or played it.
| Build | Today (measured) | After (systems designer's sum) |
|---|---|---|
| **Wall** (Bark + Bulwark, Warhammer): guard and parry to fill the ward, spend it in one blow | 100%. Safe, no way to win with it | about 111%, 118% with DEF rolls, 6% less life |
| **Storm** (Storm + Scout): Shock, speed up, crits arc on | 118%; needs a Shock chip from elsewhere | about 117%, and it works alone, so the chip slot is free |
| **Executioner** (Bloodrust + Siege): pay blood, hold through the blow, release | 152-158% charged on a boss, with Blood Price *or* Red Line | about 143-158% with both |
| **Fire** (Cinder + Scout): light them, then stoke | 152% for everyone | the sum no longer applies: see finding 3 and the Stoke rule; aim for about 125% |

### What could go wrong
- **The ward build becomes safe and strong.** Prototype Bark + Bulwark first, alone.
- **Everything links to everything**, so links mean nothing. Bark and Bloodrust have few partners and the four status cores have many: even this out on paper before building twelve.
- **Damage armor you own gets weaker.** The patch notes must say so.
- **Save trap (checked):** `ArmorPerks.valid` tests the live pool on load (`save_service.gd:617`), so a perk moved out of a pool would vanish from owned pieces. It needs a "no longer rolls, still works" list first.

## Build order
| Step | What | Size |
|---|---|---|
| 1. Honest cards | the family's own headline number, comparison from your real totals with perk, crit, speed and resistances, numbers in all 55 perk texts, "does nothing with a Rifle". No balance change | M |
| 2. Chips and Stoke | the chip rule, a finisher spends Stoke; re-measure with Power chips in armor | M |
| 3. Prototype | two pairs only: Bark + Bulwark and Bloodrust + Siege. **Stop: the owner plays them** | M |
| 4. All twelve | signatures, key stats, stat cuts, the save list, Insulated off the new cores, low-HP and get-hit perks reworked | L |
| 5. See it | a LINKS block on the card ("works with what you wear"), a "loaded" icon on the HUD, a stamp when the board pays out | M + M |
| 6. Later | the first two-set choice before the Spire (teaches pairs), a second family perk from Ascension instead of a generic power | M each |

**If the signatures are too much:** do steps 1 and 2, then only move the perks so setup and payoff sit in different slots (Kindle ↔ Hit and Run, Festering ↔ Volatile, Static Skin to Siege). About a third of the work,
and real pairs, but affix rolls stay dull.

## For the owner to decide
1. **The direction:** core makes, board spends? Recommended: yes, as a two-pair prototype first.
2. **Power chips in armor:** half strength in pieces not made for damage (recommended), or not allowed in armor at all? Your damage drops either way if you use them now.
3. **Stoke spent by your finisher instead of held at +25%?** Recommended: yes.

Only steps 1-3 need a yes now. The twelve-family build waits until the two pairs have been played.

## Where the reviewers disagreed, and how it was settled
- **Combat's pips** (the core fills three pips, the board decides one big release): the strongest change to how fights *feel*, but a new meter on top of wards, statuses and charges. Kept in reserve if the prototype doesn't change how you fight.
- **Build lines** (critic: 35% of affixes become "parry window", "crit damage" ..): key stats need no new affix kind or save rule, so they go first. Build lines are the fallback if key stats miss the 5-10% target.
- **Perk-strength affix** (systems' small fix): same: key stats first.
- **Ward chips at half too** (critic): not taken. It would make damage builds frailer right after the game got harder.
- **Stoke after the chip rule** (critic) or now (systems): together. Fought here, Stoke stays far ahead with chips in.
- **Ten armor perk names are used elsewhere for other effects** (Last Stand is the worst): rename with step 1.

## Checked afterwards, by the session that asked
- **Confirmed:** the chip numbers (fought at Hard and Nightmare, not only worked out), the "0 HP" rule, what the comparison skips, the perk texts, the shared slots, the guard wiping a charge, guns without finishers,
  Overcharge's small number, the save trap, red specials at 28-60% of HP on Hard.
- **Corrected:** the "Stoke + Slipstream 152%" row in GDD 22 is not a combo. Slipstream needs kills and nothing dies in that test: it is Stoke x Cinder x Scout.
- **Not checked:** anything by playing. Guns, casters and the kill and parry perks are judged from code and sums. The owner has not reported playing the six newer families.
