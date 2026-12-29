class_name RotHeart
extends Combatant
## The Rotbloom's heart (GDD 19, step 10): the siege's last stage, a stationary mini-boss that rises at
## the largest maw. GDD 18 rules: every blow has a readable red tell and can be stepped out of; a break
## gauge fills as you hurt it and, full, it opens (takes more damage, stops attacking); a part that
## breaks (its three spore sacs, which are its attackers); two phases. It keeps sending runners down
## the lanes in phase 1 (the siege spawns them through `send_runners`). Hard gives it one more move.
##
## Step 75 (batch D) rebuilt the fight around the lanes and the wards: it is three phases (66% and 33%),
## and it attacks the siege itself, not only the player:
##   Taproot (every phase): a red line to the nearest ward (or the Wardheart); the ward is choked
##     (a rot crust, it stops for a while) or the Wardheart takes a chip, and the root stays in the
##     ground: the heart is ROOTED for a few seconds (the opening its own move creates).
##   Spore Burst: one burst per standing sac, so every broken sac weakens it.
##   Seed Pods (phase 2+): red circles on ward plinths; pop the pod before the circle fills or the
##     ward is choked. Phase 2 also sends an elite down the lane farthest from you.
##   Rot Tide (phase 3): every lane pulses red, then each lane with no working ward on it hits the
##     Wardheart; the heart is left WITHERED. Phase 3 sends a second elite.
## Numbers are for the balance pass.
##
## Step 574 made it a fight you move in (GDD 19 "A fight you move in"), the same rules for all three hearts:
##   The bare side: a third of it lies bare and glowing (two petals down, a gold mark before it), the rest is shut. Your
##     blows on a shut side do CLOSED_MULT; every SIDE_TIME s, or SIDE_SHARE of its health, the bare side moves a third
##     of the way round, with a tell. Wards and damage over time ignore it.
##   The sweep (`HeartSweep`): while it is open one slow root goes round it along the ground.
##   A red circle at you as each phase begins and at least every AIM_EVERY s, sacs or no sacs.
##   Every phase owes its own move (`_owes_move`): it can't be burst past it.

signal opened
signal closed
signal sac_broken(left: int)
signal phase_changed(phase: int)
signal rooted

enum Stage { RISING, GUARDED, OPEN }

const HP_MULT := 16.0           # of a Rustcarapace of the same level: the base its spore sacs are cut from...
const STRETCH := 1.5            # ...and how much longer the heart itself lasts (step 442: 3, it died in 4-9 s; step 574: less, its shut sides now make up the time)
const RISE_TIME := 2.2
const OPEN_TIME := 6.0
const OPEN_MULT := 1.5          # damage taken while open
const BREAK_SHARE := 0.10       # of max HP fills the gauge the first time...
const BREAK_GROWTH := 1.25      # ...and this much more each time after
const SAC_BREAK_FILL := 0.35    # a broken sac fills this share of the gauge
const SAC_HP_SHARE := 0.05      # of the heart's HP before STRETCH: breaking them opens it as fast as ever
const PHASE_AT := [0.66, 0.33]  # HP shares where phases 2 and 3 begin
const ATTACK_GAP := [3.2, 2.8, 2.3]  # by phase
const RUNNER_GAP := [13.0, 0.0, 0.0]  # a phase-1 trickle only: later phases have the elites instead
const RUNNER_COUNT := [3, 0, 0]
const ROOT_TELL := 1.6
const ROOT_WIDTH := 2.4
const ROOT_MAX := 40.0
const ROOT_CHOKE := 7.0         # seconds a ward stays choked by a root
const ROOT_CHIP := 3.0          # Wardheart HP a root takes when it has no ward to choke
const ROOT_BLOW := 1.6
const ROOTED_TIME := 3.5
const SEED_TELL := 4.0
const SEED_RADIUS := 3.0
const SEED_CHOKE := 8.0
const SEED_HP_SHARE := 0.025    # of the heart's max HP
const TIDE_TELL := 3.2
const TIDE_COST := 4.0          # Wardheart HP a lane's tide takes when no working ward holds it
const WITHER_TIME := 4.0
const ROOTED_BREAK := 2.0       # break gauge fills this much faster while rooted or withered
const HARD_GAP := 0.85
const BURST_TELL := 1.35
const BURST_RADIUS := 3.4
const LASH_TELL := 1.5
const LASH_LENGTH := 15.0
const LASH_WIDTH := 2.6
const RING_TELL := 1.8
const RING_RADIUS := 6.5
const REACH := 24.0             # it only attacks what is this close
const LOB_REACH := 80.0         # a Spore Burst is lobbed this far at a player out of REACH (the one holding the Wardheart)
const NAME := "Rotbloom Heart"
## The Blightheart (step 130, region 2's heart): the same loop with venom sacs (their bursts and seed pods
## leave Poison) and the Leech Tether from phase 2 on. Cutting the tether (hitting its knot) opens the heart.
const BLIGHT_NAME := "Blightheart"
const BLIGHT_HP_MULT := 1.5     # a bit harder than the Rotbloom heart (the balance pass, row 139, tunes it)
const BLIGHT_STRETCH := 1.25      # step 442: 2; step 574 as above
const TETHER_TIME := 4.0        # seconds before the drained ward is choked
const TETHER_CHOKE := 8.0
const TETHER_STUN := 3.0
const TETHER_HP_SHARE := 0.02   # of the heart's max HP: the knot (one real hit's worth)
const VENOM_POWER := 0.2        # Poison from a venom burst, as a share of the heart's strength

## Region 3's Door Core (R3-10, step 230): the station's security core, the Lockdown Siege's heart. The same
## fight (sacs = its capacitors, break gauge, phases, taproot = a cable, burst = a spark ball) plus sweeper
## beams across the yard and, from phase 2, a Reboot pulse that restarts every wreck within REBOOT_RADIUS
## unless the relay coil that appears is broken first (3 s stun: the opening).
const CORE_NAME := "Door Core"
const CORE_HP_MULT := 1.35
const CORE_STRETCH := 1.1        # step 442: 2; step 574 as above
const SWEEP_TELL := 1.9
const SWEEP_LENGTH := 36.0
const SWEEP_WIDTH := 2.6
const REBOOT_TELL := 4.0
const REBOOT_RADIUS := 12.0
const COIL_STUN := 3.0
const COIL_HP_SHARE := 0.02     # of the core's max HP: one real hit's worth
const LOCK_GAP := 0.6           # from slamming shut to the move it owes
const ALLOY_BODY := Color(0.3, 0.38, 0.35)
const ALLOY_WORN := Color(0.17, 0.2, 0.2)
## Step 574, the bare side.
const BARE_HALF := 70.0         # degrees each side of its middle: 20 of overlap, so an edge of the next side is a short walk
const CLOSED_MULT := 0.4        # what a blow on a shut side still does (and it gets nothing from OPEN_MULT)
const SIDE_TIME := 5.5          # seconds a side stays bare, its tell and all...
const SIDE_SHARE := 0.25        # ...or until this share of max HP has been taken from it
const SIDE_TELL := 1.4
const SIDE_FILL := 0.12         # of the break gauge: the first blow you land on a side that has just been bared
const SIDE_AT := 1.547          # rad: the bare sides lie in the gaps between the sacs (0.5 + 60 degrees), so nothing stands in the way
const SWEEP_BEHIND := 100.0     # degrees behind you that the sweeping root comes up
const AIM_FIRST := 0.9          # seconds into a phase that the red circle comes...
const AIM_EVERY := 7.0          # ...and the longest it goes without one
const LAST_STAND := 0.12        # of max HP: phase 3 holds here until its Rot Tide has begun
const FINISH := 1.15            # seconds from the last blow to its bursting
var core := false
var coils_broken := 0
var reboots_landed := 0
var wrecks_rebooted := 0
var _locked := false            # it slammed shut at a phase's end and owes that phase's move (`_owes_move`)
var _coil: RotSac
var _coil_t := -1.0
var _coil_tell: AttackTelegraph
var kind := NAME
## Set by the siege before `setup`: the region 2 heart.
var blight := false
var tethers_cut := 0
var tethers_drained := 0
var _tethers: Array = []        # [{t, knot, line, at}]
var mode: Enums.Mode = Enums.Mode.NORMAL
var rng := RandomNumberGenerator.new()
var stage: Stage = Stage.RISING
var phase := 1
var break_gauge := 0.0
var break_max := 1.0
var opens := 0
var sacs: Array[RotSac] = []
var dmg_mult := 1.0
## True while it is open from its own move (rooted or withered): the same opening, shorter.
var is_rooted := false
## The siege it belongs to (null in a bare test): the lanes, wards and Wardheart its moves reach for.
var siege: GateSiege
var pods: Array[RotSac] = []
var _tells: Array = []
## Per move: how many times it was thrown / hurt a player (the siege bot and tests read these).
var moves_thrown := {}
var player_hits := {}
var attack_calls := 0
var no_target := 0
## The siege supplies this: send_runners(count) sends a pack down the next lane.
var send_runners := Callable()

