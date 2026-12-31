class_name OrdealGuardian
extends Enemy
## A guardian of the Ordeals that ask for combos (step 572: Gloamfen's Lantern Rite, Skyreach's Star Stair). It wears a shell in layers, and
## each layer names a status pair (a Reactions id): only that combo cracks it, and the last crack ends the guardian. No blow, spell or
## bleed ever hurts it, so what counts is the combo and not the weapon. What a hit beside a lantern does is the Ordeal's (`struck`).
##   drinks   the layer's own two statuses take hold on it (a lantern's, or your own weapon's); anything else slides off;
##   sealed   (Skyreach) it drinks nothing at all until it has been parried open;
##   blows    a share of the player's own max HP, so it asks the same at every level.

signal struck(g: OrdealGuardian)                         ## a real blow of the player's landed on it
signal cracked(g: OrdealGuardian, id: StringName)        ## a layer is gone (the last one: `is_done`)

const HARD_SHELL := 0.9      ## s after a crack in which it drinks nothing
const STATUS_COLOR := {Enums.Status.BURN: Color(1.0, 0.5, 0.16), Enums.Status.CHILL: Color(0.55, 0.88, 1.0),
	Enums.Status.SHOCK: Color(1.0, 0.93, 0.35), Enums.Status.POISON: Color(0.62, 0.9, 0.25)}

var layers: Array = []               ## reaction ids, the outermost first
var layer := 0
var sealed := false
var notches := 0                     ## parries its seal still holds against (the Star Stair counts them; shown)
var blow_share := 0.12
var reel := 1.8                      ## s it reels after a crack
var pace := 1.0                      ## how fast it walks, as a share of its kind's speed
var parry_reel := -1.0               ## s it reels when parried (-1: as anyone does)
var tint := Color(0.5, 0.42, 0.3)
var _quiet := 0.0
var _sign: Node3D
var _words: Label3D
var _orbs: Array = []                ## {kind, mat, node}
var _skin: StandardMaterial3D
var _plates: Node3D
var _clink := 0.0
var _called := false                  ## this blow's "parry" sign has shown


static func make(p_kind: String, p_level: int, p_mode: Enums.Mode, p_layers: Array, tweaks: Dictionary, p_seed: int) -> OrdealGuardian:
	var g := OrdealGuardian.new()
	g.setup(p_kind, p_level, Enums.Variant.NORMAL, p_seed | 1, p_mode)
	g.layers = p_layers
	g.reward_mult = 0.0
	g.can_leash = false
	g.veiled = true
	g.role = "melee"      # a marshal here commands nobody
	var p: Dictionary = g.profile.duplicate(true)
	p.pack_roles = []
	p.pattern = "brute"
	for k in tweaks:   # null: it doesn't have that
		if tweaks[k] == null:
			p.erase(k)
		else:
			p[k] = tweaks[k]
	g.profile = p
	return g


func _ready() -> void:
	_dress()
	_say()


func pair() -> Array:
	if is_done():
		return []
	for p in Reactions.PAIRS:
		if p[0] == layers[layer]:
			return [p[2], p[3]]
	return []


func is_done() -> bool:
	return layer >= layers.size()


## Would `status` take hold on it now?
func drinks(status: int) -> bool:
	return not sealed and _quiet <= 0.0 and status in pair()


## The status of its pair it still lacks (-1: it has neither).
func lacks() -> int:
	var p := pair()
	if p.is_empty() or statuses.has(p[0]) == statuses.has(p[1]):
		return -1
	return p[1] if statuses.has(p[0]) else p[0]


## A lantern's light, held `secs` s. With the other one already on it, the player's combo goes off. False: it slid off.
func light(player: PlayerController, status: Enums.Status, secs: float) -> bool:
	if is_dead() or not drinks(status):
		return false
	if Reactions.try(player, self, status, 0.0):
		return true
	statuses.active.erase(status)
	statuses.apply(status, 0.0, 0.0, false, secs)
	popup_text(Enums.STATUS_NAMES[status], STATUS_COLOR.get(status, Color.WHITE))
	return true


