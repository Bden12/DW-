class_name PlayerController
extends Combatant
## The player's creature (GDD 03/04/05/06): movement, melee combos, guns, charge attacks,
## relics, MP spells and tech gain. No dodge, no stamina: positioning is the skill. Holding
## block raises a shield; raising it just as a blow lands parries it (GDD 03, Guard and parry).

signal weapon_hit(target: Combatant, result: Dictionary, tech_gained: float)
signal notify(text: String)
## Asks the scene to open the bag/equipment menu, talk to a nearby vendor, or gate to camp.
signal menu_requested(player: PlayerController)
signal interact_requested(player: PlayerController)
signal gate_requested(player: PlayerController)
## A glowseed or blast cap pressed (step 409): the scene throws it, and takes it from the bag if it did.
signal throw_requested(player: PlayerController, id: StringName)
## Fired after a permanent evolution (GDD 02).
signal evolved(player: PlayerController, from_form: CreatureFormDef, to_form: CreatureFormDef)

const BASE_MOVE_SPEED := 6.0
const GRAVITY := 20.0

var player_id: int = 0
var progress: PlayerProgress
var form: CreatureFormDef
## The equipped weapon's def (what it is) and item (its rolls and chips).
## Step 150 (GDD 22): the trigger bus build pieces speak through (BuildEvents), and the key of the
## weapon whose family/element rules it holds now.
var build: BuildEvents
var _rules_key := ""
## Step 152: a trigger chip's "+% damage for N s" (BuildEvents effect damage_buff): share and seconds left.
var chip_dmg_v := 0.0
var chip_dmg_t := 0.0
## Step 241 (Ashen Grit): a stacking damage buff (BuildEvents "dmg_stack"): share per stack, stacks, seconds left.
var _stack_v := 0.0
var _stack_n := 0
var _stack_t := 0.0
## Step 241: who struck last (for the dmg_taken mod's conditions, e.g. Iron Calm: a Numb attacker).
var _last_attacker: Combatant
var weapon: WeaponDef
var weapon_item: GearItem
var relic: RelicDef    ## slot 1 (type-locked)
var relic2: RelicDef   ## slot 2 (universal trigger relic)
var relics: Array[RelicDef] = []
var caster := SpellCaster.new()
var camera_rig: CameraRig
var rng := Sim.dice()

var _combo_index: int = 0
var _charged_blow := false   ## true only while a charged blow's own hits resolve (step 511: it used to stay on for good)
## Step 511: the pull of the trigger whose round is landing right now ({} for melee and for a round's after-effects:
## ricochets, bomblets, fire pulses, shrapnel). One Dictionary per pull, shared by all its pellets:
## {charged, aimed (fired while aiming), crit (a sure one), hit (it has landed one), seen: enemy id -> {full (health when it first
## reached it), first (this is that round)}, focus (what add_focus found when it landed)}.
var _shot := {}
## Pitch of the next blow's hit sound (step 50: a combo climbs, the finisher drops; SfxHits.combo_pitch).
var _hit_pitch := 1.0
var _swing_cd: float = 0.0
## Step 709: which swing this is, and whether it was a heavy one that has landed: from then on the guard can cut in (can_guard).
var _swing_no := 0
var _heavy_landed := false
var _combo_idle: float = 0.0
var _hold: float = 0.0
## Step 528: the spell slot asked for while a staff's hold still fills (-1: none). It goes off charged once the hold is full.
var _charge_spell := -1
## A jolt's stagger left (Shock at 3 stacks): no moving or starting a blow, guard still works.
var _jolt_t: float = 0.0
## Bumped by a jolt: a swing waiting for its contact frame checks it and is cut short.
var _swing_serial: int = 0
## Whether the blow being resolved felled something (a longer hitstop sells the kill).
var _killed := false
var _holding: bool = false
var _shots_fired: int = 0
## Attacks made with a Prime weapon, for its every-4th-attack effect.
var _prime_count: int = 0
var _prime_looks: Array = []      # the held weapon's Prime trim (and its twin's), for the ready light
var _ready_lit := 0.0
## How many Prime effects have fired (for tests and feedback).
var prime_procs: int = 0
var _cast_lock: float = 0.0
var _charge_ring: MeshInstance3D
var _disk_cd: float = 0.0
var _throw_cd: float = 0.0
var _disk_cd_total: float = 1.0
## Quick slot the pad's disk button uses (keys 1-4 pick a slot directly).
var disk_slot: int = 0
## Floor hazards: a speed multiplier from the ground you're standing on (mire), and a throw
## (geyser) that fades out over a moment.
var terrain_mult: float = 1.0
var _terrain_t: float = 0.0
var _shove := Vector3.ZERO
## The leaf you ride (step 623), or null. Set and cleared by MereRide alone; a teleport (snap_visual) lets go of it.
var ride: MereRide
## Standing by a ride's leaf: the way it goes (flat, unit), for the view to lean along; MereRide keeps it.
var ride_glimpse := Vector3.ZERO
var _lowg := 1.0                   # a low-gravity zone's hang multiplier (MoonHazard), held for _lowg_t
var _lowg_t := 0.0
## Guard: whether the shield is up, the parry window left, time since the block press, and
## time since the last parry window opened.
var guarding := false
## How long the shield has been up (anti-turtle: GroupTactics.wants_guard_break).
var guard_held := 0.0
var _parry_t := 0.0
## Step 129: armor perk state (ArmorPerks): cooldowns left by perk id, Riptide's charged blow
## window, the finisher being resolved (Kindle), and Arcane Echo's spell count.
var _perk_cd := {}
var _riptide_t := 0.0
var _finishing := false
var _spells_cast := 0
## Step 130: Deep Roots and Stoke stacks, how long you've stood still, Ember Trail's time left,
## its next drop and the live ember spots ([position, seconds left]).
var _roots := 0
var _still_t := 0.0
var _stoke := 0
var _ember_t := 0.0
var _ember_next := 0.0
var _embers: Array = []
## Step 507: what waits on your next blow (`next_hit`): name -> {v, crit, t left}; and unbroken running so far (RUN).
var _next_hit := {}
var _run_t := 0.0
## Step 527: the enemy your aimed shots build on ({} for none): {id, n: steps, v: damage share a step}.
var _focus := {}
## Steps 527, 540: seconds left of the crit window letting go of Aim opened, and until it can open again.
var _snap_t := 0.0
var _snap_cd := 0.0
var _snap_pause := 0.0   # the pause that starts with the first shot fired in it
## Step 133: Spellweave's window for the next blow.
var _weave_t := 0.0
var _slow_cur := 1.0
var _coyote := 0.0
var _air_mult := 1.0                # jump pace share, eased back to 1 after landing
var _trail_from := Vector3.INF     # step 250 (Ember Trail): where the last fire patch was laid
var _walk_vel := Vector3.ZERO      # walking velocity (flat), eased by MoveFeel.step_velocity
var _attack_buf := 0.0             # seconds an early attack press stays queued
var _jump_buf := 0.0
var _jump_cut_done := false
var _was_on_floor := true
var _fall_speed := 0.0             # fastest downward speed of the current fall (m/s, positive)
var _airborne := false
var _throw := Vector3.ZERO         # launch pad: flat velocity held until you land (see launch_arc)
var _throw_t := 0.0
var _throw_total := 0.0
var _lens := SunLens.new()           # step 303 (R4-03): the Sunlens' beam and its per-enemy Blind cooldowns
var _lens_on := false
var _lens_fx: LensFx                 # step 386: the beam as light in the world, and its hum
var _hook := Starhook.new()          # step 299 (R4-02): the Starhook's flight state
var _hook_fx: HookFx                 # step 386: the hook's line, and the mark on what a press would take
var _move_dir := Vector3.ZERO    # where the stick asks to go this step (world, flat; zero when it rests)
var _miss_t := 0.0               # seconds before the next "nothing in reach" word
var _launch := 0.0               # an upward launch waiting for the next jump update (vent lifts)
var _marker: LandingMarker         # the airborne landing marker (step 124)
var _mouse_aim := false
## Gun aim mode (hold Aim, guns only): whether it is on, the aim's yaw (same convention as the
## body's rotation.y) and how far a lobbed or burst round is sent (m).
var _aim_on := false
var aim_yaw := 0.0
var aim_dist := 8.0
var _reticle: AimReticle
var _press_age := 9.0
var _window_age := 9.0
## Step 563: parries in the chain, the seconds left to add to it, and whether the open window has already caught one.
var _chain := 0
var _chain_t := 0.0
var _window_caught := false
var _shield_tw: Tween       # the shield's raise or jolt
var _shield_hide_tw: Tween  # its lowering
var _flash_t := 0.0         # seconds a parry's flash keeps the shield up after it is lowered
var _shield: MeshInstance3D
## Parries landed (for tests and the bot).
var parries: int = 0
## Step 561: the reaction you set off last (&"" = none since the game was started): the tip card names it.
var last_reaction: StringName = &""


## Step 278: stick to the ground down slopes and small drops (no flicker into the air pose, no lost
## coyote time) and keep the same pace up and down a slope.
func _ready() -> void:
	floor_snap_length = Tuning.FLOOR_SNAP
	floor_constant_speed = true


func setup(p: PlayerProgress, f: CreatureFormDef) -> void:
	build = BuildEvents.new(self)
	progress = p
	form = f
	player_id = p.player_id
	team = 0
	PlayerInput.ensure(player_id)
	add_to_group("players")
	build_body(f.color, f.body_radius, f.body_height)
	if p.equipment.weapon == null:
		var w := GearItem.of_weapon(SliceContent.weapon("Longblade"))
		p.inventory.add_gear(w)
		p.equipment.equip(w, p)
	WeaponFavourites.seed(p)
	weapon_item = p.equipment.weapon
	weapon = weapon_item.weapon
	_dress(f)
	relic = p.equipment.relic
	relic2 = p.equipment.relic2 if RelicDef.slot2_open(p) else null
	refresh_relics()
	load_weapon_relic()
	_load_spells()
	recompute_stats(true)
	PlayerPlate.new().attach(self)
	if not drawn().has_node(^"BarrierShell"):   # step 187 (V7): the barrier made visible
		var shell := BarrierShell.new()
		shell.name = "BarrierShell"
		shell.who = self
		drawn().add_child(shell)
	if not drawn().has_node(^"CurseSign"):   # step 253 (V9): a Distorted run's curses made visible
		var sign_fx := CurseSign.new()
		sign_fx.name = "CurseSign"
		sign_fx.who = self
		drawn().add_child(sign_fx)
	damaged.connect(func(_w, r): if not r.get("heal", false): caster.on_damaged())
	damaged.connect(func(_w, r): _tithe_owed(r))   # step 676
	caster.pay_rest = _pay_in_blood
	step_volume_db = -9.0
	# Getting hurt shakes the camera, harder for a bigger share of your HP.
	damaged.connect(func(_w, r): if not r.get("heal", false) and not r.get("dot", false) and r.damage > 0:
		_shake(0.18 + 0.8 * float(r.damage) / maxf(max_hp, 1.0)))


func _load_spells() -> void:
	caster.slots.clear()
	for id in spell_choice():
		caster.slots.append(SliceContent.spell(id))


## Step 155 (Builds B8): everything the player may slot: the form's spells, what you know (step 548) and what worn gear grants.
func spell_pool() -> Array[StringName]:
	var out: Array[StringName] = []
	for id in form.spells:
		out.append(id)
	for id in SpellGrants.extras(progress, progress.equipment):
		if not out.has(id):
			out.append(id)
	return out


## The two slotted spell ids: the picks that are still on offer, else the form's own.
func spell_choice() -> Array[StringName]:
	return SpellGrants.resolve(form.spells, SpellGrants.extras(progress, progress.equipment), progress.spell_picks)


## Rebuilds the slots after gear changed (keeps the active slot and cooldowns); a pick whose item came off
## falls back to a form spell.
func refresh_spells() -> void:
	if caster == null or progress == null or form == null:
		return
	var ids := spell_choice()
	var same := ids.size() == caster.slots.size()
	for i in ids.size() if same else 0:
		same = same and caster.slots[i].id == ids[i]
	if same:
		return
	caster.slots.clear()
	for id in ids:
		caster.slots.append(SliceContent.spell(id))


## Puts `id` in slot `slot` (0 or 1) if it is on offer; remembered in the save.
func pick_spell(slot: int, id: StringName) -> bool:
	if slot < 0 or slot > 1 or not spell_pool().has(id):
		return false
	progress.spell_picks[slot] = id
	var other := 1 - slot
	if progress.spell_picks[other] == id:
		progress.spell_picks[other] = &""   # one spell, one slot: the other falls back to its default
	refresh_spells()
	return true


## What each buff spell gives: SpellDef.buff -> [its name, how much].
const SPELL_BUFFS := {&"guard": ["Guard Up", Tuning.SPELL_GUARD_UP], &"quickstep": ["Quickstep", Tuning.SPELL_QUICKSTEP], &"war": ["War Chant", Tuning.SPELL_WAR_CHANT]}
## Utility spell buffs running on the player: id -> seconds left.
var _spell_buffs: Dictionary = {}


func spell_buff_left(id: StringName) -> float:
	return float(_spell_buffs.get(id, 0.0))


func _buff_amount(id: StringName) -> float:
	return float(SPELL_BUFFS[id][1]) if spell_buff_left(id) > 0.0 else 0.0


func _start_spell_buff(s: SpellDef) -> void:
	_spell_buffs[s.buff] = s.duration
	if s.buff == &"guard":
		recompute_stats()   # DEF follows the buff (recompute_stats applies it)


func _tick_spell_buffs(delta: float) -> void:
	for k in _spell_buffs.keys():
		_spell_buffs[k] -= delta
		if _spell_buffs[k] <= 0.0:
			_spell_buffs.erase(k)
			popup_text("%s ends" % SPELL_BUFFS[k][0], Color(0.7, 0.75, 0.85))
			if k == &"guard":
				recompute_stats()


## Permanent evolution (GDD 02): checks and records it on PlayerProgress, then becomes the
## new form. Level, tech, gear and shards carry over; stats are rebuilt and refilled.
func evolve(evo: EvolutionDef, all: Array) -> bool:
	if not EvolutionService.evolve(evo, all, progress, stats):
		return false
	var old := form
	become(SliceContent.form(evo.to_form))
	evolved.emit(self, old, form)
	return true


## The form's model (docs/art) with the equipped weapon in its hand.
func _dress(f: CreatureFormDef) -> void:
	attach_model(ModelLibrary.build(f.id, f.color, f.element, Coats.color(progress)), f.body_height)
	if model:
		_arm_model()
		_armor_model()


## The worn Armor Core and Board on the model (ArmorShapes).
func _armor_model() -> void:
	if model and progress:
		ArmorShapes.dress(model, progress.equipment.core, progress.equipment.board)


## Puts on a coat (step 468): the model is made again in its colour.
func wear_coat(id: StringName) -> void:
	progress.coat = id
	_dress(form)


## The weapon in the model's hand (and a second one in the other hand for a pair).
func _arm_model() -> void:
	var held := _held_shape()
	var off: Node3D = _held_shape() if moves().get("dual", false) else null
	_prime_looks = [held, off].map(func(w): return ModelLibrary.layer_material(w) if w != null else null).filter(func(m): return m != null)
	_ready_lit = 0.0
	model.hold(held)
	model.hold_off(off)


func _held_shape() -> Node3D:
	if weapon_item != null and weapon_item.weapon == weapon:
		return ModelLibrary.item_shape(weapon_item)
	return ModelLibrary.weapon_shape(weapon)


## The Forge changed the look of `g` (step 419): shown at once if it is in hand.
func refresh_weapon_look(g: GearItem) -> void:
	if model and g == weapon_item:
		_arm_model()
	_armor_model()


## The equipped weapon family's moves (MoveSets).
func moves() -> Dictionary:
	return MoveSets.of(weapon.family if weapon else "")


## Switches the body, specialty, spells and stats to a form (no requirement checks).
func become(f: CreatureFormDef) -> void:
	if _shield:   # sized to the old form
		_shield.queue_free()
		_shield = null
	form = f
	progress.form_id = f.id
	build_body(f.color, f.body_radius, f.body_height)
	_dress(f)
	_load_spells()
	recompute_stats(true)
	statuses.active.clear()
	if not is_inside_tree():
		return
	popup_text(f.display_name.to_upper(), Color(1.0, 0.85, 0.4))
	_show_ring(3.0, Color(1.0, 0.8, 0.3))
	if body_mesh:
		body_mesh.scale = Vector3.ONE * 0.4
		body_mesh.create_tween().tween_property(body_mesh, "scale", Vector3.ONE, 0.6) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Form + level + equipped gear and chips + the passive trees' % (step 158).
func recompute_stats(refill: bool = false) -> void:
	level = progress.level
	set_stats(progress.equipment.total_stats(form.stats_at(progress.level), PassiveTree.stat_pct(progress)), refill)
	stats.defense *= 1.0 + _buff_amount(&"guard")   # Guard Up (step 155)
	caster.set_max_mp(stats.mp, refill, form.stats_at(progress.level).mp)
	refresh_spells()
	_sync_chip_rules()
	_armor_model()


func move_speed() -> float:
	return BASE_MOVE_SPEED * (1.0 + stats.speed / 1000.0) * (1.0 + _archetype_spd() * Tuning.ARCHETYPE_MOVE_SHARE + _gear_haste()) * terrain_mult * statuses.move_mult() * (1.0 + _buff_amount(&"quickstep"))


## Swings, shots and wind-ups take 1 / this as long (Numb slows them: GDD 17 A).
func attack_speed() -> float:
	return statuses.attack_speed_mult() * (1.0 + _archetype_spd() + _gear_haste() + _buff_amount(&"quickstep") + myth.haste())


## The Scout Board's haste (Tuning.ARMOR_HASTE, step 128).
func _gear_haste() -> float:
	return progress.equipment.haste() if progress != null and progress.equipment != null else 0.0


## The held weapon's built-in archetype SPD bonus (Tuning.ARCHETYPE_SPD).
func _archetype_spd() -> float:
	return Tuning.archetype_spd(weapon.family) if weapon != null else 0.0


## How long attack must be held for a charged blow (a numbed wind-up takes longer).
func charge_needed() -> float:
	return Tuning.CHARGE_TIME / attack_speed() / maxf(0.2, 1.0 + build.mod(BuildEvents.MOD_CHARGE))   # step 241


## Step 241: holding the attack button toward a charged blow (the "charging" condition: Braced Charge).
func is_charging() -> bool:
	return _holding and _hold > 0.0 and not guarding


## Step 241: the passive dodge chance: the weapon's plus the tree's, capped (Tuning.DODGE_CAP).
func dodge_chance() -> float:
	var own := weapon.dodge_chance() if weapon else 0.0
	return clampf(own + build.mod(BuildEvents.MOD_DODGE), 0.0, Tuning.DODGE_CAP)


## Step 241: the one way the player gains a barrier (kept if a bigger one is up); Kindled Fang locks it out.
func gain_barrier(amount: float, cap: float = -1.0) -> void:
	if build != null and build.locked(BuildEvents.LOCK_NO_BARRIER):
		return
	if _ward_t > 0.0:   # yours to keep when Stoneward's runs out
		_ward_under = maxf(_ward_under, amount) if cap < 0.0 else maxf(_ward_under, minf(_ward_under + amount, cap))
	barrier = maxf(barrier, amount) if cap < 0.0 else minf(barrier + amount, cap)
	myth.ward_gained()


## Step 724: pays `amount` out of your barrier. A timed ward gives first, so what is yours to keep only shrinks with the whole.
func spend_ward(amount: float) -> void:
	barrier = maxf(barrier - amount, 0.0)
	_ward_under = minf(_ward_under, barrier)
	myth.ward_cut()
	if barrier <= 0.0:
		_ward_t = 0.0


func _on_barrier_broken() -> void:
	myth.ward_broke()


## Step 724: the armor links (ArmorLinks): your core's signature and what your board does with it.
var links := LinkPlay.new(self)
## Step 735: the boss Mythics' powers (BossMythics).
var myth := MythicPlay.new(self)


## Step 548 (Stoneward): a barrier of `amount` that lasts `secs`. What you had before stays when it goes.
var _ward_t := 0.0
var _ward_under := 0.0

func raise_ward(amount: float, secs: float) -> void:
	var had := barrier if _ward_t <= 0.0 else minf(barrier, _ward_under)
	_ward_t = 0.0
	gain_barrier(amount)
	_ward_under = had
	_ward_t = secs


func _tick_ward(delta: float) -> void:
	if _ward_t <= 0.0:
		return
	_ward_t -= delta
	if _ward_t <= 0.0 and barrier > _ward_under:
		barrier = _ward_under
		myth.ward_cut()
		popup_text("Stoneward ends", Color(0.7, 0.75, 0.85))


## Step 241 (Ashen Grit): one more stack of +v damage (up to `most`); every stack lasts `secs` from now.
func add_dmg_stack(v: float, secs: float, most: int) -> void:
	_stack_v = v
	_stack_n = mini(_stack_n + 1, most)
	_stack_t = secs


## Step 507: walking or running right now (the "moving" condition: Skirmisher).
func is_moving() -> bool:
	return Vector2(_walk_vel.x, _walk_vel.z).length() > Tuning.MOVING_SPEED


## Step 507: your next weapon blow within `secs` is +v and/or a sure crit. One entry a name: arming it again only renews it.
func ready_next_hit(from: String, v: float, crit: bool, secs: float) -> void:
	if not _next_hit.has(from):
		ProcFx.surge(self)   # shows when it arms, not on each renewal
	_next_hit[from] = {"v": v, "crit": crit, "t": secs}


## Steps 536 (Kindled Rim) and 538: your next damaging spell is `v` stronger, if it comes in time. Different pieces add up.
var _next_spell := {}   # piece name -> {v, t}
var _rim_hits := 0

func ready_spell(from: String, v: float, secs: float = Tuning.CAST_RELIC_SECS) -> void:
	if not _next_spell.has(from):
		ProcFx.surge(self)
	_next_spell[from] = {"v": v, "t": secs}


## Step 538: true while a spell's hit is landing, so what it sets off knows (BuildEvents "by_spell").
var spell_landing := false

func mp_share() -> float:
	return caster.mp / maxf(caster.max_mp, 1.0)


## Step 538 (Blood Ink): HP for the MP `s` is short of. Never your last HP, and never for a heal. False if it can't be paid.
func _pay_in_blood(s: SpellDef, missing: float, pay: bool) -> bool:
	if build == null or s.shape in SpellDef.MP_ONLY or not build.locked(BuildEvents.LOCK_BLOOD_CAST):
		return false
	var price := _blood_for(missing)
	if hp - price < 1.0:
		return false
	if pay:
		pay_hp(price)
	return true


func _blood_for(missing: float) -> float:
	return max_hp * Tuning.BLOOD_CAST_HP * missing / maxf(caster.form_mp, 1.0)


## Step 539: what casting `s` takes right now, as the HUD says it: "12 MP", or with Blood Ink "3 MP + 40 HP" / "52 HP".
func spell_price(s: SpellDef) -> String:
	var cost := caster.cost(s)
	if caster.mp >= cost or not caster.affords(s):
		return "%d MP" % roundi(cost)
	var blood := "%d HP" % maxi(1, roundi(_blood_for(cost - caster.mp)))
	return blood if caster.mp < 1.0 else "%d MP + %s" % [floori(caster.mp), blood]


## Step 538: what your tree does to healing you get (heals, leech, Lifebloom).
func healing_mult() -> float:
	if not ChallengeRun.mends():   # step 545: only shrines and camp
		return 0.0
	return maxf(0.0, 1.0 + build.mod(BuildEvents.MOD_HEALING)) if build != null else 1.0


## Uses up everything waiting on the next blow: {"mult": x, "crit": sure crit}.
func _take_next_hit() -> Dictionary:
	var out := {"mult": 1.0, "crit": false}
	if _next_hit.is_empty():
		return out
	for k in _next_hit:
		out.mult += float(_next_hit[k].v)
		out.crit = out.crit or bool(_next_hit[k].crit)
	popup_text(" + ".join(_next_hit.keys()), Color(0.75, 0.9, 1.0))
	if is_inside_tree():
		Sfx.play("finish_ricochet", global_position + Vector3(0, 1, 0), -8.0, 1.1, true)
	_next_hit.clear()
	return out


## Step 540 (was the next shot alone, step 527): every pull of the trigger within `secs` is a sure crit. The first one starts a pause of `cd` s
## before the window can open again; a window nobody shot in costs none.
func open_crit_window(secs: float, cd: float) -> void:
	if _snap_cd > 0.0:
		return
	if _snap_t <= 0.0:
		ProcFx.surge(self)
	_snap_t = secs
	_snap_pause = cd


## Whether the shot being fired now falls in the window.
func _take_window_shot() -> bool:
	if _snap_t <= 0.0:
		return false
	if _snap_cd <= 0.0:
		_snap_cd = _snap_pause
	return true