var _timer := RISE_TIME
var _gap := 2.5
var _runner_cd := 6.0
var _move := 0
var _t := 0.0
var _glow: StandardMaterial3D
## The `SiegeKit` file its parts come from ("" = primitives) and the two materials the fight drives in it.
var _art := ""
var _core_mat: ShaderMaterial
var _skin_mat: ShaderMaterial
var _body_mat: StandardMaterial3D
var _petals: Array[Node3D] = []
var _petal_o: Array[float] = []      # how far each one is down, 0..1
var _light: OmniLight3D
var side := 0                        # which third is bare (0..2, `side_angle`)
var side_next := 0
var side_dir := 1                    # which way round it goes next
var sides_moved := 0
var sides_struck := 0                # fresh sides hit (the reward for moving)
var _side_t := SIDE_TIME
var _side_taken := 0.0
var _fresh := false                  # just bared and not hit yet
var _flare := 0.0
var _shut_cd := 0.0
var _mark: BareMark
var _sweeper: HeartSweep
var sweeps := 0
var _aim_t := AIM_EVERY
var _phase_aim := false              # the one a phase begins with: it waits for nothing
var _shown := {}                     # phase -> its own move has come
var _roots: Array[Node3D] = []
var _petal_open := 0.0
## Its health x (the siege's Slow Tide deal); set before `setup`.
var hp_deal := 1.0


## Builds the heart at `at` for `p_level`. `ref` (a regular kind's profile) sets the stat scale.
func setup(at: Vector3, p_level: int, p_mode: Enums.Mode, seed_value: int = 1) -> void:
	rng.seed = seed_value
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # rooted: only its parts move, by tweens
	mode = p_mode
	team = 1
	level = p_level
	add_to_group("enemies")
	var d: Dictionary = SliceContent.enemy_data("Rustcarapace")
	var s := StatBlock.make(d.stats[0], d.stats[1], d.stats[2], d.stats[3], d.stats[4], d.stats[5], d.stats[6])
	var g := StatBlock.make(d.growth[0], d.growth[1], d.growth[2], d.growth[3], d.growth[4], d.growth[5], d.growth[6])
	var at_lv := StatBlock.at_level(s, g, level)
	at_lv.hp *= HP_MULT * Difficulty.mode_hp_mult(mode) * (BLIGHT_HP_MULT if blight else (CORE_HP_MULT if core else 1.0)) * stretch() * hp_deal
	dmg_mult = Difficulty.mode_dmg_mult(mode)
	set_stats(at_lv)
	position = at
	if blight:
		kind = BLIGHT_NAME
	if core:
		kind = CORE_NAME
	hit_size = 2.3
	break_max = max_hp * BREAK_SHARE
	build_body(Color(0.2, 0.28, 0.1), 1.6, 3.2)
	var file := "door_core" if core else "rot_heart"
	if SiegeKit.has(file + "/bulb"):
		_art = file
	var sm := SphereMesh.new()
	sm.radius = 1.9
	sm.height = 3.6
	body_mesh.mesh = sm
	body_mesh.position.y = 1.6
	_glow = EnvMaterials.flat(Color(0.28, 0.14, 0.1), Color(0.9, 0.25, 0.12), 0.8, 0.6).duplicate()
	var core_mesh := MeshInstance3D.new()
	var cm := SphereMesh.new()
	cm.radius = 0.9
	cm.height = 1.8
	core_mesh.mesh = cm
	core_mesh.material_override = _glow
	core_mesh.position = Vector3(0, 1.5, 0)   # a crown that shows between the petals
	body_mesh.add_child(core_mesh)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.3, 0.2)
	light.light_energy = 1.6
	light.omni_range = 9.0
	light.position.y = 3.0
	add_child(light)
	_light = light
	# Three spore sacs round it: the part that breaks.
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		var sac := RotSac.new()
		sac.venom = blight
		if core:
			sac.art_key = "door_core/sac"
		sac.setup(self, sac_hp(), level)
		sac.position = Vector3(cos(a), 0, sin(a)) * 2.9
		add_child(sac)
		sac.broken.connect(_on_sac_broken)
		sacs.append(sac)
	if _art != "":
		core_mesh.free()
		_dress_model()
	else:
		_dress()
	if core and _body_mat != null:
		_body_mat.albedo_color = ALLOY_BODY
		_body_mat.metallic = 0.5
		_glow.albedo_color = Color(0.1, 0.2, 0.2)
		_glow.emission = Color(1.0, 0.72, 0.25)
	if core:
		light.light_color = Color(1.0, 0.75, 0.3)
	body_mesh.position.y = -2.6
	_petal_o.resize(_petals.size())
	_petal_o.fill(0.0)
	side = rng.randi() % 3
	side_dir = 1 if core or rng.randf() < 0.5 else -1
	side_next = posmod(side + side_dir, 3)
	_mark = BareMark.new()
	_mark.setup(deg_to_rad(BARE_HALF))
	add_child(_mark)
	_mark.pose(side_angle(side), side_angle(side_next), -1.0, 0.0, 0.0, 0.0)


## The look from the kit (step 414): the same parts in the same places, so every tell and opening reads as before.
## The Door Core has the same parts as machinery: a reactor drum, shutters for petals, conduits, capacitors.
## A ribbed bulb with its beating core in the crown, six hinged petals over it, eight roots, a stalk to each sac.
func _dress_model() -> void:
	var tint := SiegeKit.AMBER if core else (SiegeKit.VENOM if blight else SiegeKit.ROT)
	body_mesh.mesh = SiegeKit.mesh(_art + "/bulb", tint)
	body_mesh.material_override = null
	_body_parts[1].visible = false   # the gray box's nose
	_skin_mat = _own_material(body_mesh, "paint" if core else "rot", tint)   # it withers (or rusts) as this heart is hurt
	var beat := SiegeKit.place(body_mesh, _art + "/core", tint, false)
	if beat != null:
		if not core:
			beat.mesh = _short_vessels(beat.mesh as ArrayMesh)
		_core_mat = _own_material(beat, "core", tint)
	for i in 6:
		var a := TAU * i / 6.0
		var pivot := Node3D.new()
		pivot.position = Vector3(cos(a) * 1.25, -0.35, sin(a) * 1.25)
		pivot.rotation.y = -a
		body_mesh.add_child(pivot)
		SiegeKit.place(pivot, _art + "/petal", tint)
		_petals.append(pivot)
	for i in 8:
		var pivot2 := Node3D.new()
		pivot2.rotation.y = -(TAU * i / 8.0 + 0.2)
		add_child(pivot2)
		SiegeKit.place(pivot2, _art + "/root", tint)
		_roots.append(pivot2)
	for sac in sacs:
		var stalk := MeshInstance3D.new()
		stalk.mesh = SiegeKit.mesh(_art + "/stalk", tint)
		stalk.look_at_from_position(sac.position * 0.5 + Vector3(0, 1.4, 0), Vector3(0, 2.8, 0), Vector3.UP)
		stalk.rotate_object_local(Vector3.RIGHT, deg_to_rad(90.0))
		add_child(stalk)


