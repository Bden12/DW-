class_name ProcFx
extends RefCounted
## Step 187 (docs/PLAN-vfx.md V7): what a build piece firing looks like (BuildEvents.run_effect), so
## the payoff of a chip, relic or perk is seen, not just counted. Small and quick: these fire often,
## so they stay under half a second and low in alpha (routine stays quiet).
##   surge: a damage buff - two amber ribbons whip up the body over a ring.
##   mend / mana: a heal or MP proc - a ring rises from the feet (green / blue), a few motes.
##   echo: a relic's extra strike - a pale ghost crescent cuts the enemy a beat after the hit.
##   BarrierShell (a node): an aether-blue shell while a barrier holds, flashing when struck and
##   bursting into shards when it breaks.

const SURGE := [Color(1.0, 0.96, 0.85), Color(1.0, 0.66, 0.22)]
const MEND := [Color(0.92, 1.0, 0.92), Color(0.35, 0.85, 0.45)]
const MANA := [Color(0.9, 0.96, 1.0), Color(0.35, 0.6, 1.0)]
const ECHO := [Color(0.95, 0.97, 1.0), Color(0.6, 0.75, 1.0)]


static var _last := {}   # "<id>:<what>" -> msec it last played


static func _ok(n: Node, what := "") -> bool:
	if not (FxKit.enabled and n != null and is_instance_valid(n) and n.is_inside_tree()):
		return false
	if what != "":   # a proc that fires on every hit shows at most twice a second
		var key := "%d:%s" % [n.get_instance_id(), what]
		var now := Time.get_ticks_msec()
		if now - int(_last.get(key, -100000)) < 500:
			return false
		_last[key] = now
	return true


static func surge(who: Node3D) -> void:
	if not _ok(who, "surge"):
		return
	var body := FxKit.body_of(who)
	var root := FxKit.root_at(who.get_parent(), who.global_position, 0.8)
	for k in 2:
		var pts := []
		for i in 17:
			var t := i / 16.0
			var a := t * TAU * 1.1 + PI * k
			pts.append(Vector3(cos(a) * body.y * 1.2, body.x * (0.05 + 0.95 * t), sin(a) * body.y * 1.2))
		var rb := FxKit.part(root, FxKit.ribbon(pts, 0.16, 1.0), FxKit.RIBBON, SURGE[0], SURGE[1])
		FxKit.life(rb, 0.14, 0.04, 0.22, 1.0, Vector3.ZERO, 1.2, true)
	var ring := FxKit.part(root, FxKit.ring(), FxKit.RIBBON, SURGE[0], SURGE[1], Vector3(0, 0.06, 0))
	ring.scale = Vector3.ONE * body.y * 2.2
	FxKit.life(ring, 0.1, 0.04, 0.25, 0.4, Vector3.ZERO, 0.0, false, false)


static func mend(who: Node3D, mana := false) -> void:
	if not _ok(who, "mana" if mana else "mend"):
		return
	var look: Array = MANA if mana else MEND
	var body := FxKit.body_of(who)
	var root := FxKit.root_at(who.get_parent(), who.global_position, 0.9)
	var ring := FxKit.part(root, FxKit.ring(), FxKit.RIBBON, look[0], look[1], Vector3(0, 0.08, 0))
	ring.scale = Vector3(body.y * 1.6, 1.0, body.y * 1.6)
	ring.set_instance_shader_parameter(&"alpha", 0.8)
	FxKit.life(ring, 0.12, 0.1, 0.35, 0.6, Vector3(0, body.x * 0.8, 0), 0.0, false, false)
	for i in 4:
		var a := TAU * i / 4.0 + randf_range(-0.3, 0.3)
		var m := FxKit.part(root, FxKit.puff(), FxKit.PUFF, look[0], look[1],
			Vector3(cos(a) * body.y * 0.9, body.x * 0.2, sin(a) * body.y * 0.9))
		m.scale = Vector3.ONE * 0.35
		FxKit.life(m, 0.1, 0.15, 0.35, 0.3, Vector3(0, body.x * 0.7, 0))


static func echo(enemy: Node3D) -> void:
	if not _ok(enemy):
		return
	var body := FxKit.body_of(enemy)
	var root := FxKit.root_at(enemy.get_parent(), enemy.global_position, 0.6)
	var mid := Vector3(0, body.x * 0.55, 0)
	var w := body.y * 1.5 + 0.4
	var sgn := -1.0 if randf() < 0.5 else 1.0
	var pts := FxKit.arc_points(mid + Vector3(-w * 0.5 * sgn, 0.3, 0.15), mid + Vector3(w * 0.5 * sgn, -0.3, -0.15), 0.3, Vector3.ZERO, 10)
	var arc := FxKit.part(root, FxKit.ribbon(pts, 0.36, 1.0), FxKit.RIBBON, ECHO[0], ECHO[1])
	arc.set_instance_shader_parameter(&"alpha", 0.75)
	FxKit.life(arc, 0.06, 0.05, 0.22, 1.0, Vector3.ZERO, 0.0, true)
	var ring := FxKit.part(root, FxKit.ring(), FxKit.RIBBON, ECHO[0], ECHO[1], mid)
	ring.rotation.x = PI * 0.5
	ring.scale = Vector3.ONE * body.y * 0.9
	ring.set_instance_shader_parameter(&"alpha", 0.6)
	FxKit.life(ring, 0.08, 0.02, 0.2, 0.4, Vector3.ZERO, 0.0, false, false)
