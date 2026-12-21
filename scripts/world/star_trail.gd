class_name StarTrail
extends Node3D
## Step 356 (playtest 4, R1): a trail of small blue-white star glyphs at knee height that says "this way" once the
## Starhook is won. Blue-white because it is safe and friendly (art README), like the star anchors it leads to, but
## smaller, flat-faced and never grabbable: it joins no group, so the Starhook, the bot and the map never see it.
## A wave of light runs along it in order, from the trial toward the first Starhook chain, so it reads as a
## direction even from the middle. No collision; the map is untouched (cells still uncover as you walk).

const LIFT := 0.9           # m over the ground
const BASE := 0.6           # emission between waves
const PEAK := 4.5           # emission as the wave passes
const SPEED := 9.0          # glyphs a second the wave travels
const GAP := 14.0           # glyphs between one wave and the next
const COLOR := Color(0.6, 0.86, 1.0)   # a shade bluer than StarAnchor's, to stand off the white star-dust road

var glyphs: Array[MeshInstance3D] = []
var _mats: Array[StandardMaterial3D] = []
var _t := 0.0


## `points` in world space, already spaced along the walk, first at the trial.
func build(points: Array) -> void:
	var mesh := PrismMesh.new()   # a small diamond: two prisms back to back read as a star glyph
	mesh.size = Vector3(0.55, 0.5, 0.08)
	for i in points.size():
		var m := StandardMaterial3D.new()
		m.albedo_color = COLOR
		m.emission_enabled = true
		m.emission = COLOR
		m.emission_energy_multiplier = BASE
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var g := MeshInstance3D.new()
		g.name = "Glyph%d" % i
		g.mesh = mesh
		g.material_override = m
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.position = points[i] + Vector3(0, LIFT, 0)
		var low := MeshInstance3D.new()
		low.mesh = mesh
		low.material_override = m
		low.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		low.rotation.z = PI
		low.position.y = -0.5
		g.add_child(low)
		g.rotation.y = i * 0.7   # each turns slowly, out of step with its neighbours
		add_child(g)
		glyphs.append(g)
		_mats.append(m)


## How bright glyph `i` is at time `t`: the wave's head moves from glyph 0 toward the last.
static func glow(i: int, t: float) -> float:
	var behind := fposmod(t * SPEED - i, GAP)   # 0 when the wave's head is on this glyph
	var k := clampf(1.0 - behind / 3.0, 0.0, 1.0)   # a short tail behind the head
	return BASE + (PEAK - BASE) * k * k


func _process(delta: float) -> void:
	_t += delta
	for i in _mats.size():
		_mats[i].emission_energy_multiplier = glow(i, _t)
		glyphs[i].rotation.y += delta * 0.8