static var _core_meshes := {}


## The core with its three vessels cut down to stubs (step 574): it lies bare the whole fight now, and from the game's
## camera the long one between two short ones read as a rude hand.
static func _short_vessels(m: ArrayMesh) -> ArrayMesh:
	if _core_meshes.has(m):
		return _core_meshes[m]
	var out := ArrayMesh.new()
	for i in m.get_surface_count():
		var arrays := m.surface_get_arrays(i)
		var pts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for j in pts.size():
			if pts[j].y > 1.8:
				pts[j].y = 1.8 + (pts[j].y - 1.8) * 0.3
		arrays[Mesh.ARRAY_VERTEX] = pts
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(i, m.surface_get_material(i))
	_core_meshes[m] = out
	return out


## This heart's own copy of one of a mesh's shared materials (null when the mesh has no such slot).
func _own_material(mi: MeshInstance3D, slot: String, tint: Color) -> ShaderMaterial:
	var shared := SiegeKit.material(slot, tint)
	for i in mi.mesh.get_surface_count():
		if mi.mesh.surface_get_material(i) == shared:
			var own := shared.duplicate() as ShaderMaterial
			mi.set_surface_override_material(i, own)
			return own
	return null


## The look without the kit (B5 part 2): a ribbed bulb whose petals close while it guards and splay when it opens,
## bruise-purple veins, surface roots in the ground, sacs on stalks. Only the core and the sacs glow;
## red still means danger. Purely visual: the hit sizes above are unchanged.
func _dress() -> void:
	_body_mat = EnvMaterials.flat(Color(0.2, 0.3, 0.1), Color(0.0, 0.0, 0.0), 0.0, 0.85).duplicate()
	body_mesh.material_override = _body_mat
	var petal_mat := EnvMaterials.flat(Color(0.5, 0.55, 0.3), Color.BLACK, 0.0, 0.8).duplicate()
	var vein_mat := EnvMaterials.flat(Color(0.3, 0.12, 0.32), Color(0.4, 0.1, 0.4), 0.15, 0.7)
	for i in 6:
		var a := TAU * i / 6.0
		var pivot := Node3D.new()
		pivot.position = Vector3(cos(a) * 1.5, 0.2, sin(a) * 1.5)
		pivot.rotation.y = -a
		body_mesh.add_child(pivot)
		var petal := MeshInstance3D.new()
		var pm := CapsuleMesh.new()
		pm.radius = 0.55
		pm.height = 3.4
		petal.mesh = pm
		petal.material_override = petal_mat
		petal.scale = Vector3(1.0, 1.0, 0.35)
		petal.position = Vector3(0, 1.5, 0)
		pivot.add_child(petal)
		var vein := MeshInstance3D.new()
		var vm := CapsuleMesh.new()
		vm.radius = 0.07
		vm.height = 2.8
		vein.mesh = vm
		vein.material_override = vein_mat
		vein.position = Vector3(0.0, 1.5, 0.2)
		pivot.add_child(vein)
		_petals.append(pivot)
	# Surface roots: tangled humps radiating over the ground (they thrash before a Taproot).
	var root_mat := EnvMaterials.flat(Color(0.16, 0.12, 0.08), Color.BLACK, 0.0, 0.95)
	for i in 8:
		var a2 := TAU * i / 8.0 + 0.2
		var pivot2 := Node3D.new()
		pivot2.position = Vector3(0, 0.1, 0)
		pivot2.rotation.y = -a2
		add_child(pivot2)
		var root := MeshInstance3D.new()
		var rm := CapsuleMesh.new()
		rm.radius = 0.28
		rm.height = 5.0
		root.mesh = rm
		root.material_override = root_mat
		root.rotation.x = deg_to_rad(90.0)
		root.position = Vector3(0, 0.12, -3.2)
		pivot2.add_child(root)
		_roots.append(pivot2)
	# Sacs hang from stalks.
	for sac in sacs:
		var stalk := MeshInstance3D.new()
		var sm2 := CylinderMesh.new()
		sm2.top_radius = 0.12
		sm2.bottom_radius = 0.2
		sm2.height = 2.0
		stalk.mesh = sm2
		stalk.material_override = vein_mat
		stalk.position = sac.position * 0.5 + Vector3(0, 1.4, 0)
		stalk.look_at_from_position(stalk.position, Vector3(0, 2.8, 0), Vector3.UP)
		stalk.rotate_object_local(Vector3.RIGHT, deg_to_rad(90.0))
		add_child(stalk)


## Visual tells: the sacs swell and redden before a burst, the roots thrash before a Taproot.
func _tell_look(m: String) -> void:
	if not is_inside_tree():
		return
	match m:
		"burst":
			for sac in sacs:
				if is_instance_valid(sac) and sac.body_mesh:
					var tw := sac.create_tween()
					tw.tween_property(sac.body_mesh, "scale", Vector3.ONE * 1.35, BURST_TELL * 0.9)
					tw.tween_property(sac.body_mesh, "scale", Vector3.ONE, 0.3)
		"taproot":
			for r in _roots:
				var tw2 := r.create_tween()
				tw2.tween_property(r, "scale", Vector3(1.0, 1.0, 1.6), ROOT_TELL * 0.9)
				tw2.tween_property(r, "scale", Vector3.ONE, 0.3)
		"ring", "tide":
			_petal_open = 0.4   # flare outward (eased back in _physics_process)


func _ready() -> void:
	# It rises out of the ground.
	if body_mesh:
		create_tween().tween_property(body_mesh, "position:y", 1.6, RISE_TIME).set_ease(Tween.EASE_OUT)
	Sfx.play(voice("heart_rise"), global_position + Vector3(0, 1.0, 0), 0.0, 1.0)


func sacs_left() -> int:
	var n := 0
	for s in sacs:
		if is_instance_valid(s) and not s.is_dead():
			n += 1
	return n


func is_open() -> bool:
	return stage == Stage.OPEN


func break_fraction() -> float:
	return clampf(break_gauge / break_max, 0.0, 1.0)


## A ward's "share of max HP" is taken of this, not of the heart's whole (huge) pool: wards help.
func ward_ref_hp() -> float:
	return max_hp * 0.04


func hit_radius() -> float:
	return -1000.0 if stage == Stage.RISING else super()


func modify_incoming(damage: float, result: Dictionary) -> float:
	var d := super.modify_incoming(damage, result)
	if result.get("closed", false):
		return d * CLOSED_MULT
	return d * OPEN_MULT if stage == Stage.OPEN and not result.get("dot", false) else d


