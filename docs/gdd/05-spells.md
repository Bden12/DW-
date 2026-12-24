# 05 · MP spells

Every form has a short spell list. You equip **2 spell slots**, and each has its own button (step 516): K and U, Triangle / Y and L1 / LB.

**Planned:** a staff and a wand ([PLAN-new-forms.md](../PLAN-new-forms.md) sections 9 to 12).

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
MP is a share of the form's own MP at your level (see Numbers).

| Spell | Effect | MP |
|---|---|---|
| Minor Mend | Heal (5 + WIS × 0.6 + 6% of max HP) × cast tech × Focus; 5 s cooldown (step 512: 21% of max HP at Lv 5, 12-17% later) | 35% |
| Guard Up | +25% DEF for 20 s | 25% |
| Quickstep | +20% SPD (run, swing and cast) for 20 s | 22% |
| Root Snare | Bind enemies in a small area (3 m) ahead for 2 s | 28% |
| Purge | Remove every negative status from you | 20% |
| Frost Breath (new) | Cone, 6 m: light water damage and a Chill stack (three stacks Numb, GDD 17/22) | 16% |
Each releases on the cast pose's contact frame with its own sound (`spell_guard`, `spell_quick`, `spell_snare`,
`spell_purge`, `spell_frost`) and a ring or flash.

## Numbers (step 512)
| Spell | Power | MP (share of the form's own) | Shape | Cast time |
|---|---|---|---|---|
| Ember Bolt | ×2.4 | 14% | Projectile, burn chance 20% | 0.4 s |
| Flare Burst | ×3.7 | 22% | Burst, 3.5 m, burn chance 30%, 1.2 s cooldown | 0.5 s |
| Inferno Pillar (Ashveil, step 539) | ×4.0 | 40% | Line, 9 m long and 1.3 m to a side: seven pillars rise one after the other; each enemy is hit once, always Burns; walls end it; 4 s cooldown | 0.65 s |
| Frost Breath (gear) | ×1.2 | 16% | Cone, 6 m, always a Chill stack | 0.5 s |

- **Damage** = (WIS + weapon ATK) × power × Cast tech × Focus, against SPI. So a spell grows with your weapon's grade as a swing does. A staff's ATK counts twice (`Tuning.SPELL_ATK_SHARE_CAST`), a wand's 1.2 times (`SPELL_ATK_SHARE_WAND`, step 543), and with either your spells get its crit chance and crit damage and set off what goes off on crits (step 528).
- **Charged spells** (the staff, step 528): a full hold lets your first spell go charged, or the other one if you press its button while holding. Damage ×1.8, a burst or cone reaches ×1.35, a bolt is twice as wide, for the usual MP and
  cooldown. It is a spell, never a charged blow. A spell that does no damage, is cooling down or costs more MP than you have can't be charged: the staff lets off its own blast instead.
- **Speed and crit:** SPD, haste, Quickstep and a light weapon quicken a cast as they quicken a swing. Crit chance from gear and chips counts (×1.5 damage); the weapon's own crit and
  on-crit effects only with Hunter's Flame.
- **MP cost** is a share of the MP your form has at your level, before gear and trees. A cast costs the same part of you all game, and MP on gear buys more casts.
- **MP back:** a weapon hit that lands pays 2.5% of the form's MP for each second since the last one that paid (1.5 s at most), so fast weapons, pellets and packs all earn the same.
  Effects your own spell sets off (Spark Well, Ebb and flow) return at most half of what the cast cost (`Tuning.SPELL_REFUND_CAP`).
- Numbers are in `Tuning` (`SPELL_*`, `MP_*`). Check them with `tools/power_table.gd -- spells`.

The other starters' lines (Spark Lance, Frost Shard, Shade Needle) get numbers when they are built.

## Release timing
A spell's effect (the bolt, the heal, the burst) is released on the **contact frame of the cast pose** (`CreatureModel.CONTACT['cast']`), not when the button is pressed, so the animation and the effect agree (Ember Bolt, Flare Burst and Minor Mend were fixed this way).

## Cast tech
Casting any spell trains **Cast tech**, using the same formula as weapon tech ([04](04-weapons-tech.md)) with 2× gain if the spell's element matches your form's element. Cast tech multiplies spell power (see [03](03-stats-combat.md)) and is used in evolution requirements.