## Step 527: one more step of +v damage on `enemy`, up to `most`. One step a shot, however many pellets land; a shot that
## also hits others keeps building on the enemy you were on; a shot that misses that one starts over on the first it hit.
func add_focus(enemy: Combatant, v: float, most: int) -> void:
	if _shot.is_empty() or not is_aiming_gun():
		return
	var id := enemy.get_instance_id()
	var fresh := not _shot.has("focus")
	if fresh:
		_shot["focus"] = _focus
	var was: Dictionary = _shot.focus
	if was.get("id", 0) == id:
		if not _shot.get("focused", false):
			_shot["focused"] = true
			_focus = {"id": id, "n": mini(int(was.n) + 1, most), "v": v}
	elif fresh:
		_focus = {"id": id, "n": 1, "v": v}


## The damage share `add_focus` has built up on `enemy`.
func focus_bonus(enemy: Combatant) -> float:
	return float(_focus.v) * int(_focus.n) if _focus.get("id", 0) == enemy.get_instance_id() else 0.0


## Unbroken running (BuildEvents.RUN): a swing, a cast, aiming, guarding, a jolt or stopping starts it over.
func _tick_run(delta: float) -> void:
	if not is_moving() or guarding or _jolt_t > 0.0 or move_mult() < 1.0:
		_run_t = 0.0
		return
	_run_t += delta
	if _run_t >= Tuning.RUN_TRIGGER_SECS:
		_run_t = 0.0
		build.fire(BuildEvents.RUN, {"result": {}})


## Step 507: your Burn, Bleed or Poison finished an enemy off.
func dot_killed(enemy: Combatant, dots: Dictionary) -> void:
	if build != null and not is_dead():
		build.fire(BuildEvents.DOT_KILL, {"enemy": enemy, "dots": dots, "result": {}})


## Called every frame by ground that slows you (mire); wears off a moment after you step out.
func apply_terrain(mult: float) -> void:
	terrain_mult = minf(terrain_mult, mult) if _terrain_t > 0.0 else mult
	_terrain_t = 0.15


## In a jump (or thrown up by a vent) and off the floor. Stepping off a ledge is not one.
func in_jump() -> bool:
	return _airborne and not is_on_floor()


## Leaving the floor drops the slow left over from it (step 645: the 0.15 s hold followed you into the jump). Whatever
## still drags at you in the air (a latched creature, a fence) says so again on its own next frame.
func _leave_ground() -> void:
	terrain_mult = 1.0
	_terrain_t = 0.0


## Thrown by something (a geyser): this velocity is added to your walking and fades out.
func shove(v: Vector3) -> void:
	if _perk(&"rooted"):
		v *= ArmorPerks.value(&"rooted", "shove")
	_shove = Vector3(v.x, 0, v.z)


# --- Loadout --------------------------------------------------------------------

func equip_weapon(g: GearItem) -> bool:
	var why := Equipment.blocker(g, progress)
	if why != "":
		notify.emit("%s %s" % [g.display_name(), why])
		return false
	progress.equipment.equip(g, progress)
	weapon_item = g
	weapon = g.weapon
	if model:
		_arm_model()
	_combo_index = 0
	_shots_fired = 0
	_prime_count = 0
	recompute_stats()
	var swap := load_weapon_relic()
	notify.emit("Equipped %s%s" % [g.display_name(), " · " + swap if swap != "" else ""])
	return true


## A piece you wear changed its grade where it is (BossMythics, step 741): its numbers and look, without putting it on again.
func regraded(g: GearItem) -> void:
	if g == weapon_item:
		weapon = g.weapon
		if model:
			_arm_model()
	_armor_model()
	recompute_stats()


## Puts on armor (or takes it off if it's already worn) and refreshes stats.
func toggle_armor(g: GearItem) -> bool:
	var eq := progress.equipment
	if eq.is_equipped(g):
		eq.unequip(g)
	elif not eq.equip(g, progress):
		notify.emit("%s %s" % [g.display_name(), Equipment.blocker(g, progress)])
		return false
	recompute_stats()
	return true


## Cycles to the next weapon in the bag you have enough tech for.
func next_weapon() -> void:
	var list := progress.inventory.weapons()
	if list.is_empty():
		return
	var i := list.find(weapon_item)
	for step in range(1, list.size() + 1):
		var g: GearItem = list[(i + step) % list.size()]
		if Equipment.blocker(g, progress) == "":
			if g != weapon_item:
				equip_weapon(g)
			return


## Draws the next favourite weapon (C2). Blocked mid-swing, mid-cast, mid-guard or while jolted; allowed
## between blows. The draw takes a short beat, so it cannot be spammed into a free swing cancel.
## Returns true when a weapon was drawn.
func swap_favourite() -> bool:
	if _swing_cd > 0.0 or _cast_lock > 0.0 or _jolt_t > 0.0 or guarding:
		return false
	var g := WeaponFavourites.next(progress, weapon_item)
	if g == null:
		notify.emit("No other favourite weapon (mark them on the weapons page)")
		return false
	if Equipment.blocker(g, progress) != "":
		notify.emit("%s %s" % [g.display_name(), Equipment.blocker(g, progress)])
		return false
	if not equip_weapon(g):
		return false
	_start_swing(Tuning.WEAPON_DRAW_TIME)
	Sfx.play("whoosh", WorldPos.of(self) + Vector3(0, 1.0, 0), -10.0, 1.25, true)   # the draw
	return true


## Cycles through the owned slot-1 relics for the weapon in hand (short notice: it's used mid-fight).
func next_relic() -> void:
	var usable := RelicDef.usable(relics, weapon.type)
	if usable.is_empty():
		notify.emit(RelicDef.none_text(weapon.type))
		return
	set_relic(usable[(usable.find(relic) + 1) % usable.size()])   # not in the list: find is -1, so the first
	notify.emit("Relic: %s" % relic.display_name)


## Step 153 (Builds B5): you choose, the game never picks. Each weapon remembers the slot-1 relic it was
## last used with (GearItem.relic_id). A weapon with no memory keeps the relic you wear if it fits the
## weapon's type (and remembers it); otherwise the slot is empty. Returns a short line to show, or "".
func load_weapon_relic() -> String:
	var mem: RelicDef = null
	for r in RelicDef.usable(relics, weapon.type):
		if r.id == weapon_item.relic_id:
			mem = r
	if mem == null and weapon_item.relic_id == &"" and relic != null and relic.slot == 1 and relic.active_for(weapon) \
			and relics.any(func(r): return r.id == relic.id):
		mem = relic
	relic = mem
	progress.equipment.relic = mem
	weapon_item.relic_id = mem.id if mem else &""
	if mem == null:
		return RelicDef.none_text(weapon.type)
	return ""


## Re-reads which relics are owned (a goal may have been completed since): starters plus earned rewards.
func refresh_relics() -> void:
	relics = RelicDef.owned_list(SliceContent.relics(), progress)


## Slot 1: only a relic made for the weapon in hand (or null to take it off). The weapon remembers it.
func set_relic(r: RelicDef) -> bool:
	if r != null and (r.slot != 1 or not r.active_for(weapon)):
		return false
	relic = r
	progress.equipment.relic = r
	if weapon_item:
		weapon_item.relic_id = r.id if r else &""
	return true


## Slot 2 (universal): needs the first Leviathan clear. Its rules replace the previous relic's.
func set_relic2(r: RelicDef) -> bool:
	if r != null and r.slot != 2:
		return false
	if r != null and not RelicDef.slot2_open(progress):
		return false
	relic2 = r
	progress.equipment.relic2 = r
	_sync_relic2_rules()
	return true


func _sync_relic2_rules() -> void:
	if build == null:
		return
	build.clear_source(&"relic2")
	if relic2 != null and RelicDef.slot2_open(progress):
		for rule in relic2.rules():
			build.add_rule(rule)


## A relic's "extra strike" (Hex Echo, Hunter's Lens): the hit rings once more at `v` x its damage.
func relic_extra_strike(enemy: Combatant, ctx: Dictionary, v: float, delay: float) -> void:
	if not is_inside_tree():
		return
	var spell: SpellDef = ctx.get("spell")
	var result: Dictionary = ctx.get("result", {})
	if spell == null and (result.is_empty() or result.get("blocked", false)):
		return
	var enemy_ref: WeakRef = weakref(enemy)   # a lambda capturing a freed enemy logs "Lambda capture ... was freed"
	get_tree().create_timer(delay, false).timeout.connect(func():
		var foe = enemy_ref.get_ref()
		if foe == null or foe.is_dead() or is_dead():
			return
		extra_strike_now(foe, spell, result, v, float(ctx.get("mp_at", -1.0))))


## The ring itself, after the delay: a spell hit casts again, a weapon hit repeats at `v` of its damage.
func extra_strike_now(enemy: Combatant, spell: SpellDef, result: Dictionary, v: float, mp_at: float = -1.0) -> void:
	if spell != null:
		spell_strike(enemy, spell, v, true, mp_at)
	else:
		var extra := result.duplicate()
		extra["damage"] = maxi(1, roundi(float(result.damage) * v))
		extra["crit"] = false
		enemy.receive(extra, self)
	ProcFx.echo(enemy)


# --- Disks ---------------------------------------------------------------------------

## Step 397: how many more disks this run allows (The Long Wager); -1 = no limit.
var disks_left := -1


## Uses the disk in a quick slot. Returns true if one was used.
func use_disk(slot: int) -> bool:
	var inv := progress.inventory
	if slot < 0 or slot >= inv.quick_slots.size() or is_dead():
		return false
	var id: StringName = inv.quick_slots[slot]
	if _disk_cd > 0.0 and not is_thrown(id):
		return _disk_not_yet()
	if id == &"" or inv.disk_count(id) <= 0:
		notify.emit("Quick slot %d is empty" % (slot + 1))
		return false
	return use_disk_id(id)


## Uses a disk by id: the one way in for the quick slots, the bag and the L key, so the shared
## cooldown holds on every path. A Gate Disk is only asked for here; the scene decides.
func use_disk_id(id: StringName) -> bool:
	var inv := progress.inventory
	if is_dead() or id == &"" or inv.disk_count(id) <= 0:
		return false
	if is_thrown(id):
		return _throw_out(id)
	if _disk_cd > 0.0:
		return _disk_not_yet()
	var d: DiskDef = inv.disk_defs[id]
	if d.kind == DiskDef.Kind.GATE:
		# The scene decides whether you can leave; it takes the disk and starts the cooldown if you do.
		gate_requested.emit(self)
		return false
	if d.kind == DiskDef.Kind.HP and not ChallengeRun.mends():   # step 545
		notify.emit("Nothing mends you in this run but shrines and camp")
		return false
	if disks_left == 0:
		notify.emit("No disk uses left in this run")
		return false
	if disks_left > 0:
		disks_left -= 1
	inv.take_disk(id)
	var price := curse(&"blood_disks", 0.0)
	if price > 0.0:
		hp = maxf(1.0, hp - max_hp * price)   # Blood price: never the blow that knocks you out
		popup_text("Blood price", Color(0.85, 0.5, 0.6))
	build.fire(BuildEvents.DISK, {"disk": id})
	if progress:
		progress.add_kill(&"disk_used")
	start_disk_cooldown(id)
	match d.kind:
		DiskDef.Kind.HP:
			heal(d.amount)
			if _perk(&"heartguard"):
				apply_status(Enums.Status.FORTIFIED, 0.0, false, ArmorPerks.value(&"heartguard"))
			if _perk(&"cleansing_flow"):
				_cleanse_sound(statuses.cleanse_one())
		DiskDef.Kind.MP:
			caster.mp = minf(caster.mp + d.amount, caster.max_mp)
			if _perk(&"cleansing_flow"):
				_cleanse_sound(statuses.cleanse_one())
			popup_text("+%d MP" % roundi(d.amount), Color(0.4, 0.7, 1.0))
		DiskDef.Kind.CURE:
			_cleanse_sound(statuses.entries().filter(func(e): return not e.has("lasting") and not StatusEffects.is_buff(e.kind)).size())
			statuses.clear_debuffs()
			popup_text("Cured", Color(0.6, 1.0, 0.8))
		DiskDef.Kind.PURGE:
			_cleanse_sound(statuses.cleanse_one())
			popup_text("Purged", Color(0.6, 1.0, 0.8))
	notify.emit("Used %s (%d left)" % [d.display_name, inv.disk_count(id)])
	return true


func is_thrown(id: StringName) -> bool:
	return progress.inventory.disk_defs.has(id) and (progress.inventory.disk_defs[id] as DiskDef).is_thrown()


## Thrown things keep out of the shared cooldown: lighting your way must never cost you a heal.
func _throw_out(id: StringName) -> bool:
	if _throw_cd > 0.0:
		return false
	var had := progress.inventory.disk_count(id)
	throw_requested.emit(self, id)
	if progress.inventory.disk_count(id) == had:
		return false
	_throw_cd = Tuning.DEEP_THROW_GAP
	animate("cast", 0.4)
	return true


## Where you are aiming a throw, from your feet: the reticle while you hold Aim, else ZERO.
func throw_aim() -> Vector3:
	return _aim_vector() * aim_dist if _aim_on else Vector3.ZERO


## Starts the shared disk cooldown, as long as the disk used says.
func start_disk_cooldown(id: StringName) -> void:
	_disk_cd_total = Tuning.disk_cooldown(id)
	_disk_cd = _disk_cd_total


## Seconds left on the shared disk cooldown, and the length it started at (for the HUD sweep).
func disk_cooldown_left() -> float:
	return _disk_cd


func disk_cooldown_total() -> float:
	return _disk_cd_total


## A disk pressed too soon: a soft "not yet" and nothing else.
func _disk_not_yet() -> bool:
	Sfx.ui("ui_back", -8.0)
	return false


## A bright chime when a cleanse took something away.
func _cleanse_sound(removed: int) -> void:
	if removed > 0 and is_inside_tree():
		Sfx.play("cleanse", global_position + Vector3(0, 1.0, 0), -6.0, 1.0, true)


## The element the weapon hits with (a chip overrides it): what a weapon effect's shot looks like.
func _shot_element() -> int:
	if weapon_item != null:
		return int(weapon_item.hit_element()[0])
	return weapon.element if weapon else Enums.Element.NEUTRAL


## The Distorted run you're inside (GDD 22, plan row B13): its curses last while you're in the dungeon.
## The scene sets it on the way in and clears it on the way out (leave, portal, camp, a knock-out home).
var distortion: Distortion:
	set(d):
		distortion = d
		statuses.weaken_residue = curse(&"lasting_weaken", 1.0)


## Step 264: whether you are inside a dungeon (the scene sets it every frame, with `distortion`).
## Stepping out lifts every lasting injury a hidden room gave you (StatusEffects.lasting).
var in_dungeon := false:
	set(v):
		in_dungeon = v
		if not v:
			statuses.clear_lasting()


## A curse's number while one holds you, else `fallback`.
func curse(id: StringName, fallback: float) -> float:
	return distortion.curse_value(id, fallback) if distortion else fallback


func _relic_is(effect: RelicDef.Effect) -> bool:
	return relic != null and relic.effect == effect and relic.active_for(weapon)


# --- Frame ------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if is_dead():
		return
	caster.regen_mult = ArmorPerks.value(&"still_water") if _perk(&"still_water") else 1.0
	caster.regen_mult *= curse(&"dim_mind", 1.0)
	caster.cooldown_mult = ArmorPerks.value(&"quickcast") if _perk(&"quickcast") else 1.0
	caster.cost_mult = 1.0 + build.mod(BuildEvents.MOD_SPELL_COST)   # step 241: Mana Coal
	caster.hit_mult = maxf(0.0, 1.0 + build.mod(BuildEvents.MOD_HIT_MP))   # step 538
	if barrier > 0.0 and build.locked(BuildEvents.LOCK_NO_BARRIER):
		barrier = 0.0   # Kindled Fang: anything that slipped past gain_barrier (a spell's ward) is gone
	_stack_t = maxf(_stack_t - delta, 0.0)
	if _stack_t <= 0.0:
		_stack_n = 0
	caster.tick(delta)
	_tick_perks(delta)
	_cast_lock = maxf(_cast_lock - delta, 0.0)
	chip_dmg_t = maxf(chip_dmg_t - delta, 0.0)
	_disk_cd = maxf(_disk_cd - delta, 0.0)
	_throw_cd = maxf(_throw_cd - delta, 0.0)
	_read_menu_input()
	var dir := Vector3.ZERO
	if camera_rig:
		dir = camera_rig.to_world(PlayerInput.move_vector(player_id))
	_move_dir = dir
	_update_aim(delta)
	_update_guard(delta)
	var slow := move_mult()
	if guarding:
		slow = Tuning.GUARD_MOVE_MULT
	_jolt_t = maxf(_jolt_t - delta, 0.0)
	# The slowdowns ease in and out so the pace never snaps (it read as a stutter).
	_slow_cur = move_toward(_slow_cur, slow, Tuning.MOVE_EASE * delta)
	slow = _slow_cur
	if _jolt_t > 0.0:
		slow = 0.0   # staggered by a jolt (you can still raise your guard)
	# The air pace comes on at takeoff and carries out of a landing (step 278).
	if not is_on_floor() and _airborne:
		_air_mult = Tuning.JUMP_AIR_MULT
	else:
		_air_mult = move_toward(_air_mult, 1.0, Tuning.LAND_CARRY_EASE * delta)
	var air := _air_mult
	# Walking velocity speeds up, stops and turns at set rates (Tuning "Player feel"), not at once.
	_walk_vel = MoveFeel.step_velocity(_walk_vel, dir * move_speed() * slow * air, delta)
	if ride != null:   # step 623: the leaf sets your pace over the water; you still jump, guard and strike
		_shove = Vector3.ZERO
		_walk_vel = ride.drive(self, dir if _jolt_t <= 0.0 else Vector3.ZERO, delta)
	if _throw_t > 0.0:
		_throw_t -= delta
		_walk_vel = _throw   # thrown along a fixed arc: no steering until you land
		if _throw_t < 0.0 or (_throw_t < 0.9 * _throw_total and is_on_floor()):
			_throw_t = 0.0
	velocity.x = _walk_vel.x + _shove.x
	velocity.z = _walk_vel.z + _shove.z
	_shove = _shove.move_toward(Vector3.ZERO, 30.0 * delta)
	_terrain_t -= delta
	if _terrain_t <= 0.0:
		terrain_mult = 1.0
	var hooked := ride == null and _update_tool(delta)
	if not hooked:
		_update_jump(delta)
	var yaw_was := rotation.y
	if _aim_on and not _mouse_aim:
		face(_aim_vector(), delta, 22.0)   # aiming with a stick: face the aim, strafe
	elif _mouse_aim and _jolt_t <= 0.0:
		var m := _mouse_direction()
		if m != Vector3.ZERO:
			face(m, delta, 22.0)
	elif ride != null:
		face(ride.heading(), delta, 9.0)
	elif dir.length() > 0.1:
		_face_walk(dir, delta)
	var turn := myth.zero.turn_cap() * delta   # step 742: the Clock Hand is slow to turn
	if turn < TAU:
		rotation.y = yaw_was + clampf(angle_difference(yaw_was, rotation.y), -turn, turn)
	move_and_slide()
	# Walls and slopes take their share of the walk (so you do not push into a wall at full speed).
	_walk_vel = Vector3.ZERO if hooked else Vector3(velocity.x - _shove.x, 0.0, velocity.z - _shove.z)
	_update_landing()
	if ride == null:   # carried is not running
		_tick_ember_trail()
		_tick_run(delta)

	_swing_cd = maxf(_swing_cd - delta, 0.0)
	_combo_idle += delta
	if _combo_idle > weapon.combo_reset:
		_combo_index = 0

	if PlayerInput.pressed(player_id, "relic_next"):
		next_relic()
	if PlayerInput.pressed(player_id, "weapon_swap"):
		swap_favourite()
	_read_spell_buttons()
	for i in Tuning.QUICK_SLOTS:
		if PlayerInput.pressed(player_id, "disk%d" % (i + 1)):
			use_disk(i)
	if PlayerInput.pressed(player_id, "disk_next"):
		disk_slot = (disk_slot + 1) % Tuning.QUICK_SLOTS
		var id: StringName = progress.inventory.quick_slots[disk_slot]
		notify.emit("Quick slot %d: %s" % [disk_slot + 1, "empty" if id == &"" else progress.inventory.disk_defs[id].display_name])
	if PlayerInput.pressed(player_id, "disk"):
		use_disk(disk_slot)
	_read_attack(delta)


## The attack button: a press strikes, holding it charges, and letting go of a full charge lands the charged blow.
func _read_attack(delta: float) -> void:
	var attack := PlayerInput.action(player_id, "attack")
	var pressed_now := Input.is_action_just_pressed(attack)
	if guarding or _lens_on:
		if guarding and _holding:   # step 724: a Siege Board keeps the charge
			links.keep(_hold / charge_needed())
		if not Input.is_action_pressed(attack):
			links.resume = false
		_holding = false
		_hold = 0.0
		_attack_buf = 0.0
	elif pressed_now:
		_holding = true
		_hold = links.start() * charge_needed()
		links.resume = false
		_charge_spell = -1
		if build.mod(BuildEvents.MOD_CHARGE_READY) > 0.0:   # step 241 (Loaded Parry): this charge starts full
			_hold = charge_needed()
			build.consume(BuildEvents.MOD_CHARGE_READY)
		_attack_buf = Tuning.ATTACK_BUFFER   # a press a little early still counts
	# Fire the (possibly buffered) attack on the first legal frame; the buffer runs out unused.
	if _attack_buf > 0.0:
		if _swing_cd <= 0.0 and _cast_lock <= 0.0 and _jolt_t <= 0.0:
			_attack_buf = 0.0
			attack_once()
		else:
			_attack_buf = maxf(_attack_buf - delta, 0.0)
	if links.resume and not guarding and not _lens_on and not pressed_now:   # step 724: attack held all through the guard
		if Input.is_action_pressed(attack):
			_holding = true
			_hold = links.resumed() * charge_needed()
		else:
			links.resume = false
	if guarding or pressed_now or _lens_on:
		pass
	elif _holding and Input.is_action_pressed(attack):
		_hold += delta
		if myth.zero.hold(_hold):   # step 742: the Clock Hand burns as long as you hold
			_update_charge_ring()
			return
		# Holding for a charged blow: draw back into a wind-up and hold it (anticipation).
		if _hold > 0.2 and model and model.current_action() == "" and _swing_cd <= 0.0:
			animate(moves().windup, 60.0)
		if _charge_spell >= 0 and _hold >= charge_needed() and _jolt_t <= 0.0:
			_let_go_charged(_charge_spell)
	elif _holding and myth.zero.let_go():
		_holding = false
		_hold = 0.0
	elif _holding:
		_holding = false
		if _charge_spell >= 0 and _hold < charge_needed():
			if not cast(caster.spell_in(_charge_spell)) and model and model.current_action() == moves().windup:   # let go early: the plain spell
				animate("recover")
			_charge_spell = -1
		elif _hold >= charge_needed() and _jolt_t <= 0.0:
			charge_attack()
		elif model and model.current_action() == moves().windup:
			animate("recover")
		_hold = 0.0
	_update_charge_ring()
	_show_prime_ready()


## Jump: a hop with a bit more speed in the air; a short grace after leaving a ledge, a press just
## before landing still jumps, letting go early cuts the jump short, a little hang at the top and
## a heavier fall (Tuning "Player feel").
func _update_jump(delta: float) -> void:
	_lowg_t = maxf(_lowg_t - delta, 0.0)
	if is_on_floor():
		_coyote = Tuning.JUMP_COYOTE
		_airborne = false
		velocity.y = 0.0
	else:
		_coyote = maxf(_coyote - delta, 0.0)
		var hang := _lowg if _lowg_t > 0.0 else 1.0
		velocity.y -= MoveFeel.gravity(GRAVITY, velocity.y * hang, _airborne) / (hang * hang) * delta
	if _launch > 0.0:
		# Thrown up (a spore vent): applied here, after the floor zeroes the fall speed, and never
		# cut short by letting go of jump.
		velocity.y = _launch
		_launch = 0.0
		_coyote = 0.0
		_jump_buf = 0.0
		_airborne = true
		_jump_cut_done = true
		_leave_ground()
		return
	var jump_action := PlayerInput.action(player_id, "jump")
	if Input.is_action_just_pressed(jump_action):
		_jump_buf = Tuning.JUMP_BUFFER
	else:
		_jump_buf = maxf(_jump_buf - delta, 0.0)
	if _jump_buf > 0.0 and _coyote > 0.0 and not guarding and _jolt_t <= 0.0:
		velocity.y = Tuning.JUMP_SPEED / (_lowg if _lowg_t > 0.0 else 1.0)   # low gravity: same height, longer hang
		if not JobGround.live.is_empty():
			velocity.y *= JobGround.spring(global_position)   # off a Cloudmaw's puff of cloud (step 580)
		_coyote = 0.0
		_jump_buf = 0.0
		_jump_cut_done = false
		_airborne = true
		_leave_ground()
		Sfx.play("whoosh", global_position + Vector3(0, 0.5, 0), -12.0, 1.4, true)
	elif _airborne and not _jump_cut_done and velocity.y > 0.0 and not Input.is_action_pressed(jump_action):
		velocity.y *= Tuning.JUMP_CUT   # let go early: a short hop
		_jump_cut_done = true