func receive(result: Dictionary, from: Node = null) -> void:
	if is_dead() or stage == Stage.RISING:
		return
	var yours := _from_a_player(result, from)
	if yours and not is_bare_to(WorldPos.of(from as Node3D)):
		result = result.duplicate()
		result["closed"] = true
		result["blocked"] = true   # the small grey number with the shield
		_shut_sign()
	var before := hp
	super.receive(result, from)
	var taken := before - hp
	if taken > 0.0 and not is_dead():
		while phase <= PHASE_AT.size() and hp <= max_hp * float(PHASE_AT[phase - 1]) and not is_dead():
			_enter_phase(phase + 1)
	if not _locked and _owes_move() and hp <= hp_floor() + 0.5:
		_lock_down()
	if taken > 0.0 and not is_dead():
		_add_break(taken)
		if yours and not result.get("closed", false):
			_struck_bare(taken)


# --- The bare side (step 574) -------------------------------------------------------------------

## The middle of side `i` (0..2), as an angle on the ground.
func side_angle(i: int) -> float:
	return SIDE_AT + TAU * i / 3.0


## Is someone standing at `p` (world) before the bare side? Only where they stand counts, not how far off or what they
## swing, throw or cast: a gun or a spell goes round at its own range.
func is_bare_to(p: Vector3) -> bool:
	var c := WorldPos.of(self)
	return absf(wrapf(atan2(p.z - c.z, p.x - c.x) - side_angle(side), -PI, PI)) <= deg_to_rad(BARE_HALF)


## Wards, damage over time and anything with nobody behind it do what they always did.
func _from_a_player(result: Dictionary, from: Node) -> bool:
	return from is Combatant and (from as Combatant).team == 0 and not result.get("dot", false) and not result.get("heal", false)


func _shut_sign() -> void:
	if _shut_cd > 0.0:
		return
	_shut_cd = 1.6
	popup_text("Shuttered" if core else "Closed petals", Color(0.72, 0.76, 0.82))


## A shut side answers with a dull knock instead of the weapon's own bite.
func _hit_sound(result: Dictionary) -> void:
	if not result.get("closed", false):
		super(result)
		return
	var at := global_position + Vector3(0, 0.9, 0)
	if core:
		Sfx.play("block", at, -6.0, 0.72)
	else:
		Sfx.play("strike_wood", at, -7.0, 0.7)


## A blow on the bare side. The first on a side that has just been bared tears it: that is what walking round pays.
func _struck_bare(taken: float) -> void:
	_side_taken += taken
	if _side_taken >= max_hp * SIDE_SHARE:
		_side_t = minf(_side_t, SIDE_TELL)
	if not _fresh:
		return
	_fresh = false
	_flare = 1.0
	sides_struck += 1
	_add_break(break_max * SIDE_FILL)
	if is_inside_tree():
		var a := side_angle(side)
		var out := Vector3(cos(a), 0, sin(a))
		popup_text("Torn open!", BareMark.COL)
		_play("sac_pop", global_position + Vector3(0, 1.5, 0), 0.8)
		ImpactFx.burst(get_parent(), global_position + out * 2.0 + Vector3(0, 1.6, 0), out, _spill(), 14)


func _spill() -> Color:
	return Color(1.0, 0.8, 0.35) if core else (Color(0.8, 0.5, 1.0) if blight else Color(1.0, 0.62, 0.3))


func _tick_side(delta: float) -> void:
	_shut_cd -= delta
	_flare = move_toward(_flare, 0.0, delta * 2.0)
	if stage == Stage.RISING:
		return
	var was := _side_t
	_side_t -= delta
	if was > SIDE_TELL and _side_t <= SIDE_TELL:
		_play("side_tell", WorldPos.of(self) + Vector3(0, 1.5, 0), 1.0)
	if _side_t <= 0.0:
		_turn_side()


## The bare side moves on. The Rotbloom keeps its way round and turns back at each phase; the Blightheart can't be told
## (its tell can); the Door Core is a machine: always the same way.
func _turn_side() -> void:
	side = side_next
	sides_moved += 1
	if blight:
		side_dir = 1 if rng.randf() < 0.5 else -1
	side_next = posmod(side + side_dir, 3)
	_side_t = SIDE_TIME
	_side_taken = 0.0
	_fresh = true
	_flare = 1.0
	_play("side_open", WorldPos.of(self) + Vector3(0, 1.5, 0), 1.0)


# --- The sweep and the red circle (step 574) ----------------------------------------------------

## One root goes round while it is open: it comes up behind whoever is nearest and goes the way the bare side goes next, so
## walking ahead of it brings you to the new side.
func _start_sweep() -> void:
	if is_instance_valid(_sweeper) or not is_inside_tree() or is_dead() or _timer < 2.5:
		return
	var who := _nearest_player()
	var at := side_angle(side)
	if who != null:
		at = atan2(who.global_position.z - global_position.z, who.global_position.x - global_position.x)
	_sweeper = HeartSweep.new()
	add_child(_sweeper)
	_sweeper.setup(self, HeartSweep.Way.CLOCK if core else (HeartSweep.Way.SWING_BACK if blight else HeartSweep.Way.DRAG),
		rad_to_deg(at) - SWEEP_BEHIND * side_dir, side_dir, _timer, _art, SiegeKit.AMBER if core else (SiegeKit.VENOM if blight else SiegeKit.ROT))
	sweeps += 1
	_play("rot_tell", global_position + Vector3(0, 0.5, 0), 1.2)


func sweep_blow(pc: Combatant, mult: float) -> void:
	_deal(pc, mult, "root")
	_play("rot_lash", pc.global_position, 1.2)


func sweep_sound(ticks: bool) -> void:
	if is_inside_tree():
		Sfx.play("plate_step" if ticks else "roots_creak", global_position + Vector3(0, 0.4, 0), -6.0, 0.8)


func _end_sweep() -> void:
	if is_instance_valid(_sweeper):
		_sweeper.withdraw()


## The red circle that is always aimed at you: one as each phase begins, then never longer than AIM_EVERY without one
## (it waits for a sweep to pass, so there is one thing to step out of at a time).
func _tick_aim(delta: float) -> void:
	if stage == Stage.RISING:
		return
	_aim_t -= delta
	if _aim_t > 0.0:
		return
	if is_instance_valid(_sweeper) and not _phase_aim:
		_aim_t = 0.4
		return
	var target := _nearest_player(LOB_REACH)
	if target == null:
		return
	_phase_aim = false
	moves_thrown["burst"] = int(moves_thrown.get("burst", 0)) + 1
	_burst(target.global_position, 1)
	_play("rot_tell", global_position + Vector3(0, 1.5, 0), 1.0)


func _burst(at: Vector3, n: int) -> void:
	_aim_t = AIM_EVERY
	for i in n:
		var c := at + (Vector3.ZERO if i == 0 else Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(-4, 4)))
		var t := AttackTelegraph.circle(get_parent(), c, BURST_RADIUS, BURST_TELL)
		_tells.append(t)
		t.landed.connect(func(ctr: Vector3, r: float):
			_play("rot_burst", ctr, 1.0)
			_blast(func(p): return AttackTelegraph.point_in_circle(p.global_position, ctr, r, p.telegraph_margin()), 1.5, "burst"))


## The move a phase is about. Seeds and tethers need a ward to go for: with none built it is the Taproot.
func own_move(p: int) -> String:
	if p >= 3:
		return "tide"
	if core:
		return "sweep" if p == 1 else "reboot"
	if p == 1 or siege == null or siege.ward_spots().is_empty():
		return "taproot"
	return "tether" if blight else "seed"