## Its layer's combo went off on it (Reactions.try).
func reacted(id: StringName) -> void:
	if is_done() or id != layers[layer]:
		return
	layer += 1
	_quiet = HARD_SHELL
	statuses.active.clear()
	set_meta(&"react_until", 0.0)
	_shed()
	if is_done():
		cracked.emit(self, id)
		if not is_dead():
			super.receive({"damage": 9999999, "crit": false, "blocked": false, "dot": false, "reaction": true}, null)
		return
	_stun_guard = 0.0
	stun(reel, "")
	_say()
	cracked.emit(self, id)


func set_sealed(on: bool) -> void:
	sealed = on
	if on:
		statuses.active.clear()
	if _skin != null:
		_skin.albedo_color = _skin_color()
	_say()


func apply_status(status: Enums.Status, hit_damage: float = 0.0, _add_stack: bool = true, seconds: float = -1.0) -> String:
	if not drinks(status):
		return ""
	return super.apply_status(status, hit_damage, false, seconds)   # one stack: a third Chill would turn to Numb


func _speed() -> float:
	return super() * pace


func stun(seconds: float, say: String = "") -> void:
	if sealed and parry_reel >= 0.0:
		seconds = minf(seconds, parry_reel)
	super.stun(seconds, "")


## Nothing hurts the shell. A real blow is told to the Ordeal, and rings on it.
func receive(result: Dictionary, from: Node = null) -> void:
	if is_dead() or result.get("dot", false) or result.get("heal", false) or result.get("hazard", false) or result.get("reaction", false):
		return
	if not from is PlayerController:
		return
	if is_inside_tree():
		if _clink <= 0.0:
			_clink = 0.12
			Sfx.play("hit_blunt", global_position + Vector3(0, 1, 0), -9.0, 0.75)
			ImpactFx.burst(get_parent(), global_position + Vector3(0, 1.0, 0), Vector3.UP, tint.lightened(0.4), 5)
	_flash_timer = 0.06
	if model:
		model.impact(0.06)
	struck.emit(self)


## Always the same blow: no lucky crit and no lucky dodge decides an Ordeal.
func _deal(target_c: Combatant, _expected: float, can_block: bool, guardable: bool = can_block, tag: String = "") -> void:
	var result := {"damage": roundf(target_c.max_hp * blow_share * (1.0 if can_block else 1.3)), "crit": false, "blocked": false,
		"telegraphed": not can_block, "guardable": guardable, "by": kind}
	if tag != "":
		result[tag] = true
	target_c.receive(result, self)


func _begin_windup() -> void:
	super()
	_called = false


## It calls every blow by its own, louder sign.
func is_heavy_hitter() -> bool:
	return false


## Seconds until the blow it is winding up lands (its wind-up may be held; the hold is in it), or INF.
func blow_in() -> float:
	return float(_blow_span(_timer)[0]) if _state == State.WINDUP else INF


func _physics_process(delta: float) -> void:
	_quiet = maxf(_quiet - delta, 0.0)
	_clink -= delta
	super(delta)
	# Step 651 (owner: "I don't see the circle for parry timing"): the Sluiceguard's sign, as long before the blow as its own.
	if not _called and blow_in() <= Tuning.PARRY_WINDOW + Sluiceguard.CUE_LEAD:
		_called = true
		show_parry_call(2.1)
	elif _state != State.WINDUP:
		hide_parry_call()


func _process(delta: float) -> void:
	super(delta)
	for o in _orbs:
		var on: bool = statuses.has(o.kind)
		o.mat.emission_energy_multiplier = 4.0 if on else 0.25
		o.node.scale = Vector3.ONE * (1.35 if on else 0.8)
	if _plates != null:
		_plates.rotation.y += delta * 0.5


