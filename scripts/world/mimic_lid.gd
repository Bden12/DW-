class_name MimicLid
extends Interactable
## Step 267 (GDD 09 Hidden-room events, HR-2): what you open a mimic hoard's mimic by (MimicHoard):
## a chest's prompt, its map mark and its solid body (Chest's size), until the mimic wakes. A round,
## spell or area blow that reaches it (ShotBreak) strikes the mimic awake, as a melee blow does
## (the mimic's SpawnStyle answers those itself, in "breakables").

const SIZE := Vector3(1.2, 0.7, 0.8)

## Called with the player who opened it.
var on_open: Callable
## Called when a round or blast reaches it while it waits.
var on_strike: Callable
var _body: StaticBody3D


func _ready() -> void:
	talk_range = 2.2
	add_to_group(ShotBreak.GROUP)
	_body = StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = SIZE
	cs.shape = shape
	_body.add_child(cs)
	_body.position = Vector3(0, SIZE.y * 0.5, 0)
	add_child(_body)


func prompt() -> String:
	return "open the chest"


func map_icon() -> String:
	return "chest" if enabled else ""


func interact(p: PlayerController) -> void:
	if not enabled:
		return
	used.emit(p)
	if on_open.is_valid():
		on_open.call(p)


## The mimic woke: no prompt, no body, no more strikes.
func drop_body() -> void:
	enabled = false
	remove_from_group(ShotBreak.GROUP)
	if _body and is_instance_valid(_body):
		_body.queue_free()
	_body = null


func surface_distance(from: Vector3) -> float:
	var local := to_local(from) if is_inside_tree() else transform.affine_inverse() * from
	return Vector2(maxf(absf(local.x) - SIZE.x * 0.5, 0.0), maxf(absf(local.z) - SIZE.z * 0.5, 0.0)).length()


## True if a round flying `from` -> `to` (padded by `pad`) meets the chest (BreakableWall's slab test).
func hit_by_segment(from: Vector3, to: Vector3, pad: float) -> bool:
	if not enabled:
		return false
	var a := to_local(from) if is_inside_tree() else transform.affine_inverse() * from
	var b := to_local(to) if is_inside_tree() else transform.affine_inverse() * to
	var lo := Vector3(-SIZE.x * 0.5, 0.0, -SIZE.z * 0.5) - Vector3.ONE * pad
	var hi := Vector3(SIZE.x * 0.5, SIZE.y, SIZE.z * 0.5) + Vector3.ONE * pad
	var t0 := 0.0
	var t1 := 1.0
	var d := b - a
	for i in 3:
		if absf(d[i]) < 0.00001:
			if a[i] < lo[i] or a[i] > hi[i]:
				return false
			continue
		var ta := (lo[i] - a[i]) / d[i]
		var tb := (hi[i] - a[i]) / d[i]
		t0 = maxf(t0, minf(ta, tb))
		t1 = minf(t1, maxf(ta, tb))
		if t0 > t1:
			return false
	return true


## A round or blast reached it: the mimic wakes struck. Returns false (nothing broke: the player
## sees "crack", never a wall's or banner's line).
func strike() -> bool:
	if enabled and on_strike.is_valid():
		on_strike.call()
	return false