## No heart can be burst past a phase (as the Royals, step 360; the Door Core since step 424, all three since 574): each
## owes its own move first. It has come once it is thrown; a Reboot (step 424) once it is answered or has landed.
func _owes_move(p: int = -1) -> bool:
	if siege == null or is_dead():
		return false
	return not _shown.get(phase if p < 0 else p, false)


func _came(m: String) -> void:
	if m == own_move(phase):
		_shown[phase] = true


## Its HP stops just above the next phase while it owes this one's move (and a blow big enough to pass two phases stops at
## the first that still owes one).
func hp_floor() -> float:
	for p in range(phase, 4):
		if _owes_move(p):
			return max_hp * (float(PHASE_AT[p - 1]) if p < 3 else LAST_STAND) + 1.0
	return 0.0


## Struck down to the floor too early: the shutters slam, and the move it owes comes at once.
func _lock_down() -> void:
	_locked = true
	break_gauge = 0.0
	_gap = minf(_gap, LOCK_GAP)
	popup_text("Locked down!" if core else "It clenches!", Color(1.0, 0.8, 0.4))
	if stage == Stage.OPEN:
		stage = Stage.GUARDED
		is_rooted = false
		_end_sweep()
		closed.emit()


## The owed move has come: with no sac left to break, that is the opening.
func _tick_lock() -> void:
	if not _locked or _owes_move():
		return
	_locked = false
	if stage == Stage.GUARDED and sacs_left() == 0:
		_open()


func stun(_seconds: float, _say: String = "Stunned!") -> void:
	_add_break(break_max * 0.15)


func can_be_stunned() -> bool:
	return false


## How many times longer this heart lasts than its base HP (step 442).
func stretch() -> float:
	return BLIGHT_STRETCH if blight else (CORE_STRETCH if core else STRETCH)


func sac_hp() -> float:
	return max_hp / stretch() * SAC_HP_SHARE


func _add_break(amount: float) -> void:
	if _locked or (stage != Stage.GUARDED and not (stage == Stage.OPEN and is_rooted)):
		return
	break_gauge += amount * (ROOTED_BREAK if is_rooted else 1.0)
	if break_gauge >= break_max:
		_open()


func _open() -> void:
	stage = Stage.OPEN
	is_rooted = false
	opens += 1
	break_gauge = 0.0
	break_max *= BREAK_GROWTH
	_timer = OPEN_TIME
	popup_text("Open!", Color(1.0, 0.85, 0.35))
	if is_inside_tree():
		Sfx.play(voice("heart_open"), global_position + Vector3(0, 1.5, 0), 0.0, 1.0)
	_start_sweep()
	opened.emit()


func _on_sac_broken(_sac: RotSac) -> void:
	var left := sacs_left()
	sac_broken.emit(left)
	if is_dead():
		return
	if stage == Stage.GUARDED:
		_add_break(break_max * SAC_BREAK_FILL)
	if left == 0 and stage == Stage.GUARDED and not _locked:
		_open()   # every sac gone: the heart is laid bare at once


func _enter_phase(p: int) -> void:
	phase = p
	_move = 0   # its own move comes first
	_aim_t = AIM_FIRST
	_phase_aim = true
	if not core and not blight:
		side_dir = -side_dir   # the Rotbloom turns back at each phase
		if _side_t > SIDE_TELL:
			side_next = posmod(side + side_dir, 3)
	phase_changed.emit(p)
	popup_text("It thrashes!" if p == 2 else "It rages!", Color(1.0, 0.5, 0.3))
	_play("heart_rise", WorldPos.of(self) + Vector3(0, 1.0, 0), 1.0 + 0.15 * (p - 2))
	if _glow:
		_glow.albedo_color = Color(0.28, 0.14, 0.1).lerp(Color(0.6, 0.1, 0.1), 0.4 * (p - 1))
	# The sacs grow back at every phase, and the siege answers: the arena's lanes burn brighter and
	# an elite is sent down the lane farthest from you (no padding: one, each phase).
	if siege:
		siege.heart_phase(p)
	for i in sacs.size():
		if not is_instance_valid(sacs[i]) or sacs[i].is_dead():
			var a := TAU * i / 3.0 + 0.5
			var sac := RotSac.new()
			sac.venom = blight
			if core:
				sac.art_key = "door_core/sac"
			sac.setup(self, sac_hp(), level)
			sac.position = Vector3(cos(a), 0, sin(a)) * 2.9
			add_child(sac)
			sac.broken.connect(_on_sac_broken)
			sacs[i] = sac


func cleanup() -> void:
	_cancel_reboot()
	if is_instance_valid(_sweeper):
		_sweeper.queue_free()
	_sweeper = null
	for t in _tethers:
		_free_tether(t)
	_tethers.clear()
	for t in _tells:
		if is_instance_valid(t):
			t.queue_free()
	_tells.clear()
	for p in pods:
		if is_instance_valid(p):
			p.remove_from_group("enemies")
			p.queue_free()
	pods.clear()


func _on_died() -> void:
	cleanup()
	for s in sacs:
		if is_instance_valid(s) and not s.is_dead():
			s.hp = 0.0
			s.queue_free()
	remove_from_group("enemies")
	if not is_inside_tree():
		return
	_finish()


## The end: every petal falls open and it swells, beating faster and brighter, until it bursts; what is left withers.
func _finish() -> void:
	_mark.hide()
	_play("heart_open", global_position + Vector3(0, 1.5, 0), 1.3)
	var tw := create_tween()
	tw.tween_method(_dying, 0.0, 1.0, FINISH)
	tw.tween_callback(_burst_apart)
	tw.tween_property(body_mesh, "scale", Vector3(1.0, 0.05, 1.0), 0.8).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)


func _dying(k: float) -> void:
	for i in _petals.size():
		_petal_o[i] = maxf(_petal_o[i], smoothstep(0.0, 0.55, k - 0.05 * i))
	_pose_petals()
	var beat := sin(k * k * 42.0)
	var swell := 1.0 + 0.28 * k * k + 0.06 * beat
	body_mesh.scale = Vector3(swell, 1.0 + 0.1 * k + 0.05 * beat, swell)
	if _core_mat:
		_core_mat.set_shader_parameter(&"energy", 1.2 + 3.0 * k * k + 0.4 * beat)
	if _light:
		_light.position = Vector3(0, 3.0, 0)
		_light.light_energy = 2.0 + 7.0 * k * k


func _burst_apart() -> void:
	var up := global_position + Vector3(0, 1.8, 0)
	_play("rot_burst", up, 0.6)
	Sfx.play("core_surge" if core else "bulb_burst", up, 2.0, 0.8)
	for i in 6:
		var d := Vector3(cos(TAU * i / 6.0), 0, sin(TAU * i / 6.0))
		ImpactFx.burst(get_parent(), up + d * 1.2, d, _spill(), 10)
	WaveRing.pulse(get_parent(), global_position, 1.5, 13.0, 0.8, _spill(), 0.6)
	WaveRing.pulse(get_parent(), global_position, 0.5, 8.0, 1.1, BareMark.COL, 0.35)
	for p in _petals:   # flung off with what held them
		p.hide()
	_fling_petals()
	if _light:
		_light.light_energy = 0.0
	if _nearest_player() != null:
		get_tree().call_group("camera_rig", "add_trauma", 0.45)