# --- Its look ------------------------------------------------------------------------------------------

func _skin_color() -> Color:
	return Color(tint, 0.5 if sealed else 0.32)


## The shell: a skin of its colour over the body, a turning crown of plates (one ring a layer) and, over its head, the pair in words and lights.
func _dress() -> void:
	_skin = RewardFx._additive(_skin_color())
	if model != null:
		for m in model.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).material_overlay = _skin
	_plates = Node3D.new()
	drawn().add_child(_plates)
	var mat := EnvMaterials.flat(tint.darkened(0.25), tint, 0.35)
	var tall := maxf(body_top, 1.2)
	for l in layers.size():
		var ring := Node3D.new()
		ring.name = "Layer%d" % l
		_plates.add_child(ring)
		var n := 7
		for i in n:
			var a := TAU * i / n + l * 0.45
			var r := hit_radius() + 0.28 + 0.1 * l
			var b := BellKit.box(ring, Vector3(0.52, 0.62, 0.12), mat, Vector3(sin(a) * r, tall * (0.3 + 0.24 * l), cos(a) * r), Vector3(-0.25, a, 0.12))
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sign = Node3D.new()
	add_child(_sign)
	_sign.position.y = tall + 0.75
	_words = Label3D.new()
	_words.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_words.no_depth_test = true
	_words.font_size = 60
	_words.outline_size = 18
	_words.pixel_size = 0.0095 / maxf(scale.x, 0.1)
	_words.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	_words.position.y = 0.55
	_sign.add_child(_words)


func _say() -> void:
	if _words == null:
		return
	for o in _orbs:
		o.node.queue_free()
	_orbs.clear()
	if is_done() or sealed:
		_words.text = "" if is_done() else ("SEALED" if notches <= 0 else "SEALED  " + "◆".repeat(notches))
		_words.modulate = Color(0.85, 0.9, 1.0)
		return
	var p := pair()
	_words.text = "%s + %s" % [String(Enums.STATUS_NAMES[p[0]]).to_upper(), String(Enums.STATUS_NAMES[p[1]]).to_upper()]
	_words.modulate = Color(1.0, 0.96, 0.85)
	for i in 2:
		var mat := EnvMaterials.flat(Color(STATUS_COLOR[p[i]]).darkened(0.5), STATUS_COLOR[p[i]], 0.3).duplicate() as StandardMaterial3D
		var s := SphereMesh.new()
		s.radius = 0.2
		s.height = 0.4
		var m := BellKit.part(_sign, s, mat, Vector3(-0.42 + 0.84 * i, 0, 0))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_orbs.append({"kind": p[i], "mat": mat, "node": m})


## A layer flies off it.
func _shed() -> void:
	if _plates == null or not is_inside_tree():
		return
	var ring := _plates.get_node_or_null("Layer%d" % (layers.size() - layer)) as Node3D
	if ring == null:
		return
	for b in ring.get_children():
		var piece := b as MeshInstance3D
		var at := piece.global_transform
		ring.remove_child(piece)
		get_parent().add_child(piece)
		piece.global_transform = at
		var out := at.origin - global_position
		out.y = 0.0
		var land := at.origin + out.normalized() * randf_range(2.0, 4.0)
		var tw := piece.create_tween().set_parallel(true)
		tw.tween_property(piece, "global_position:x", land.x, 0.7)
		tw.tween_property(piece, "global_position:z", land.z, 0.7)
		tw.tween_property(piece, "global_position:y", at.origin.y + 1.3, 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(piece, "global_position:y", global_position.y + 0.1, 0.42).set_delay(0.28).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(piece, "rotation", Vector3(randf() * 6.0, randf() * 6.0, randf() * 6.0), 0.7)
		tw.chain().tween_property(piece, "scale", Vector3.ONE * 0.01, 0.6)
		tw.chain().tween_callback(piece.queue_free)
	ring.queue_free()
