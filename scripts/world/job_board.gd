class_name JobBoard
extends Interactable
## The job board in camp (step 467): a lit slab on two posts, a card for each of the three jobs (Jobs). A card whose job is
## done burns gold with a tick, so you can see from the plaza that there is pay waiting.

const COLOR := Color(0.45, 0.85, 1.0)
const READY := Color(1.0, 0.8, 0.35)

var sign: HoloSign
var _cards: Array[MeshInstance3D] = []
var _ticks: Array[Label3D] = []


func _ready() -> void:
	talk_range = 2.8
	var trim := EnvMaterials.flat(Color(0.2, 0.22, 0.26), Color.BLACK, 0.0, 0.4, 0.2)
	_box(Vector3(0, 0.08, 0), Vector3(3.0, 0.16, 0.9), trim)
	for x in [-1.35, 1.35]:
		_box(Vector3(x, 1.15, 0), Vector3(0.14, 2.1, 0.14), trim)
	_box(Vector3(0, 1.45, 0), Vector3(2.6, 1.3, 0.1), EnvMaterials.flat(Color(0.07, 0.1, 0.14)))
	for i in Jobs.SLOTS:
		var at := Vector3(-0.84 + i * 0.84, 1.45, 0.07)
		_cards.append(_box(at, Vector3(0.7, 1.0, 0.03), EnvMaterials.flat(COLOR * 0.35, COLOR, 0.5)))
		var tick := Label3D.new()
		tick.text = "✓"
		tick.font_size = 72
		tick.pixel_size = 0.006
		tick.outline_size = 10
		tick.position = at + Vector3(0, 0, 0.03)
		tick.visible = false
		add_child(tick)
		_ticks.append(tick)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.0, 2.2, 0.8)
	cs.shape = shape
	body.add_child(cs)
	body.position.y = 1.1
	add_child(body)
	sign = HoloSign.make("Jobs", "map", COLOR, 1.9)
	sign.position = Vector3(0, 3.0, 0)
	sign.rotation = Vector3(HoloSign.LEAN, -rotation.y, 0)
	add_child(sign)


func _box(at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = mat
	m.position = at
	add_child(m)
	return m


## Lights the cards for what is pinned up. Asleep, CampSleep has them dark and they stay so.
func refresh(p: PlayerProgress) -> void:
	if p == null or asleep():
		for t in _ticks:
			t.visible = false
		return
	for i in _cards.size():
		var on := i < p.jobs.size()
		var done: bool = on and Jobs.is_done(p, p.jobs[i])
		var c := READY if done else COLOR
		_cards[i].visible = on
		_cards[i].material_override = EnvMaterials.flat(c * 0.35, c, 1.6 if done else 0.5)
		_ticks[i].visible = done


func prompt() -> String:
	return sleep_line if asleep() else "read the job board"


func map_icon() -> String:
	return "" if asleep() else "shop"
