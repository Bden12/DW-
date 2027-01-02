# Armor links: many good core and board pairs

The owner approved the direction of `docs/reviews/2027-01-01-armor-builds.md` on 1 January 2027 ("yes to all three, start with fixing the cards"), and added the rule that now leads this plan:
> "We need a comprehensive setup where multiple combinations can exist so players aren't forced into the same combos. I want build choices to matter and the stat rolls on each board to feel impactful."

## 1. Rules every row is held to
1. **The core makes something, the board decides what you do with it.** A board answers to "your core's signature", never to one named core, so any pair works.
2. **No forced pair.** Every core has at least three boards that suit it, and every board at least three cores. Nothing in the text says "wear these two".
3. **No best pair.** All 36 pairs are fought in three tests: a boss, a pack, and a gun or spell. Within each test the best pair is at most 10% above the third best, and no pair leads in
   more than one. A pair that breaks this is turned down before it ships; the others are not raised to meet it.
4. **Rolls matter.** One affix in the piece's key stat moves its own build 5-10%, and another build about 0. That goes for boards as much as cores: a board's key stat makes *its* half stronger.
5. **Power is traded, not added.** The review's "what pays for it" table stays. Old saves load; no new material; no extra loot.

These are design targets for the pairs, never for how often the player falls (AGENTS.md, standing decisions).

## 2. The signatures (proposal, to be tested by hand)
| Core | Makes | Key stat | | Board | What you do with it | Key stat |
|---|---|---|---|---|---|---|
| Bark Plate | a ward, from guarding; twice that from a parry | DEF | | Bulwark | **Turn it into safety, then a blow.** The signature also adds to a ward; a finisher or charged blow spends the ward to hit harder | DEF |
| Tide Mail | a parry pulls enemies in and Chills them | SPI | | Scout | **Turn it into speed.** The signature makes you Hastened; crits while Hastened | SPD |
| Cinder Coat | finishers and charged shots Burn | STR | | Siege | **Turn it into one big blow.** The signature fills part of your next charge; guard and parry keep a charge | STR |
| Storm Harness | every few hits Shock | SPD | | Catalyst | **Turn it into reactions.** A reaction makes your next blow much harder | SPI |
| Gloam Shroud | every few hits Poison | HP | | Sage | **Turn it into spells.** A spell hit can set the signature off; the signature makes your next spell harder | WIS |
| Bloodrust Cage | charged blows cost HP, hit harder and Bleed | HP | | Longsight | **Turn it into shots.** Shots hit enemies carrying your core's mark harder | SPD |

Changed from the review: every board now answers to any core (Bulwark makes its own small ward, Siege charges from any signature, Sage lets a caster set off any core). Siege's key stat is STR, not DEF, so the six boards use five different stats.

## 3. The 36 pairs
◎ suits it · ○ works · – weak on purpose. Every column has at least three ◎, and so has every row but one.

| | Bulwark | Scout | Siege | Catalyst | Sage | Longsight |
|---|---|---|---|---|---|---|
| **Bark** | ◎ wall, then a wall-breaker | ○ guard, dart out | ◎ hold a charge behind the guard | – | ◎ the caster who can't be stopped | – |
| **Tide** | ◎ parry, ward, strike | ◎ pull in, cut through | ○ parry, release into the crowd | ◎ Chill feeds reactions | ◎ parry, then a big spell | ○ |
| **Cinder** | ○ | ◎ finisher, fire, run | ◎ a burning charged blow | ◎ fire reactions | ○ | ◎ burning charged shots |
| **Storm** | ○ | ◎ quick hits, Shock, crits | ○ | ◎ Shock reactions | ◎ shock caster | ◎ rapid fire |
| **Gloam** | ◎ outlast them | ◎ hit, run, let it tick | ○ | ◎ Poison reactions | ○ | ◎ poison from range |
| **Bloodrust** | ◎ pay blood, get a ward | – | ◎ the executioner | ○ Bleed reactions | ○ | ○ charged shots |

Bloodrust has only two ◎. Before row AL4 it needs a third; charged shots with Longsight is the likely one.

