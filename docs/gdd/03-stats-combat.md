# 03 · Stats, resistances & combat

## Stats
| Stat | Effect |
|---|---|
| **HP** | Health. You're knocked out at 0, revive in town, and lose 10% of carried shards. |
| **MP** | Spends on spells. Slowly regenerates out of combat (2%/s after 4 s without taking damage). |
| **STR** | Weapon damage. |
| **DEF** | Reduces physical damage taken. |
| **SPI** | Reduces spell and **unblockable** damage taken (boss telegraphs, elemental ground effects). |
| **WIS** | Spell power and healing power. |
| **SPD** | Move speed (small effect), attack speed (small effect) and **auto-block chance** against physical hits. |

## Resistances
Five elements: **Fire, Water, Thunder, Dark, Ground**, plus **Neutral** (no resistance applies). Each resistance is a number (it can be negative). The usual range is 0–600.

`elem_mult = 400 / (400 + max(res, -200))`
- res 0 → 1.00×, res 200 → 0.67×, res 400 → 0.50×, res −200 → 2.00×

Each creature form has a resistance profile. Armor and chips add to it.

## Formulas
**Physical hit (weapon):**
```
raw     = (weapon_atk + STR) × tech_mult × move_mult
tech_mult = 1 + tech_of_weapon_type / 2000         # 3000 tech → ×2.5
dmg     = raw × 100 / (100 + target_DEF) × elem_mult(weapon element) × variance(0.95–1.05)
```
**Spell hit:**
```
raw  = (spell_power + WIS) × (1 + cast_tech / 2000)
dmg  = raw × 100 / (100 + target_SPI) × elem_mult(spell element) × variance
```
**Critical:** 5% base chance, 1.5× damage. Chips and relics can raise both.

**Auto-block (physical, non-telegraphed hits only):**
```
block_chance = clamp( SPD_def / (SPD_def + 2 × SPD_att), 0.05, 0.50 )
blocked hit  = 20% damage, short block animation, no stagger
```
Enemies roll the same formula against your hits, so very slow builds see more of their attacks blocked.

## Combat feel
- Real-time. **There is no dodge roll and no stamina.** Positioning is the skill: step out of telegraphs, avoid being surrounded, and pick off the enemies at the edge of a pack.
- **Inputs:** move, attack (tap for a combo of 3–4 hits per weapon family), charge attack (hold), spell (with 2 spell slots and a quick-swap), use disk (quick slot), interact, lock-on (optional soft-target).
- **Hit-stop** on hits (40–80 ms by weapon weight), knockback on heavy hits, and enemy stagger thresholds.
- **Telegraphs:** enemy and boss special attacks show a ground decal (circle, cone, line, ring) before they land. Telegraphed attacks **cannot be auto-blocked**. You have to move.
- **Status effects:** Burn (DoT), Chill (−30% speed), Shock (brief stun on 3 stacks), Blind (−50% accuracy), Poison (DoT, stacks), Bind (rooted).

## Charge attacks
Hold attack for **0.6 s** and release to charge-attack: ×2.2 damage. Melee charge attacks get extra reach and a wider arc; with a gun, the charged shot pierces. You move at 60% speed while charging. Some relics trigger on charge attacks (Wind Seam, Quake Brand).

## Damage over time
| Status | Damage per second | Duration | Sources (slice) |
|---|---|---|---|
| Burn | 25% of the hit that applied it | 3 s | Ember Bolt (20%), Flare Burst (30%) |
| Bleed | 15% of the hit | 4 s | Honed Axe (25%) |
| Poison | 10% of the hit | 6 s | (later) |

Re-applying a status refreshes its duration and keeps the stronger damage. DoT ticks once per second.
