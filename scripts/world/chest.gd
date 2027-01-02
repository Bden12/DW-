class_name Chest
extends Interactable
## A treasure chest (GDD 09). Opening it drops loot (the scene rolls it); it stays open.

var opened := false
## Which Tuning.DROP_TABLE entry the scene rolls when it opens.
var loot_table := "chest"
var _lid: Node3D
var _wall: CollisionShape3D
var _landing := false   # down from a toss, not solid until nobody stands in it
## The seam colour of the model: deep star gold (amber, so the glow does not bleach to white), never a danger or safe colour.
const STAR_GOLD := Color(1.0, 0.6, 0.12)


func _ready() -> void:
	var rank := prize_rank(loot_table)
	var look := Node3D.new()   # the look grows with what is in it; the chest itself stays at 1 (EventStage.toss animates it)
	look.scale = Vector3.ONE * RANK_SIZE[rank]
	add_child(look)
	_lid = build_look(look)
	_crown(rank)
	if opened:
		show_open()
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.2, 0.7, 0.8) * RANK_SIZE[rank]
	cs.shape = shape
	body.add_child(cs)
	_wall = cs
	add_child(body)
	body.position = Vector3(0, 0.35 * RANK_SIZE[rank], 0)
	talk_range = 2.2
	set_physics_process(_landing)


## Step 722: a chest in the air is nothing to bump into: one that came down solid on whoever stood there pressed them into the
## ground. Once it has landed (`land`) it turns solid as soon as nobody stands in it.
func fly() -> void:
	_landing = false
	set_physics_process(false)
	_wall.disabled = true


func land() -> void:
	_landing = true
	set_physics_process(true)


func is_solid() -> bool:
	return not _wall.disabled


func _physics_process(_delta: float) -> void:
	for g in ["players", "enemies"]:
		for b in get_tree().get_nodes_in_group(g):
			if b is Combatant and covers(WorldPos.of(b), (b as Combatant).body_radius * b.scale.x):
				return
	_wall.disabled = false
	_landing = false
	set_physics_process(false)


## Whether a body of `radius` at `p` would stand in the chest.
func covers(p: Vector3, radius: float) -> bool:
	var q := WorldPos.xform(self).affine_inverse() * p
	var half := (_wall.shape as BoxShape3D).size * 0.5
	return absf(q.x) < half.x + radius and absf(q.z) < half.z + radius and absf(q.y) < 2.5


## Step 721: how good a chest is, told by its shape: 0 plain, 1 an event's prize, 2 the best kind. Gold diamonds hang over the
## lid, one or three, until it is opened, so the better one reads from across the meadow and without its colour.
const RANKS := {"event": 1, "event_rich": 2, "hidden_chest": 2, "wayside_tall": 2}
const RANK_SIZE := [1.0, 1.1, 1.3]
var _gems: Node3D


static func prize_rank(table: String) -> int:
	return 2 if table.begins_with("gate") else int(RANKS.get(table, 0))


func _crown(rank: int) -> void:
	if rank == 0 or opened:
		return
	_gems = Node3D.new()
	_gems.position.y = 1.35 * RANK_SIZE[rank]
	add_child(_gems)
	var mat := EnvMaterials.flat(STAR_GOLD, STAR_GOLD, 1.5, 0.2, 0.3)
	for i in 1 if rank == 1 else 3:
		var g := MeshInstance3D.new()
		g.mesh = Pickup._crystal(0.13, 0.26)
		g.material_override = mat
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.position = Vector3(0, 0.12 if i == 0 else 0.0, 0) + Vector3([0.0, -0.38, 0.38][i], 0, 0)
		g.scale = Vector3.ONE * (1.25 if i == 0 else 0.9)
		_gems.add_child(g)


func _uncrown() -> void:
	if _gems != null:
		_gems.visible = false


## The starfall chest (art README: Props): a meteoric-iron shell lit through its seams in star
## gold, crystal shards and a crystal lock (`PropKit` chest_body / chest_lid, built in Blender).
## Returns the lid pivot (hinge on the back edge). The Mimic's disguise uses the same look.
static func build_look(parent: Node3D) -> Node3D:
	var lid := Node3D.new()
	lid.position = Vector3(0, 0.7, 0.4)
	parent.add_child(lid)
	if PropKit.has(&"chest_body"):
		var b := PropKit.place(parent, &"chest_body", Transform3D.IDENTITY, STAR_GOLD)
		b.name = "Body"
		PropKit.place(lid, &"chest_lid", Transform3D.IDENTITY, STAR_GOLD)
	else:   # props not built: the old gray-box chest
		LevelGeometry.box(parent, Vector3(0, 0.35, 0), Vector3(1.2, 0.7, 0.8), Color(0.5, 0.33, 0.15)).name = "Body"
		var l := LevelGeometry.box(lid, Vector3(0, 0.1, -0.4), Vector3(1.25, 0.2, 0.85), Color(0.75, 0.55, 0.2))
		l.get_child(1).disabled = true
	return lid


func prompt() -> String:
	return "open the chest"


func interact(p: PlayerController) -> void:
	if opened:
		return
	opened = true
	enabled = false
	_uncrown()
	# The lid kick: a snap past open, then it settles back (the anticipation is the small dip).
	var t := _lid.create_tween()
	t.tween_property(_lid, "rotation:x", 0.12, 0.06)
	t.tween_property(_lid, "rotation:x", -2.15, 0.14).set_ease(Tween.EASE_OUT)
	t.tween_property(_lid, "rotation:x", -1.9, 0.2).set_ease(Tween.EASE_IN_OUT)
	used.emit(p)


## Opened on an earlier visit (a saved run laid back, step 678): the lid stands up, silently.
func show_open() -> void:
	_uncrown()
	if _lid != null:
		_lid.rotation.x = -1.9


## The burst in the best drop's rarity colour (the scene rolls the loot after it opens, then
## calls this): taller and more particles the rarer, with a beam and the pips for colour-blind
## play (GDD 16: colour is never the only signal).
func burst(rarity: int, color: Color) -> void:
	var st := RewardFx.style(rarity)
	var at := global_position + Vector3(0, 0.8, 0)
	RewardFx.burst(get_parent(), at, color, st.burst, 3.5 + rarity * 0.8, 0.9)
	RewardFx.column(get_parent(), global_position, color, 1.5 + st.beam_h, 0.35 + rarity * 0.06, 0.9)
	if rarity >= 2:
		RewardFx.ring(get_parent(), global_position, color, 2.0 + rarity * 0.5, 0.8)
	var pips := RewardFx.pip_row(rarity, color)
	add_child(pips)
	pips.position = Vector3(0, 1.9, 0)
	pips.create_tween().tween_property(pips, "position:y", 2.5, 1.6)
	pips.create_tween().tween_callback(pips.queue_free).set_delay(2.4)


func map_icon() -> String:
	return "" if opened else "chest"
