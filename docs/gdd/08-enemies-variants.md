# 08 · Enemies & variants

## Enemy design rules
- Each enemy type has a clear silhouette, one or two readable attacks and **one telegraphed special**.
- Enemies come in packs, mixing roles: **brute** (tanky, slow), **skirmisher** (fast, low HP), **ranged**, **caster** (spells, ground telegraphs), **support** (heals or buffs others).
- Enemy level comes from the zone's level band and the mode ([10](10-difficulty.md)).

## Variants
Any enemy type can spawn as a stronger rank. The roll happens per spawn.

| Rank | Chance (Normal) | Hard | Very Hard | Marker |
|---|---|---|---|---|
| Normal | remainder | | | none |
| **Rare** | 5% | 6% | 7% | Blue tint, small aura, **+15% size** |
| **Elite** | 1% | 1.5% | 2% | Gold tint, **+45% size**, name plate |
| **Super Elite** | 0.1% | 0.2% | 0.35% | Red-black aura, **+80% size**, unique name, sound sting on spawn |

Each rank up is **physically bigger**, so you can read the threat at a glance. Bigger bodies also reach further with melee and slam over a wider area.

Overload adds +0.1% to Elite and +0.02% to Super Elite odds per level, capped at Elite 6% and Super Elite 1.5%.

| Rank | HP | Damage | DEF/SPI | XP | Shards | Gold | Extra |
|---|---|---|---|---|---|---|---|
| Normal | ×1 | ×1 | ×1 | ×1 | ×1 | ×1 | n/a |
| Rare | ×2.5 | ×1.3 | ×1.2 | ×3 | ×3 | ×3 | +1 status on hit |
| Elite | ×6 | ×1.7 | ×1.4 | ×8 | ×8 | ×8 | 1 random **elite trait** |
| Super Elite | ×15 | ×2.2 | ×1.6 | ×25 | ×25 | ×25 | 2 elite traits, summons a few adds |

**Elite traits** (examples): *Volatile* (explodes on death; telegraphed), *Hasted*, *Shielded* (takes 50% damage until its shield breaks), *Vampiric*, *Frenzied* (enrages at 30% HP), *Warded* (+300 to all resistances).

## Slice enemy roster (placeholder names)
| Enemy | Role | Element | Special (telegraphed) |
|---|---|---|---|
| **Gristlehop** | Skirmisher | Neutral | Leaping slam (small circle) |
| **Mirebulb** | Caster | Water | Plants 3 burst bulbs (circles) |
| **Rustcarapace** | Brute | Ground | Rolling charge (line) |
| **Stormwing** | Ranged flyer | Thunder | Strafing bolt run (line) |
| **Hexlantern** | Support | Dark | Shields nearby allies (ring) |

**Mini-boss:** *Sluiceguard*, an armored gate-keeper. **Boss:** *The Spire Leviathan* (see [09](09-world-dungeons.md)).