## The Tool action (step 299, R4-02): uses the selected tool; tool_next cycles the owned ones. Returns true
## while the Starhook owns this frame (flying or hanging: no walking, gravity or jump). The hook is not an
## escape: it needs an anchor the region placed, and it never starts while guarding, jolted or Bound; a jolt
## or Bind arriving mid-flight lets go. You are hit as usual all the way (no dodge, GDD 03).
func _update_tool(delta: float) -> bool:
	if PlayerInput.pressed(player_id, "tool_next") and not _hook.active():
		var id := progress.cycle_tool()
		var t := ToolItem.find(id)
		if t:
			notify.emit("Tool: %s" % t.display_name)
	var blocked := guarding or _jolt_t > 0.0 or statuses.has(Enums.Status.BIND)
	if progress.tool_selected == ToolItem.STARHOOK and progress.owns_tool(ToolItem.STARHOOK):
		_ensure_hook_fx()
	if _hook.active():
		if _jolt_t > 0.0 or statuses.has(Enums.Status.BIND):
			_end_hook()
			return false
		var use := PlayerInput.pressed(player_id, "tool") and not guarding
		if use:
			_hook.last_end = "press seen while hooked (%s, %.2f s of hang left)" % ["hang" if _hook.phase == Starhook.Phase.HANG else "flight", _hook.hang_time_left()]
		if use and _hook.phase == Starhook.Phase.HANG:
			_try_hook()
		elif use:
			_hook.queue_press()
		elif _hook.phase == Starhook.Phase.HANG and PlayerInput.pressed(player_id, "jump"):
			_hook.last_end = "let go"
			_end_hook()   # drop now instead of waiting the hang out: a plain fall, no hop
			return false
		var was := _hook.phase
		var v := _hook.drive(global_position, delta)
		if was == Starhook.Phase.FLY and _hook.phase == Starhook.Phase.HANG:
			_hook_latched()
			if _hook.take_queued():
				_try_hook()
		if not _hook.active():
			_end_hook()
			return false
		velocity = v
		if _hook.anchor:
			var to := _hook.anchor.global_position - global_position
			if Vector2(to.x, to.z).length() > 0.3:
				face(Vector3(to.x, 0, to.z).normalized(), delta, 14.0)
		return true
	if is_on_floor():
		_hook.landed()
	if PlayerInput.pressed(player_id, "tool"):
		_hook.last_end = "press seen: blocked %s (guard %s, jolt %.2f), tool %s" % [blocked, guarding, _jolt_t, progress.tool_selected]
	_miss_t = maxf(_miss_t - delta, 0.0)
	if not blocked and progress.tool_selected == ToolItem.STARHOOK and PlayerInput.pressed(player_id, "tool"):
		if not _try_pull() and not _try_hook():
			_hook_missed()
		return _hook.active()
	return false


## The way the Starhook looks: where the stick points if it is held, else where you face (the mouse turns you to it).
func _tool_facing() -> Vector3:
	if not _mouse_aim and _move_dir.length() > 0.3:
		return Vector3(_move_dir.x, 0.0, _move_dir.z).normalized()
	return -global_transform.basis.z.slide(Vector3.UP).normalized()


## What a Tool press would take now with the Starhook: {} for nothing, else {"at": world point, "pull": bool, "node"}.
## The mark on the screen (HookFx) and the press ask the same question, so the mark never lies.
func hook_target() -> Dictionary:
	if not is_inside_tree() or progress == null or progress.tool_selected != ToolItem.STARHOOK or not progress.owns_tool(ToolItem.STARHOOK) \
			or guarding or _jolt_t > 0.0 or statuses.has(Enums.Status.BIND) or is_dead():
		return {}
	if not _hook.active():
		var t := _pull_target()
		if t != null:
			return {"at": t.global_position + Vector3(0, 1.0 if t is Enemy else 0.0, 0), "pull": true, "node": t}
	var a := _anchor_target()
	return {} if a == null else {"at": a.global_position, "pull": false, "node": a}


## How far the camera leans for the Starhook (flat, world): toward the marked star, or the one you fly to or hang from when no
## next one is marked. Nothing in a fight's pull range: a boss is framed already, and an enemy is near.
func hook_look() -> Vector3:
	if ride != null:
		return Vector3.ZERO   # the ride leans the view itself (ride_look)
	var at := Vector3.INF
	if is_instance_valid(_hook_fx) and not _hook_fx.target.is_empty() and is_instance_valid(_hook_fx.target.node) and not _hook_fx.target.pull:
		at = (_hook_fx.target.node as Node3D).global_position
	elif _hook.active() and hook_anchor() != null:
		at = hook_anchor().global_position
	if not at.is_finite():
		return Vector3.ZERO
	var d := at - global_position
	d.y = 0.0
	return (d * Tuning.HOOK_LOOK_SHARE).limit_length(Tuning.HOOK_LOOK_MAX)


## The same for the leaf you ride (step 623), well ahead along the lane; from the bank beside one, a look at where it goes.
func ride_look() -> Vector3:
	return (ride.heading() if ride != null else ride_glimpse) * Tuning.RIDE_LOOK


## Whether something carries you, so your legs stand still at any speed (CreatureModel asks).
func is_carried() -> bool:
	return ride != null


## The hook has you: the line goes taut (a ring, a small bob of the view).
func _hook_latched() -> void:
	if not is_inside_tree():
		return
	Sfx.play("hook_latch", global_position + Vector3(0, 1.4, 0), -4.0, 1.0 + 0.06 * mini(_hook.chain - 1, 4), true)   # a chain climbs
	if is_instance_valid(_hook.anchor):   # a crater's star may burn out as you reach it
		_hook.anchor.grabbed()
	if camera_rig and camera_rig.has_method("dip"):
		camera_rig.dip(Tuning.LAND_DIP_MAX * 0.35)


## A press with nothing in reach: a dry swish and a word, so it never feels like a dead button.
func _hook_missed() -> void:
	if not is_inside_tree() or not progress.owns_tool(ToolItem.STARHOOK) or _miss_t > 0.0:
		return
	_miss_t = 0.8
	Sfx.play("whoosh", global_position + Vector3(0, 0.8, 0), -14.0, 0.8, true)
	popup_text("Nothing in reach", Color(0.7, 0.8, 0.9))


## The Starhook's pull (step 311, R4-06): tears a Starshell Sentinel's shell off, or pulls a light object to you.
## It moves the thing, never you. Returns whether something was pulled (then no zip this press).
func _pull_target() -> Node3D:
	if not is_inside_tree() or Sim.ms() * 0.001 < _pull_ready:
		return null
	var cands: Array = get_tree().get_nodes_in_group("enemies") + get_tree().get_nodes_in_group(ShellPlate.GROUP)
	return Starhook.pick_pull(get_world_3d(), global_position, _tool_facing(), cands)


func _try_pull() -> bool:
	if not is_inside_tree() or not progress.owns_tool(ToolItem.STARHOOK):
		return false
	var t := _pull_target()
	if t == null:
		return false
	var from_at := t.global_position + Vector3(0, 1.0 if t is Enemy else 0.0, 0)
	var ok := false
	if t is Enemy:
		ok = Ascended1.tear_shell(t as Enemy, self)
	elif t.has_method("hook_pulled"):
		ok = bool(t.hook_pulled(self))
	if ok:
		_hook.last_end = "pulled %s at %s (instead of a hook)" % [t.name, t.global_position]
		_pull_ready = Sim.ms() * 0.001 + Tuning.HOOK_PULL_CD
		_ensure_hook_fx()
		_hook_fx.yank(from_at)
		Sfx.play("hook_throw", global_position + Vector3(0, 0.8, 0), -6.0, 0.85, true)
		get_tree().call_group("camera_rig", "add_trauma", 0.12)
	return ok


var _pull_ready := 0.0   # seconds (engine time) when the next pull may start


## The anchor a press would fly to now (never the one you hang from), or null.
func _anchor_target() -> StarAnchor:
	return Starhook.pick(get_world_3d(), global_position, _tool_facing(),
		get_tree().get_nodes_in_group(StarAnchor.GROUP), _hook.anchor if is_instance_valid(_hook.anchor) else null)


func _try_hook() -> bool:
	if not is_inside_tree() or not progress.owns_tool(ToolItem.STARHOOK):
		return false
	var a := _anchor_target()
	if a == null:
		_hook.last_end = "no anchor in reach from %s facing %s" % [global_position, _tool_facing()]
		return false
	_hook.begin(a, global_position)
	_jump_buf = 0.0
	_throw_t = 0.0
	_ensure_hook_fx()
	Sfx.play("hook_throw", global_position + Vector3(0, 0.8, 0), -6.0, 1.0, true)
	return true


## The hook's line and its mark: made the first time the tool is in hand.
func _ensure_hook_fx() -> void:
	if is_instance_valid(_hook_fx) or not is_inside_tree():
		return
	_hook_fx = HookFx.new()
	_hook_fx.player = self
	add_child(_hook_fx)


## The hook lets go (hang over, wall, jolt, Bind): a plain fall, never a double jump or a hard landing.
func _end_hook() -> void:
	_hook.cancel()
	# The fall is steered from its first step (a share of a run the way you hold), not started from a dead stop.
	var held := Vector3(_move_dir.x, 0.0, _move_dir.z)
	_walk_vel = held.limit_length(1.0) * move_speed() * Tuning.HOOK_LET_GO if held.length() > 0.1 and _jolt_t <= 0.0 else Vector3.ZERO
	velocity = _walk_vel
	_airborne = true
	_jump_cut_done = true
	_coyote = 0.0
	_fall_speed = 0.0


## The anchor the Starhook is flying to or hanging from (null when idle), and whether it is hanging.
func hook_anchor() -> StarAnchor:
	return _hook.anchor if is_instance_valid(_hook.anchor) else null   # a crater's anchor may expire mid-hang (step 331)


func hook_hanging() -> bool:
	return _hook.phase == Starhook.Phase.HANG


## How the last hook ended or why a press started none (a debug line for the bots).
func hook_last_end() -> String:
	return _hook.last_end


## Seconds of hang left before the hook lets go (0 when not hanging); the bots read it to log how late a chain press was.
func hook_hang_left() -> float:
	return _hook.hang_time_left()


## True while the Starhook flies or hangs you (tests, the bot).
func is_hooked() -> bool:
	return _hook.active()


## A low-gravity zone (MoonHazard): for the next 0.25 s jumps hang `hang` times as long and peak at the same
## height (jump speed / hang, gravity / hang squared). Zones call it every tick; leaving one lets it lapse.
func set_low_gravity(hang: float) -> void:
	_lowg = hang
	_lowg_t = 0.25


## The hang multiplier now in force (1.0 outside a zone; tests read it).
func low_gravity() -> float:
	return _lowg if _lowg_t > 0.0 else 1.0


## Thrown straight up at `vy` m/s (a spore-vent lift; step 124). Applied on the next jump update.
func launch(vy: float) -> void:
	_launch = vy


## Thrown along a fixed arc (a launch pad; step 217): up at `vy`, flat at `flat` m/s for `seconds`.
func launch_arc(vy: float, flat: Vector3, seconds: float) -> void:
	_launch = vy
	_throw = Vector3(flat.x, 0.0, flat.z)
	_throw_t = seconds + 0.1
	_throw_total = seconds + 0.1


## Vertical speed waiting to be applied by launch() (tests read it).
func pending_launch() -> float:
	return _launch


## The frame you touch down after a real fall: dust, a soft step sound, a dip of the view.
func _update_landing() -> void:
	var on_floor := is_on_floor()
	if not on_floor and _marker == null and is_inside_tree():
		_marker = LandingMarker.new()
		_marker.player = self
		add_child(_marker)
	if _marker:
		_marker.track()
	if not on_floor:
		_fall_speed = maxf(_fall_speed, -velocity.y)
	elif not _was_on_floor:
		if _fall_speed >= Tuning.LAND_MIN_SPEED:
			_land(_fall_speed)
		_fall_speed = 0.0
	else:
		_fall_speed = 0.0
	_was_on_floor = on_floor


func _land(speed: float) -> void:
	var at := global_position
	var puff := GroundFx.dust(0.35)
	get_parent().add_child(puff)
	puff.global_position = at + Vector3(0, 0.08, 0)
	puff.restart()
	puff.get_tree().create_timer(puff.lifetime + 0.3).timeout.connect(puff.queue_free)
	var strength := clampf(speed / Tuning.LAND_DIP_SPEED, 0.3, 1.5)
	_on_stepped(at, 0.8 * strength)   # the surface's own step sound, soft (a synthesised sound)
	if speed >= Tuning.LAND_DIP_SPEED and camera_rig and camera_rig.has_method("dip"):
		camera_rig.dip(Tuning.LAND_DIP_MAX * clampf((speed - Tuning.LAND_DIP_SPEED) / 8.0 + 0.5, 0.0, 1.0))


## A teleport (respawn, travel, a new scene): no walking momentum or sliding model carries over.
## Step 250 (plan row T1b, Ember Trail): while the tree rule holds (Hastened), a fire patch every EmberTrail.SPACING run.
func _tick_ember_trail() -> void:
	if build == null or build.mod(BuildEvents.MOD_EMBER_TRAIL) <= 0.0 or not is_on_floor():
		_trail_from = Vector3.INF
		return
	var here := Vector3(global_position.x, 0.0, global_position.z)
	if _trail_from == Vector3.INF or here.distance_to(_trail_from) > 6.0:
		_trail_from = here   # a fresh start (or a teleport): the first patch comes after a run
		return
	if here.distance_to(_trail_from) >= EmberTrail.SPACING:
		_trail_from = here
		EmberTrail.lay(self, global_position)


## Set down on `at` with nothing left of how you came (step 386, FallReturn): no speed, no hook, no hard landing.
func set_down(at: Vector3) -> void:
	if _hook.active():
		_hook.cancel()
	WorldPos.place(self, at)
	velocity = Vector3.ZERO
	_shove = Vector3.ZERO
	_throw_t = 0.0
	_launch = 0.0
	_jump_buf = 0.0
	_fall_speed = 0.0
	snap_visual()


func snap_visual() -> void:
	if ride != null:
		ride.let_go(self)
	_walk_vel = Vector3.ZERO
	_air_mult = 1.0
	super.snap_visual()


## Share of run speed right now: aiming a gun strafes (Tuning.AIM_STRAFE_SPEED); a swing or cast
## and a held charge slow the walk (SWING_MOVE_MULT, WINDUP_MOVE_MULT); otherwise 1.
func move_mult() -> float:
	if _aim_on:   # step 511: a gun's aim only, not a lens's
		var extra := build.mod(BuildEvents.MOD_AIM_SPEED) if build != null and not _lens_on else 0.0
		return minf(Tuning.AIM_STRAFE_SPEED * (1.0 + extra), 1.0)
	if _swing_cd > 0.0 or _cast_lock > 0.0:
		return Tuning.SWING_MOVE_MULT
	return Tuning.WINDUP_MOVE_MULT if _hold > 0.25 else 1.0


# --- Gun aim mode ------------------------------------------------------------------

## True while the Aim button is held with a gun (the Shot and Blast families); melee ignores it.
func is_aiming() -> bool:
	return _aim_on


## Step 527: aiming a gun (not carrying light with a lens, nor a wand: step 535).
func is_aiming_gun() -> bool:
	return _aim_on and not _lens_on and not (weapon != null and weapon.uses_wisdom())


## Step 527: how much wider than the gun's own your blasts are.
func blast_mult() -> float:
	return maxf(0.2, 1.0 + build.mod(BuildEvents.MOD_BLAST_WIDTH)) if build != null else 1.0


func _aim_vector() -> Vector3:
	return Vector3(-sin(aim_yaw), 0.0, -cos(aim_yaw))


## Holding Aim with a gun: the right stick turns the aim (and, for a lobbed or burst round, moves
## the landing point nearer or farther); with the mouse the cursor is the aim. The camera follows
## behind the aim (CameraRig). Releasing goes back to running, eased by the move share.
func _update_aim(delta: float) -> void:
	_lens.tick(delta)
	var gun := weapon != null and weapon.ranged and PlayerInput.aim_held(player_id) and _jolt_t <= 0.0
	var lens := _lens_wanted()
	var want := gun or lens
	var was_gun := is_aiming_gun()
	if want and not _aim_on:
		aim_yaw = rotation.y
		aim_dist = clampf(weapon.reach * 0.6, 3.0, weapon.reach) if weapon != null else 8.0
		_ensure_reticle()
	_aim_on = want
	_lens_on = lens and not gun
	if was_gun and not gun:
		_focus = {}
		if build != null:
			build.fire(BuildEvents.AIM_END, {"result": {}})
	if not _aim_on:
		return
	var mouse_dir := _mouse_direction() if _mouse_aim else Vector3.ZERO
	if mouse_dir != Vector3.ZERO:
		aim_yaw = atan2(-mouse_dir.x, -mouse_dir.z)
		aim_dist = _mouse_distance()
	else:
		var st := PlayerInput.aim_stick(player_id) * GameSettings.aim_speed_mult()
		aim_yaw -= st.x * Tuning.AIM_TURN_SPEED * delta
		aim_dist -= st.y * Tuning.AIM_DIST_SPEED * delta
	aim_dist = clampf(aim_dist, 3.0, Tuning.LENS_RANGE if _lens_on else weapon.reach)
	if _lens_on:
		_lens.apply(lens_beam(), delta)
		if not is_instance_valid(_lens_fx) and is_inside_tree():
			_lens_fx = LensFx.new()
			_lens_fx.player = self
			add_child(_lens_fx)


## Whether the Sunlens is selected and its button is held, and nothing stops it: not while swinging or casting
## (the same as aiming a gun), guarding, jolted, Bound or flying on the Starhook. It costs no MP.
func _lens_wanted() -> bool:
	if progress == null or progress.tool_selected != ToolItem.SUNLENS or not progress.owns_tool(ToolItem.SUNLENS):
		return false
	if guarding or _jolt_t > 0.0 or statuses.has(Enums.Status.BIND) or _hook.active() or _swing_cd > 0.0 or _cast_lock > 0.0:
		return false
	return Input.is_action_pressed(PlayerInput.action(player_id, "tool"))


## True while the Sunlens beam is out (tests, the reticle).
func is_lens_on() -> bool:
	return _lens_on


## The beam as it is now: SunLens.trace from the chest along the aim.
func lens_beam() -> Dictionary:
	var from := global_position + Vector3(0, Tuning.LENS_HEIGHT, 0)
	return SunLens.trace(get_world_3d(), from, _aim_vector(), get_tree().get_nodes_in_group(SunLens.MIRRORS),
		get_tree().get_nodes_in_group(SunLens.TARGETS), get_tree().get_nodes_in_group("enemies"))


func _ensure_reticle() -> void:
	if is_instance_valid(_reticle) or not is_inside_tree():
		return
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	_reticle = AimReticle.new()
	_reticle.player = self
	_reticle.visible = false
	layer.add_child(_reticle)


## True while a stick aim steers the camera (with the mouse the cursor aims, the camera stays).
func aim_drives_camera() -> bool:
	return _aim_on and not _mouse_aim


## Whether this gun sends a shell to a chosen distance and bursts there (Lobber, Launcher).
func _ground_aimed() -> bool:
	return weapon != null and weapon.blast_radius > 0.0 and weapon.pellets <= 1


## What the reticle shows: where the shot will reach. {point, ground, from, enemy, ring, radius}.
## A straight gun: the first body or wall on the line within range. A lobbed or burst round: the
## landing point, with the blast radius, and the enemy (if any) in reach of it.
func aim_target() -> Dictionary:
	if _lens_on:
		var b := lens_beam()
		return {"point": b.end, "ground": Vector3(b.end.x, _ground_y(b.end), b.end.z), "from": b.points[0],
			"enemy": null, "ring": false, "radius": 0.0, "beam": b.points, "lit": b.hits.size() > 0,
			"progress": SunLens.progress_of(b.hits)}
	var aim := _aim_direction()
	var from := global_position + Vector3(0, 0.9, 0)
	var reach := minf(aim_dist, weapon.reach) if _ground_aimed() else weapon.reach
	var wall := Projectile.first_wall(get_world_3d(), from, from + aim * reach)
	var stop := reach if wall == Vector3.INF else Vector2(wall.x - from.x, wall.z - from.z).length()
	var hit_enemy: Combatant = null
	var best := INF
	if weapon.lob:
		stop = reach   # the shell arcs over walls and bodies
	else:
		for e in get_tree().get_nodes_in_group("enemies"):
			var c := e as Combatant
			if c == null or c.is_dead() or c.hit_radius() < 0.0:
				continue
			var to: Vector3 = c.global_position - global_position
			to.y = 0.0
			var along := to.dot(aim)
			var r := c.hit_radius()
			var perp := (to - aim * along).length()
			if along < 0.0 or perp > r:
				continue
			var t := along - sqrt(maxf(r * r - perp * perp, 0.0))
			if t <= stop and t < best:
				best = t
				hit_enemy = c
		if hit_enemy != null:
			stop = best
	var point := from + aim * stop
	if _ground_aimed():
		if weapon.lob:
			for e in get_tree().get_nodes_in_group("enemies"):
				var c := e as Combatant
				if c != null and not c.is_dead() and c.hit_radius() >= 0.0 \
						and c.global_position.distance_to(Vector3(point.x, c.global_position.y, point.z)) <= weapon.blast_radius * blast_mult() + c.hit_radius():
					hit_enemy = c
					break
	return {"point": point, "ground": Vector3(point.x, _ground_y(point), point.z), "from": from,
		"enemy": hit_enemy, "ring": _ground_aimed(), "radius": weapon.blast_radius * blast_mult()}


## The ground height under `at` (the player's feet if no floor is found).
func _ground_y(at: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(at.x, global_position.y + 4.0, at.z), Vector3(at.x, global_position.y - 6.0, at.z))
	q.collide_with_areas = false
	var skip: Array[RID] = []
	for i in 4:
		q.exclude = skip
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			break
		if hit.collider is StaticBody3D:
			return hit.position.y + 0.03
		skip.append(hit.rid)
	return global_position.y + 0.03


## Walking: turn quickly, and whip round fast on a reversal (Tuning "Player feel").
func _face_walk(dir: Vector3, delta: float) -> void:
	var yaw := atan2(-dir.x, -dir.z)
	if absf(angle_difference(rotation.y, yaw)) > deg_to_rad(Tuning.FACE_REVERSE_SNAP_DEG):
		face(dir, delta, Tuning.FACE_REVERSE_TURN_SPEED)   # a quick whip round, not a one-frame pop
	else:
		face(dir, delta, Tuning.FACE_TURN_SPEED)


## Mouse and keyboard: the cursor decides where you face. Pads, and a keyboard with no mouse
## movement, keep facing the way you walk.
func _input(event: InputEvent) -> void:
	if player_id != 0:
		return
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		_mouse_aim = true
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		_mouse_aim = false


## The flat direction from you to the ground under the cursor, or ZERO if it can't be found.
func _mouse_direction() -> Vector3:
	var d := _mouse_ground() - global_position
	d.y = 0.0
	return d.normalized() if d.length() > 0.3 else Vector3.ZERO


## How far the cursor's ground point is from you (flat, m).
func _mouse_distance() -> float:
	var d := _mouse_ground() - global_position
	d.y = 0.0
	return d.length()


## The ground point under the cursor (at chest height), or `global_position` if it can't be found.
func _mouse_ground() -> Vector3:
	var cam: Camera3D = camera_rig.camera if camera_rig else null
	if cam == null or not is_inside_tree():
		return global_position
	var vp := get_viewport()
	var pos := vp.get_mouse_position()
	if not vp.get_visible_rect().has_point(pos):
		return global_position
	var from := cam.project_ray_origin(pos)
	var ray := cam.project_ray_normal(pos)
	if absf(ray.y) < 0.001:
		return global_position
	var t := (global_position.y + 0.9 - from.y) / ray.y
	if t < 0.0:
		return global_position
	return from + ray * t


func _read_menu_input() -> void:
	if PlayerInput.pressed(player_id, "menu"):
		menu_requested.emit(self)
	if PlayerInput.pressed(player_id, "interact"):
		interact_requested.emit(self)


## A normal attack: a melee combo hit or a shot, depending on the weapon.
func attack_once() -> void:
	if _aim_on and not _mouse_aim:
		rotation.y = aim_yaw   # aiming with a stick: the shot goes where the aim is
	elif _mouse_aim:
		var m := _mouse_direction()
		if m != Vector3.ZERO:
			rotation.y = atan2(-m.x, -m.z)   # the blow goes where the cursor is, at once
	elif camera_rig:
		var s := camera_rig.to_world(PlayerInput.move_vector(player_id))
		if s.length() > 0.3:
			rotation.y = atan2(-s.x, -s.z)   # on a pad or keys the blow goes where the stick points
	if weapon.ranged and not weapon.uses_wisdom():
		shoot()
	else:
		swing()   # a wand too: its blows are bolts (step 535)