## 4. Rows
| Row | What | Status |
|---|---|---|
| AL1 | Honest cards: each family's own headline, comparison from your real totals with perks and spells, numbers in every perk text, "does nothing with your Rifle" | step 718 |
| AL2 | Power, Keen, Haste and Focus chips at half in armor not made for them; your finisher or charged blow (a gun: every fifth shot) spends Stoke. Measured below | step 723 |
| AL3 | **Prototype, two cores with two boards = four pairs:** Bark and Bloodrust with Bulwark and Siege, with key stats. Two by two, so the choice itself can be judged and not only the combo. **Stop: the owner plays all four** | |
| AL4 | The other eight families; the stat cuts; the "no longer rolls, still works" save list first (`ArmorPerks.valid`); all 36 pairs measured against rule 3 | after the owner's word |
| AL5 | Seeing it: a LINKS block on the card, a "loaded" icon on the HUD, a stamp when the board pays out | |
| AL6 | Later: a first choice between two sets before the Spire; a second family perk from Ascension | |

## 5. Measured
AL2, step 723, Hard start, three 30 s fights a row against one enemy that never dies or hits back (Bark + Bulwark without Power chips = 100%; rows wander 5%):

| Build | Before | After |
|---|---|---|
| Any plain core and board, six Beta Power chips (Bark + Bulwark) | 140% | **120%** |
| Cinder + Scout / with the chips | 122% / 170% | 122% / **158%** |
| Cinder: Stoke + Scout / with the chips | 152% / 212% | **140%** / **182%** |
| Bloodrust: Blood Price + Siege: Breaker / with the chips | 122% / 170% | the same: both pieces are made for Power |
| Stoke + Scout, Rifle | not measured | 128% |
| Stoke + Scout, Magmaul on charged blows only | not measured | 128% |

Still open for AL4 (Power chips in Bloodrust + Siege: answered below): Cinder + Scout with Stoke, still the best plain row; its stat cut comes with AL4.
`tools/power_table.gd -- armor chips=power` now fills the sockets, which the balance tables never did.

### AL3, step 724
Same kit and fights as above, final numbers, % of Bark + Bulwark in the same test. **Nobody has played these.** "Parry" and "guard": a scripted blow every 3 s is parried or guarded, every third one gets through twice as hard; "lost" = HP lost a minute.
Charged blows are judged on Magmaul's axe: charging a Longblade deals about half of its plain swings.

| Pair, no affixes | Plain swings | Charged, a boss | the same + six Power chips | Charged, parry | lost, swings with parry |
|---|---|---|---|---|---|
| Bark + Bulwark | 100 | 100 | 100 | 98 | 88% |
| Bark + Siege | 102 (was 106) | 104 (108) | 104 (118) | 96 | 44% |
| Bloodrust + Bulwark | 106 (116) | 131 (114) | 143 (126) | 115 | 113% |
| Bloodrust + Siege | 108 (122) | **138** (122) | **152** (146) | **126** | 128% |

- **Rule 3, charged blows:** Bloodrust with Siege 145, Bulwark 138, Scout 136, Longsight 132, Sage and Catalyst 126, so the best is 7% above the third; with six Power chips 159 / 151 / 150, 6%. Flarelock's charged shots: Siege 142, Bulwark and Scout 134, 6%
  (before: 129 / 124 / 121). Plain swings, all 36: Cinder + Scout 119, Storm + Longsight 117, Storm + Scout 116. Not fought: a pack, and spells.
- **Watch:** Bloodrust + Siege leads on charged blows *and* on charged shots, and with three key rolls on each piece it is 175 against 158 for Bloodrust + Bulwark (11%). Fair only while no other core has a signature: AL4 must measure it against a charged Cinder.
- **What the cuts to rule 3 cost:** the first version (fill 35%, blow 20%, Bloodrust STR 8, Siege 3) had Bloodrust + Siege at 168. Blood Price + Breaker, the old best stack, stays level without chips (168, was 169) and falls with Power chips (184, was 202).
- **Rule 4, one key affix in its own build:** Bloodrust HP +5%; Siege STR +5.5% with Bloodrust, +2 to 4% with Bark; Bulwark DEF +6% with Bloodrust, +8% with Bark when it parries. Bark's DEF adds no damage: with Siege it takes the HP lost in a parry fight from 44% to 17% a minute.
  **Missed:** on plain swings a Bulwark roll is worth 2-3% at most, and a Siege roll about 2% to any build, because STR is also plain damage.
- **Guarding:** Bark + Siege keeps its HP best of the four when it guards (80% lost against 103% for Bark + Bulwark, which spends its ward on blows). Bulwark's reward is the blow, so this is the pair to judge by hand.
- To repeat: `tools/power_table.gd -- armor pairs` (skill `balance-pass`).
