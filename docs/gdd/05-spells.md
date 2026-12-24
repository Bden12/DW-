# 05 · MP spells

Every form has a short spell list. You equip **2 spell slots** and swap between them with a button.

**Planned:** spell damage that grows with your weapon, MP costs that grow with your level, a button for each spell, and a staff and a wand ([PLAN-new-forms.md](../PLAN-new-forms.md) sections 9 to 12).

## Spell lines
Each starter has an **elemental attack line** that grows with evolution, plus **utility spells** that come from **gear** (armor and relics grant them while worn; see Utility spells below and GDD 22).

| Line | Base form | Advanced | Apex | Mythic |
|---|---|---|---|---|
| Fire (Cindrel) | Ember Bolt | Flare Burst | Inferno Pillar | Sunfall |
| Thunder (Voltail) | Spark Lance | Arc Chain | Storm Rail | Skybreaker |
| Water (Brinehorn) | Frost Shard | Tide Spike | Glacier Lance | Abyssal Surge |
| Dark (Duskmote) | Shade Needle | Hollow Orb | Night Bloom | Eclipse |

Each step up hits harder, costs more MP and changes shape (single target → area → line → screen-wide).

### Utility spells
The form keeps its elemental attack line; utility spells **come from gear** (step 155, builds plan row B8; GDD 22):
armor can carry a granted spell (Sage Boards 50% of drops, other families 8-12%, never in shops), granted while the
piece is worn. Relics can grant one too (`SpellGrants.RELIC`, filled by the universal relics of row B5).
Choose the 2 slots in the bag's **Spells** page from the form's spells plus granted ones; taking the item off drops
its spell from the slot back to a form spell, and the pick returns with the item. Numbers in `Tuning` (`SPELL_*`).
| Spell | Effect | MP |
|---|---|---|
| Minor Mend | Heal (20 + WIS × 0.6) × cast tech × Focus; 5 s cooldown (step 259: about a third of max HP at Lv 1, so cast tech and Focus make it big) | 25 |
| Guard Up | +25% DEF for 20 s | 20 |
| Quickstep | +20% SPD (run and swing) for 20 s | 18 |
| Root Snare | Bind enemies in a small area (3 m) ahead for 2 s | 24 |
| Purge | Remove every negative status from you | 16 |
| Frost Breath (new) | Cone, 6 m: light water damage and a Chill stack (three stacks Numb, GDD 17/22) | 20 |
Each releases on the cast pose's contact frame with its own sound (`spell_guard`, `spell_quick`, `spell_snare`,
`spell_purge`, `spell_frost`) and a ring or flash.

## Numbers (base form attack spells)
| Spell | Power | MP | Shape | Cast time |
|---|---|---|---|---|
| Ember Bolt | 40 | 12 | Projectile, burn chance 20% | 0.4 s |
| Spark Lance | 34 | 10 | Fast projectile, shock stack | 0.3 s |
| Frost Shard | 38 | 12 | 3-shard spread, chill chance 25% | 0.5 s |
| Shade Needle | 36 | 11 | Homing projectile, blind chance 15% | 0.4 s |

## Release timing
A spell's effect (the bolt, the heal, the burst) is released on the **contact frame of the cast pose** (`CreatureModel.CONTACT['cast']`), not when the button is pressed, so the animation and the effect agree (Ember Bolt, Flare Burst and Minor Mend were fixed this way).

## Cast tech
Casting any spell trains **Cast tech**, using the same formula as weapon tech ([04](04-weapons-tech.md)) with 2× gain if the spell's element matches your form's element. Cast tech multiplies spell power (see [03](03-stats-combat.md)) and is used in evolution requirements.