# --- Melee -------------------------------------------------------------------------

## Every blow, shot and draw starts here: nothing else for `seconds`. Returns the swing's number, for _land_heavy.
func _start_swing(seconds: float) -> int:
	_swing_cd = seconds
	_swing_no += 1
	_heavy_landed = false
	return _swing_no


## Step 709: a finisher, a heavy weapon's blow or a charged blow has landed (hit or miss). A late one never frees the swing after it.
func _land_heavy(swing_no: int) -> void:
	if swing_no == _swing_no:
		_heavy_landed = true


## The blow lands on the swing's contact frame (CreatureModel.CONTACT), a few frames after the
## press: a short anticipation, then the hit, the hitstop and the sparks all at once.
func swing() -> void:
	var mult: float = weapon.combo[_combo_index]
	var finisher := _combo_index == weapon.combo.size() - 1
	var cap := int(build.mod(BuildEvents.LOCK_COMBO_CAP))   # step 241 (Avalanche): the combo restarts after hit `cap`
	var capped := cap > 0 and cap < weapon.combo.size()
	if capped:
		finisher = false
	var pitch := SfxHits.combo_pitch(_combo_index, finisher)
	# Each family has its own moves (MoveSets): which swing this hit is, and how long it takes.
	var action := MoveSets.combo_action(weapon.family, _combo_index, weapon.combo.size())
	_combo_index = (_combo_index + 1) % weapon.combo.size()
	if capped and _combo_index >= cap:
		_combo_index = 0
	var swing_no := _start_swing(weapon.swing_time * (1.6 if finisher else 1.0) / (1.0 + stats.speed / 2000.0) / attack_speed())
	_combo_idle = 0.0
	# Long enough for the key poses to hold a few frames and read; the next press cuts it short.
	var length := MoveSets.length(action, _swing_cd)
	animate(action, length)
	var heavy := finisher or weapon.type in [Enums.WeaponType.BLUNT, Enums.WeaponType.CRUSH] or weapon.swing_time >= 0.5
	# The family's own swing (step 50), climbing through the combo; a finisher adds the heavy rush.
	Sfx.play(SfxHits.swing_sound(weapon.family, heavy), global_position + Vector3(0, 1, 0), -9.0, pitch, true)
	if finisher:
		Sfx.play("whoosh_heavy", global_position + Vector3(0, 1, 0), -20.0, 0.85, true)
	var serial := _swing_serial
	if not await _until_contact(action, length) or serial != _swing_serial:
		return   # gone, or a jolt cut the swing short
	if finisher or weapon.weight() == 2:
		_land_heavy(swing_no)
	if weapon.ranged:   # step 535: a wand throws the blow
		Latch.shake(self, 2 if finisher else 1)
		build.fire(BuildEvents.ATTACK, {"finisher": finisher})
		var to := _aim_direction()
		_throw_bolt(_bolt_from(to), to, mult, {"finisher": finisher, "pitch": pitch})
		_prime_melee(mult)
		if finisher and _relic_is(RelicDef.Effect.ECHO_FINISHER):
			_echo_star(mult * relic.power)
		return
	_show_arc(weapon.reach, weapon.color, 0.55 if finisher else 0.35)
	Latch.shake(self, 2 if finisher else 1)   # leeches on you lose their grip (step 127)
	_hit_pitch = pitch
	_finishing = finisher
	build.fire(BuildEvents.ATTACK, {"finisher": finisher})
	links.begin()
	var any_hit := _melee_hits(mult, weapon.reach, weapon.arc_degrees)
	if finisher and any_hit:
		_heavy_spent()
	links.over(finisher, false)
	_finishing = false
	_hit_pitch = 1.0
	_prime_melee(mult)
	if finisher:
		_finisher_effect(mult)
	if finisher and _relic_is(RelicDef.Effect.ECHO_FINISHER):
		_echo(mult * relic.power)
	if any_hit:
		if model and serial == _swing_serial:
			model.bite(weapon.family, finisher)
		_hitstop(BlowFeel.pause(weapon.hitstop, finisher, finisher_scale(), _killed))
		_shake(0.22 * finisher_scale() if finisher else 0.12)


## Where a wand's bolts start: the star's place, brought down to the height bolts fly at.
func _bolt_from(dir: Vector3) -> Vector3:
	var tip := staff_head() - global_position
	tip.y = 0.0
	return global_position + Vector3(0, 0.9, 0) + (tip if tip.length() > 0.3 and tip.length() < 1.6 and tip.normalized().dot(dir) > 0.7 else dir * 0.8)


## Step 535: one bolt of a wand. Its hit is a weapon hit like any blade's (HIT, FINISHER, CHARGED), never a gun's round (no `_shot`) nor a
## spell's. `how`: {finisher, charged, pitch}, what the blow that threw it was.
func _throw_bolt(from: Vector3, dir: Vector3, mult: float, how: Dictionary) -> void:
	var big: bool = how.get("finisher", false) or how.get("echo", false)
	var bolt := Projectile.fire(get_parent(), from, dir, weapon.projectile_speed, weapon.reach, _bolt_hit.bind(mult, how), weapon.color, false,
		0.26 if big else 0.18)
	RoundFx.attach(bolt, dir, weapon.family, 1.6 if big else 1.0)
	FinisherFx.flash(get_parent(), from, FinisherFx.PALE, 0.6 if big else 0.35, 0.08)
	if big:
		Sfx.play("finish_star", from, -6.0, 1.0, true)


func _bolt_hit(t: Combatant, mult: float, how: Dictionary) -> void:
	var was := [_finishing, _charged_blow, _hit_pitch, _shot]
	_finishing = how.get("finisher", false)
	_charged_blow = how.get("charged", false)
	_hit_pitch = how.get("pitch", 1.0)
	_shot = {}
	var star := _finishing
	if how.get("echo", false):
		t.popup_text("echo", Color(0.7, 0.9, 1.0))
	links.bolt = how
	if not how.get("echo", false):
		links.begin()
	var result := weapon_strike(t, mult)
	links.bolt = {}
	if _finishing or _charged_blow:
		_spend_stoke()
	if not how.get("echo", false):
		links.over(_finishing or _charged_blow, _charged_blow, how)
	if _charged_blow:
		links.charged_landed()
	_finishing = was[0]
	_charged_blow = was[1]
	_hit_pitch = was[2]
	_shot = was[3]
	if star:
		if not result.blocked:
			caster.give(caster.form_mp * Tuning.WAND_STAR_MP)
		_hitstop(weapon.hitstop)
		_shake(0.12)


## Twin Chime on a wand (step 536): a second, weaker star after the first. As with every echo it is no finisher, so it pays no MP.
func _echo_star(mult: float) -> void:
	await get_tree().create_timer(0.15).timeout
	if not is_dead() and is_inside_tree():
		_throw_echo(mult)


func _throw_echo(mult: float) -> void:
	if weapon == null or not (weapon.ranged and weapon.uses_wisdom()):
		return   # swapped away meanwhile
	var to := _aim_direction()
	_throw_bolt(_bolt_from(to), to, mult, {"echo": true})


## The wand's full hold: bolts for everyone in front, shared out nearest the aim first. With nobody there they fan out.
func _throw_volley(mult: float) -> void:
	var base := _aim_vector() if _aim_on else forward()
	var half := deg_to_rad(Tuning.WAND_VOLLEY_ARC * 0.5)
	var there: Array = []
	for e in get_tree().get_nodes_in_group("enemies"):
		var c := e as Combatant
		if c == null or c.is_dead() or c.hit_radius() < 0.0:
			continue
		var to := c.global_position - global_position
		to.y = 0.0
		var off := base.angle_to(to.normalized()) if to.length() > 0.1 else 0.0
		if to.length() - c.hit_radius() <= weapon.reach and off <= half:
			there.append([off, c])
	there.sort_custom(func(a, b): return a[0] < b[0])
	var side := base.cross(Vector3.UP)
	var n := Tuning.WAND_VOLLEY
	var how := {"charged": true, "load": links.blow_load}   # one for the whole volley: what it spends, it spends once
	for i in n:
		var k := (i + 1) / 2 * (1 if i % 2 == 1 else -1)   # 0, 1, -1, 2, -2: the middle first
		var from := global_position + Vector3(0, 0.9, 0) + base * (0.9 - 0.12 * absi(k)) + side * 0.42 * k
		var dir := base.rotated(Vector3.UP, -half * 0.8 * k / (n / 2))
		if not there.is_empty():
			dir = there[i % there.size()][1].global_position - from
			dir.y = 0.0
			dir = dir.normalized() if dir.length() > 0.1 else base
		_throw_bolt(from, dir, mult * Tuning.WAND_VOLLEY_POWER, how)


## Waits for an action's contact frame. False if the blow no longer happens (knocked out, gone).
func _until_contact(action: String, length: float) -> bool:
	var wait := CreatureModel.contact_time(action, length) if model else 0.0
	if wait > 0.0 and is_inside_tree():
		await get_tree().create_timer(wait).timeout
	return is_inside_tree() and not is_dead()


func _melee_hits(mult: float, reach: float, arc: float, can_block: bool = true) -> bool:
	_hit_breakables(reach, arc)
	_killed = false
	var any := false
	var impact := impact_point(reach)
	var hits: Array = []
	for e in get_tree().get_nodes_in_group("enemies"):
		var enemy := e as Combatant
		if enemy and not enemy.is_dead() and _in_blow(enemy, reach, arc, impact):
			hits.append(enemy)
	if weapon.family == "Lance" and hits.size() > 1:
		# Skewer: nearest first, each one further down the line takes more.
		var f := forward()
		hits.sort_custom(func(a: Combatant, b: Combatant) -> bool:
			return (a.global_position - global_position).dot(f) < (b.global_position - global_position).dot(f))
	var n := 0
	for enemy in hits:
		var bonus := 0.0
		if weapon.family == "Lance":
			bonus = minf(Tuning.LANCE_SKEWER_STEP * n, Tuning.LANCE_SKEWER_MAX)
		weapon_strike(enemy, mult * (1.0 + bonus), can_block)
		any = true
		n += 1
	if weapon.impact_radius > 0.0:
		_show_ring_at(impact, weapon.impact_radius, Color(1.0, 0.8, 0.45))
	return any


## Whether a blow reaches a target, by the weapon's shape (GDD 04): Pierce thrusts hit a straight
## line out to their reach, everything else an arc; Crush heads (and Breakers) also hit all
## round the spot where they land.
func _in_blow(target: Combatant, reach: float, arc: float, impact: Vector3) -> bool:
	if weapon.impact_radius > 0.0:
		var to := target.global_position - impact
		to.y = 0.0
		if to.length() <= weapon.impact_radius + target.hit_radius():
			return true
	if weapon.line_width > 0.0 and arc < 360.0:
		return _in_line(target, reach, weapon.line_width)
	return _in_arc(target, reach, arc)


## A straight line ahead: along forward up to `reach`, within half of `width` either side.
func _in_line(target: Combatant, reach: float, width: float) -> bool:
	var to := target.global_position - global_position
	to.y = 0.0
	var f := forward()
	var along := to.dot(f)
	var r := target.hit_radius()
	if along < -0.3 or along > reach + r:
		return false
	return (to - f * along).length() <= width * 0.5 + r


## Where a Crush head lands for a blow of this reach.
func impact_point(reach: float) -> Vector3:
	return global_position + forward() * reach * 0.8


# --- Prime effects (GDD 04) -------------------------------------------------------------

## Whether attacks count towards the every-4th-attack effect: a Prime at +3 or more that kept it (step 160: the +3 slot may hold the
## rule option instead).
func _prime_counts() -> bool:
	return weapon_item != null and weapon_item.prime and PrimeUpgrade.effects_unlocked(weapon_item.prime_level) >= 1 and PrimeEffects.chosen(weapon_item, 0) == 0


## Step 730: the next attack is the one with the effect. The weapon shows it (`_show_prime_ready`).
func prime_ready() -> bool:
	return _prime_counts() and (_prime_count + 1) % Implicits.prime_every(weapon_item) == 0


## Read from the state every frame, never switched by an event: a swap, a new form or the Forge can't leave it lit.
func _show_prime_ready() -> void:
	var on := 1.0 if prime_ready() and not is_dead() else 0.0
	if on == _ready_lit:
		return
	_ready_lit = on
	for m in _prime_looks:
		m.set_shader_parameter("ready", on)


## Counts a Prime attack. Returns the effect tier that fires on this attack: 0 = none,
## 1 = the +3 effect, 3 = the +10 version of it.
func _prime_tick() -> int:
	if not _prime_counts():
		return 0
	var unlocked := PrimeUpgrade.effects_unlocked(weapon_item.prime_level)
	_prime_count += 1
	if _prime_count % Implicits.prime_every(weapon_item) != 0:
		return 0
	return 3 if unlocked >= 3 and PrimeEffects.chosen(weapon_item, 2) == 0 else 1


func _prime_melee(mult: float) -> void:
	var tier := _prime_tick()
	if tier == 0:
		return
	prime_procs += 1
	var big := 1 if tier >= 3 else 0
	if weapon.type not in [Enums.WeaponType.CRUSH, Enums.WeaponType.CAST]:   # theirs sound when they land
		PrimeFx.sound(weapon.type, global_position)
	match weapon.type:
		Enums.WeaponType.SLASH:
			var angles := [0.0] if tier < 3 else [-20.0, 0.0, 20.0]
			var sz: Array = Tuning.PRIME_WAVE_SIZE.get(weapon.family, Tuning.PRIME_WAVE_SIZE_DEFAULT)
			var seen := {}   # step 727: up close all three waves meet one enemy; only the first lands in full
			for a in angles:
				var dir := forward().rotated(Vector3.UP, deg_to_rad(a))
				var wave := Projectile.fire(get_parent(), global_position + Vector3(0, 0.9, 0) + dir * 0.6, dir, 22.0, sz[0],
					func(t: Combatant): _prime_wave_hit(t, mult, seen),
					Color(1.0, 0.85, 0.5), true, 0.45)
				wave.hit_radius = sz[1]
				ShotFx.attach(wave, dir, "prime_wave", _shot_element(), sz[2])
				PrimeFx.ride(wave, 0.55 * sz[2])
		Enums.WeaponType.BLUNT:
			var r: float = Tuning.PRIME_QUAKE_RADIUS[big]
			PrimeFx.shockwave(get_parent(), global_position, r)
			for e in get_tree().get_nodes_in_group("enemies"):
				var enemy := e as Combatant
				if enemy and not enemy.is_dead() and _in_arc(enemy, r, 360.0):
					weapon_strike(enemy, mult * Tuning.PRIME_QUAKE_POWER[big], false)
		Enums.WeaponType.PIERCE:
			# A spike of aether flies straight on down the thrust's line.
			var dir := forward()
			var spike := Projectile.fire(get_parent(), global_position + Vector3(0, 0.9, 0) + dir * 0.6, dir, 26.0,
				Tuning.PRIME_SPIKE_RANGE[big], func(t: Combatant): weapon_strike(t, mult * Tuning.PRIME_SPIKE_POWER[big]),
				Color(0.75, 0.95, 1.0), true, 0.2)
			ShotFx.attach(spike, dir, "prime_spike", _shot_element())
			PrimeFx.ride(spike, 0.28)
		Enums.WeaponType.CRUSH:
			_aftershock(impact_point(weapon.reach), Tuning.PRIME_AFTERSHOCK_RADIUS[big], mult * Tuning.PRIME_QUAKE_POWER[big])
		Enums.WeaponType.FORCE:
			# A force palm: a cone of pressure thrown out ahead.
			var r: float = Tuning.PRIME_PALM_RANGE[big]
			PrimeFx.palm(get_parent(), global_position, forward(), r, Tuning.PRIME_PALM_ARC)   # the cone that hits, not the weapon's own arc
			for e in get_tree().get_nodes_in_group("enemies"):
				var enemy := e as Combatant
				if enemy and not enemy.is_dead() and _in_arc(enemy, r, Tuning.PRIME_PALM_ARC):
					weapon_strike(enemy, mult * Tuning.PRIME_QUAKE_POWER[big], false)
		Enums.WeaponType.CAST:
			_call_star(Tuning.PRIME_STAR_RADIUS[big], mult * Tuning.PRIME_QUAKE_POWER[big])


func _prime_wave_hit(t: Combatant, mult: float, seen: Dictionary) -> void:
	var again := seen.has(t.get_instance_id())
	seen[t.get_instance_id()] = true
	weapon_strike(t, mult * Tuning.PRIME_WAVE_POWER * (Tuning.PRIME_WAVE_AGAIN if again else 1.0))


## Cast's Prime (step 536): a star falls on whoever the blow was meant for, wherever they have got to, and bursts. It comes from above, so
## nothing that stops shots stops it. With nobody there it falls just ahead.
func _call_star(radius: float, mult: float) -> void:
	var target := _aim_target()
	var ref: WeakRef = weakref(target) if target != null else null
	var at := global_position + forward() * minf(weapon.reach, 3.0)
	RoundFx.falling_star(get_parent(), at, target, weapon.color, Tuning.PRIME_STAR_DELAY)
	await get_tree().create_timer(Tuning.PRIME_STAR_DELAY).timeout
	if is_dead() or not is_inside_tree() or weapon == null:
		return
	var now = ref.get_ref() if ref != null else null
	var lands: Vector3 = now.global_position if now != null else at
	PrimeFx.mark(get_parent(), lands, radius * 0.6)
	PrimeFx.sound(Enums.WeaponType.CAST, lands)
	_star_lands(lands, radius, mult)


func _star_lands(at: Vector3, radius: float, mult: float) -> void:
	Sfx.play("finish_star", at + Vector3(0, 0.3, 0), -8.0, 0.75, true)
	FinisherFx.aether_burst(get_parent(), at, radius)
	for e in get_tree().get_nodes_in_group("enemies"):
		var enemy := e as Combatant
		if enemy == null or enemy.is_dead() or enemy.hit_radius() < 0.0:
			continue
		var to := enemy.global_position - at
		to.y = 0.0
		if to.length() <= radius + enemy.hit_radius():
			weapon_strike(enemy, mult, false)


## Every family's last combo hit carries an effect of its weapon type: Blunt and Crush heave the
## ground (a quake that hurts everything round the landing spot), Slash throws a crescent wave,
## Pierce runs a spike down the line, Force a pressure cone.
func _finisher_effect(mult: float) -> void:
	var fs := finisher_scale()
	match weapon.type:
		Enums.WeaponType.BLUNT, Enums.WeaponType.CRUSH:
			var at := impact_point(weapon.reach)
			var r: float = Tuning.FINISH_QUAKE_RADIUS
			_shake(0.45)
			await get_tree().create_timer(Tuning.FINISH_QUAKE_DELAY).timeout
			if is_dead() or not is_inside_tree():
				return
			Sfx.play("finish_quake", at + Vector3(0, 0.2, 0), -3.0, 1.0, true)
			FinisherFx.quake(get_parent(), Vector3(at.x, global_position.y, at.z), r)
			_shake(0.3 * fs)
			for e in get_tree().get_nodes_in_group("enemies"):
				var enemy := e as Combatant
				if enemy == null or enemy.is_dead():
					continue
				var to := enemy.global_position - at
				to.y = 0.0
				if to.length() <= r + enemy.hit_radius():
					weapon_strike(enemy, mult * Tuning.FINISH_QUAKE_POWER, false)
		Enums.WeaponType.SLASH:
			var dir := forward()
			Sfx.play("finish_wave", global_position + Vector3(0, 0.9, 0), -6.0, 1.0, true)
			var sz: Array = Tuning.FINISH_WAVE_SIZE.get(weapon.family, Tuning.FINISH_WAVE_SIZE_DEFAULT)
			var half: float = sz[1] * fs
			var wave := Projectile.fire(get_parent(), global_position + Vector3(0, 0.9, 0) + dir * 0.6, dir, 22.0, sz[0] * fs,
				func(t: Combatant): weapon_strike(t, mult * Tuning.FINISH_WAVE_POWER, false),
				Color(1.0, 0.85, 0.5), true, 0.45)
			wave.hit_radius = half   # the hit area is the drawn crescent (about 1.9 m wide at scale 1)
			FinisherFx.crescent_wave(wave, dir, FinisherFx.GOLD, (2.0 * (half + 0.4)) / 1.9)
		Enums.WeaponType.PIERCE:
			var dir := forward()
			Sfx.play("finish_spike", global_position + Vector3(0, 0.9, 0), -6.0, 1.0, true)
			var spike := Projectile.fire(get_parent(), global_position + Vector3(0, 0.9, 0) + dir * 0.6, dir, 24.0,
				Tuning.FINISH_SPIKE_RANGE * fs, func(t: Combatant): weapon_strike(t, mult * Tuning.FINISH_SPIKE_POWER, false),
				Color(0.75, 0.95, 1.0), true, 0.2)
			FinisherFx.needle(spike, dir)
		Enums.WeaponType.CAST:
			_burst_look(Tuning.FINISH_BURST_RADIUS)
			_shake(0.3 * fs)
			for e in get_tree().get_nodes_in_group("enemies"):
				var enemy := e as Combatant
				if enemy and not enemy.is_dead() and _in_arc(enemy, Tuning.FINISH_BURST_RADIUS, 360.0):
					weapon_strike(enemy, mult * Tuning.FINISH_BURST_POWER, false)
		Enums.WeaponType.FORCE:
			Sfx.play("finish_palm", global_position + Vector3(0, 0.9, 0), -5.0, 1.0, true)
			var pr: float = Tuning.FINISH_PALM_RANGE * fs
			FinisherFx.pressure_cone(get_parent(), global_position, forward(), pr)
			for e in get_tree().get_nodes_in_group("enemies"):
				var enemy := e as Combatant
				if enemy and not enemy.is_dead() and _in_arc(enemy, pr, Tuning.PRIME_PALM_ARC * 1.5):
					weapon_strike(enemy, mult * Tuning.FINISH_PALM_POWER, false)


## The staff's foot driven in: the burst round you and its sound (step 528).
func _burst_look(radius: float) -> void:
	Sfx.play("finish_burst", global_position + Vector3(0, 0.3, 0), -4.0, 1.0, true)
	FinisherFx.aether_burst(get_parent(), global_position, radius)
	ShotBreak.in_radius(get_tree(), global_position, radius)


## W5: how big this weapon's combo finisher is (effect, hit area, shake, hitstop): 1.4x at base, +10%
## per grade above Alpha, capped so it never hides an enemy telegraph.
func finisher_scale() -> float:
	var g := int(weapon.grade) if weapon else 0
	return minf(Tuning.FINISH_SCALE_BASE * (1.0 + Tuning.FINISH_SCALE_PER_GRADE * g), Tuning.FINISH_SCALE_MAX)


## Crush Prime: the ground where the head landed heaves a moment later.
func _aftershock(at: Vector3, radius: float, mult: float) -> void:
	await get_tree().create_timer(Tuning.PRIME_AFTERSHOCK_DELAY).timeout
	if is_dead() or not is_inside_tree():
		return
	PrimeFx.aftershock(get_parent(), Vector3(at.x, global_position.y, at.z), radius)
	PrimeFx.sound(Enums.WeaponType.CRUSH, at)
	for e in get_tree().get_nodes_in_group("enemies"):
		var enemy := e as Combatant
		if enemy == null or enemy.is_dead():
			continue
		var to := enemy.global_position - at
		to.y = 0.0
		if to.length() <= radius + enemy.hit_radius():
			weapon_strike(enemy, mult, false)


## Cracked walls (GDD 09): any melee swing that reaches one chips it.
func _hit_breakables(reach: float, arc: float) -> void:
	for n in get_tree().get_nodes_in_group("breakables"):
		# Cracked walls, a commander's war banner (GDD 17 C) and urns (step 40): melee blows reach them.
		var w := n as Node3D
		if w == null or not w.has_method("strike") or w.surface_distance(global_position) > reach:
			continue
		var to := w.global_position - global_position
		to.y = 0.0
		if arc < 360.0 and to.length() > 0.6 and rad_to_deg(forward().angle_to(to.normalized())) > maxf(arc * 0.5, 60.0):
			continue
		# Urns (step 40) smash with a word over them; a Tidepot hiding as one wakes up.
		var note: String = w.break_note() if w.has_method("break_note") else ""
		ShotBreak.stamp(w)   # a relic ring on the same blow doesn't strike it again (step 196)
		break_feedback(w, w.strike(), note)


## The word over a breakable a blow reached (melee here; rounds, spells and relic blasts through
## ShotBreak, step 196).
func break_feedback(w: Node3D, broke: bool, note: String = "") -> void:
	if broke:
		if note != "":
			popup_text(note, Color(0.85, 0.75, 0.6))
		else:
			notify.emit("The wall crumbles! A hidden room..." if w is BreakableWall else "The war banner falls!")
	else:
		popup_text("crack", Color(0.85, 0.75, 0.6))


