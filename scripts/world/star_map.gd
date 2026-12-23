class_name StarMap
extends Node3D
## The Astrarch's floor (step 331; its own node since step 426, so an Aether Fault's hall can have it): six star discs round
## the rim and the glyph lines between them. The stag turns them from phase 2 (`set_angle`).

var center := Vector3.ZERO
var nodes: Array[Node3D] = []
var lines: Array[MeshInstance3D] = []   # one per StarfallSanctum.ARENA_PAIRS entry


static func build(parent: Node, at: Vector3) -> StarMap:
	var m := StarMap.new()
	m.center = at
	parent.add_child(m)
	var glyph := SkyKit.material("glyph")
	for _pair in StarfallSanctum.ARENA_PAIRS:
		var line := MeshInstance3D.new()
		line.mesh = BoxMesh.new()
		line.material_override = glyph
		m.add_child(line)
		m.lines.append(line)
	for p in StarfallSanctum.arena_node_points(at):
		var n := Node3D.new()
		var disc := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 1.5
		cm.bottom_radius = 1.5
		cm.height = 0.06
		disc.mesh = cm
		disc.material_override = glyph
		disc.position.y = 0.04
		n.add_child(disc)
		m.add_child(n)
		m.nodes.append(n)
	m.set_angle(0.0)
	return m


func set_angle(turn: float) -> void:
	var pts := StarfallSanctum.arena_node_points(center, turn)
	for i in nodes.size():
		nodes[i].position = pts[i]
	for k in lines.size():
		var pair: Array = StarfallSanctum.ARENA_PAIRS[k]
		var a: Vector3 = pts[pair[0]]
		var b: Vector3 = pts[pair[1]]
		(lines[k].mesh as BoxMesh).size = Vector3(0.35, 0.04, a.distance_to(b))
		lines[k].look_at_from_position((a + b) * 0.5 + Vector3(0, 0.03, 0), b + Vector3(0, 0.03, 0), Vector3.UP)