func _fling_petals() -> void:
	for i in _petals.size():
		var from := _petals[i]
		var bit := from.duplicate() as Node3D
		get_parent().add_child(bit)
		bit.global_transform = from.global_transform
		bit.show()
		var out := Vector3(cos(TAU * i / 6.0), 0, sin(TAU * i / 6.0))
		var land := global_position + out * (5.0 + 1.2 * (i % 3))
		var tw := bit.create_tween()
		tw.tween_method(_fly.bind(bit, bit.global_position, land, out), 0.0, 1.0, 0.75)
		tw.tween_interval(1.4)
		tw.tween_property(bit, "global_position:y", land.y - 1.5, 0.8).set_ease(Tween.EASE_IN)
		tw.tween_callback(bit.queue_free)


static func _fly(k: float, bit: Node3D, a: Vector3, b: Vector3, out: Vector3) -> void:
	bit.global_position = a.lerp(b, k) + Vector3(0, 3.2 * 4.0 * k * (1.0 - k) + 0.25 * k, 0)
	bit.global_rotate(Vector3(out.z, 0, -out.x), 0.12 * (1.0 - k))


# --- Behaviour ----------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if is_dead():
		return
	_t += delta
	if _glow:
		_glow.emission_energy_multiplier = (2.2 if stage == Stage.OPEN else 1.0) + _flare + 0.4 * sin(_t * 3.0)
	if _core_mat:
		_core_mat.set_shader_parameter(&"energy", (1.25 if stage == Stage.OPEN else 0.75) + 0.6 * _flare + 0.15 * sin(_t * 3.0))
	_animate_look(delta)
	_tick_tethers(delta)
	_tick_reboot(delta)
	_tick_lock()
	_tick_side(delta)
	_tick_aim(delta)
	if is_instance_valid(_sweeper):
		_sweeper.tick(delta)
	match stage:
		Stage.RISING:
			_timer -= delta
			if _timer <= 0.0:
				stage = Stage.GUARDED
		Stage.OPEN:
			_timer -= delta
			if _timer <= 0.0:
				stage = Stage.GUARDED
				is_rooted = false
				_gap = 1.5
				_end_sweep()
				closed.emit()
		Stage.GUARDED:
			_gap -= delta
			_runner_cd -= delta
			if _gap <= 0.0:
				_attack()
			if _runner_cd <= 0.0 and int(RUNNER_COUNT[phase - 1]) > 0:
				_runner_cd = float(RUNNER_GAP[phase - 1]) * _hard()
				if send_runners.is_valid():
					send_runners.call(int(RUNNER_COUNT[phase - 1]))


func _animate_look(delta: float) -> void:
	if body_mesh == null:
		return
	_petal_open = move_toward(_petal_open, 0.0, delta * 0.8)
	var warn := 1.0 - clampf(_side_t / SIDE_TELL, 0.0, 1.0) if stage != Stage.RISING and _side_t < SIDE_TELL else -1.0
	for i in _petals.size():
		# The bare side's two lie down, wide while it is open; the next side's two shiver and lift before it moves.
		var want := _petal_open
		if stage != Stage.RISING:
			if _petal_on(i, side):
				want = 1.0 if stage == Stage.OPEN else 0.8
			elif stage == Stage.OPEN:
				want = maxf(want, 0.1)
			if warn >= 0.0 and _petal_on(i, side_next):
				want = 0.12 + 0.16 * warn + 0.05 * sin(_t * 34.0)
		_petal_o[i] = move_toward(_petal_o[i], want, delta * (3.6 if want > _petal_o[i] else 2.6))
	_pose_petals()
	_mark.pose(side_angle(side), side_angle(side_next), warn, _flare, 0.0 if stage == Stage.RISING else 1.0, _t)
	if _light:
		var a := side_angle(side)
		_light.position = _light.position.lerp(Vector3(cos(a) * 2.6, 2.4, sin(a) * 2.6), MoveFeel.smooth(8.0, delta))
		_light.light_energy = (3.0 if stage == Stage.OPEN else 2.0) + 0.5 * sin(_t * 3.0) + 2.0 * _flare
	# Heartbeat: quicker each phase, a hard flare while open.
	var beat := 1.0 + 0.035 * sin(_t * (3.0 + 1.5 * (phase - 1)) * (1.4 if stage == Stage.OPEN else 1.0))
	body_mesh.scale = Vector3(beat, 1.0 / beat, beat)
	if _skin_mat:
		var hurt := 1.0 - clampf(hp / max_hp, 0.0, 1.0)
		if core:
			_skin_mat.set_shader_parameter(&"rust", 0.5 + 0.5 * hurt)
			_skin_mat.set_shader_parameter(&"base_color", LabKit.PAINT.lerp(LabKit.STEEL, hurt * 0.8))
		else:
			_skin_mat.set_shader_parameter(&"wilt", hurt * 0.85)
		SiegeKit.flash(body_mesh, _flash_timer > 0.0)
	if _body_mat:
		var rot := 1.0 - clampf(hp / max_hp, 0.0, 1.0)
		if core:
			_body_mat.albedo_color = ALLOY_BODY.lerp(ALLOY_WORN, rot * 0.8)
		else:
			_body_mat.albedo_color = Color(0.2, 0.3, 0.1).lerp(Color(0.12, 0.08, 0.1), rot * 0.8)


func _petal_on(i: int, s: int) -> bool:
	return absf(wrapf(TAU * i / 6.0 - side_angle(s), -PI, PI)) < deg_to_rad(40.0)


func _pose_petals() -> void:
	for i in _petals.size():
		_petals[i].rotation.z = -deg_to_rad(8.0 + 62.0 * _petal_o[i])


func _hard() -> float:
	return HARD_GAP if mode >= Enums.Mode.HARD else 1.0


func _moves() -> Array:
	# From phase 2 on the phase's own move comes first (step 574), then a circle at you.
	var m: Array = ["burst", "taproot"]
	if core:
		m = ["burst", "sweep", "taproot", "sweep"]
		if phase == 2:
			m = ["reboot", "sweep", "burst", "taproot"]
		elif phase >= 3:
			m = ["tide", "sweep", "burst", "reboot", "sweep", "taproot"]
		if mode >= Enums.Mode.HARD:
			m.append("ring")
		return m
	if phase >= 2:
		m = ["seed", "burst", "taproot"] if phase == 2 else ["tide", "burst", "seed", "taproot"]
		if blight:   # the Leech Tether takes the place of a taproot
			m = ["tether", "burst", "seed", "taproot"] if phase == 2 else ["tide", "burst", "tether", "seed", "taproot"]
	if mode >= Enums.Mode.HARD:
		m.append("ring")   # Hard: one more move (GDD 19)
	return m


func _nearest_player(reach: float = REACH) -> Combatant:
	var best: Combatant = null
	var bd := reach
	var players: Array = get_tree().get_nodes_in_group("players") if is_inside_tree() else []
	for p in players:
		var c := p as Combatant
		if c and not c.is_dead():
			var d := Vector2(c.global_position.x - global_position.x, c.global_position.z - global_position.z).length()
			if d < bd:
				bd = d
				best = c
	return best