func _echo(mult: float) -> void:
	await get_tree().create_timer(0.15).timeout
	if is_dead() or not is_inside_tree():
		return
	_echo_blow(mult)


## The second blow of an echo finisher (Drumroll, Echo Edge, Twin Pulse): a pale ring-shaped arc, its own
## hit sound at the contact, and an "echo" tag on the first enemy it reaches, so it reads as a second hit.
## Returns whether it hit anything.
func _echo_blow(mult: float) -> bool:
	_show_arc(weapon.reach, Color(0.7, 0.9, 1.0), 0.45)
	_show_ring_at(impact_point(weapon.reach), maxf(weapon.impact_radius, 1.2), Color(0.7, 0.9, 1.0))
	var first: Combatant = null
	for e in get_tree().get_nodes_in_group("enemies"):
		var c := e as Combatant
		if c and not c.is_dead() and _in_blow(c, weapon.reach, weapon.arc_degrees, impact_point(weapon.reach)):
			first = c
			break
	var any := _melee_hits(mult, weapon.reach, weapon.arc_degrees)
	if any:
		Sfx.play("whoosh_heavy", global_position + Vector3(0, 1, 0), -8.0, 1.5, true)
		if first != null and is_instance_valid(first):
			first.popup_text("echo", Color(0.7, 0.9, 1.0))
	return any


## Resolves one weapon hit on an enemy: damage, crit, block, status, tech.
func weapon_strike(enemy: Combatant, mult: float, can_block: bool = true, sure_crit: bool = false) -> Dictionary:
	var elem: Array = weapon_item.hit_element()
	if _relic_is(RelicDef.Effect.EXECUTE) and enemy.hp < enemy.max_hp * RelicDef.EXECUTE_BELOW:
		mult *= 1.0 + relic.power   # Reaper's Fang / Brand / Lens: the wounded fall harder
		FinisherFx.ricochet_spark(get_parent(), enemy.global_position + Vector3(0, 1.0, 0), forward())
		Sfx.play("finish_ricochet", enemy.global_position + Vector3(0, 1, 0), -10.0, 0.7, true)
	var riptide := _riptide_t > 0.0
	if riptide:
		_riptide_t = 0.0
		can_block = false
		mult *= 1.0 + ArmorPerks.value(&"riptide")
		Sfx.play("finish_ricochet", enemy.global_position + Vector3(0, 1, 0), -8.0, 0.8, true)
		popup_text("Riptide", Color(0.6, 0.85, 1.0))
	if _weave_t > 0.0:
		_weave_t = 0.0
		mult *= 1.0 + ArmorPerks.value(&"spellweave")
		popup_text("Spellweave", Color(0.6, 0.75, 1.0))
	var next := _take_next_hit()   # step 507: Afterimage, Momentum
	mult *= float(next.mult)
	sure_crit = sure_crit or bool(next.crit) or bool(_shot.get("crit", false))
	mult *= _perk_damage_mult(enemy, mult)
	mult *= 1.0 + progress.equipment.power() + (chip_dmg_v if chip_dmg_t > 0.0 else 0.0)   # step 152: Power chips, trigger buffs
	var pre := {"enemy": enemy, "charged": _charged_blow}   # step 241: tree mods, read before the roll
	if not _shot.is_empty():
		var id := enemy.get_instance_id()
		if _shot.seen.has(id):
			_shot.seen[id].first = false
		else:
			_shot.seen[id] = {"first": true, "full": enemy.hp >= enemy.max_hp - 0.5}
		pre["shot"] = _shot
	mult *= maxf(0.0, 1.0 + build.mod(BuildEvents.MOD_HIT_DMG, pre) + links.blow_bonus(_finishing or _charged_blow, _charged_blow, _shot if not _shot.is_empty() else links.bolt, enemy) + myth.hit_bonus(enemy) + _stack_v * _stack_n + focus_bonus(enemy) + _buff_amount(&"war"))
	var magic := weapon.uses_wisdom()   # step 517: a staff or wand
	var expected := DamageCalc.physical(weapon_item.shown_atk(), stats.wisdom if magic else stats.strength,
		progress.tech.get_tech(weapon.type), mult * weapon.damage_scale * (1.0 + elem[1]), enemy.stats.spirit if magic else enemy.stats.defense,
		enemy.stats.get_res(elem[0]))
	var result := DamageCalc.roll(rng, expected, can_block, enemy.stats.speed, stats.speed,
		1.0 if sure_crit else weapon.crit_chance + progress.equipment.crit_bonus() + build.mod(BuildEvents.MOD_CRIT_CHANCE, pre),
		weapon.crit_mult + PrimeUpgrade.crit_dmg_bonus(weapon_item) + build.mod(BuildEvents.MOD_CRIT_DMG, pre))
	# A guard brute's claw (step 39) catches blows and shots from its front, as your shield does.
	var shot_type := weapon.ranged   # guns and a wand's bolts
	if enemy is Enemy and (enemy as Enemy).claw_guards(global_position, shot_type):
		result = (enemy as Enemy).claw_block(result)
		if shot_type and Ascended1.shell_guards(enemy as Enemy, true):
			Ascended1.reflect(enemy as Enemy, self)   # step 311: the shell throws the shot back
	var gained := progress.tech.add_hit(weapon.type, form.is_specialist(weapon.family),
		progress.level, enemy.level, result.blocked, progress.mode, INF, TechProgress.speed_factor(weapon), true)
	_sync_build_rules()
	var ctx := {"enemy": enemy, "result": result, "charged": _charged_blow}
	if pre.has("shot"):
		ctx["shot"] = _shot
	links.struck(enemy, result)
	build.fire(BuildEvents.HIT, ctx)   # family and element statuses ride this (rules from _sync_build_rules)
	if result.crit:
		build.fire(BuildEvents.CRIT, ctx)
	if _finishing:
		build.fire(BuildEvents.FINISHER, ctx)
	if _relic_is(RelicDef.Effect.SPELL_NEXT) and not result.blocked:   # step 536: Kindled Rim
		_rim_hits += 1
		if _rim_hits >= relic.every_n:
			_rim_hits = 0
			ready_spell(relic.display_name, relic.power)
	if _charged_blow:
		build.fire(BuildEvents.CHARGED, ctx)
	if ctx.has("shot") and not _shot.hit and not result.blocked:
		_shot.hit = true
		build.fire(BuildEvents.SHOT_HIT, ctx)
		if _charged_blow:
			links.charged_landed()
	# What the victim hears (Combatant._hit_sound): blades cut, blunt weapons thud, shots pop.
	result["sfx"] = hit_sound(weapon)
	if progress != null and progress.equipment != null:
		result["plate_bonus"] = progress.equipment.lab_chip(&"plate_breaker")   # step 223: Plate Breaker chips
	result["wtype"] = weapon.type   # step 219: Blunt and Crush chip a robot's plates twice as hard
	result["heavy"] = _charged_blow or _finishing   # a sub-thump under it. Step 613: the blow itself, not `mult` (a strong build thumped on every jab)
	result["sfx_pitch"] = _hit_pitch
	enemy.receive(result, self)
	_perk_after_hit(enemy, result)
	if enemy.is_dead():
		build.fire(BuildEvents.KILL, ctx)
	myth.struck(enemy, result)
	if not result.blocked and enemy is Enemy and rng.randf() < stun_chance_on(enemy as Enemy, mult):
		(enemy as Enemy).stun(weapon.stun_time)
		build.fire(BuildEvents.STUN, ctx)   # step 170 (B7): Magmaul's signature builds Fortify from it
	if not weapon.ranged:
		var size := blow_size(weapon, _finishing or _charged_blow)
		ImpactFx.contact(get_parent(), global_position, enemy.global_position, enemy.body_hit_radius(), enemy.scale.y,
			Color(1.0, 0.95, 0.75) if not result.blocked else Color(0.6, 0.8, 1.0), roundi((9 if result.crit else 6) * size), size)
		if enemy.model and BlowFeel.bites(weapon.family):   # step 618
			var foe := enemy as Enemy
			enemy.model.recoil(enemy.global_position - global_position, BlowFeel.recoil(weapon.weight(), _finishing or _charged_blow,
				foe != null and foe.boss_rank != "", foe != null and foe.is_busy(), result.blocked))
	_killed = _killed or enemy.is_dead()
	if not result.blocked:
		caster.on_weapon_hit()   # step 512
	var leech := progress.equipment.leech()
	if leech > 0.0 and result.damage > 0:
		var drunk: float = result.damage * leech * healing_mult()
		hp = minf(hp + drunk, max_hp)
		healed.emit(drunk)
	weapon_hit.emit(enemy, result, gained)
	return result


## The chance this weapon's hit (of multiplier `mult`) stuns `enemy` (GDD 04, Crits and stuns):
## finishers and charged blows stun more (up to double), Elites half as often, bosses never,
## and not again until the enemy's stun guard has worn off.
func stun_chance_on(enemy: Enemy, mult: float) -> float:
	if weapon.stun_chance <= 0.0 or enemy.is_dead() or not enemy.can_be_stunned():
		return 0.0
	var c := weapon.stun_chance * clampf(mult, 1.0, 2.0)
	if enemy.variant >= Enums.Variant.ELITE:
		c *= Tuning.STUN_ELITE_MULT
	return c


## What a weapon's hit sounds like, by its type: blades cut, spears stab, axes thud, hammers
## crunch, shots pop, blasts boom, fists smack.
static func hit_sound(w: WeaponDef) -> String:
	var own := SfxHits.family_sound(w.family, "")
	if own != "":
		return own
	match w.type:
		Enums.WeaponType.PIERCE: return "hit_pierce"
		Enums.WeaponType.BLUNT: return "hit_blunt"
		Enums.WeaponType.CRUSH: return "hit_crush"
		Enums.WeaponType.SHOT: return "hit_shot"
		Enums.WeaponType.BLAST: return "hit_blunt"
		Enums.WeaponType.FORCE: return "hit_force"
		Enums.WeaponType.CAST: return "hit_blunt"
	return "hit_slash"


func _in_arc(target: Node3D, reach: float, arc: float) -> bool:
	var to := target.global_position - global_position
	to.y = 0.0
	if to.length() > reach + (target as Combatant).hit_radius():
		return false
	if to.length() < 0.6 or arc >= 360.0:
		return true
	return rad_to_deg(forward().angle_to(to.normalized())) <= arc * 0.5


# --- Ranged ------------------------------------------------------------------------

func shoot(mult: float = 1.0, force_pierce: bool = false) -> void:
	Latch.shake(self, 2 if mult > 1.0 else 1)   # leeches on you lose their grip (step 127)
	_start_swing(weapon.swing_time / (1.0 + stats.speed / 2000.0) / attack_speed())
	_combo_idle = 0.0
	_shots_fired += 1
	var pull := {"charged": mult > 1.0, "aimed": is_aiming_gun(), "crit": _take_window_shot(), "hit": false, "seen": {}, "n": _shots_fired,
		"load": links.blow_load, "stoke_go": mult > 1.0 or _stoke >= int(ArmorPerks.value(&"stoke", "stacks")) - 1}   # before the specials below change mult
	build.fire(BuildEvents.ATTACK, {"charged": pull.charged})   # step 520: one a pull, so this very shot has the buff
	var shot: String = moves().shot
	animate(shot, MoveSets.length(shot, _swing_cd * (1.4 if mult > 1.0 else 1.0)))
	var pellets := weapon.pellets
	var spread := weapon.spread_degrees
	var tier := _prime_tick()
	var relic_split := _relic_is(RelicDef.Effect.SPLIT_SHOT) and _shots_fired % relic.every_n == 0
	pellets = PrimeUpgrade.rounds(pellets, relic_split, tier >= 3)
	if relic_split:
		spread = maxf(spread, 20.0)
	var radius := weapon.blast_radius * blast_mult()
	if tier >= 1:
		prime_procs += 1
		force_pierce = true
		radius *= Tuning.PRIME_BLAST_GROWTH          # a Blast round bursts wider instead
	if tier >= 3:
		spread = maxf(spread, 15.0)
	if mult > 1.0:
		radius *= 1.25                                # a charged shell bursts wider too
	# Every 3rd shot is the family's special round (the ranged answer to a melee finisher).
	var special := _shots_fired % Tuning.SPECIAL_SHOT_EVERY == 0
	var fam := weapon.family
	if special:
		if fam == "Scattergun":
			pellets = maxi(pellets, 1) * Tuning.SCATTER_SPECIAL_PELLETS
			mult *= Tuning.SCATTER_SPECIAL_POWER
			spread = maxf(spread, 20.0) * 1.4
			Sfx.play("finish_scatter", global_position + Vector3(0, 0.9, 0), -6.0, 1.0, true)
		elif fam == "Rifle":
			Sfx.play("finish_pierce", global_position + Vector3(0, 0.9, 0), -6.0, 1.0, true)
			force_pierce = true
			mult *= Tuning.RIFLE_SPECIAL_POWER
		_shake(0.2)
	var prime_round := tier >= 1
	if prime_round:
		PrimeFx.sound(weapon.type, global_position)
	var heavy := Tuning.PRIME_RIFLE_POWER if tier >= 1 and fam == "Rifle" else 1.0   # step 727: the middle round's
	var aim := _aim_direction()
	var from := global_position + Vector3(0, 0.9, 0) + aim * 0.6
	if special and fam == "Rifle":
		FinisherFx.muzzle(get_parent(), from, aim, FinisherFx.PALE)
		FinisherFx.streak(get_parent(), from, from + aim * weapon.reach, FinisherFx.PALE, 0.1, 0.28)
	elif special and fam == "Scattergun":
		FinisherFx.muzzle(get_parent(), from, aim, FinisherFx.GOLD)
	# The gun's own report (step 50): until now a shot was silent until it landed.
	var report := SfxHits.fire_sound(weapon.family)
	if report != "":
		Sfx.play(report, from, -6.0, 0.92 if mult > 1.0 else 1.0, true)
	if not (special and (fam == "Rifle" or fam == "Scattergun")):
		RoundFx.muzzle(get_parent(), from, aim, weapon.color)   # a small flash on every pull
	var dist := weapon.reach
	if weapon.lob or (_aim_on and _ground_aimed()):
		dist = clampf(_aim_distance(aim), 3.0, weapon.reach)
	if myth.zero.beaming:   # step 742: the Clock Hand's spray, narrowed to a line
		mult *= 1.0 + myth.num(MythicZero.SWEEP)
		dist = myth.num(MythicZero.SWEEP, "reach")
		aim = forward()   # slow to turn
		spread = 0.0
	myth.fired(pull)
	var drops := myth.gloam.drops(pull)   # step 742: Venom Weave's ring
	if drops > 0:
		mult *= pellets * myth.num(MythicGloam.WEAVE)
		pellets = drops
	for i in pellets:
		var ang := 0.0
		if drops > 0:
			ang = TAU * i / drops
		elif pellets > 1:
			ang = deg_to_rad(lerpf(-spread * 0.5, spread * 0.5, i / float(pellets - 1)))
		var dir := aim.rotated(Vector3.UP, ang)
		if weapon.blast_radius > 0.0:
			var blast_round := Projectile.fire_blast(get_parent(), from, dir, weapon.projectile_speed, dist,
				func(at: Vector3):
					_land_round(pull, _blast.bind(at, radius, mult))
					myth.shell_landed(at, radius, pull)
					if _relic_is(RelicDef.Effect.RICOCHET):
						_burst_hop(at, radius, mult)
					if special:
						_special_blast(at, radius, mult),
				weapon.color, weapon.lob, 0.16 if pellets > 1 else 0.24)
			blast_round.burst_radius = maxf(radius, 1.0)
			RoundFx.attach(blast_round, dir, fam)
			if prime_round and i == pellets / 2:
				PrimeFx.ride(blast_round, 0.75, 0.45)
			if weapon.lob:
				blast_round.show_landing(radius)
		else:
			@warning_ignore("integer_division")
			var power := mult * (heavy if i == pellets / 2 and drops == 0 else 1.0)
			var gun_round := Projectile.fire(get_parent(), from, dir, weapon.projectile_speed, weapon.reach,
				func(t: Combatant):
					if drops > 0 and not myth.gloam.first_drop(pull, t):
						return
					_land_round(pull, _gun_hit.bind(t, power, dir, special))
					if _relic_is(RelicDef.Effect.RICOCHET) and not (special and fam == "Handcannon"):
						_ricochet(t, mult * relic.power, relic.every_n, [t])
					if special and fam == "Handcannon":
						_ricochet(t, mult * Tuning.RICOCHET_POWER, Tuning.RICOCHET_BOUNCES, [t]),
				weapon.color, weapon.pierce or force_pierce,
				0.12 if pellets > 1 else 0.18)
			RoundFx.attach(gun_round, dir, fam)
			if prime_round and i == pellets / 2:
				PrimeFx.ride(gun_round, 0.5)


## Lands one round (or burst) of `pull`: what it strikes counts as that pull's, however many were fired since.
func _land_round(pull: Dictionary, strike: Callable) -> void:
	var was_shot := _shot
	var was_charged := _charged_blow
	_shot = pull
	_charged_blow = pull.charged
	links.begin()
	strike.call()
	links.over(pull.charged, pull.charged, pull)
	_shot = was_shot
	_charged_blow = was_charged


## A straight round's hit (step 163): a Rifle round on an enemy mid wind-up is a sure crit (the
## tell is its opening); a Handcannon round pushes a normal enemy back, further on a special or
## charged shot, half as far on Elites.
func _gun_hit(t: Combatant, mult: float, dir: Vector3, special: bool) -> void:
	var e := t as Enemy
	var tell_shot := weapon.family == "Rifle" and e != null and e.is_telling()
	var result := weapon_strike(t, mult, true, tell_shot)
	if tell_shot and result.get("crit", false):
		t.popup_text("Tell shot", Color(0.6, 1.0, 0.9))
		Sfx.play("finish_pierce", t.global_position + Vector3(0, 1, 0), -9.0, 1.3, true)
	if weapon.knockback > 0.0 and e != null and not e.is_dead():
		var dist := weapon.knockback * (Tuning.KNOCKBACK_HEAVY_MULT if special or mult > 1.0 else 1.0)
		if e.variant >= Enums.Variant.ELITE:
			dist *= Tuning.KNOCKBACK_ELITE_MULT
		e.knock(dir, dist)


## Handcannon special: the round jumps from the enemy it hit to the nearest other one in range.
func _ricochet(from_enemy: Combatant, mult: float, bounces: int, hit: Array) -> void:
	if bounces <= 0 or not is_inside_tree():
		return
	var best: Combatant = null
	var best_d := Tuning.RICOCHET_RANGE
	for e in get_tree().get_nodes_in_group("enemies"):
		var c := e as Combatant
		if c == null or c.is_dead() or hit.has(c):
			continue
		var d := c.global_position.distance_to(from_enemy.global_position)
		if d < best_d:
			best_d = d
			best = c
	if best == null:
		return
	var start := from_enemy.global_position + Vector3(0, 0.9, 0)
	var dir := best.global_position - from_enemy.global_position
	dir.y = 0.0
	Sfx.play("finish_ricochet", start, -7.0, 1.0, true)
	var aim_to := best.global_position + Vector3(0, 0.9, 0)
	FinisherFx.ricochet_spark(get_parent(), start, dir.normalized())
	FinisherFx.streak(get_parent(), start, aim_to, Color(1.0, 0.9, 0.55), 0.07, 0.22)
	var shot := Projectile.fire(get_parent(), start, dir.normalized(), weapon.projectile_speed * 1.3, best_d + 2.0,
		func(t: Combatant):
			weapon_strike(t, mult, false)
			var seen := hit.duplicate()
			seen.append(t)
			_ricochet(t, mult, bounces - 1, seen),
		Color(1.0, 0.95, 0.6), false, 0.14)
	RoundFx.attach(shot, dir.normalized(), "Handcannon")
	# It starts inside the enemy it came from: that one is already hit, or the round ends at once.
	for h in hit:
		if is_instance_valid(h):   # one it killed may be gone already
			shot._hit[h.get_instance_id()] = true


## The extra a special blast round does where it burst, by family.
func _special_blast(at: Vector3, radius: float, mult: float) -> void:
	match weapon.family:
		"Launcher":   # cluster: three bomblets burst round the shell
			await get_tree().create_timer(0.15).timeout
			Sfx.play("finish_cluster", at + Vector3(0, 0.4, 0), -5.0, 1.0)
			for i in 3:
				if not is_inside_tree():
					return
				var off := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 3.0 + Sim.share() * 0.5) * radius * 0.9
				FinisherFx.bomblet(get_parent(), at + off, radius * 0.6)
				_blast(at + off, radius * 0.6, mult * Tuning.CLUSTER_POWER)
		"Lobber":     # a second, wider burst
			await get_tree().create_timer(Tuning.AFTERBURST_DELAY).timeout
			if is_inside_tree() and not is_dead():
				_shake(0.2)
				Sfx.play("finish_afterburst", at + Vector3(0, 0.4, 0), -4.0, 1.0)
				FinisherFx.afterburst(get_parent(), at, radius * 1.4, weapon.color)
				_blast(at, radius * 1.4, mult * Tuning.AFTERBURST_POWER)
		"Burner":     # the ground keeps burning
			FinisherFx.ground_fire(get_parent(), at, radius * 0.9, 0.5 * Tuning.FIRE_PULSES + 0.3)
			DeepLight.fire(get_tree(), at, radius * 0.9, 0.5 * Tuning.FIRE_PULSES + 0.3)   # step 451
			for i in Tuning.FIRE_PULSES:
				await get_tree().create_timer(0.5).timeout
				if not is_inside_tree() or is_dead():
					return
				Sfx.play("finish_fire", at + Vector3(0, 0.3, 0), -8.0, 1.0 + 0.08 * i)
				_blast(at, radius * 0.9, mult * Tuning.FIRE_PULSE_POWER)


## A Blast round bursts (GDD 04): everything within the radius takes the hit.
func _blast(at: Vector3, radius: float, mult: float) -> void:
	if not is_inside_tree():
		return
	_show_ring_at(at, radius, weapon.color)
	FinisherFx.flash(get_parent(), at + Vector3(0, 0.6, 0), weapon.color.lightened(0.4), radius * 0.8, 0.16)
	Sfx.play(SfxHits.blast_sound(weapon.family), at + Vector3(0, 0.5, 0), -3.0 if radius > 1.5 else -9.0,
		1.0 if radius > 1.5 else 1.25)
	ShotBreak.in_radius(get_tree(), at, radius)   # secret walls and rot bulbs in the burst (step 196)
	var rocket := weapon.family == "Launcher"
	if rocket and radius >= weapon.blast_radius * blast_mult():   # the rocket's own fireball (not the bomblets'): a column, a wide shock ring, sparks
		FinisherFx.afterburst(get_parent(), at, radius, weapon.color)
	_killed = false
	var any := false
	var downed: Array = []
	for e in get_tree().get_nodes_in_group("enemies"):
		var enemy := e as Combatant
		if enemy == null or enemy.is_dead():
			continue
		var to := enemy.global_position - at
		to.y = 0.0
		if to.length() <= radius + enemy.hit_radius():
			weapon_strike(enemy, mult)
			any = true
			if enemy.is_dead():
				downed.append(enemy)
	if any and radius > 1.5:
		_shake(0.28 if rocket else 0.18)
	if rocket:
		for d in downed:
			if Sim.share() < Tuning.SHRAPNEL_CHANCE:
				_shrapnel(d.global_position, mult * Tuning.SHRAPNEL_POWER)


## Launcher: an enemy the burst killed blows apart, and its shrapnel hits every other enemy near it.
## Shrapnel kills do not blow apart in turn (no chains).
func _shrapnel(at: Vector3, mult: float) -> void:
	await get_tree().create_timer(0.12).timeout
	if not is_inside_tree() or weapon == null:
		return
	var mid := at + Vector3(0, 0.6, 0)
	Sfx.play("finish_cluster", mid, -5.0, 0.9)
	FinisherFx.bomblet(get_parent(), at, Tuning.SHRAPNEL_RADIUS * 0.35)
	for i in 8:   # fragments flying out
		var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0 + randf() * 0.4)
		FinisherFx.streak(get_parent(), mid, mid + dir * Tuning.SHRAPNEL_RADIUS * randf_range(0.6, 1.0),
			Color(1.0, 0.75, 0.4), 0.05, 0.2)
	if shrapnel_hit(at, mult) > 0:
		_shake(0.15)


## The shrapnel's hits: every living, visible enemy within SHRAPNEL_RADIUS of `at`. Returns how many.
func shrapnel_hit(at: Vector3, mult: float) -> int:
	var mid := at + Vector3(0, 0.6, 0)
	var n := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		var enemy := e as Combatant
		if enemy == null or enemy.is_dead() or enemy.hit_radius() < 0.0:
			continue
		var to := enemy.global_position - at
		to.y = 0.0
		if to.length() <= Tuning.SHRAPNEL_RADIUS + enemy.hit_radius():
			FinisherFx.streak(get_parent(), mid, enemy.global_position + Vector3(0, 0.9, 0),
				Color(1.0, 0.85, 0.5), 0.07, 0.22)
			weapon_strike(enemy, mult, false)
			n += 1
	return n


