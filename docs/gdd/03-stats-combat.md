# 03 · Stats, resistances & combat

## Stats
| Stat | Effect |
|---|---|
| **HP** | Health. You're knocked out at 0, revive in town, and lose 10% of carried shards. |
| **MP** | Spends on spells. Regenerates 2%/s after 4 s without taking damage, and every weapon hit that lands gives some back (about 2.5% of the form's own MP per second of hitting, the same for fast and slow weapons). |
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
raw  = (WIS + share × weapon_atk) × spell_power × (1 + cast_tech / 2000) × (1 + Focus)      # share 1; a casting weapon 4
dmg  = raw × 100 / (100 + target_SPI) × elem_mult(spell element) × variance
```
**Critical:** each weapon family has its own crit chance and multiplier (3–18%, ×1.4–×2.2; [04 Crits and stuns](04-weapons-tech.md#crits-and-stuns)). Affixes and Keen chips add to the chance, Prime +6 adds +0.4 to the multiplier (step 727). Impact weapons can also **stun**.

**Auto-block (physical, non-telegraphed hits only):**
```
block_chance = clamp( SPD_def / (SPD_def + 2 × SPD_att), 0.05, 0.50 )
blocked hit  = 20% damage, short block animation, no stagger
```
Enemies roll the same formula against your hits, so very slow builds see more of their attacks blocked.

## Guard and parry (step 23)
As in the original, a **block button** throws up a big shield around you.

- **Guard (hold block):** a blue bubble shield pops up. You stand your ground (you can still turn) and can't attack or cast while it's up. Every **blow and shot** that hits it is blocked: **30% damage** (70% off), a clank, the shield jolts, no flinch. **Telegraphed specials go through the guard** (circles, lines, cones): step out of them, or parry.
- **Parry (raise the guard just as a hit lands):** a fresh press opens a **0.28 s parry window** (`Tuning.PARRY_WINDOW`). Any enemy hit that lands in it, telegraphed specials included, is **negated completely**, with a white flash, a ringing clang, sparks, a short hitstop and a shake. Then:
  - the attacker is **stunned for 1.6 s** if it's within 4 m (it's knocked back off balance, sways, has stars over its head and drops whatever it was about to do, even mid-roll or mid-dive), so you can punish it;
  - if it's further away (a shot, a bulb, a dive from range) or a **boss**, it takes a **small counter** instead: 0.6 × your STR, unblockable.
- **A parry pays off (step 563, playtest: "it feels better just to hold down the block button"):** a window that catches something readies the next press at once. One press is one parry, however many blows its window catches (each attacker still reels or takes its counter; perks, relics and tree nodes fire once).
- **The chain:** parries no more than 3 s apart count up ("Parry x2"), with the clang rising in pitch and the shield's flash growing. The **third is a counterburst**: regular enemies within 5 m stagger for 1.0 s and are left **Exposed**, then the chain starts again. It does no damage to them and sets off no reaction: it opens the crowd for your own blows. Bosses and mini-bosses are never staggered or Exposed: they take the small counter and their break gauge shakes. Sleeping enemies stay asleep. A hit that takes HP ends the chain; one your held guard takes, or a burning tick, doesn't.
- **"Parry now":** while a **red circle** covers you, its last 0.45 s (`AttackTelegraph.CUE_TIME`; 0.25 before step 651, too short to answer) closes a white, red-edged ring on your feet, with a tick (circles landing together tick once): press as you hear it. Four arrowheads come in for the last 0.28 s, when a press catches the blow. It never shows on a hazard (`AttackTelegraph.parryable`: a circle no guard answers sets `parry_cue` false or the meta `no_parry`, and one a non-enemy scene node waits on is skipped by itself). Lines and cones can be parried but show no ring. The Sluiceguard and the Ordeals' guardians (step 651) call each plain blow 0.40 s before it lands instead, held ones too: a chime and "◆ PARRY ◆" over the head (`Enemy.show_parry_call`). **Slow, heavy hitters** (step 660, owner; `Enemy.is_heavy_hitter`: a regular brute with one wind-up of 0.60 s or more, so Rustcarapace, Brinecrab Sentinel, Gloomtoad, Bulwark, Voltoad, Comet Toad, Starshell Sentinel) show a small white "◆" over the head and a soft tick at the same 0.40 s, only if the blow would reach you. Other plain blows show nothing: in a crowd it would be noise.
- **No mashing:** after a window that catches nothing, the next opens at most 0.6 s after it did. A window opens only on a fresh press (holding the guard through a swing doesn't count). A swing's last 0.12 s can be cut short by the guard.
- **Guard after a heavy blow (step 709):** once a heavy blow has **landed** (hit or miss), the guard can come up at once, and a fresh press parries. Heavy is a heavy weapon's every blow (`WeaponDef.weight()` 2: Greatblade, Lance, Double-Head and Honed Axe, Warhammer, Mace, Breakers) and any melee weapon's finisher or charged blow (`PlayerController.can_guard`). You still commit to the blow itself. What is left of the swing keeps
  holding back your **next** blow, so a tap of the guard is no faster way to attack; quakes and echoes still come. Plain blows of lighter weapons, and guns, keep the 0.12 s rule. Seconds from starting the blow until you can guard, before and after: Warhammer finisher 0.82 to 0.47, charged 0.97 to 0.32; Double-Head Axe finisher 0.58 to 0.32; Greatblade charged 0.68 to 0.23; Longblade finisher 0.33 to 0.20.
- **Floor hazards ignore the shield** (they aren't attacks).
- Numbers are in `Tuning` (`GUARD_*`, `PARRY_*`; the chain and the cue are `PARRY_CHAIN_*`, `PARRY_BURST_*`, `PARRY_CUE_*`).
- A first-time tip (the later cards) says it once, after the first pack, and the Compendium's Guard and parry page explains it.

![Guard](../screenshots/s23-guard.png)
![Parry](../screenshots/s23-parry.png)

## Hitboxes (step 32)
- **Every body is hit where its model is.** A blow, shot or blast reaches a body's **hit radius**: its collision capsule's radius × its size (variants are bigger), or a per-kind `hit` where the model is wider than the capsule (the Rustcarapace's shell 0.8 m, the Stormwing's wings 0.7 m, the Sluiceguard 1.33 m; the Spire Leviathan's long snout 1.6 m). Before step 32 everything was hit at 0.5 m × size, so broad bodies (the Sluiceguard, the Rustcarapace) had to be hit from about 0.45 m closer than small ones. Now a 1.9 m weapon lands with 1.4–1.5 m between the bodies, whatever the enemy.
- **Player forms:** Cindrel and Pyrefang 0.5 m, Magmaul 0.85 m (broad shoulders and arms).
- **Enemy blows** reach to your body (their reach + your hit radius), and a **telegraph** catches you once your body overlaps it by more than 0.2 m (0.3 m past its edge for a 0.5 m body, as before).
- **Shots** hit within their drawn size plus a grace (player shots +0.35 m of aim help, enemy shots +0.1 m; it was a flat 0.7 m, so enemy bolts could hit you while visibly passing 0.6 m to the side). **Shots stop at walls, cliffs, groves, gates and props**, and fly over water, chasms and bridge rails.
- `tools/hitbox_audit.gd` measures every form and every enemy at every size against its model (`test_step28` runs it too).

## Combat feel
- Real-time. **There is no dodge roll and no stamina.** Positioning is the skill: step out of telegraphs, avoid being surrounded, and pick off the enemies at the edge of a pack. Hold **block** to raise a shield, and time it to **parry** (below). The one exception is the Rapier's passive dodge ([04](04-weapons-tech.md)): a chance on being hit, never an input.
- **Inputs:** move, attack (tap for a combo of 3–4 hits per weapon family), charge attack (hold), spell (with 2 spell slots and a quick-swap), use disk (quick slot), interact, lock-on (optional soft-target).
- **Hit-stop** on hits (18–54 ms by weapon weight, after `Tuning.HITSTOP_SCALE`; longer on finishers, charged blows and kills, 160 ms at most). One clock for weapons and status combos: the pause that ends last wins (step 613). Knockback on heavy hits is planned ([PLAN-weapon-impact.md](../PLAN-weapon-impact.md) A4); today only the Handcannon pushes.
- **A hit bites** (step 618 on Longblade, Warhammer and Spear; every melee family since step 627, by weight; `BlowFeel`, table below). After the pause the blade drags through (0.09 s at a fifth of its speed), the hammer stops dead for 0.10 s and bounces 22 degrees back, the spear sticks for 0.12 s; a finisher or charged blow 1.3 times that. The pose catches up inside the follow-through: a hit is never longer than a miss, and the next press clears it. The body that is hit is knocked back 0.10 / 0.18 / 0.28 m by weapon weight and springs home in a quarter of a second, half as far while it winds up or strikes or when it blocks, 0.03 m for a boss. Drawing only: nobody is moved, and no tell, timer or damage changes. A charged blow stops as long in all as its family's finisher (step 627).
- **Telegraphs:** enemy and boss special attacks show a ground decal (circle, cone, line, ring) before they land. Telegraphed attacks **cannot be auto-blocked**. You have to move. Overlapping telegraphs show one fill (no stacking into a solid patch), each keeps its own rim, and the rim flashes brighter for the last 0.25 s ([21](21-polish.md) R2).
- **Status effects** (step 33, [17 A](17-phase-2.md#a-status-and-field-foundation)): Burn and Poison (DoT), Chill (−30% move, 3 stacks → Numb), Numb (−30% attack speed), Shock (3 stacks → a 0.5 s jolt), Weaken (−20% dealt), Exposed (+20% taken), Bind (rooted), Blind (planned). Enemies can be Rallied, Fortified or Hastened, and Sundered (+30% taken, only from your Sunder reaction, step 234). All numbers live in `Tuning.STATUSES`. **Reactions (step 150, [22](22-builds.md)):** the player's statuses on an enemy can combine: Chill+Burn Shatter, Shock+Chill Conduct, Poison+Burn Blight Flare, Weaken+Exposed Sunder, Shock+Bleed Arc Bleed, Shock+Burn Overload; each leaves a status behind (step 234: Shatter Exposed, Overload Weaken, Sunder Sundered) (aura + consume, about 3 s per enemy, bosses take damage but no control). Every weapon family applies one default status at a low chance, and an Element chip makes hits apply that element's status (`Tuning.FAMILY_STATUS`, `ELEMENT_STATUS`, `REACTIONS`).

### Weapon impact, milliseconds per family (step 627)
Hit pause (real time, the whole game) + how long the swing's pose is held (the attacker only), at the family's own speed. Finishers and charged blows give the pause from Alpha to Omega;
a kill makes it 1.6 times longer; 160 ms at most. "Bounce" is how far the arms kick back on a plain hit (1.3 times that on a big one). Numbers: `WeaponDef.hitstop`, `BlowFeel.BITE`.

| Family | Weight | Hit | Finisher | Charged | Bounce |
|---|---|---|---|---|---|
| Twinblades | light | 18 + 25 | 38–59 + 33 | 38–59 + 33 | – |
| Talons | light | 18 + 20 | 38–59 + 26 | 38–59 + 26 | – |
| Rapier | light | 18 + 35 | 38–59 + 46 | 38–59 + 46 | 3° |
| Gauntlets | light | 24 + 30 | 50–79 + 39 | 50–79 + 39 | 6° |
| Longblade | medium | 30 + 90 | 63–99 + 117 | 79–115 + 101 | – |
| Thin Axe | medium | 30 + 70 | 63–99 + 91 | 63–99 + 91 | – |
| Spear | medium | 30 + 120 | 63–99 + 156 | 90–126 + 129 | 6° |
| Flail | medium | 36 + 70 | 76–119 + 91 | 76–119 + 91 | 13° |
| Staff | medium | 36 + 80 | 76–119 + 104 | 76–119 + 104 | 9° |
| Greatblade | heavy | 48 + 105 | 101–158 + 137 | 101–158 + 137 | – |
| Double-Head Axe | heavy | 42 + 100 | 88–139 + 130 | 88–139 + 130 | – |
| Honed Axe | heavy | 42 + 100 | 88–139 + 130 | 88–139 + 130 | 3° |
| Lance | heavy | 48 + 105 | 101–158 + 137 | 101–158 + 137 | 6° |
| Mace | heavy | 42 + 80 | 88–139 + 104 | 88–139 + 104 | 17° |
| Breakers | heavy | 48 + 80 | 101–158 + 104 | 101–158 + 104 | 14° |
| Warhammer | heavy | 54 + 100 | 113–160 + 130 | 113–160 + 130 | 22° |

The Longblade's and Spear's charged swings are too short to hold as long as their finishers, so their pause makes up the difference (`BlowFeel.lost`). The Wand throws its blows and guns fire theirs: neither bites.

## Archetype SPD (step 91)
Every weapon family carries a built-in speed bonus for its weight (`Tuning.ARCHETYPE_SPD`): **Light +10%** (Twinblades, Rapier, Thin Axe, Gauntlets, Talons, Handcannon), **Medium +5%** (Longblade, Spear, Honed Axe, Mace, Flail, Rifle, Scattergun, Burner, Breakers), **Heavy +0%** (Greatblade, Lance, Double-Head Axe, Warhammer, Launcher, Lobber). It speeds **attack rate** (swings, shots, wind-ups and charge time, through `PlayerController.attack_speed()`) by the full bonus, and **run speed** by half of it (`ARCHETYPE_MOVE_SHARE`). It is not added to the SPD stat, so it does not change auto-block. Light weapons also dodge 15% of hits (Rapier: its own 20% + 4% per grade). Shown on the weapon's stat line ("Archetype: Light, +10% SPD").

## Player feel (step 66)
Polish only: **no dodge, no dash, no stamina** (positioning stays the skill). Every number is in `Tuning` under "Player feel".
- **Smooth at any refresh rate.** Each Combatant's model hangs on a `DrawnFrame` (`Combatant.drawn()`): it keeps the last two 60 Hz physics poses and draws between them by `Engine.get_physics_interpolation_fraction()`. Everything else animated on a body (health plate, status effects, guard shield, stun stars) hangs there too (step 389). The camera follows the smoothed position (`Combatant.visual_position()`). Teleports call `snap_visual()`; a move over `VISUAL_SNAP_DIST` in one step snaps by itself. Godot's native 3D interpolation can't do this: it expects a node to move only in physics ticks, so one also posed every rendered frame smears, and with it off the node steps along at 60 Hz against the camera. So the world has it off by default (`TestArena._ready`), and only what a physics tick moves turns it on (`Combatant`, `Projectile`, `Pickup`, `JumpPlatform`). `INTERP_AUDIT=1` on a bot run lists anything on the wrong side of that. Camera and animation smoothing use `1 - exp(-k * delta)` (`MoveFeel.smooth`), so 30, 60, 144 and 240 Hz feel the same.
- **Walking** speeds up at `MOVE_ACCEL` (55 m/s²), stops at `MOVE_DECEL` (70) and turns hard (an input more than `TURN_ANGLE_DEG` = 120° off your motion) at `TURN_ACCEL` (110): about 0.11 s to full speed and a stop within about 0.4 m. The swing slow-down easing and shoves are kept.
- **Facing** turns at `FACE_TURN_SPEED` (20) while walking and whips round at `FACE_REVERSE_TURN_SPEED` (45, about five frames) on a reversal past `FACE_REVERSE_SNAP_DEG` (150°); a one-frame snap read as a pop (step 278). An attack snaps to the stick or WASD direction on press (the mouse already did).
- **Gun aim mode (Step 90, replaces W7's all-weapon strafe).** Melee, casting and charges keep the old slow-downs (`SWING_MOVE_MULT` 0.6, `WINDUP_MOVE_MULT` 0.75). Holding the rebindable **Aim** action with a gun (the Shot and Blast families: Handcannon, Rifle, Scattergun, Launcher, Lobber, Burner) turns on aim mode; melee weapons ignore it. Defaults: **L2** on the pad (guard is Circle/B only), **right mouse** or Ctrl on the keyboard. Right mouse is shared with guard: with a gun it aims, with any other weapon it guards; guns still guard with Shift. While held you face the aim and strafe at `AIM_STRAFE_SPEED` (0.55), eased by `MOVE_EASE`; the legs step sideways and backwards with planted feet (`CreatureModel` projects the gait onto the travel direction relative to facing). **Pad:** the right stick turns the aim (`AIM_TURN_SPEED`, scaled by Options > Aim speed) instead of orbiting the camera, and for a lobbed or burst round up/down moves the landing point (`AIM_DIST_SPEED`, 3 m to the weapon's reach); the camera eases round behind the aim (`CameraRig.AIM_FOLLOW`) and leans `AIM_LEAD` toward it so the reticle stays in view. **Mouse:** the cursor is the aim, and its distance the landing point. Shots fly along the aim; only a light assist remains (`AIM_ASSIST_DEG`, 6°, vs 25° off aim mode). **Reticle** (`AimReticle`, screen space, aether blue, never red): straight guns show a crosshair on the first body or wall the line meets within range, which closes into a ring with four ticks over an enemy; Lobber and Launcher show a ground ring at the blast radius, with ticks pointing in and an inner ring when an enemy is in the blast. Hidden when not aiming. Tests: `tests/unit/test_gun_aim.gd`.
- **Input buffer.** An attack pressed in the last `ATTACK_BUFFER` (0.18 s) of a swing, cast lock or jolt fires on the first legal frame (combo finishers included); a jump pressed `JUMP_BUFFER` (0.12 s) before landing still jumps. Coyote time and the air bonus are unchanged.
- **Fluid ground and air (step 278).** The player's ground snap is `FLOOR_SNAP` (0.35 m) with constant speed on slopes, so walking down slopes and small drops never flickers into the air pose or loses coyote time. On landing the jump's air pace (`JUMP_AIR_MULT`) eases back to a run at `LAND_CARRY_EASE` (2/s) instead of braking on the touchdown frame. `CreatureModel` enters its air pose only on real vertical speed but stays in it until the floor is touched, so the apex hang no longer reads as a landing (no mid-air settle kick).
- **Finisher size (W5).** A combo finisher's effect, hit area, shake and hitstop are `FINISH_SCALE_BASE` (1.4) × (1 + `FINISH_SCALE_PER_GRADE` 0.10 per grade above Alpha), capped at `FINISH_SCALE_MAX` 2.2 so it never hides an enemy telegraph. Gun finishers are unchanged.
- **Jump arc.** Letting go early multiplies upward speed by `JUMP_CUT` (0.5); gravity is `APEX_GRAVITY_MULT` (0.55) while |vy| < `APEX_SPEED` (1.5) and `FALL_GRAVITY_MULT` (1.6) when falling.
- **Nobody rides a creature (step 683).** Only a moving platform (`JumpPlatform`) carries whoever stands on it; a body on another creature's back takes none of its speed (`Combatant.CARRIER_LAYER`). A new moving floor needs that layer to carry anyone.
- **Landing.** A fall faster than `LAND_MIN_SPEED` puffs dust (`GroundFx.dust`) and plays the surface's soft step; faster than `LAND_DIP_SPEED` also dips the camera (`CameraRig.dip`, scaled by the Screen shake option, so Off = none).
- **Camera.** Follow rate `CAMERA_FOLLOW` (9) and an eased look-ahead of `CAMERA_LOOKAHEAD` (1.2 m) in the move direction; framing, shake and push-in are unchanged. **Recenter (Step 102).** The rebindable `camera_recenter` action (R3 on the pad, Tab on keys) swings the view behind the facing in about 0.25 s on a tap (`CameraRig.recenter`); held, or with Options > Camera follow set to Auto-behind, the view trails the run direction (`FOLLOW_TURN`). The right stick always wins, and both skip while a stick aim steers the camera. R3 is chip removal in menus only. Test: `tests/unit/test_camera_recenter.gd`.
- **Favourite weapons and swap (Step 114, C2).** Mark up to four owned weapons on the weapons page (**F** / pad **L3**; the row shows `FAV 1-4`). The rebindable `weapon_swap` action (**Z** / pad **D-pad left**; the number keys stay disk slots) draws the next filled favourite (`WeaponFavourites.next`, empty slots skipped). Blocked mid-swing, mid-cast, guarding or jolted; the draw holds the swing for `WEAPON_DRAW_TIME` (0.3 s) and plays a whoosh; `auto_relic` runs as for any equip. HUD: a four-cell numbered strip under the relic line, the weapon in hand outlined. Saved as `fav_weapons` (bag indices); a save without it starts with the equipped weapon in slot 1 (`fav_seeded`). Test: `tests/unit/test_weapon_favourites.gd`.
- **Pad.** `MoveFeel.stick`: a radial deadzone (`PAD_DEADZONE`) then a response curve (`PAD_CURVE`), applied in `PlayerInput.move_vector`.
- Tests: `tests/unit/test_movement_feel.gd`.

## Charge attacks
Hold attack for **0.6 s** and release to charge-attack: ×2.2 damage. Melee charge attacks get extra reach and a wider arc; with a gun, the charged shot hits harder (the Rifle's pierces, as all its rounds do; the Handcannon's pushes further; step 163). You move at 75% speed while charging (`WINDUP_MOVE_MULT`). Some relics trigger on charge attacks (Wind Seam, Quake Brand).

## Damage over time
| Status | Damage per second | Duration | Sources (slice) |
|---|---|---|---|
| Burn | 25% of the hit that applied it | 3 s | Ember Bolt (20%), Flare Burst (30%) |
| Bleed | 15% of the hit | 4 s | Honed Axe (25%) |
| Poison | 10% of the hit **per stack** (up to 3, each stack its own timer) | 6 s | spore trap, enemy fields |

Re-applying a status refreshes its duration and keeps the stronger damage. DoT ticks once per second.
The matching resistance cuts the duration as well as the damage (Fire → Burn, Water → Chill/Numb,
Thunder → Shock, Dark → Poison; × 0.35–1.5). DoT ticks ignore Weaken, Exposed and Fortified;
every other hit is multiplied by the target's taken and the attacker's dealt modifiers.

## Tools: the Starhook (step 299, plan row R4-02)
One **Tool** action (key **V** / pad **L3**; it was H until step 386, which also opened the Controls list) uses the selected tool; **tool_next** (key **T** / pad **D-pad right**, moved off
spell swap, which keeps LB) cycles the owned ones. Tools are `ToolItem`s kept in `PlayerProgress.tools_owned` / `tool_selected`
(saves read both with a default: none). The Sunlens (step 303, R4-03) is the second entry on the same action.
- **Starhook:** zips to a `StarAnchor` within `HOOK_RANGE` (14 m), inside a 65 deg cone, in line of sight. A smoothed arc
  (0.35-0.6 s by distance, driven by velocity so walls stop it; never a teleport), then a hang of `HOOK_HANG` (0.6 s) in which
  pressing Tool again chains to the next anchor; otherwise you fall (no double jump, no hard landing).
- **Feel (step 386):** what a press would take is marked (`HookFx`: arcs round a star, chevrons round a thing you can pull, an arrow
  on the screen's edge when it is out of view, always with the Tool's key), from the same `PlayerController.hook_target` the press
  asks. With a pad the hook looks where the stick points. The view leans toward the mark (`HOOK_LOOK_*`). A press in the last
  `HOOK_BUFFER` (0.3 s) of a flight chains as the hang begins; Jump in the hang lets go early (a plain fall, never a hop), steered at
  `HOOK_LET_GO` (0.6) of a run. A line runs from the hand; a throw, a bite and a miss each sound different.
- **Combat rule:** anchors exist only where a region places them. Never starts while guarding, jolted or Bound; a jolt or Bind
  mid-flight lets go. No invulnerability at any point (no dodge, no dash, no stamina still holds).
- **Pull (step 311, R4-06):** with no anchor in the way, Tool pulls the *thing*, never you: a shell-bearing enemy's shell (the
  Starshell Sentinel: Exposed 4 s, claw guard down, `Ascended1.tear_shell`) or a `hook_light` object, within `HOOK_PULL_RANGE`
  (12 m) and 40 deg, in line of sight, then `HOOK_PULL_CD` (1.5 s). Same gating as the zip; it is no escape and moves nobody off an isle.
- **Sizing (unit test):** gaps at most 14 m, a hang of at least 0.6 s, no chain over 5 without a platform
  (`Starhook.validate`), and no step of a flight reaches the visual snap distance. `tests/unit/test_starhook.gd`.
- **Sunlens:** hold Tool to aim a beam (gun aim mode and reticle; the beam is light in the world, `LensFx`; the reticle is a sun mark at its end with a ring that fills as the thing under it lights, burns or fades): `LENS_RANGE`
  18 m counted through up to 4 `SunMirror` bounces, stopped by walls. Rests on `SunDial` (lit after 0.6 s, latches),
  `Thornglass` (burns in 1.5 s), hidden `StarAnchor`s (revealed after 0.5 s). On enemies: Blind 1.5 s, no damage, 6 s
  cooldown per enemy (D8). No MP; not while swinging, casting, guarding, jolted, Bound or hooked; attack is off while it is out.
  `SunLens` (`scripts/player/sun_lens.gd`), kit in `scripts/world/puzzles/`, `tests/unit/test_sunlens.gd`.
- **Mirror puzzles take reflected light only (step 646):** their dials (`SunDial.min_bounces`: two in the sun wings, one in the
  lens room) and the Sovereign's last shield count only light that came off that many mirrors. Anything less glances off:
  a spark, a ting and one line. Veils, thornglass, hidden stars and other dials still take straight light.
  `tests/unit/test_step646.gd`.
- **What sunlight wants says so (step 532):** winning the Sunlens puts it in hand and names both buttons; the HUD shows the tool in hand
  (GDD 16). Thornglass and shadow veils carry "Sunlight burns it" / "Sunlight parts it". A hidden anchor shows a faint ghost
  (`StarAnchor.glint_alpha`), and where a crossing needs one, a thread of star-dust runs to it from the ledge's anchor (`StarAnchor.thread`);
  the field's hidden anchors are secrets and get the ghost alone. The ghost is never hookable. `tests/unit/test_sky_guidance.gd`.
- **Winning one plays its film (step 558, GDD 21):** what the tool is, then each use with the button to press. The altar shows the hook itself
  (`ToolProp`), and a torn shell is really off the Sentinel's back until it regrows (`ShellPlate.bare`).
- Bot: a `hook` waypoint (`tools/hook_bot.gd`; smoke_arena and balance_run dispatch it). Not yet on a real route (R4-13).
