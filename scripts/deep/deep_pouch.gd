class_name DeepPouch
extends Interactable
## A dead miner's stores by a colossus cave's lampstead (step 477, GDD 20): two glowseeds a trip, so nobody meets the Wickgulper with nothing to feed it.

signal taken(seeds: int)

var left := Tuning.WG_POUCH
var _seeds: Array[MeshInstance3D] = []


func _ready() -> void:
	talk_range = 2.4
	var box := MeshInstance3D.new()
	box.mesh = DeepKit.mesh(&"stores")
	box.scale = Vector3.ONE * 0.75
	add_child(box)
	for i in left:
		var m := MeshInstance3D.new()
		m.mesh = DeepKit.mesh(DeepShop.SEED)
		m.position = Vector3(-0.35 + 0.7 * i, 0.1, 0.95)
		add_child(m)
		_seeds.append(m)
	var o := OmniLight3D.new()
	o.light_color = DeepThrown.SEED_COLOR
	o.light_energy = 0.8
	o.omni_range = 3.0
	o.position = Vector3(0, 0.7, 1.0)
	add_child(o)


func prompt() -> String:
	return "take the glowseeds (%d)" % left


## As many as you can carry; the rest wait.
func interact(p: PlayerController) -> void:
	var inv := p.progress.inventory
	var n := clampi(DeepShop.carry(p.progress, DeepShop.SEED) - inv.disk_count(DeepShop.SEED), 0, left)
	if n > 0:
		inv.add_disk(SliceContent.disk(DeepShop.SEED), n)
		left -= n
		for i in _seeds.size():
			_seeds[i].visible = i < left
		Sfx.play("deep_throw", global_position, -4.0, 1.3)
	if left <= 0:
		enabled = false
		get_child(get_child_count() - 1).queue_free()
	taken.emit(n)
	used.emit(p)
