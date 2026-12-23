class_name BellRope
extends Interactable
## The Bell Rope (step 427): pull it and a grille down the run opens for Tuning.KB_ROPE_TIME seconds. A bell counts them out, faster
## near the end. Too late, and it shuts: walk back and pull again. Nothing is lost but the time.

signal said(text: String)

var gate: PuzzleGate
var left := 0.0
var done := false
var pulls := 0
var _rope: Node3D
var _tick := 0.0


func _ready() -> void:
	talk_range = 2.2
	_rope = Node3D.new()
	add_child(_rope)
	BellKit.rod(_rope, Vector3(0, 0.7, 0), Vector3(0, 7.5, 0), 0.07, BellKit.rope())
	for i in 3:
		BellKit.ring(_rope, 0.1, 0.05, BellKit.rope(), Vector3(0, 1.0 + 0.28 * i, 0))
	BellKit.rod(_rope, Vector3(0, 0.45, 0), Vector3(0, 0.72, 0), 0.13, EnvMaterials.flat(Color(0.5, 0.2, 0.16)))
	BellKit.ring(self, 0.9, 0.07, BellKit.bronze(), Vector3(0, 0.03, 0))
	Interactable.label(self, "Bell rope", Color(1.0, 0.85, 0.5), 2.9, 40)


func prompt() -> String:
	return "" if done or left > 0.0 else "pull the bell rope"


func interact(p: PlayerController) -> void:
	if done or left > 0.0:
		return
	pulls += 1
	left = Tuning.KB_ROPE_TIME
	_tick = 0.0
	gate.open()
	_rope.create_tween().tween_property(_rope, "position:y", 0.0, 0.9).from(-0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("bell_hit", global_position + Vector3(0, 2, 0), 1.0, 0.8)
	said.emit("Somewhere past the run a grille lifts. %d seconds!" % int(Tuning.KB_ROPE_TIME))
	used.emit(p)


## Past the grille for good.
func finish() -> void:
	done = true
	left = 0.0
	gate.open()


func status() -> String:
	return "The grille: %.0f s" % ceilf(left) if left > 0.0 else ""


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	if done or left <= 0.0:
		return
	left -= delta
	_tick -= delta
	if _tick <= 0.0:
		_tick = 1.0 if left > 5.0 else 0.5
		if is_inside_tree():
			Sfx.play("peal_bell", gate.global_position + Vector3(0, 2, 0), -8.0 if left > 5.0 else -3.0, 1.5)
	if left <= 0.0:
		left = 0.0
		# Never on somebody's head: it waits for whoever stands in it.
		if is_inside_tree() and get_tree().get_nodes_in_group("players").any(func(p): return p.global_position.distance_to(gate.global_position) < 1.8):
			left = 0.2
			return
		gate.close()
		said.emit("The grille falls shut. Pull the rope again.")


func map_icon() -> String:
	return "" if done else "lever"
