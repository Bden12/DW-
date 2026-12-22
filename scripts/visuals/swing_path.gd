class_name SwingPath
extends RefCounted
## Measures a melee swing on the real model: steps a CreatureModel through an action and records
## the weapon's grip, tip and cutting edge each frame (tools/swing_trace.gd, test_swing_paths.gd).

const STEPS := 60
## Families whose edge (or striking face) lies along the weapon's own -Y; the swords' lie along X.
const EDGE_DOWN := ["Double-Head Axe", "Honed Axe", "Thin Axe", "Warhammer"]
const EDGE_SIDE := ["Longblade", "Twinblades", "Greatblade"]


## {"contact": share, "family", "hands": [{"grip": [...], "tip": [...], "edge": [...]}]},
## one entry a frame, in the player's own space (right +X, up +Y, forward -Z).
static func trace(form: StringName, family: String, action: String, from := "") -> Dictionary:
	var tree := Engine.get_main_loop() as SceneTree
	var m := ModelLibrary.build(form, Color.WHITE, Enums.Element.FIRE)
	tree.root.add_child(m)
	m.set_process(false)
	var w := SliceContent.weapon(family)
	m.hold(ModelLibrary.weapon_shape(w))
	var dual: bool = MoveSets.of(family).get("dual", false)
	m.hold_off(ModelLibrary.weapon_shape(w) if dual else null)
	for i in 30:
		m._process(1.0 / 60.0)
	if from != "":
		m.trigger(from, 60.0)
		for i in 60:
			m._process(1.0 / 60.0)
	var cd := w.swing_time
	var s := MoveSets.of(family)
	var length := MoveSets.length(action, cd * (1.6 if action == s.finisher else 1.0))
	if from != "":
		length = MoveSets.charge_length(action)
	var hands := []
	var nodes := [m.find_child("Weapon", true, false)]
	if dual:
		nodes.append(m.find_child("WeaponOff", true, false))
	var tip_at := tip_of(nodes[0])
	for n in nodes:
		hands.append({"grip": [], "tip": [], "edge": []})
	m.trigger(action, length)
	for i in STEPS:
		m._process(length / STEPS)
		for h in nodes.size():
			var xf: Transform3D = nodes[h].global_transform
			hands[h].grip.append(_a(xf.origin))
			hands[h].tip.append(_a(xf * tip_at))
			var e := Vector3.RIGHT if family in EDGE_SIDE else Vector3.DOWN
			hands[h].edge.append(_a((xf.basis * e).normalized()))
	m.free()
	return {"contact": CreatureModel.contact_time(action, 1.0), "family": family, "hands": hands}


## At the contact frame, for the striking hand (the one furthest ahead of those moving): side (deg from straight ahead, + = left),
## elev (deg, the weapon above level), reach (m ahead of the feet), low (m, the tip's lowest point),
## edge (1 = the edge leads the blow, 0 = the flat does; round heads always 1), speed (tip speed as a
## share of the swing's fastest), sweep (deg the weapon turns through between wind-up and follow-through).
static func measure(p_trace: Dictionary) -> Dictionary:
	var c := clampi(roundi(p_trace.contact * STEPS) - 1, 1, STEPS - 2)
	var fastest := 0.0
	for h in p_trace.hands:
		fastest = maxf(fastest, _speed(h.tip, c))
	var best := {}
	for h in p_trace.hands:
		if _speed(h.tip, c) >= fastest * 0.5 and (best.is_empty() or h.tip[c][2] < best.tip[c][2]):
			best = h
	var top := _speed(best.tip, c)
	var tip := _v(best.tip[c])
	var grip := _v(best.grip[c])
	var dir := (tip - grip).normalized()
	var peak := 0.0
	var low := INF
	var sweep := 0.0
	for i in range(1, STEPS):
		low = minf(low, best.tip[i][1])
		if i < int(STEPS * 0.7):
			peak = maxf(peak, _speed(best.tip, i))
			sweep += rad_to_deg((_v(best.tip[i]) - _v(best.grip[i])).angle_to(_v(best.tip[i - 1]) - _v(best.grip[i - 1])))
	var vel := _v(best.tip[c]) - _v(best.tip[c - 1])
	vel -= dir * vel.dot(dir)
	var edge := 1.0
	if p_trace.family in EDGE_DOWN or p_trace.family in EDGE_SIDE:
		edge = vel.normalized().dot(_v(best.edge[c]))
		if p_trace.family in EDGE_SIDE or p_trace.family == "Double-Head Axe":
			edge = absf(edge)   # two edges: either may lead
	return {"side": rad_to_deg(atan2(-tip.x, -tip.z)), "elev": rad_to_deg(asin(dir.y)), "reach": -tip.z, "low": low,
		"edge": edge, "speed": top / maxf(peak, 0.0001), "sweep": sweep}


## How differently two traced swings move the weapon (0 = the same path): the mean gap between where it
## points and where the hand is, from just before contact to the follow-through.
static func difference(a: Dictionary, b: Dictionary) -> float:
	var best := INF
	for ha in a.hands:
		for hb in b.hands:
			var sum := 0.0
			for k in 9:
				sum += _shape(a, ha, k).distance_to(_shape(b, hb, k)) + _hand(a, ha, k).distance_to(_hand(b, hb, k))
			best = minf(best, sum / 9.0)
	return best


static func _at(p_trace: Dictionary, k: int) -> int:
	return clampi(roundi(p_trace.contact * STEPS) - 11 + k * 3, 0, STEPS - 1)


static func _shape(p_trace: Dictionary, h: Dictionary, k: int) -> Vector3:
	return (_v(h.tip[_at(p_trace, k)]) - _v(h.grip[_at(p_trace, k)])).normalized()


static func _hand(p_trace: Dictionary, h: Dictionary, k: int) -> Vector3:
	return _v(h.grip[_at(p_trace, k)])


static func _speed(path: Array, i: int) -> float:
	return (_v(path[i]) - _v(path[i - 1])).length()


## The far end of a weapon in its own space: along -Z, or down -Y for one worn on the fist.
static func tip_of(w: Node3D) -> Vector3:
	var far := Vector2.ZERO      # reach along -Z, reach along -Y
	for n in [w] + w.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var xf := Transform3D.IDENTITY
		var up: Node = mi
		while up != w:
			xf = (up as Node3D).transform * xf
			up = up.get_parent()
		var box := mi.mesh.get_aabb()
		for k in 8:
			var p := xf * box.get_endpoint(k)
			far = far.max(Vector2(-p.z, -p.y))
	return Vector3(0, 0, -far.x) if far.x >= far.y else Vector3(0, -far.y, 0)


static func _a(v: Vector3) -> Array:
	return [v.x, v.y, v.z]


static func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])
