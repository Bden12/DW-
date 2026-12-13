extends SceneTree
## Plays every weapon family's combo against a cluster of dummies on the first meadow and prints, per
## family, what each attack did: damage dealt, enemies hit. The finisher row is the one to compare
## with the normal hits (a finisher's effect should add real value without dwarfing a combo).
##   tools/sh/check.sh is not needed; run: $GODOT --headless --path . --script res://tools/finisher_playtest.gd [-- Family ...]

var arena: Node
var frames := 0
var families: Array = []
var fam_i := 0
var step := 0
var wait := 0.0
var cur := 0
var dmg := {}      # attack index -> total damage
var hit_n := {}    # attack index -> {enemy id: true}
var log_lines: Array = []
var dummies: Array = []
var n_attacks := 0
var rep := 0
const REPS := 4
var started := false


func _initialize() -> void:
	families = OS.get_cmdline_user_args() if OS.get_cmdline_user_args().size() > 0 else SliceContent.FAMILIES.duplicate()
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.use_save = false
	arena.forced_field_events = []
	arena.forced_field_hunt = 0
	root.add_child(arena)


func _process(delta: float) -> bool:
	frames += 1
	if frames == 1:
		arena.travel_to_region(arena.player, SaltmereFlats.ID)
		return false
	var player: PlayerController = arena.player
	player.hp = player.max_hp
	if frames < 10:
		return false
	if not started:
		started = true
		dummies = arena.field.pack_enemies.slice(0, 5)
		player.weapon_hit.connect(_on_hit)
		player.global_position = arena.field.layout.center(20, 22) + Vector3(0, 0.1, 0)
		_next_family(player)
	Engine.time_scale = 1.0
	wait -= delta
	if wait > 0.0:
		_pin(player)
		return false
	if fam_i >= families.size():
		print("\n".join(log_lines))
		return true
	if step >= n_attacks and rep + 1 < REPS:
		rep += 1
		step = 0
		player._combo_index = 0
		player._shots_fired = 0
		wait = 0.8
		return false
	if step >= n_attacks:
		_report(player)
		fam_i += 1
		if fam_i >= families.size():
			print("\n".join(log_lines))
			return true
		_next_family(player)
		return false
	cur = step
	_pin(player)
	player.attack_once()
	step += 1
	wait = 2.4 if step == n_attacks else 0.9
	return false


func _pin(player: PlayerController) -> void:
	# Dummies stay alive and in a cluster in front of the player.
	var base := player.global_position
	var fwd := -Vector3(sin(player.rotation.y), 0, cos(player.rotation.y))
	var side := Vector3(fwd.z, 0, -fwd.x)
	var offs := [Vector3(0, 0, 1.6), Vector3(1.3, 0, 2.6), Vector3(-1.3, 0, 2.6), Vector3(0, 0, 4.0), Vector3(2.2, 0, 4.6)]
	if player.weapon.ranged:
		offs = [Vector3(0, 0, 4.5), Vector3(1.4, 0, 5.6), Vector3(-1.4, 0, 5.6), Vector3(0, 0, 7.0), Vector3(2.4, 0, 7.8)]
	for i in dummies.size():
		var d: Combatant = dummies[i]
		d.max_hp = 1e7
		if d.hp < 1e6:
			d.hp = d.max_hp
		d.global_position = base + side * offs[i].x + fwd * offs[i].z


func _next_family(player: PlayerController) -> void:
	var fam: String = families[fam_i]
	player.equip_weapon(GearItem.of_weapon(SliceContent.weapon(fam)))
	player.rotation.y = 0.0
	player._combo_index = 0
	player._shots_fired = 0
	n_attacks = 3 if player.weapon.ranged else player.weapon.combo.size()
	step = 0
	rep = 0
	dmg = {}
	hit_n = {}
	wait = 0.6


func _on_hit(target: Combatant, result: Dictionary, _g: float) -> void:
	dmg[cur] = int(dmg.get(cur, 0)) + int(result.get("damage", 0))
	if not hit_n.has(cur):
		hit_n[cur] = {}
	hit_n[cur][target.get_instance_id()] = true


func _report(player: PlayerController) -> void:
	var parts: Array = []
	for i in n_attacks:
		parts.append("%d:%d dmg/%d hit" % [i + 1, int(dmg.get(i, 0)) / REPS, hit_n.get(i, {}).size()])
	log_lines.append("%-16s %s" % [families[fam_i], "  ".join(parts)])