## How far a lobbed round should fly along `aim` (full range if nothing is there). A big body
## (the Leviathan) is aimed at by its near side, not its centre, and an enemy is in the cone if
## any of its body is, so the blast lands on the part of it that is in reach (playtest B6).
## Hidden targets (submerged or buried: hit_radius < 0) are never aimed at.
func _aim_distance(aim: Vector3) -> float:
	if _aim_on:
		return clampf(aim_dist, 3.0, weapon.reach)   # the reticle's ring is where it lands
	var best := weapon.reach
	for e in get_tree().get_nodes_in_group("enemies"):
		var c := e as Combatant
		if c == null or c.is_dead() or c.hit_radius() < 0.0:
			continue
		var to: Vector3 = c.global_position - global_position
		to.y = 0.0
		var d := to.length()
		var r := c.hit_radius()
		if d - r > weapon.reach:
			continue
		var tol := maxf(deg_to_rad(10.0), asin(clampf(r / maxf(d, 0.1), 0.0, 0.9)))
		if d < 0.1 or aim.angle_to(to / d) < tol:
			best = minf(best, maxf(d - r * 0.5, 0.0))
	return best


## Soft aim: snap to the nearest enemy within 25° of facing and in range (any part of its body in
## reach counts; a hidden one, submerged or buried, is skipped).
func _aim_direction() -> Vector3:
	var best := _aim_target()
	if best:
		var to := best.global_position - global_position
		to.y = 0.0
		return to.normalized()
	return _aim_vector() if _aim_on else forward()


## Who soft aim snaps to (null = nobody).
func _aim_target() -> Combatant:
	var best: Combatant = null
	var base := forward()
	var best_angle := deg_to_rad(25.0)
	if _aim_on:
		base = _aim_vector()
		best_angle = deg_to_rad(Tuning.AIM_ASSIST_DEG)   # aiming: only a light snap
	for e in get_tree().get_nodes_in_group("enemies"):
		var c := e as Combatant
		if c == null or c.hit_radius() < 0.0:
			continue
		var to: Vector3 = e.global_position - global_position
		to.y = 0.0
		if to.length() - c.hit_radius() > weapon.reach:
			continue
		var a := base.angle_to(to.normalized())
		if a < best_angle:
			best_angle = a
			best = c
	return best


# --- Charge attack -------------------------------------------------------------------

func charge_attack() -> void:
	if charged_cast(0):   # step 528: a staff lets your first spell go instead, if it can
		return
	_combo_index = 0
	links.launch()
	var swing_no := _start_swing(weapon.swing_time * 1.8 / attack_speed())
	var mult := Tuning.CHARGE_MULT
	if weapon.ranged and not weapon.uses_wisdom():
		_pay_for_charge()
		shoot(mult)   # step 163: only the Rifle pierces (its own rounds); the Handcannon pushes harder
		return
	# The family's charged blow, straight out of the held wind-up.
	var action: String = moves().charge
	var length := MoveSets.charge_length(action)
	animate(action, length)
	Sfx.play(SfxHits.swing_sound(weapon.family, true), global_position + Vector3(0, 1, 0), -7.0, 0.85, true)
	Sfx.play("whoosh_heavy", global_position + Vector3(0, 1, 0), -12.0, 0.8, true)
	var serial := _swing_serial
	if not await _until_contact(action, length) or serial != _swing_serial:
		return
	_land_heavy(swing_no)
	if weapon.ranged:   # step 535: a wand's volley
		Latch.shake(self, 2)
		_pay_for_charge()
		build.fire(BuildEvents.ATTACK, {"charged": true})
		Sfx.play("finish_star", global_position + Vector3(0, 1, 0), -5.0, 0.8, true)
		_throw_volley(mult)
		_shake(0.2)
		return
	_show_arc(weapon.reach * 1.15, Color(1.0, 0.95, 0.6), 0.7)
	Latch.shake(self, 2)
	_charged_blow = true
	_pay_for_charge()
	build.fire(BuildEvents.ATTACK, {"charged": true})
	var arc := minf(weapon.arc_degrees + 60.0, 360.0)
	if weapon.type == Enums.WeaponType.CAST:   # step 528: with no spell to let go, the staff's own blast, all round you
		arc = 360.0
		_burst_look(weapon.reach * 1.15)
	links.begin()
	var any := _melee_hits(mult, weapon.reach * 1.15, arc)
	myth.charge_swung()
	if any:
		_heavy_spent()
	links.over(true, true)
	if _perk(&"groundbreaker"):
		_groundbreaker()
	if _relic_is(RelicDef.Effect.QUAKE_RING):
		_show_ring(relic.radius, Color(0.9, 0.7, 0.3))
		ShotBreak.in_radius(get_tree(), global_position, relic.radius)
		for e in get_tree().get_nodes_in_group("enemies"):
			var enemy := e as Combatant
			if enemy and not enemy.is_dead() and _in_arc(enemy, relic.radius, 360.0):
				weapon_strike(enemy, mult * relic.power, false)
				any = true
	if _relic_is(RelicDef.Effect.CHAIN_ARC):
		any = _chain_arc(mult * relic.power) or any
	if _relic_is(RelicDef.Effect.VORTEX):
		any = _vortex(mult * relic.power) or any
	if _relic_is(RelicDef.Effect.WIND_WAVE):
		# W4: a wide wave (half-width WIND_WAVE_HALF_WIDTH) that pierces every enemy in line, shoves each
		# back a little and gives hitstop per enemy; walls stop it, SHOTS_PASS walls don't.
		var wave_dir := forward()
		var gust := Projectile.fire(get_parent(), global_position + Vector3(0, 0.9, 0), wave_dir, 22.0,
			relic.radius, func(t: Combatant): _wind_wave_hit(t, mult * relic.power, wave_dir), Color(0.7, 1.0, 1.0),
			true, 0.45)
		gust.hit_radius = WIND_WAVE_HALF_WIDTH
		Sfx.play("whoosh_heavy", global_position + Vector3(0, 1, 0), -6.0, 1.3, true)
		ShotFx.attach(gust, wave_dir, "seam_wave" if weapon.line_width <= 0.0 else "gale_gust", _shot_element())
	_charged_blow = false
	if any:
		links.charged_landed()   # last, so the ward it may raise isn't counted in its own blow
		if model and serial == _swing_serial:
			model.bite(weapon.family, true)
		_hitstop(BlowFeel.pause(weapon.hitstop, true, finisher_scale(), _killed) + BlowFeel.lost(weapon.family, action, length) / Tuning.HITSTOP_SCALE)
		_shake(maxf(0.3, 0.22 * finisher_scale()))


## Step 511 (Blood Price): what a charged blow costs, as it goes off.
func _pay_for_charge() -> void:
	pay_hp(max_hp * build.mod(BuildEvents.MOD_CHARGE_COST))


## Spends HP, never the last point. A price, not a hit: it doesn't touch wards or set off what reacts to being hurt.
## Returns what it took.
func pay_hp(amount: float) -> float:
	var cost := clampf(amount, 0.0, maxf(hp - 1.0, 0.0))
	if cost > 0.0:
		hp -= cost
		popup_text("-%d HP" % maxi(1, roundi(cost)), Color(1.0, 0.45, 0.4))
	return cost


## Stormneedle / Arc Lattice: from the nearest enemy the blow reached, the charge jumps on to the next
## nearest (within relic.radius of the last), relic.every_n times, striking each for `power`.
func _chain_arc(power: float) -> bool:
	var at := impact_point(weapon.reach * 1.15)
	var hit: Array = []
	var from := at
	for i in relic.every_n:
		var best: Combatant = null
		var best_d := relic.radius if i > 0 else weapon.reach * 1.15 + relic.radius
		for e in get_tree().get_nodes_in_group("enemies"):
			var c := e as Combatant
			if c == null or c.is_dead() or hit.has(c):
				continue
			var d := c.global_position.distance_to(from)
			if d < best_d:
				best_d = d
				best = c
		if best == null:
			break
		var to := best.global_position + Vector3(0, 0.9, 0)
		FinisherFx.streak(get_parent(), from + Vector3(0, 0.9, 0), to, Color(0.6, 0.85, 1.0), 0.07, 0.25)
		Sfx.play("finish_ricochet", to, -8.0, 1.2 - 0.08 * i, true)
		weapon_strike(best, power * (1.0 - 0.1 * i), false)
		hit.append(best)
		from = best.global_position
	return not hit.is_empty()


## Undertow Maul / Sinkhole Seal: everything within relic.radius of where the blow lands is dragged in to
## it (bosses and brutes are not moved), then struck for `power`. The pull sets up the next swing.
func _vortex(power: float) -> bool:
	var at := impact_point(weapon.reach * 1.15)
	_show_ring_at(at, relic.radius, Color(0.6, 0.5, 1.0))
	Sfx.play("whoosh_heavy", at, -6.0, 0.6, true)
	ShotBreak.in_radius(get_tree(), at, relic.radius)
	var any := false
	for e in get_tree().get_nodes_in_group("enemies"):
		var c := e as Combatant
		if c == null or c.is_dead() or c.global_position.distance_to(at) > relic.radius:
			continue
		if c is Enemy and (c as Enemy).boss_rank == "":
			var to := at - c.global_position
			to.y = 0.0
			c.move_and_collide(to.limit_length(2.5))
		weapon_strike(c, power, false)
		any = true
	return any


## Bounce Core: a bomblet thrown from a burst to the nearest enemy outside it.
func _burst_hop(at: Vector3, radius: float, mult: float) -> void:
	var best := _hop_target(at, radius)
	if best == Vector3.INF or not is_inside_tree():
		return
	FinisherFx.streak(get_parent(), at + Vector3(0, 0.6, 0), best + Vector3(0, 0.6, 0), Color(1.0, 0.8, 0.4), 0.08, 0.25)
	await get_tree().create_timer(0.15).timeout
	if is_inside_tree() and not is_dead():
		Sfx.play("finish_cluster", best + Vector3(0, 0.4, 0), -6.0, 1.1, true)
		FinisherFx.bomblet(get_parent(), best, radius * 0.6)
		_blast(best, radius * 0.6, mult * relic.power)


## The nearest enemy outside a burst of `radius` at `at`, within relic.radius of it; Vector3.INF if none.
func _hop_target(at: Vector3, radius: float) -> Vector3:
	var best := Vector3.INF
	var best_d := relic.radius
	for e in get_tree().get_nodes_in_group("enemies"):
		var c := e as Combatant
		if c == null or c.is_dead():
			continue
		var d := c.global_position.distance_to(at)
		if d > radius and d < best_d:
			best_d = d
			best = c.global_position
	return best


const WIND_WAVE_HALF_WIDTH := 1.0   ## + the enemy's own radius: about 2.5 m across

## One enemy caught by the Wind Seam / Gale Tip wave: the blow, a light shove along the wave, hitstop.
func _wind_wave_hit(t: Combatant, power: float, dir: Vector3) -> void:
	if t == null or t.is_dead():
		return
	var was := _charged_blow
	_charged_blow = true   # it lands after the blow, but it is part of it
	links.bolt = {"link": 0.0, "wave": true, "boost": 0.0}   # step 724: the blow itself spent the ward and the load
	weapon_strike(t, power)
	links.bolt = {}
	_charged_blow = was
	if not t.is_dead() and t is Enemy:
		(t as Enemy).knock(dir, 0.8)
	_hitstop(weapon.hitstop * 0.6)
	_shake(0.12)


func _update_charge_ring() -> void:
	var charging := _holding and _hold > 0.15
	if weapon != null and weapon.uses_wisdom():
		_staff_glow(clampf(_hold / charge_needed(), 0.0, 1.0) if charging else 0.0)
	if charging and _charge_ring == null:
		_charge_ring = _disc(0.9, Color(1, 1, 0.6, 0.25))
		drawn().add_child(_charge_ring)
		_charge_ring.position.y = 0.05
	elif not charging and _charge_ring:
		_charge_ring.queue_free()
		_charge_ring = null
	if _charge_ring:
		var charged := _hold >= charge_needed()
		(_charge_ring.material_override as StandardMaterial3D).albedo_color = \
			Color(1, 0.9, 0.3, 0.55) if charged else Color(1, 1, 0.6, 0.2 + 0.3 * _hold / charge_needed())


## Step 528: a casting weapon's light (the staff's crystals, the wand's star) brightens as the hold fills, and flashes once when it is full.
var _glow_k := 0.0

func _staff_glow(k: float) -> void:
	if is_equal_approx(k, _glow_k) or model == null:
		return
	var held := model.find_child("Weapon", true, false) as Node3D
	var mat := ModelLibrary.weapon_slot_material(held, "glow") as StandardMaterial3D if held else null
	if mat:
		mat.emission_energy_multiplier = 1.1 + 2.4 * k
	if k >= 1.0:
		FinisherFx.flash(get_parent(), staff_head(), FinisherFx.PALE, 0.8, 0.14)
	_glow_k = k


# --- Spells -----------------------------------------------------------------------

## Step 516: a button for each spell slot (PlayerInput.SPELL_ACTIONS).
func _read_spell_buttons() -> void:
	if guarding:
		return
	for i in PlayerInput.SPELL_ACTIONS.size():
		if PlayerInput.pressed(player_id, PlayerInput.SPELL_ACTIONS[i]):
			if _holding and _hold > 0.2 and can_charge_spell(caster.spell_in(i)):
				_charge_spell = i
				if _hold >= charge_needed() and _jolt_t <= 0.0:
					_let_go_charged(i)
			else:
				cast(caster.spell_in(i))


## Step 528: whether the held weapon can let `s` go charged now: a staff, a spell that does damage, its MP and its cooldown.
func can_charge_spell(s: SpellDef) -> bool:
	return weapon != null and weapon.charges_spells and s != null and _cast_lock <= 0.0 \
		and s.shape in SpellDef.HARMFUL and caster.can_cast(s)


## A full hold, let go into spell slot `i` (another spell's button pressed while holding).
func _let_go_charged(i: int) -> void:
	_holding = false
	_hold = 0.0
	_charge_spell = -1
	if not charged_cast(i):
		charge_attack()


## The staff's hold: the spell in slot `i`, bigger and stronger, for its usual MP and cooldown. It is a spell in every way
## (SPELL_CAST, SPELL_HIT), never a charged blow. False if it can't go off; the caller lets the weapon's own blast go instead.
func charged_cast(i: int) -> bool:
	var s := caster.spell_in(i)
	if not can_charge_spell(s) or not cast(s, true):
		return false
	_combo_index = 0
	links.launch()
	links.blow_load = 0   # a spell is no charged blow
	_start_swing(weapon.swing_time * 1.2 / attack_speed())
	return true


func cast(s: SpellDef, charged: bool = false) -> bool:
	if s == null or _cast_lock > 0.0:
		return false
	if s.shape == SpellDef.Shape.WARD and build.locked(BuildEvents.LOCK_NO_BARRIER):
		notify.emit("Your tree never lets you hold a barrier")
		return false
	var mp_at := mp_share()   # before paying: "above 70% MP" means as you cast
	if not caster.begin_cast(s):
		if not caster.affords(s):
			notify.emit("Not enough MP for %s" % s.display_name)
		return false
	var action: String = moves().spell   # a staff casts with the staff (step 528)
	var secs := maxf(cast_secs(s), MoveSets.charge_length(action) / attack_speed()) if charged else cast_secs(s)
	_cast_lock = secs
	_spells_cast += 1
	build.fire(BuildEvents.SPELL_CAST, {"spell": s})
	if _perk(&"arcane_echo") and _spells_cast % int(ArmorPerks.value(&"arcane_echo")) == 0:
		caster.mp = minf(caster.mp + caster.cost(s), caster.max_mp)   # Arcane Echo: this one was free
		popup_text("Echo", Color(0.6, 0.75, 1.0))
	var boost := 1.0
	if s.shape != SpellDef.Shape.HEAL and s.mult > 0.0:   # step 536: Cast's relics
		for from in _next_spell:
			boost += float(_next_spell[from].v)
			popup_text(from, Color(0.6, 0.75, 1.0))
		_next_spell.clear()
		boost += links.take_boost()   # step 733: a Catalyst's reaction
		if _relic_is(RelicDef.Effect.SPELL_ANSWER):
			ready_next_hit("Answering Star", relic.power, false, Tuning.CAST_RELIC_SECS)
	if _perk(&"leyline") and caster.mp + caster.cost(s) >= caster.max_mp * ArmorPerks.value(&"leyline", "above"):
		boost += ArmorPerks.value(&"leyline")
	if _mouse_aim:
		var m := _mouse_direction()
		if m != Vector3.ZERO:
			rotation.y = atan2(-m.x, -m.z)
	animate(action, secs)   # the pose runs for the lock, so its contact frame is release_delay
	if charged:
		Sfx.play(SfxHits.swing_sound(weapon.family, true), global_position + Vector3(0, 1, 0), -9.0, 0.8, true)
	var wait := SpellCaster.release_delay(s, secs, action)
	if s.shape == SpellDef.Shape.HEAL:
		SpellFx.mend(self, wait)   # the buildup runs to the contact frame; its release flash lands with the heal
	get_tree().create_timer(wait, false).timeout.connect(_release_spell.bind(s, boost, charged, mp_at))   # the effect lands on the pose's contact frame
	return true


## The spell's effect (and its sound), fired on the cast pose's contact frame.
func _release_spell(s: SpellDef, boost: float = 1.0, charged: bool = false, mp_at: float = -1.0) -> void:
	if not is_inside_tree() or is_dead():
		return
	var big := 1.0                       # how much wider or longer it reaches
	var w := SpellFx.weight(s)
	if charged:
		boost *= Tuning.CHARGED_SPELL_MULT
		myth.spell_charged()
		big = Tuning.CHARGED_SPELL_REACH
		w = minf(w * 1.6, 1.3)
		_shake(0.25)
		FinisherFx.flash(get_parent(), staff_head(), FinisherFx.PALE, 0.9, 0.16)
	var cast_tech := progress.tech.get_tech(Enums.WeaponType.CAST)
	match s.shape:
		SpellDef.Shape.HEAL:
			_cast_sound(s)
			heal(SpellCaster.heal_amount(s, stats.wisdom, cast_tech, stats.hp) * (1.0 + progress.equipment.focus()))
			_cleanse_sound(statuses.cleanse_one())   # Minor Mend also takes a stack off each debuff (GDD 17 A)
			progress.tech.add_hit(Enums.WeaponType.CAST, form.trains_spell(s), progress.level, progress.level, false, progress.mode)
			_show_ring(1.2, s.color)
		SpellDef.Shape.BUFF:
			_start_spell_buff(s)
			_utility_fx(s)
			popup_text("%s +%d%%" % [s.display_name, roundi(s.amount * 100)], s.color)
		SpellDef.Shape.PURGE:
			statuses.clear_debuffs()
			_utility_fx(s)
			popup_text("Purged", s.color)
		SpellDef.Shape.SNARE:
			var spot := global_position + forward() * minf(s.range, 4.0)
			_show_ring_at(spot, s.radius, s.color)
			_utility_fx(s, spot)
			for e in get_tree().get_nodes_in_group("enemies"):
				var enemy := e as Combatant
				if enemy and not enemy.is_dead() and Vector2(enemy.global_position.x - spot.x, enemy.global_position.z - spot.z).length() <= s.radius + enemy.hit_radius() - 0.5:
					inflict(enemy, s.status, 0.0, false, true, s.duration)
					enemy.popup_text("Rooted", s.color)
		SpellDef.Shape.CHAIN, SpellDef.Shape.CLOUD, SpellDef.Shape.STAR, SpellDef.Shape.MEND_ZONE, SpellDef.Shape.WARD, SpellDef.Shape.HOWL:
			SpellShapes.release(self, s, boost, big, mp_at)
		SpellDef.Shape.CONE:
			_utility_fx(s)
			var f := forward()
			ShotBreak.in_cone(get_tree(), global_position, f, s.range * big, s.radius)
			for e in get_tree().get_nodes_in_group("enemies"):
				var enemy := e as Combatant
				if enemy == null or enemy.is_dead():
					continue
				var to := enemy.global_position - global_position
				to.y = 0.0
				if to.length() <= s.range * big + enemy.hit_radius() and (to.length() < 0.8 or rad_to_deg(f.angle_to(to)) <= s.radius):
					spell_strike(enemy, s, boost, false, mp_at)
		SpellDef.Shape.PROJECTILE:
			var dir := _aim_direction()
			_cast_sound(s)
			var shot := Projectile.fire(get_parent(), global_position + Vector3(0, 1.0, 0) + dir * 0.6, dir,
				s.projectile_speed, s.range, func(t: Combatant): spell_strike(t, s, boost, false, mp_at), s.color, false, Tuning.CHARGED_BOLT_SIZE if charged else 0.25)
			SpellFx.cast_flash(get_parent(), shot.global_position, s.element, w)
			if s.element == Enums.Element.FIRE:
				SpellFx.fire_bolt(shot, dir, 1.7 if charged else 1.0)
			SpellFx.trail(shot, s.element)
		SpellDef.Shape.BURST:
			var center := global_position + forward() * minf(s.range, 5.0) if s.pull <= 0.0 else SpellShapes.spot(self, s)
			_cast_sound(s, center)
			if s.pull > 0.0:
				SpellFx.whirl(get_parent(), center, s.radius * big, s.element)
			_show_ring_at(center, s.radius * big, s.color)
			SpellFx.cast_flash(get_parent(), global_position + Vector3(0, 1.0, 0) + forward() * 0.6, s.element, w)
			SpellFx.impact(get_parent(), center + Vector3(0, 0.4, 0), s.element, w)
			ShotBreak.in_radius(get_tree(), center, s.radius * big)
			for e in get_tree().get_nodes_in_group("enemies"):
				var enemy := e as Combatant
				var to := enemy.global_position - center
				to.y = 0.0
				if enemy and not enemy.is_dead() and to.length() <= s.radius * big + enemy.hit_radius() - 0.5:
					spell_strike(enemy, s, boost, false, mp_at)
					if s.pull > 0.0 and enemy is Enemy:   # never past the middle
						(enemy as Enemy).knock(-to, minf(s.pull, to.length() - 0.6))
		SpellDef.Shape.LINE:
			_cast_sound(s)
			SpellFx.cast_flash(get_parent(), global_position + Vector3(0, 1.0, 0) + forward() * 0.6, s.element, w)
			var burnt := {}   # each enemy once, whichever pillar reaches it first
			var i := 0
			for at in pillar_spots(s, _aim_direction(), big):
				if i == 0:
					_pillar_rises(at, s, boost, big, burnt, mp_at)
				else:
					get_tree().create_timer(Tuning.PILLAR_GAP * i, false).timeout.connect(_pillar_rises.bind(at, s, boost, big, burnt, mp_at))
				i += 1


## Step 539 (Inferno Pillar): where the pillars stand, nearest first. The line ends at a wall.
func pillar_spots(s: SpellDef, dir: Vector3, big: float = 1.0) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var from := global_position + Vector3(0, 1.0, 0)
	var last := s.range * big - s.radius * big
	var first := minf(1.6, last)
	for i in Tuning.PILLAR_COUNT:
		var at := global_position + dir * lerpf(first, last, float(i) / (Tuning.PILLAR_COUNT - 1))
		if Projectile.blocked(get_world_3d(), from, at + Vector3(0, 1.0, 0)):
			break
		out.append(Vector3(at.x, _ground_y(at), at.z))
	if out.is_empty():   # your back to a wall: it still goes off at your feet
		out.append(global_position)
	return out


## One pillar, and everything it touches that no earlier one did.
func _pillar_rises(at: Vector3, s: SpellDef, boost: float, big: float, burnt: Dictionary, mp_at: float) -> void:
	if not is_inside_tree() or is_dead():
		return
	SpellFx.pillar(get_parent(), at, s.radius * big)
	ShotBreak.in_radius(get_tree(), at, s.radius * big)
	for e in get_tree().get_nodes_in_group("enemies"):
		var enemy := e as Combatant
		if enemy == null or enemy.is_dead() or burnt.has(enemy.get_instance_id()):
			continue
		if Vector2(enemy.global_position.x - at.x, enemy.global_position.z - at.z).length() <= s.radius * big + enemy.hit_radius() - 0.5:
			burnt[enemy.get_instance_id()] = true
			spell_strike(enemy, s, boost, false, mp_at)


