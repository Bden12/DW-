class_name GraveLantern
extends Interactable
## A lantern on a shepherd's crook at the edge of a stretch of the plot (GraveLanterns, step 434): lighting it shows the way for a moment.

var leg := 0
var burn := 0.0
var _flame: MeshInstance3D
var _light: OmniLight3D


func _ready() -> void:
	talk_range = 2.2
	var iron := EnvMaterials.flat(Color(0.2, 0.18, 0.16), Color.BLACK, 0.0, 0.6, 0.4)
	BarrowKit.upright(self, Vector3(-0.55, 0, -0.35), Vector3(0.9, 1.0, 0.7), leg)
	BellKit.rod(self, Vector3(0, 0, 0), Vector3(0, 2.3, 0), 0.06, BarrowKit.root())
	var prev := Vector3(0, 2.3, 0)
	for i in range(1, 6):   # the crook
		var a := PI - i * 0.62
		var p := Vector3(0.36 + cos(a) * 0.36, 2.3 + sin(a) * 0.36, 0)
		BellKit.rod(self, prev, p, 0.055, BarrowKit.root())
		prev = p
	var at := Vector3(0.7, 1.75, 0)
	BellKit.rod(self, prev, at + Vector3(0, 0.3, 0), 0.02, iron)
	BellKit.box(self, Vector3(0.42, 0.06, 0.42), iron, at + Vector3(0, 0.27, 0))
	BellKit.box(self, Vector3(0.42, 0.06, 0.42), iron, at - Vector3(0, 0.27, 0))
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			BellKit.box(self, Vector3(0.04, 0.5, 0.04), iron, at + Vector3(x * 0.18, 0, z * 0.18))
	_flame = BellKit.part(self, BarrowKit.ball(), EnvMaterials.flat(BarrowKit.GHOST, BarrowKit.GHOST, 2.6), at, Vector3(0.22, 0.34, 0.22))
	_light = OmniLight3D.new()
	_light.light_color = BarrowKit.GHOST
	_light.omni_range = 8.0
	_light.position = at
	add_child(_light)
	BarrowKit.sign_text(self, "Grave lantern", BarrowKit.GHOST, 3.1, 40)


func prompt() -> String:
	return "light the lantern"


func _process(delta: float) -> void:
	burn = maxf(burn - delta * 0.18, 0.0) if enabled else 1.0
	_light.light_energy = 0.5 + 1.8 * burn
	_flame.scale = Vector3(0.22, 0.34, 0.22) * (0.6 + 0.7 * burn + 0.06 * sin(Time.get_ticks_msec() * 0.013))


func map_icon() -> String:
	return "lever" if enabled else ""