func _attack() -> void:
	var target := _nearest_player()
	attack_calls += 1
	if target == null:
		no_target += 1
	_gap = float(ATTACK_GAP[phase - 1]) * _hard()
	_tells = _tells.filter(func(t): return is_instance_valid(t))
	var moves := _moves()
	var m: String = moves[_move % moves.size()]
	_move += 1
	# Nobody near: a burst is lobbed at a player holding the Wardheart (far away, so the tell is the
	# same red circle and can be stepped out of); otherwise it turns on the lanes instead.
	if target == null and m == "burst":
		target = _nearest_player(LOB_REACH)
	if target == null:
		if siege == null:
			return
		if m == "burst" or m == "ring":
			m = "taproot"
	# Each sac still standing throws a burst; with none left the heart throws one itself (step 574).
	if m == "tether" and (siege == null or siege.ward_spots().is_empty()):
		m = "taproot"
	if (m == "sweep" or m == "reboot") and (siege == null or not core):
		m = "taproot"
	if m == "reboot" and _coil_t >= 0.0:
		m = "sweep"   # one coil at a time
	if _locked and _owes_move() and _coil_t < 0.0 and _tethers.is_empty():
		m = own_move(phase)
	if (m == "seed" or m == "tide") and siege == null:
		m = "burst"
	var at := target.global_position if target else global_position
	moves_thrown[m] = int(moves_thrown.get(m, 0)) + 1
	_tell_look(m)
	if m != "reboot":   # that one has come once it is answered or has landed
		_came(m)
	match m:
		"burst":
			# One spore burst per sac still standing (at most one in phase 1, two in 2, three in 3), never none.
			_burst(at, clampi(sacs_left(), 1, phase))
		"taproot":
			_taproot(at)
		"seed":
			if not _seed():
				_taproot(at)
		"tether":
			if not _leech_tether(at):
				_taproot(at)
		"tide":
			_tide()
		"sweep":
			_sweep(at)
		"reboot":
			_reboot()
		"ring":
			var origin2 := global_position
			var t := AttackTelegraph.circle(get_parent(), origin2, RING_RADIUS, RING_TELL)
			_tells.append(t)
			t.landed.connect(func(ctr: Vector3, r: float):
				_play("rot_burst", ctr, 0.7)
				_blast(func(p): return AttackTelegraph.point_in_circle(p.global_position, ctr, r, p.telegraph_margin()), 1.7, "ring"))
	if m != "reboot":   # its relays are the tell
		_play("rot_tell", global_position + Vector3(0, 1.5, 0), 1.0)


## Taproot: a root runs from the heart to the ward nearest `near` (or the Wardheart when none is
## built). Where it lands the ward is choked, or the Wardheart is chipped; the root stays in the
## ground, and the heart is rooted with it.
func _taproot(near: Vector3) -> void:
	var origin := WorldPos.of(self)
	var aim := near
	var is_heart := false
	if siege:
		var w = siege.nearest_ward_pos(near)
		if w != null:
			aim = w
		else:
			aim = siege.heart
			is_heart = true
	var dir := aim - origin
	dir.y = 0.0
	if dir.length() < 1.0:
		dir = Vector3(0, 0, 1)
	var length := minf(dir.length() + 1.5, ROOT_MAX)
	var t := AttackTelegraph.line(get_parent(), origin, dir, length, ROOT_WIDTH, ROOT_TELL)
	_tells.append(t)
	t.landed.connect(func(_s: Vector3, _l: float):
		_play("rot_lash", origin + dir.normalized() * minf(length, 8.0), 0.8)
		_blast(func(p): return AttackTelegraph.point_in_line(p.global_position, origin, dir, length,
			ROOT_WIDTH, p.telegraph_margin()), ROOT_BLOW, "taproot")
		if siege:
			if is_heart:
				siege.strike_wardheart(ROOT_CHIP)
			else:
				siege.choke_wards_near(aim, 3.0, ROOT_CHOKE)
		_root(ROOTED_TIME, "Rooted!"))


## The opening its own move creates: still, takes more, and the break gauge fills faster.
func _root(seconds: float, say: String) -> void:
	if is_dead() or stage != Stage.GUARDED:
		return
	stage = Stage.OPEN
	is_rooted = true
	_timer = seconds
	popup_text(say, Color(0.55, 0.85, 1.0))
	_play("heart_open", WorldPos.of(self) + Vector3(0, 1.5, 0), 1.25)
	_start_sweep()
	rooted.emit()


## Seed Pods: a pod on up to `phase - 1` built wards' plinths. Pop it (it is a sac) before the red
## circle fills, or the ward is choked. Returns false when there is no ward to seed.
func _seed() -> bool:
	if siege == null:
		return false
	var spots: Array = siege.ward_spots()
	if spots.is_empty():
		return false
	for i in mini(phase - 1, spots.size()):
		var j := rng.randi() % spots.size()
		var at: Vector3 = spots[j]
		spots.remove_at(j)
		var pod := RotSac.new()
		pod.setup(self, max_hp * SEED_HP_SHARE, level)
		pod.kind = "Seed Pod"
		get_parent().add_child(pod)
		WorldPos.place(pod, Vector3(at.x, at.y, at.z + 1.3))
		pods.append(pod)
		var t := AttackTelegraph.circle(get_parent(), at, SEED_RADIUS, SEED_TELL)
		_tells.append(t)
		var pod_ref: WeakRef = weakref(pod)   # a popped pod is freed before the circle fills
		t.landed.connect(func(ctr: Vector3, r: float):
			var sown := pod_ref.get_ref() as RotSac
			if sown != null and not sown.is_dead():
				sown.remove_from_group("enemies")
				sown.queue_free()
				_play("rot_burst", ctr, 0.9)
				_blast(func(p): return AttackTelegraph.point_in_circle(p.global_position, ctr, r, p.telegraph_margin()), 1.2, "seed")
				siege.choke_wards_near(ctr, r, SEED_CHOKE)
			else:
				popup_text("Pod popped!", Color(0.55, 0.85, 1.0)))
	_play("rot_tell", WorldPos.of(self) + Vector3(0, 1.5, 0), 0.8)
	return true


## Leech Tether (the Blightheart, phase 2+): a red line runs to the ward nearest `near` and drains it:
## the ward stops at once, and if the line is still there after TETHER_TIME it stays choked TETHER_CHOKE s.
## Its knot is a one-hit sac on the line: hit it to cut the line, which frees the ward and leaves the heart
## stunned TETHER_STUN s (the opening its own move creates). Returns false when there is no ward to drain.
func _leech_tether(near: Vector3) -> bool:
	if siege == null:
		return false
	var w = siege.nearest_ward_pos(near)
	if w == null:
		return false
	var here := WorldPos.of(self)
	var origin := here + Vector3(0, 1.6, 0)
	var at: Vector3 = w
	var line := MeshInstance3D.new()
	var bm := BoxMesh.new()
	var flat := Vector3(at.x - origin.x, 0.0, at.z - origin.z)
	bm.size = Vector3(0.22, 0.22, maxf(flat.length(), 0.5))
	line.mesh = bm
	line.material_override = EnvMaterials.flat(Color(0.45, 0.1, 0.12), Color(1.0, 0.25, 0.15), 1.4)
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(line)
	WorldPos.place(line, (Vector3(origin.x, 1.4, origin.z) + Vector3(at.x, 1.0, at.z)) * 0.5)
	line.rotation.y = atan2(flat.x, flat.z)
	var knot := RotSac.new()
	knot.venom = true
	knot.setup(self, max_hp * TETHER_HP_SHARE, level)
	knot.kind = "Leech Tether"
	get_parent().add_child(knot)
	WorldPos.place(knot, Vector3(origin.x + flat.x * 0.5, here.y, origin.z + flat.z * 0.5))
	siege.choke_wards_near(at, 1.5, TETHER_TIME + 0.5)
	_tethers.append({"t": TETHER_TIME, "knot": knot, "line": line, "at": at})
	_play("rot_tell", origin, 0.7)
	popup_text("Leech Tether!", Color(1.0, 0.45, 0.4))
	return true