## Step 491: what each spell sounds like as it leaves you (the hit has its own, `SfxHits.spell_sound`).
const CAST_SOUND := {&"ember_bolt": "spell_bolt", &"flare_burst": "spell_flare", &"inferno_pillar": "spell_pillar", &"minor_mend": "spell_mend",
	&"guard_up": "spell_guard", &"quickstep": "spell_quick", &"root_snare": "spell_snare",
	&"purge": "spell_purge", &"frost_breath": "spell_frost",
	&"maelstrom": "spell_whirl", &"rot_cloud": "spell_rot", &"chain_spark": "spell_chain", &"falling_star": "spell_star", &"stoneward": "spell_ward",
	&"war_chant": "spell_chant", &"mending_ring": "spell_ring", &"dread_howl": "spell_howl"}


func _cast_sound(s: SpellDef, at: Vector3 = Vector3.INF) -> void:
	if CAST_SOUND.has(s.id):
		var pos := global_position if at == Vector3.INF else at
		Sfx.play(CAST_SOUND[s.id], pos + Vector3(0, 1.0, 0), -5.0 if s.id == &"ember_bolt" else -3.0, 1.0, true)


## Step 155: a utility spell's cast sound and readable effect (a ring, plus a flash on the body).
func _utility_fx(s: SpellDef, at: Vector3 = Vector3.INF) -> void:
	_cast_sound(s, at)
	if s.shape == SpellDef.Shape.CONE:
		SpellFx.cast_flash(get_parent(), global_position + Vector3(0, 1.0, 0) + forward() * 0.8, s.element, 1.0)
		SpellFx.impact(get_parent(), global_position + Vector3(0, 0.8, 0) + forward() * s.range * 0.6, s.element, 1.0)
	elif s.shape != SpellDef.Shape.SNARE:
		_show_ring(1.6, s.color)
		RewardFx.ring(get_parent(), global_position, s.color, 2.2, 0.6)


## Step 512: haste, SPD and a light weapon quicken a cast as they quicken a swing (Numb slows both).
func cast_secs(s: SpellDef) -> float:
	return s.cast_time / (1.0 + stats.speed / 2000.0) / attack_speed()


## Step 512: how much of the held weapon's ATK your spells use. A casting weapon gives them far more.
func spell_atk_share() -> float:
	return SpellCaster.atk_share(weapon) if weapon else 0.0


func spell_crit_mult(enemy: Combatant) -> float:
	return weapon.crit_mult + PrimeUpgrade.crit_dmg_bonus(weapon_item) + build.mod(BuildEvents.MOD_CRIT_DMG, {"enemy": enemy})


## Where a held casting weapon's light is: the staff's crystal, the wand's star.
func staff_head() -> Vector3:
	var held := model.find_child("Weapon", true, false) as Node3D if model else null
	return held.global_transform * Vector3(0, 0, -ModelLibrary.CAST_HEAD.get(weapon.family, 1.0)) if held else global_position + Vector3(0, 1.4, 0) + forward() * 0.6


## `mp_at`: the share of your MP you had as you cast it (-1: what you have now).
## Returns the damage rolled.
func spell_strike(enemy: Combatant, s: SpellDef, boost: float = 1.0, echo: bool = false, mp_at: float = -1.0) -> float:
	if mp_at < 0.0:
		mp_at = mp_share()
	spell_landing = true
	var expected := DamageCalc.player_spell(s.mult, stats.wisdom, weapon_item.shown_atk() if weapon_item else 0.0, spell_atk_share(),
		progress.tech.get_tech(Enums.WeaponType.CAST), enemy.stats.spirit, enemy.stats.get_res(s.element)) * boost \
		* (1.0 + progress.equipment.focus()) * maxf(0.0, 1.0 + build.mod(BuildEvents.MOD_SPELL_DMG, {"enemy": enemy, "mp_at": mp_at}) + _buff_amount(&"war") + myth.spell_bonus(null))
	# Crit from gear counts for spells (step 512). Hunter's Flame (step 241) adds the weapon's and the tree's own, and fires CRIT.
	# So does a casting weapon in hand (step 528), with its crit damage too.
	var casting := weapon != null and weapon.uses_wisdom()
	var spell_crit := build.locked(BuildEvents.MOD_SPELL_CRIT) or casting
	var crit := Tuning.CRIT_CHANCE_BASE + progress.equipment.crit_bonus()
	if spell_crit and weapon:
		crit = weapon.crit_chance + progress.equipment.crit_bonus() + build.mod(BuildEvents.MOD_CRIT_CHANCE, {"enemy": enemy})
	var result := DamageCalc.roll(rng, expected, false, 0.0, 0.0, crit, spell_crit_mult(enemy)) if casting \
		else DamageCalc.roll(rng, expected, false, 0.0, 0.0, crit)
	if s.shape == SpellDef.Shape.PROJECTILE:   # a burst already drew its own impact at the centre
		SpellFx.impact(get_parent(), enemy.global_position + Vector3(0, 0.9, 0), s.element, SpellFx.weight(s))
	var gained := progress.tech.add_hit(Enums.WeaponType.CAST, form.trains_spell(s), progress.level, enemy.level, false, progress.mode)
	if s.status != Enums.Status.NONE and rng.randf() < s.status_chance:
		inflict(enemy, build.spell_status(s.status) as Enums.Status, result.damage, s.stacks, true, s.status_secs)
	var sctx := {"enemy": enemy, "result": result, "spell": s, "echo": echo, "mp_at": mp_at}
	build.fire(BuildEvents.SPELL_HIT, sctx)
	if not echo:
		links.spell_hit(enemy, float(result.damage), _spells_cast)   # step 732
	if spell_crit and result.crit:
		build.fire(BuildEvents.CRIT, sctx)
	result["sfx"] = SfxHits.spell_sound(s.element)
	enemy.receive(result, self)
	_perk_after_hit(enemy, result)
	if enemy.is_dead():
		build.fire(BuildEvents.KILL, sctx)
	if not echo:
		myth.spell_struck(result)
	if _perk(&"spellweave"):
		_weave_t = ArmorPerks.value(&"spellweave", "secs")
	spell_landing = false
	weapon_hit.emit(enemy, result, gained)
	return float(result.damage)


# --- Feedback ---------------------------------------------------------------------

## Camera shake (CameraRig trauma), if there's a camera.
## For what a scene sets off on your behalf (a blast cap).
func jolt_camera(trauma: float) -> void:
	_shake(trauma)


func _shake(trauma: float) -> void:
	if camera_rig:
		camera_rig.add_trauma(trauma)


## A weapon's hit pause, on the same clock as the combos' (ImpactFeel.pause: the one that ends last wins).
func _hitstop(seconds: float) -> void:
	if seconds > 0.0 and is_inside_tree():
		ImpactFeel.pause(get_tree(), seconds)


## Step 613: how big a blow's sparks are, by the weapon's weight (WeaponDef.weight) and whether it is a finisher or a charged blow.
static func blow_size(w: WeaponDef, big: bool) -> float:
	return Tuning.BLOW_SIZE[w.weight()] * (Tuning.BLOW_SIZE_BIG if big else 1.0)


func _disc(radius: float, color: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = 0.02
	c.radial_segments = 32
	m.mesh = c
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## The swing arc (art README §7): a soft sector the shape of the weapon's arc, faint at the
## body, brightest just inside the reach and feathered at both ends, that blooms out at the
## contact frame and fades within a fifth of a second, so it shows the reach without hiding the
## blow or the enemy's telegraphs. Meshes are cached per reach and arc.
const ARC_FADE := 0.2
const ARC_PEAK := 0.55
static var _arc_meshes := {}

func _show_arc(reach: float, color: Color, alpha: float) -> void:
	if weapon != null and weapon.line_width > 0.0 and weapon.arc_degrees < 360.0:
		_show_streak(reach, color, alpha)   # a thrust leaves a streak along its line, not an arc
		return
	var deg := 360.0 if weapon == null else weapon.arc_degrees
	var arc := MeshInstance3D.new()
	arc.mesh = arc_mesh(reach, deg)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(color.lightened(0.25), minf(alpha + 0.15, ARC_PEAK))
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	arc.material_override = mat
	arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drawn().add_child(arc)
	arc.position = Vector3(0, 0.9, 0)
	arc.scale = Vector3(0.82, 1, 0.82)
	var tw := arc.create_tween()
	tw.set_parallel(true)
	tw.tween_property(arc, "scale", Vector3.ONE, ARC_FADE * 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(mat, "albedo_color:a", 0.0, ARC_FADE).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.chain().tween_callback(arc.queue_free)


## The thrust's trail: a thin streak from the body out along the blow's line, brightest near the point,
## that shoots out to full length and fades.
func _show_streak(reach: float, color: Color, alpha: float) -> void:
	var st := MeshInstance3D.new()
	st.mesh = streak_mesh(reach)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(color.lightened(0.35), minf(alpha + 0.3, 0.9))
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.material_override = mat
	st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drawn().add_child(st)
	st.position = Vector3(0, 0.95, 0)
	st.scale = Vector3(1, 1, 0.45)
	var tw := st.create_tween()
	tw.set_parallel(true)
	tw.tween_property(st, "scale:z", 1.0, ARC_FADE * 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(mat, "albedo_color:a", 0.0, ARC_FADE).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.chain().tween_callback(st.queue_free)


static var _streak_meshes := {}

static func streak_mesh(reach: float) -> ArrayMesh:
	var key := "%.2f" % reach
	if _streak_meshes.has(key):
		return _streak_meshes[key]
	var rows := [[0.3, 0.03, 0.0], [reach * 0.5, 0.09, 0.35], [reach * 0.88, 0.14, 1.0], [reach, 0.0, 0.0]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rows.size() - 1:
		var a: Array = rows[i]
		var b: Array = rows[i + 1]
		var va := [Vector3(-a[1], 0, -a[0]), Vector3(a[1], 0, -a[0])]
		var vb := [Vector3(-b[1], 0, -b[0]), Vector3(b[1], 0, -b[0])]
		for v in [[va[0], a[2]], [va[1], a[2]], [vb[1], b[2]], [va[0], a[2]], [vb[1], b[2]], [vb[0], b[2]]]:
			st.set_color(Color(1, 1, 1, v[1]))
			st.add_vertex(v[0])
	var m := st.commit()
	_streak_meshes[key] = m
	return m


## A flat sector of `deg` degrees centred on −Z out to `reach`, as rings of vertex-coloured
## triangles: alpha rises from the body to a band just inside the rim, then drops to nothing at
## the rim, and feathers to nothing at the arc's two ends (a full circle has no ends).
static func arc_mesh(reach: float, deg: float) -> ArrayMesh:
	var key := "%.2f:%d" % [reach, int(deg)]
	if _arc_meshes.has(key):
		return _arc_meshes[key]
	var full := deg >= 360.0
	var half := deg_to_rad(minf(deg, 360.0)) * 0.5
	var segs := maxi(int(ceil(deg / 10.0)), 6)
	var radii := [0.25, 0.55, 0.8, 0.92, 1.0]
	var ring_a := [0.0, 0.25, 0.75, 1.0, 0.0]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := []
	for i in segs + 1:
		var u := float(i) / segs
		var ang := -half + u * half * 2.0
		var edge := 1.0 if full else smoothstep(0.0, 0.22, minf(u, 1.0 - u))
		var row := []
		for j in radii.size():
			var r: float = reach * radii[j]
			row.append([Vector3(sin(ang) * r, 0.0, -cos(ang) * r), Color(1, 1, 1, ring_a[j] * edge)])
		pts.append(row)
	for i in segs:
		for j in radii.size() - 1:
			var a = pts[i][j]
			var b = pts[i + 1][j]
			var c = pts[i + 1][j + 1]
			var d = pts[i][j + 1]
			for v in [a, b, c, a, c, d]:
				st.set_color(v[1])
				st.add_vertex(v[0])
	var m := st.commit()
	_arc_meshes[key] = m
	return m


func _show_ring(radius: float, color: Color) -> void:
	_show_ring_at(global_position, radius, color)


func _show_ring_at(center: Vector3, radius: float, color: Color) -> void:
	# The same soft, rim-feathered mesh as the swing arc, as a full circle.
	var ring := _disc(radius, Color(color.lightened(0.2), ARC_PEAK))
	ring.mesh = arc_mesh(radius, 360.0)
	(ring.material_override as StandardMaterial3D).vertex_color_use_as_albedo = true
	get_parent().add_child(ring)
	ring.global_position = Vector3(center.x, 0.06, center.z)
	ring.scale = Vector3(0.2, 1, 0.2)
	var mat := ring.material_override as StandardMaterial3D
	var tw := ring.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3.ONE, 0.2)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.45)
	tw.chain().tween_callback(ring.queue_free)


# --- Guard and parry (GDD 03) ------------------------------------------------------------

func _update_guard(delta: float) -> void:
	_parry_t = maxf(_parry_t - delta, 0.0)
	guard_held = guard_held + delta if guarding else 0.0
	_press_age += delta
	_window_age += delta
	_flash_t = maxf(_flash_t - delta, 0.0)
	_chain_t = maxf(_chain_t - delta, 0.0)
	if _chain_t <= 0.0:
		_chain = 0
	var act := PlayerInput.action(player_id, "block")
	if Input.is_action_just_pressed(act):
		_press_age = 0.0
	var held := Input.is_action_pressed(act) and not _aim_on   # a gun's Aim wins a shared button
	if held and not guarding and can_guard():
		guard_up()
	elif not held and guarding:
		guard_down()
	if guarding and model and model.current_action() == "":
		animate("guard", 60.0)


## Whether the guard can come up now: not in a cast, nor in a swing before its last GUARD_CUT seconds, unless the swing was a heavy
## one that has landed (step 709): you commit to the blow, not to standing open after it.
func can_guard() -> bool:
	return _cast_lock <= 0.0 and (_swing_cd <= Tuning.GUARD_CUT or _heavy_landed)


## Raises the shield. What is left of a heavy swing still holds back your next blow, so a tap of the guard is no faster way to
## attack. A fresh press (not one held through a swing) opens a parry window, unless
## one that caught nothing opened moments ago.
func guard_up() -> void:
	guarding = true
	myth.guard_raised()
	if _swing_cd <= Tuning.GUARD_CUT:
		_swing_cd = 0.0
	if _press_age <= 0.15 and _window_age >= Tuning.PARRY_COOLDOWN:
		_parry_t = Tuning.PARRY_WINDOW * maxf(0.2, 1.0 + build.mod(BuildEvents.MOD_PARRY))   # step 241: Wide Window
		_window_age = 0.0
		_window_caught = false
	animate("guard", 60.0)
	Sfx.play("guard_up", WorldPos.of(self) + Vector3(0, 1, 0), -8.0, 1.0, true)
	_show_shield()


## True while a jolt staggers you (you cannot jump): lasers skip you then (GDD 14 lab set).
func is_jolted() -> bool:
	return _jolt_t > 0.0


## A jolt (Shock at 3 stacks): a short stagger that cuts your swing short; you can still block.
func _on_jolt(seconds: float) -> void:
	if _perk(&"rooted"):
		seconds *= ArmorPerks.value(&"rooted", "jolt")
	_jolt_t = seconds
	_swing_serial += 1
	_holding = false
	_hold = 0.0
	if not guarding:
		animate("stunned", seconds)   # the swing is cut off: you reel for the stagger


func guard_down() -> void:
	guarding = false
	_parry_t = 0.0
	if model and model.current_action() in ["guard", "parry"]:
		animate("recover")
	if _shield:
		if _shield_hide_tw:
			_shield_hide_tw.kill()
		_shield_hide_tw = _shield.create_tween()
		_shield_hide_tw.tween_interval(maxf(_flash_t, 0.001))   # step 563: a parry's flash is seen out
		_shield_hide_tw.tween_property(_shield, "scale", Vector3.ONE * 0.2, 0.08)
		_shield_hide_tw.tween_callback(_shield.hide)


## Step 469: no blow takes it below this (the opening's first fight; 0 = no floor, everywhere else).
var floor_hp := 0.0


func hp_floor() -> float:
	return floor_hp


func parry_open() -> bool:
	return _parry_t > 0.0


func receive(result: Dictionary, from: Node = null) -> void:
	if result.get("dot", false) and not result.get("heal", false) and not result.get("hush", false) and not result.get("drain", false) and myth.dot_safe():
		return   # step 742: on a lily pad
	if is_dead() or not (from is Enemy) or result.get("dot", false) or result.get("heal", false) \
			or result.get("hazard", false):
		if not result.get("dot", false) and not result.get("heal", false) and result.get("damage", 0) > 0:
			end_parry_chain()
		super.receive(result, from)
		return
	if _parry_t > 0.0:
		_parry(from as Enemy)
		return
	_last_attacker = from as Combatant
	var dodge := dodge_chance()
	if dodge > 0.0 and result.get("damage", 0) > 0 and rng.randf() < dodge:
		_dodged(from as Combatant)   # a passive Rapier dodge: the hit does nothing (no button, GDD 03)
		return
	var guard_holds := guarding and not build.locked(BuildEvents.LOCK_NO_HOLD_GUARD)   # step 241: Feral
	if guard_holds and result.get("guard_break", false) and _stance_up():
		result = result.duplicate()
		result["guardable"] = true   # Bulwark Stance holds a guard break like any blow
	if guard_holds and result.get("guardable", false):
		result = result.duplicate()
		var raw: int = result.damage
		if _stance_up():
			_perk_used(&"bulwark_stance")
			inflict(from as Enemy, Enums.Status.EXPOSED)
			popup_text("Stance", Color(0.6, 0.85, 1.0))
			_pulse_shield(1.0)
		var through := ArmorPerks.value(&"rooted") if _perk(&"rooted") else Tuning.GUARD_DAMAGE_MULT
		through *= curse(&"thin_guard", Tuning.GUARD_DAMAGE_MULT) / Tuning.GUARD_DAMAGE_MULT
		through = clampf(1.0 - (1.0 - through) * (1.0 + build.mod(BuildEvents.MOD_GUARD, {"enemy": from})), 0.0, 1.0)   # step 241
		if not result.get("blocked", false):
			result.damage = maxi(1, roundi(result.damage * through))
		result.blocked = true
		result["guarded"] = true
		build.fire(BuildEvents.GUARD, {"enemy": from, "result": result, "raw": raw})
		_pulse_shield(0.0)
		if _perk(&"thornbark"):
			_thornbark(from as Enemy, raw)
	var telegraphed: bool = result.get("telegraphed", false)
	if _stoke > 0 and result.get("damage", 0) > 0 and not result.get("guarded", false):
		_stoke = 0
		popup_text("Stoke out", Color(0.8, 0.8, 0.8))
	result = myth.soften(result)
	super.receive(result, from)
	if result.get("damage", 0) > 0:
		if not result.get("guarded", false):
			end_parry_chain()   # step 563: a hit got through (one your guard holds doesn't)
		build.fire(BuildEvents.TAKEN, {"enemy": from, "result": result})
	if result.get("damage", 0) > 0 or result.get("guarded", false):
		myth.taken(result.get("guarded", false))
	if not is_dead():
		_perk_after_taken(telegraphed)
		if result.get("guarded", false):
			links.guarded(from as Combatant)   # after the blow, so the ward it raises meets the next one


func _dodged(attacker: Combatant = null) -> void:
	build.fire(BuildEvents.DODGE, {"enemy": attacker, "result": {}})
	popup_text("Dodged", Color(0.75, 0.9, 1.0))
	Sfx.play("whoosh", global_position + Vector3(0, 1, 0), -7.0, 1.7, true)


## A parried hit does nothing to you; the attacker reels (or, out of reach or a boss, takes a
## small counter). One press is one parry (step 563), however many blows its window catches: the
## chain, the perks and the sound count it once. It readies the next press at once.
func _parry(e: Enemy) -> void:
	var first := not _window_caught
	_window_caught = true
	_window_age = Tuning.PARRY_COOLDOWN
	var me := global_position if is_inside_tree() else position
	var at := me + Vector3(0, 1.0, 0)
	var to := (e.global_position if e.is_inside_tree() else e.position) - me
	to.y = 0.0
	if first:
		_chain = _chain + 1 if _chain_t > 0.0 else 1
		_chain_t = Tuning.PARRY_CHAIN_SECS
		_parry_reward(e, at)
	e.on_parried()
	if to.length() > 0.01:
		face(to, 1.0, 1000.0)
	if get_parent():
		var sparks := 10 + 5 * maxi(_chain - 1, 0)
		ImpactFx.burst(get_parent(), at + to.normalized() * 0.8, to.normalized(), Color(0.75, 0.88, 1.0), sparks)
	if e.boss_rank == "" and to.length() <= Tuning.PARRY_STUN_RANGE + e.scale.x * 0.5:
		e.stun(Tuning.PARRY_STUN)
	else:
		_parry_counter(e)
	if first and _chain >= Tuning.PARRY_CHAIN_BURST:
		_counterburst(e)


## What a parry pays and shows, once per press.
func _parry_reward(e: Enemy, at: Vector3) -> void:
	parries += 1
	build.fire(BuildEvents.PARRY, {"enemy": e})
	links.parried(e)
	myth.parried()
	if _perk(&"ebb"):
		heal(max_hp * ArmorPerks.value(&"ebb"))
	if _perk(&"riptide"):
		_riptide_t = ArmorPerks.value(&"riptide", "secs")
	if progress:
		progress.add_kill(&"parry")
	var step := clampi(_chain - 1, 0, Tuning.PARRY_CHAIN_PITCH.size() - 1)
	if _chain < Tuning.PARRY_CHAIN_BURST:   # the burst says its own word
		popup_text("Parry!" if _chain <= 1 else "Parry x%d" % _chain, Color(1.0, 1.0, 1.0))
	Sfx.play("parry", at, step * 1.0, Tuning.PARRY_CHAIN_PITCH[step], true)
	animate("parry", 0.3)
	_flash_shield(step)
	_shake(0.3 + 0.1 * step)
	if is_inside_tree():
		_hitstop(0.1 + 0.02 * step)


func _parry_counter(e: Enemy) -> void:
	var r := DamageCalc.roll(rng, DamageCalc.unblockable(stats.strength * Tuning.PARRY_COUNTER,
		e.stats.spirit, 0.0), false)
	r["sfx"] = "hit_blunt"
	e.receive(r, self)


## Step 563: the chain's last parry opens the crowd: regular enemies near you stagger and are left Exposed for your own
## blows. Bosses and mini-bosses are never staggered: they take the small counter and their break gauge shakes.
func _counterburst(parried: Enemy) -> void:
	end_parry_chain()
	popup_text("Counterburst!", Color(0.75, 0.9, 1.0))
	if not is_inside_tree():
		return
	var me := global_position
	_burst_wave(Tuning.PARRY_BURST_RADIUS)
	ImpactFx.burst(get_parent(), me + Vector3(0, 1.0, 0), Vector3.UP, Color(0.75, 0.88, 1.0), 28)
	Sfx.play("whoosh_heavy", me + Vector3(0, 1, 0), -3.0, 0.7, true)
	for n in get_tree().get_nodes_in_group("enemies"):
		var c := n as Enemy
		if c == null or c.is_dead() or c.hit_radius() < 0.0 or c._dormant() or c._state == Enemy.State.EMERGE:
			continue
		var away := c.global_position - me
		if absf(away.y) > 3.0 or Vector2(away.x, away.z).length() > Tuning.PARRY_BURST_RADIUS + c.hit_radius():
			continue
		if c.boss_rank == "":
			if not (c._state == Enemy.State.DAZED and c._timer >= Tuning.PARRY_BURST_STAGGER):   # never cuts a stun short
				c.stun(Tuning.PARRY_BURST_STAGGER, "")
			inflict(c, Enums.Status.EXPOSED, 0.0, true, false)   # no reaction: the burst does no damage of its own
		else:
			if c != parried:   # the attacker has had its counter
				_parry_counter(c)
			if c.has_break_gauge():   # a boss's stun() only shakes its gauge
				c.stun(Tuning.PARRY_BURST_STAGGER)


## The counterburst's wave: a bright blue-white ring running out along the ground to its reach, then fading.
func _burst_wave(radius: float) -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.93
	torus.outer_radius = 1.0
	torus.rings = 64
	torus.ring_segments = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.72, 0.86, 1.0, 0.95)
	var wave := MeshInstance3D.new()
	wave.name = "Counterburst"
	wave.mesh = torus
	wave.material_override = mat
	wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(wave)
	wave.global_position = global_position + Vector3(0, 0.12, 0)
	wave.scale = Vector3(1.0, 0.15, 1.0)
	var tw := wave.create_tween()
	tw.tween_property(wave, "scale", Vector3(radius, 0.15, radius), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.3)
	tw.tween_callback(wave.queue_free)


## The chain is over: a hit got through, it ran out, or the counterburst spent it.
func end_parry_chain() -> void:
	_chain = 0
	_chain_t = 0.0


const SHIELD_SHADER := """
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.35, 0.6, 1.0, 1.0);
uniform float flash = 0.0;
void fragment() {
	float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.2);
	// faint hex-ish bands so it reads as a shield, not a bubble
	float bands = smoothstep(0.92, 1.0, abs(sin(UV.y * 40.0))) * 0.25 + smoothstep(0.94, 1.0, abs(sin(UV.x * 60.0))) * 0.2;
	ALBEDO = mix(tint.rgb, vec3(1.0), flash);
	ALPHA = clamp(0.1 + rim * 0.75 + bands * (1.0 - rim) + flash * (0.06 + 0.5 * rim), 0.0, 1.0);   // the flash lights the edge: you stay seen through it
}
"""


func _show_shield() -> void:
	if not _shield:
		_shield = MeshInstance3D.new()
		var s := SphereMesh.new()
		var h: float = form.body_height if form else 1.6
		s.radius = h * 0.78
		s.height = h * 1.56
		_shield.mesh = s
		var mat := ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = SHIELD_SHADER
		mat.shader = sh
		_shield.material_override = mat
		_shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_shield.position = Vector3(0, h * 0.55, 0)
		_shield.name = "GuardShield"
		drawn().add_child(_shield)
	_kill_shield_tweens()
	_flash_t = 0.0
	_shield.show()
	_shield.scale = Vector3.ONE * 0.3
	(_shield.material_override as ShaderMaterial).set_shader_parameter("flash", 0.0)
	_shield_tw = _shield.create_tween()
	_shield_tw.tween_property(_shield, "scale", Vector3.ONE * 1.08, 0.08).set_ease(Tween.EASE_OUT)
	_shield_tw.tween_property(_shield, "scale", Vector3.ONE, 0.06)


## The shield jolts when something hits it; a parry flashes it white.
func _pulse_shield(flash: float) -> void:
	if not _shield or not _shield.visible:
		return
	_jolt_shield(1.18 if flash > 0.0 else 1.1, maxf(flash, 0.35), 0.25)


## A parry's flash, bigger, whiter and longer with each one in the chain (step 563).
func _flash_shield(step: int) -> void:
	if not _shield or not _shield.visible:
		return
	_flash_t = 0.14 + 0.05 * step
	_jolt_shield(1.12 + 0.12 * step, 0.45 + 0.2 * step, 0.2 + 0.07 * step)


func _jolt_shield(size: float, flash: float, secs: float) -> void:
	var mat := _shield.material_override as ShaderMaterial
	_kill_shield_tweens()
	mat.set_shader_parameter("flash", flash)
	_shield.scale = Vector3.ONE * size
	_shield_tw = _shield.create_tween()
	_shield_tw.set_parallel(true)
	_shield_tw.tween_property(_shield, "scale", Vector3.ONE, secs * 0.6)
	_shield_tw.tween_method(func(v): mat.set_shader_parameter("flash", v), flash, 0.0, secs)
	if not guarding:   # it was lowered already: lower it again once this is seen
		_shield_hide_tw = _shield.create_tween()
		_shield_hide_tw.tween_interval(secs)
		_shield_hide_tw.tween_callback(_shield.hide)


func _kill_shield_tweens() -> void:
	for tw in [_shield_tw, _shield_hide_tw]:
		if tw:
			tw.kill()


# --- Armor perks (step 129, ArmorPerks) -----------------------------------------------

func _perk(id: StringName) -> bool:
	return progress != null and progress.equipment != null and progress.equipment.has_perk(id)


func _perk_ready(id: StringName) -> bool:
	return _perk(id) and float(_perk_cd.get(id, 0.0)) <= 0.0


func _perk_used(id: StringName) -> void:
	_perk_cd[id] = ArmorPerks.value(id, "cd")


func _tick_perks(delta: float) -> void:
	for k in _perk_cd:
		_perk_cd[k] = maxf(_perk_cd[k] - delta, 0.0)
	_riptide_t = maxf(_riptide_t - delta, 0.0)
	_tick_spell_buffs(delta)
	_tick_ward(delta)
	links.tick(delta)
	myth.tick(delta)
	_weave_t = maxf(_weave_t - delta, 0.0)
	for from in _next_spell.keys():
		_next_spell[from].t -= delta
		if _next_spell[from].t <= 0.0:
			_next_spell.erase(from)
	_snap_t = maxf(_snap_t - delta, 0.0)
	_snap_cd = maxf(_snap_cd - delta, 0.0)
	for k in _next_hit.keys():
		_next_hit[k].t -= delta
		if _next_hit[k].t <= 0.0:
			_next_hit.erase(k)
	if _perk(&"lifebloom") and caster.since_hit >= ArmorPerks.value(&"lifebloom", "after") and hp < max_hp and not is_dead():
		hp = minf(hp + max_hp * ArmorPerks.value(&"lifebloom") * healing_mult() * delta, max_hp)   # quiet: no number every frame
		healed.emit(max_hp * ArmorPerks.value(&"lifebloom") * delta)
	_tick_roots(delta)
	_tick_embers(delta)
	_tick_tithe(delta)


## Step 676, the Hushglass Mail's Dark Tithe: a share of the damage over time you take is put by, and comes back as a ward once it has
## stopped for a moment (the Hush: once you stand in light). A ward never stops damage over time, so it is no relief from the Hush itself.
var _tithe := 0.0
var _tithe_t := 0.0


func _tithe_owed(r: Dictionary) -> void:
	if not r.get("dot", false) or r.get("heal", false) or r.get("drain", false) or not _perk(&"deep_tithe"):
		return
	_tithe = minf(_tithe + float(r.damage) * DeepGear.value(&"deep_tithe", "hush" if r.get("hush", false) else "v"), max_hp * DeepGear.value(&"deep_tithe", "cap"))
	_tithe_t = DeepGear.value(&"deep_tithe", "after")


func _tick_tithe(delta: float) -> void:
	if _tithe <= 0.0:
		return
	_tithe_t -= delta
	if _tithe_t > 0.0:
		return
	var cap := max_hp * DeepGear.value(&"deep_tithe", "cap")
	if not is_dead() and _perk(&"deep_tithe") and barrier < cap:
		gain_barrier(_tithe, cap)
		popup_text("Dark Tithe", Color(0.6, 0.85, 1.0))
	_tithe = 0.0


## Step 223 (R3-18): Insulated halves the first laser hit every 8 s (a share of the damage, Tuning.PERK).
func laser_taken_mult() -> float:
	if not _perk_ready(&"insulated"):
		return 1.0
	_perk_used(&"insulated")
	popup_text("Insulated", Color(0.6, 0.85, 1.0))
	return ArmorPerks.value(&"insulated")


## Damage multiplier the perks add to a weapon blow on `enemy` (its own multiplier `mult` says
## whether it's a heavy blow: a finisher or a charged blow).
func _perk_damage_mult(enemy: Combatant, mult: float) -> float:
	var m := 1.0
	if _perk(&"overheat") and enemy is Enemy and (enemy as Enemy).boss_rank != "":
		m += ArmorPerks.value(&"overheat")
	if _perk(&"flashpoint") and (mult >= 1.5 or _finishing) and enemy.statuses.has(Enums.Status.BURN):
		m += ArmorPerks.value(&"flashpoint")
	if _perk(&"stoke"):
		m += ArmorPerks.value(&"stoke") * _stoke_now()
	return m


## Step 723: the Stoke this blow hits with. A gun's shot that spends it (`stoke_go`, set as it is fired) takes it all as it lands, for every
## pellet of the pull; a blow spends it once it is over (_spend_stoke), so everything it struck had it.
func _stoke_now() -> int:
	if not _shot.get("stoke_go", false):
		return _stoke
	if not _shot.has("stoke"):
		_shot["stoke"] = _stoke
		_spend_stoke()
	return _shot.stoke


## Step 724: a finisher or charged blow landed, up close: what it spends is gone.
func _heavy_spent() -> void:
	links.spent()
	_spend_stoke()


func _spend_stoke() -> void:
	if _stoke <= 0:
		return
	popup_text("Stoke spent", Color(1.0, 0.6, 0.25))
	if is_inside_tree():
		ImpactFx.burst(get_parent(), global_position + Vector3(0, 1.0, 0), Vector3.UP, Color(1.0, 0.55, 0.2), 6 + _stoke)
	_stoke = 0


## After one of your hits lands: Firebrand on a crit, Slipstream on a kill.
func _perk_after_hit(enemy: Combatant, result: Dictionary) -> void:
	if result.get("crit", false) and _perk(&"firebrand") and not enemy.is_dead() and rng.randf() < ArmorPerks.value(&"firebrand"):
		inflict(enemy, Enums.Status.WEAKEN)
	if enemy.is_dead() and _perk(&"slipstream"):
		apply_status(Enums.Status.HASTENED, 0.0, false, ArmorPerks.value(&"slipstream"))
	if enemy.is_dead() and _perk(&"wellspring"):
		caster.mp = minf(caster.mp + caster.max_mp * ArmorPerks.value(&"wellspring"), caster.max_mp)
	if enemy.is_dead() and _perk(&"ember_trail"):
		_ember_t = ArmorPerks.value(&"ember_trail", "secs")
	var pull_done: bool = _shot.get("stoke_go", false) or _shot.get("stoked", false)   # a pull stokes once, however many pellets land
	if _perk(&"stoke") and not result.get("blocked", false) and not pull_done and _stoke < int(ArmorPerks.value(&"stoke", "stacks")):
		_stoke += 1
		if not _shot.is_empty():
			_shot["stoked"] = true
		popup_text("Stoke %d" % _stoke, Color(1.0, 0.6, 0.25))   # the count is the cue, not the colour
		if is_inside_tree():
			ImpactFx.burst(get_parent(), global_position + Vector3(0, 1.0, 0), Vector3.UP, Color(1.0, 0.55, 0.2), 3 + _stoke)


## After a hit on you that you lived through: Last Stand under a third of your HP, Tidewall after
## a telegraphed special.
func _perk_after_taken(telegraphed: bool) -> void:
	if hp < max_hp * ArmorPerks.value(&"last_stand") and _perk_ready(&"last_stand"):
		_perk_used(&"last_stand")
		apply_status(Enums.Status.FORTIFIED, 0.0, false, ArmorPerks.value(&"last_stand", "secs"))
	if telegraphed and _perk_ready(&"tidewall"):
		_perk_used(&"tidewall")
		gain_barrier(max_hp * ArmorPerks.value(&"tidewall"))
		popup_text("Tidewall", Color(0.6, 0.85, 1.0))
		_pulse_shield(1.0)


## Thornbark: a guarded blow from close by hurts the attacker back (unblockable, by its Spirit).
func _thornbark(e: Enemy, raw: int) -> void:
	if e == null or e.is_dead():
		return
	var me := global_position if is_inside_tree() else position
	var at := e.global_position if e.is_inside_tree() else e.position
	if me.distance_to(at) > ArmorPerks.value(&"thornbark", "range") + e.hit_radius():
		return
	var r := DamageCalc.roll(rng, DamageCalc.unblockable(raw * ArmorPerks.value(&"thornbark"), e.stats.spirit, 0.0), false)
	r["sfx"] = "hit_blunt"
	e.receive(r, self)


## Mana Shield: while MP is over half, a share of the hit is paid in MP (hp_per_mp HP per MP), never
## taking MP below half. Returns the damage left for HP.
func _mana_shield(damage: float) -> float:
	var floor_mp := caster.max_mp * ArmorPerks.value(&"mana_shield", "above")
	var spare_mp := caster.mp - floor_mp
	if spare_mp <= 0.0:
		return damage
	var ratio := ArmorPerks.value(&"mana_shield", "hp_per_mp")
	var soaked := minf(damage * ArmorPerks.value(&"mana_shield"), spare_mp * ratio)
	caster.mp -= soaked / ratio
	return damage - soaked


## Bulwark Stance: the guard has been up long enough and the perk is ready.
func _stance_up() -> bool:
	return guard_held >= ArmorPerks.value(&"bulwark_stance", "held") and _perk_ready(&"bulwark_stance")


## Deep Roots: standing still (no blow, no cast) grows a root every `every` s, up to `stacks`;
## moving drops them. Each new root shows its count and a ring at your feet.
func _tick_roots(delta: float) -> void:
	if not _perk(&"deep_roots"):
		_roots = 0
		return
	var still := Vector2(velocity.x, velocity.z).length() < 0.3 and _swing_cd <= 0.0 and _cast_lock <= 0.0
	if not still:
		if _roots > 0:
			popup_text("Uprooted", Color(0.8, 0.8, 0.8))
		_roots = 0
		_still_t = 0.0
		return
	_still_t += delta
	if _still_t >= ArmorPerks.value(&"deep_roots", "every") and _roots < int(ArmorPerks.value(&"deep_roots", "stacks")):
		_still_t = 0.0
		_roots += 1
		popup_text("Roots %d" % _roots, Color(0.55, 0.85, 0.6))
		if is_inside_tree():
			_show_ring(0.6 + 0.25 * _roots, Color(0.55, 0.85, 0.6))
			Sfx.play("guard_up", WorldPos.of(self) + Vector3(0, 0.3, 0), -12.0, 0.6 + 0.1 * _roots, true)


## Groundbreaker: a charged blow's shockwave knocks down every regular enemy around you.
func _groundbreaker() -> void:
	if not is_inside_tree():
		return
	var r := ArmorPerks.value(&"groundbreaker", "radius")
	Sfx.play("finish_quake", global_position + Vector3(0, 0.2, 0), -6.0, 1.1, true)
	FinisherFx.quake(get_parent(), global_position, r)
	_shake(0.25)
	for e in get_tree().get_nodes_in_group("enemies"):
		var c := e as Enemy
		if c and not c.is_dead() and c.boss_rank == "" and c.global_position.distance_to(global_position) <= r + c.hit_radius():
			c.stun(ArmorPerks.value(&"groundbreaker", "stun"), "Knocked down!")


## Ember Trail: for a few seconds after a kill, your steps drop embers; an enemy on one burns.
func _tick_embers(delta: float) -> void:
	for i in range(_embers.size() - 1, -1, -1):
		_embers[i][1] -= delta
		if _embers[i][1] <= 0.0:
			_embers.remove_at(i)
	if _ember_t > 0.0:
		_ember_t -= delta
		_ember_next -= delta
		if _ember_next <= 0.0:
			_ember_next = ArmorPerks.value(&"ember_trail", "every")
			var at := global_position if is_inside_tree() else position
			_embers.append([at, ArmorPerks.value(&"ember_trail", "life")])
			if is_inside_tree():
				ImpactFx.burst(get_parent(), at + Vector3(0, 0.15, 0), Vector3.UP, Color(1.0, 0.5, 0.15), 4)
				DeepLight.fire(get_tree(), at, ArmorPerks.value(&"ember_trail", "radius"), ArmorPerks.value(&"ember_trail", "life"))   # step 451
	if _embers.is_empty() or not is_inside_tree():
		return
	var r := ArmorPerks.value(&"ember_trail", "radius")
	for e in get_tree().get_nodes_in_group("enemies"):
		var c := e as Combatant
		if c == null or c.is_dead() or c.statuses.has(Enums.Status.BURN):
			continue
		for spot in _embers:
			if (spot[0] as Vector3).distance_to(c.global_position) <= r + c.hit_radius():
				inflict(c, Enums.Status.BURN, stats.strength)
				break


## Second Wind: a hit that would knock you out leaves 1 HP (then a long cooldown).
func modify_incoming(damage: float, result: Dictionary) -> float:
	damage = super.modify_incoming(damage, result)
	if not result.get("heal", false):
		damage *= 1.0 + progress.equipment.glass_taken()   # step 169: glass chips and perks cost damage taken
	if not result.get("heal", false):   # step 241: tree mods on damage taken (Ember Skin, Braced Charge, Iron Calm)
		damage *= maxf(0.0, 1.0 + build.mod(BuildEvents.MOD_DMG_TAKEN, {"enemy": _last_attacker if is_instance_valid(_last_attacker) else null,
			"dot": result.get("dot", false)}))
	if _roots > 0 and not result.get("dot", false):
		damage *= 1.0 - ArmorPerks.value(&"deep_roots") * _roots
	if _perk(&"endurance") and hp >= max_hp * ArmorPerks.value(&"endurance", "above") and not result.get("heal", false):
		damage *= 1.0 - ArmorPerks.value(&"endurance")
	if _perk(&"mana_shield") and not result.get("heal", false) and not result.get("dot", false):
		damage = _mana_shield(damage)
	if damage * statuses.taken_mult() >= hp + barrier and hp > 1.0 and not result.get("heal", false) \
			and not result.get("dot", false) and _perk_ready(&"second_wind"):
		_perk_used(&"second_wind")
		popup_text("Second Wind", Color(0.55, 0.75, 1.0))
		Sfx.play("parry", global_position + Vector3(0, 1, 0), -6.0, 0.7, true)
		return (hp - 1.0) / maxf(statuses.taken_mult(), 0.01)
	return damage


## Bloodwell: disks and spells heal more.
func heal(amount: float) -> void:
	if not ChallengeRun.mends():
		return
	if _perk(&"bloodwell"):
		amount *= 1.0 + ArmorPerks.value(&"bloodwell")
	amount *= curse(&"frail_mending", 1.0) * healing_mult()
	var spare := hp + amount - max_hp
	super.heal(amount)
	if spare > 0.0 and _perk(&"overflow") and not is_dead():
		var cap := max_hp * ArmorPerks.value(&"overflow")
		if barrier < cap:
			gain_barrier(spare, cap)
			popup_text("Overflow", Color(0.6, 0.85, 1.0))


## The one way the player puts a status on an enemy (GDD 22): it completes a reaction if the enemy
## holds the partner status (Reactions), else it applies normally. `react` = false for statuses a
## reaction or area makes itself, so reactions never chain. Returns what apply_status did, or
## "reaction".
func inflict(enemy: Combatant, kind: Enums.Status, hit_damage: float = 0.0, add_stack: bool = true,
		react: bool = true, seconds: float = -1.0, share: float = 1.0) -> String:
	if enemy == null or enemy.is_dead():
		return ""
	if react and Reactions.try(self, enemy, kind, hit_damage, share):
		myth.inflicted(enemy, kind)
		return "reaction"
	hit_damage *= share   # step 732: a weak status still sets off a whole reaction
	if build != null:   # step 241: tree mods on the statuses you apply (Gnash, Lingering Flame, Flash Point, Hamstring)
		var sctx := {"enemy": enemy, "by_spell": spell_landing}
		var stretch := build.mod(BuildEvents.MOD_STATUS_SECS, sctx, kind)
		if stretch != 0.0:
			var base := seconds if seconds > 0.0 else float(StatusEffects.cfg(kind).get("duration", 0.0))
			seconds = maxf(0.1, base * (1.0 + stretch))
		hit_damage *= maxf(0.0, 1.0 + build.mod(BuildEvents.MOD_STATUS_DMG, sctx, kind))
		var slow := build.mod(BuildEvents.MOD_STATUS_SLOW, sctx, kind)
		if slow > 0.0:
			enemy.statuses.slowed_by[kind] = clampf(1.0 - slow, 0.0, 1.0)
	enemy.dot_by = get_instance_id()   # step 507: DOT_KILL's credit
	var got := enemy.apply_status(kind, hit_damage, add_stack, seconds)
	if react and got in ["applied", "stacked"]:
		myth.inflicted(enemy, kind)
	if react and build != null and got in ["applied", "stacked", "jolt"]:   # step 223: Arc Coil rides this
		build.fire(BuildEvents.STATUS, {"enemy": enemy, "status": kind, "by_spell": spell_landing, "result": {}})
	return got


## Step 152: re-registers the rules of every trigger chip worn (called whenever stats are recomputed,
## which every equip, socket and unsocket does).
func _sync_chip_rules() -> void:
	if build == null or progress == null or progress.equipment == null:
		return
	build.clear_source(ChipTriggers.SOURCE)
	for r in ChipTriggers.rules_for(progress.equipment.pieces()):
		build.add_rule(r)
	build.clear_source(PassiveTree.SOURCE)   # step 158: the owned tree nodes with an effect
	for r in PassiveTree.rules(progress):
		build.add_rule(r)
	build.clear_source(Ascendancy.SOURCE)   # step 170 (B7): the ascendancy nodes and the form traits
	for r in Ascendancy.rules(progress):
		build.add_rule(r)
	build.clear_source(FormTraits.SOURCE)
	for r in FormTraits.rules(progress):
		build.add_rule(r)
	build.clear_source(PrimeEffects.SOURCE)   # step 160 (B9): the held Prime weapon's chosen rule effects
	for r in PrimeEffects.rules_for(weapon_item):
		build.add_rule(r)
	build.clear_source(ArmorPerks.SOURCE)   # step 507: the armor perks written as rules, and built-in bonuses
	for r in ArmorPerks.rules_for(progress.equipment.pieces()):
		build.add_rule(r)
	build.clear_source(ArmorLinks.SOURCE)   # step 724
	for r in ArmorLinks.rules_for(progress.equipment.core) + ArmorLinks.rules_for(progress.equipment.board):
		build.add_rule(r)
	build.clear_source(Implicits.SOURCE)   # step 405: ascended and Mythic pieces
	for r in Implicits.rules_for(progress.equipment.pieces()):
		build.add_rule(r)
	_sync_relic2_rules()
	_perk_key = ""
	_sync_weapon_perks()


## Step 154: the active mastery perks and the rolled perk of the worn weapon, as BuildEvents rules.
## Rebuilt when the weapon, a pick or the tech that unlocks a perk changes (cheap key check).
var _perk_key := ""


func _sync_weapon_perks() -> void:
	if build == null or progress == null or weapon_item == null or weapon == null:
		return
	var tech := progress.tech.get_tech(weapon.type)
	var key := "%d|%s|%s" % [weapon_item.uid, weapon_item.perk, str(weapon_item.active_mastery(tech))]
	if key == _perk_key:
		return
	_perk_key = key
	build.clear_source(WeaponPerks.SOURCE)
	for r in WeaponPerks.rules_for(weapon_item, tech):
		build.add_rule(r)


## Rebuilds the weapon's rules (its family's default status and its element's infusion) when the
## weapon, its crit-only flag or its element changes. Both are plain BuildEvents rules.
func _sync_build_rules() -> void:
	if weapon == null:
		return
	var elem: Array = weapon_item.hit_element() if weapon_item else [weapon.element, 0.0]
	var key := "%s|%d|%d|%d|%s" % [weapon.family, weapon.status, int(weapon.status_chance * 1000), elem[0], str(weapon.status_on_crit)]
	_sync_weapon_perks()
	if key == _rules_key:
		return
	_rules_key = key
	build.clear_source(&"family")
	build.clear_source(&"element")
	if weapon.status != Enums.Status.NONE and weapon.status_chance > 0.0:
		build.add_rule({"trigger": BuildEvents.CRIT if weapon.status_on_crit else BuildEvents.HIT,
			"chance": weapon.status_chance, "conds": [{"k": "unblocked"}], "source": &"family",
			"effect": {"kind": "apply_status", "status": weapon.status, "add_stack": false}})
	var es: Enums.Status = Tuning.ELEMENT_STATUS.get(elem[0], Enums.Status.NONE)
	# One roll, not two, when the infusion gives the status the family already applies.
	if es != Enums.Status.NONE and not (es == weapon.status and weapon.status_chance >= Tuning.ELEMENT_STATUS_CHANCE):
		build.add_rule({"trigger": BuildEvents.HIT, "chance": Tuning.ELEMENT_STATUS_CHANCE,
			"conds": [{"k": "unblocked"}], "source": &"element",
			"effect": {"kind": "apply_status", "status": es, "add_stack": false}})


## Cleansing Flow: debuffs on you last half as long.
func apply_status(kind: Enums.Status, hit_damage: float = 0.0, add_stack: bool = true, seconds: float = -1.0) -> String:
	if _perk(&"cleansing_flow") and not StatusEffects.is_buff(kind):
		var base: float = seconds if seconds > 0.0 else float(StatusEffects.cfg(kind).get("duration", 0.0))
		if base > 0.0:
			seconds = base * ArmorPerks.value(&"cleansing_flow")
	if kind == Enums.Status.SHOCK and progress != null and progress.equipment != null:
		var cut := progress.equipment.lab_chip(&"grounding")   # step 223: Grounding chips shorten Shock on you
		if cut > 0.0:
			var sbase: float = seconds if seconds > 0.0 else float(StatusEffects.cfg(kind).get("duration", 0.0))
			if sbase > 0.0:
				seconds = sbase * (1.0 - minf(cut, 0.9))
	return super.apply_status(kind, hit_damage, add_stack, seconds)


## Back on your feet after a knock-out: full HP and MP, no statuses.
func revive() -> void:
	hp = max_hp
	caster.mp = caster.max_mp
	statuses.active.clear()
	barrier = 0.0
	_ward_t = 0.0
	links.reset()
	myth.reset()
	terrain_mult = 1.0
	_shove = Vector3.ZERO
	if guarding:
		guard_down()
	body_mesh.rotation.z = 0.0
	if model:
		model.reset()
	velocity = Vector3.ZERO
	snap_visual()


func _on_died() -> void:
	# Knock-out: the arena decides what happens (shard loss, return to town). A creature model
	# falls over by itself (its "die" pose); the grey-box capsule just tips.
	if model == null:
		body_mesh.rotation.z = PI / 2.0
	else:
		animate("die")