func _tick_tethers(delta: float) -> void:
	for t in _tethers.duplicate():
		# Untyped: a cut knot frees itself (RotSac._on_died), and a freed object put in a typed
		# variable is a script error every frame (the playtest crash, step 224).
		var knot = t.knot
		if not is_instance_valid(knot) or (knot as RotSac).is_dead():
			_tethers.erase(t)
			_free_tether(t)
			tethers_cut += 1
			if siege:
				siege.free_wards_near(t.at, 1.5)
			_open_for(TETHER_STUN, "Tether cut!")
			continue
		t.t -= delta
		if t.t <= 0.0:
			_tethers.erase(t)
			_free_tether(t)
			tethers_drained += 1
			if siege:
				siege.choke_wards_near(t.at, 1.5, TETHER_CHOKE)


func _free_tether(t: Dictionary) -> void:
	if is_instance_valid(t.line):
		t.line.queue_free()
	if is_instance_valid(t.knot):
		t.knot.remove_from_group("enemies")
		t.knot.queue_free()


## The opening a move creates, from wherever the heart is: stunned if guarded, longer if already open.
func _open_for(seconds: float, say: String) -> void:
	if stage == Stage.GUARDED:
		_root(seconds, say)
	elif stage == Stage.OPEN:
		_timer = maxf(_timer, seconds)


## Rot Tide: every lane pulses red; when the circle at the Wardheart fills, each lane with no working
## ward on it hits the Wardheart. The heart is left withered.
func _tide() -> void:
	siege.pulse_lanes(TIDE_TELL)
	var t := AttackTelegraph.circle(get_parent(), siege.heart, 4.0, TIDE_TELL)
	_tells.append(t)
	t.landed.connect(func(_c: Vector3, _r: float):
		_play("rot_burst", siege.heart, 0.6)
		siege.resolve_tide(TIDE_COST)
		_root(WITHER_TIME, "Withered!"))
	_play("heart_rise", global_position + Vector3(0, 1.0, 0), 1.3)


## Sweeper beams: two lines through the core, a cross turned to lie across the target (or the yard). Step out of
## the lines; a beam hurts only players (GDD 14 rule 3).
func _sweep(near: Vector3) -> void:
	var origin := global_position
	var base := Vector3(near.x - origin.x, 0.0, near.z - origin.z)
	if base.length() < 0.5:
		base = Vector3(1, 0, 0)
	base = base.normalized().rotated(Vector3.UP, rng.randf_range(-0.5, 0.5))
	var dirs := [base, base.rotated(Vector3.UP, PI * 0.5)] if phase >= 2 else [base]
	for d in dirs:
		var t := AttackTelegraph.line(get_parent(), origin - d * SWEEP_LENGTH * 0.5, d, SWEEP_LENGTH, SWEEP_WIDTH, SWEEP_TELL)
		_tells.append(t)
		t.landed.connect(func(start: Vector3, length: float):
			_play("core_beam", start, 1.0)
			_blast(func(p): return AttackTelegraph.point_in_line(p.global_position, start, d, length, SWEEP_WIDTH, p.telegraph_margin()), 1.5, "sweep"))


## Reboot: an amber pulse fills round the core. When it lands every wreck within REBOOT_RADIUS stands up again,
## unless the relay coil that grew beside the core is broken first (then the core is stunned open for COIL_STUN s).
func _reboot() -> void:
	var a := rng.randf() * TAU
	var coil := RotSac.new()
	coil.art_key = "door_core/coil"
	coil.setup(self, max_hp * COIL_HP_SHARE, level)
	coil.kind = "Relay Coil"
	get_parent().add_child(coil)
	coil.global_position = global_position + Vector3(cos(a), 0, sin(a)) * 4.2
	if coil.body_mesh.material_override != null:   # no model: the plain sac in alloy
		coil.body_mesh.material_override = EnvMaterials.flat(Color(0.3, 0.36, 0.33), Color(1.0, 0.72, 0.25), 1.2).duplicate()
	_coil = coil
	_coil_t = REBOOT_TELL
	_coil_tell = AttackTelegraph.circle(get_parent(), global_position, REBOOT_RADIUS, REBOOT_TELL, AttackTelegraph.SPAWN)
	_coil_tell.landed.connect(func(_c: Vector3, _r: float): _reboot_lands())
	popup_text("Reboot!", Color(1.0, 0.8, 0.4))
	_play("core_reboot", global_position + Vector3(0, 1.0, 0), 1.0)


func _tick_reboot(delta: float) -> void:
	if _coil_t < 0.0:
		return
	# Untyped: a broken coil frees itself (RotSac._on_died).
	var c = _coil
	if not is_instance_valid(c) or (c as RotSac).is_dead():
		_coil_t = -1.0
		_coil = null
		coils_broken += 1
		_came("reboot")
		if is_instance_valid(_coil_tell):
			_coil_tell.queue_free()
		_coil_tell = null
		_open_for(COIL_STUN, "Coil broken!")
		return
	_coil_t -= delta


func _reboot_lands() -> void:
	_coil_t = -1.0
	_coil_tell = null
	if is_instance_valid(_coil):
		_coil.remove_from_group("enemies")
		_coil.queue_free()
	_coil = null
	reboots_landed += 1
	_came("reboot")
	if not is_inside_tree():
		return
	_play("core_surge", global_position, 1.0)
	for w in get_tree().get_nodes_in_group("robot_wrecks"):
		var wreck := w as RobotWreck
		if wreck != null and not wreck.scrapped and not wreck.rebooted \
				and wreck.global_position.distance_to(global_position) <= REBOOT_RADIUS:
			if wreck.reboot() != null:
				wrecks_rebooted += 1


func _cancel_reboot() -> void:
	_coil_t = -1.0
	if is_instance_valid(_coil_tell):
		_coil_tell.queue_free()
	_coil_tell = null
	if is_instance_valid(_coil):
		_coil.remove_from_group("enemies")
		_coil.queue_free()
	_coil = null


## The Door Core is a machine: each of the Rotbloom's sounds has its counterpart (step 449).
const CORE_VOICE := {"heart_rise": "core_rise", "heart_open": "core_open", "rot_tell": "core_tell",
	"rot_burst": "core_blast", "rot_lash": "core_lash"}
## The bare side's tell and its opening (step 574): roots, or shutters.
const SIDE_VOICE := {"side_tell": ["roots_creak", "valve_turn"], "side_open": ["roots_snap", "plate_off"]}


func voice(p_name: String) -> String:
	if SIDE_VOICE.has(p_name):
		return SIDE_VOICE[p_name][1 if core else 0]
	return CORE_VOICE.get(p_name, p_name) if core else p_name


func _play(p_name: String, at: Vector3, pitch: float) -> void:
	if is_inside_tree():
		# The heart's pitches stretch far (0.5-1.6); a machine's voice moves less.
		Sfx.play(voice(p_name), at, -2.0, lerpf(1.0, pitch, 0.35) if core else pitch)


func _blast(pred: Callable, mult: float, move: String = "") -> void:
	if not is_inside_tree() or is_dead():
		return
	for p in get_tree().get_nodes_in_group("players"):
		var pc := p as Combatant
		if pc == null or pc.is_dead() or not pred.call(pc):
			continue
		_deal(pc, mult, move)
		if blight and (move == "burst" or move == "seed") and not pc.is_dead():
			pc.apply_status(Enums.Status.POISON, stats.strength * dmg_mult * VENOM_POWER)


func _deal(pc: Combatant, mult: float, move: String) -> void:
	var expected := DamageCalc.unblockable(stats.strength * dmg_mult * mult, pc.stats.spirit,
		pc.stats.get_res(Enums.Element.DARK))
	var result := DamageCalc.roll(rng, expected, false, pc.stats.speed, stats.speed)
	result["telegraphed"] = true
	pc.receive(result, self)
	player_hits[move] = int(player_hits.get(move, 0)) + 1
