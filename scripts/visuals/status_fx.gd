class_name StatusFx
extends RefCounted
## Step 187 (docs/PLAN-vfx.md V6): the statuses that had no look on the body get one, built from
## FxKit so they match the reactions. Each is a SHAPE first (colour is never the only signal), sits on
## and around the body rather than floating beside it, loops quietly and stays see-through so it
## never hides an enemy's tell. The HUD chip and the nameplate stay as the second channel.
##   Bleed: rose droplets run down the body to a small stain.   Bind: two root bands round the legs.
##   Blind: a smoky band round the head.   Weaken: grey rings and haze sinking down the body.
##   Exposed: four gold points closing on the body, pulsing (a "hit here" read, not red).
##   Rallied: a blue ribbon spiralling up.   Fortified: four blue plates circling the body.
##   Hastened: teal streaks whipping round the feet.
## Step 252 (V8): the older five ride the same skin now, in the same shapes-first way.
##   Burn: flame tongues licking up the body.   Shock: jagged arcs that crackle round the torso.
##   Chill: a see-through frost crust with ice crystals.   Numb: pale slow rings sinking over the legs.
##   Poison: sick green clouds rising off the body over a stain.
## SpellFx's particle versions remain as the fallback when EVOSHARD_NO_BUILDFX is set.

const LOOK := {
	Enums.Status.BLEED: [Color(1.0, 0.9, 0.95), Color(0.62, 0.16, 0.5)],
	Enums.Status.BIND: [Color(0.9, 0.85, 0.6), Color(0.42, 0.33, 0.16)],
	Enums.Status.BLIND: [Color(0.75, 0.72, 0.85), Color(0.16, 0.14, 0.22)],
	Enums.Status.WEAKEN: [Color(0.8, 0.8, 0.8), Color(0.35, 0.35, 0.38)],
	Enums.Status.EXPOSED: [Color(1.0, 0.97, 0.8), Color(1.0, 0.78, 0.25)],
	Enums.Status.RALLIED: [Color(0.92, 0.97, 1.0), Color(0.35, 0.65, 1.0)],
	Enums.Status.FORTIFIED: [Color(0.92, 0.97, 1.0), Color(0.45, 0.72, 1.0)],
	Enums.Status.HASTENED: [Color(0.92, 1.0, 1.0), Color(0.3, 0.9, 0.85)],
	Enums.Status.SUNDERED: [Color(1.0, 0.9, 0.75), Color(1.0, 0.55, 0.2)],
	Enums.Status.HUSH: [Color(0.8, 0.75, 1.0), Color(0.42, 0.32, 0.66)],
	Enums.Status.BURN: [Color(1.0, 0.92, 0.55), Color(1.0, 0.45, 0.12)],
	Enums.Status.SHOCK: [Color(1.0, 1.0, 0.88), Color(1.0, 0.9, 0.25)],
	Enums.Status.CHILL: [Color(0.95, 1.0, 1.0), Color(0.5, 0.82, 1.0)],
	Enums.Status.NUMB: [Color(0.85, 0.95, 1.0), Color(0.4, 0.6, 0.85)],
	Enums.Status.POISON: [Color(0.85, 1.0, 0.55), Color(0.3, 0.5, 0.1)],
}

## Which statuses an enemy shows first when it has several (at most MAX_DEBUFFS drawn); buffs always show.
const PRIORITY := [Enums.Status.SUNDERED, Enums.Status.EXPOSED, Enums.Status.BIND, Enums.Status.BLIND, Enums.Status.SHOCK,
	Enums.Status.BURN, Enums.Status.BLEED, Enums.Status.POISON, Enums.Status.NUMB, Enums.Status.CHILL,
	Enums.Status.WEAKEN]
const MAX_DEBUFFS := 2


static func has_look(kind: int) -> bool:
	return LOOK.has(kind)


# --- Step 569: "primed" ----------------------------------------------------------------------------
## A quiet gem that pulses over an enemy whose status your weapon or a ready spell would set off (Reactions.pending):
## a shape, not only the reaction's colour, on at most PRIMED_MAX enemies at once, the nearest first.

const PRIMED_MAX := 3
const PRIMED_GROUP := &"primed_fx"
const PRIMED_RANGE := 14.0     # metres from you
const PRIMED_EVERY := 0.2      # seconds between two looks
const WEAPON_TRIGGERS := [BuildEvents.HIT, BuildEvents.CRIT, BuildEvents.FINISHER, BuildEvents.CHARGED, BuildEvents.SHOT_HIT]

static var _looked := -INF
static var _rim: StandardMaterial3D   # the gem's dark edge, so it reads on ice, snow and sky alike


## The statuses `player` can put on an enemy right now: the weapon's (its own, its infusion's and what else rides its
## blows) and every ready spell's.
static func combo_kinds(player: PlayerController) -> Array:
	var out := []
	var weapon := player.weapon
	if weapon != null:
		if weapon.status != Enums.Status.NONE and weapon.status_chance > 0.0:
			out.append(weapon.status)
		var element: Array = player.weapon_item.hit_element() if player.weapon_item else [weapon.element, 0.0]
		var carried: int = Tuning.ELEMENT_STATUS.get(element[0], Enums.Status.NONE)
		if carried != Enums.Status.NONE:
			out.append(carried)
	if player.build != null:
		for rule: Dictionary in player.build.rules:
			var effect: Dictionary = rule.get("effect", {})
			if rule.get("trigger", &"") in WEAPON_TRIGGERS and effect.get("kind", "") == "apply_status":
				out.append(int(effect.status))
	for spell in player.caster.slots:
		if spell != null and spell.status != Enums.Status.NONE and spell.status_chance > 0.0 and player.caster.can_cast(spell):
			out.append(player.build.spell_status(spell.status) if player.build != null else spell.status)
	return out


## Puts the gems where they belong now (Combatant calls this as its statuses are drawn; it looks only every
## PRIMED_EVERY seconds).
static func sync_primed(tree: SceneTree) -> void:
	var now := Reactions.now()
	if now >= _looked and now - _looked < PRIMED_EVERY:
		return
	_looked = now
	var found := []   # [distance, enemy, reaction id]
	if FxKit.enabled:
		for p in tree.get_nodes_in_group("players"):
			var player := p as PlayerController
			if player == null or player.is_dead() or not player.is_inside_tree():
				continue
			var kinds := combo_kinds(player)
			if kinds.is_empty():
				continue
			for n in tree.get_nodes_in_group("enemies"):
				var enemy := n as Enemy
				if enemy == null or enemy.is_dead() or enemy.veiled or enemy.buried or enemy.is_queued_for_deletion():
					continue
				var far := enemy.global_position.distance_to(player.global_position)
				if far > PRIMED_RANGE:
					continue
				for kind in kinds:
					var id := Reactions.pending(enemy, kind)
					if id != &"":
						found.append([far, enemy, id])
						break
	found.sort_custom(func(a, b): return a[0] < b[0])
	var want := {}   # enemy instance id -> [enemy, reaction id]
	for x in found:
		if want.size() >= PRIMED_MAX:
			break
		want[(x[1] as Enemy).get_instance_id()] = [x[1], x[2]]
	for n in tree.get_nodes_in_group(PRIMED_GROUP):
		if n.is_queued_for_deletion():
			continue
		var owner: int = n.get_meta(&"owner")
		if want.has(owner) and want[owner][1] == n.get_meta(&"reaction"):
			want.erase(owner)
		else:
			n.name = "PrimedGone"   # frees the name for the next one
			n.queue_free()
	for owner in want:
		var enemy: Enemy = want[owner][0]
		var gem := _gem(want[owner][1], maxf(enemy._body_height, 0.8))
		gem.set_meta(&"owner", owner)
		enemy.drawn().add_child(gem)


static func _rim_material() -> StandardMaterial3D:
	if _rim == null:
		_rim = StandardMaterial3D.new()
		_rim.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_rim.albedo_color = Color(0.03, 0.05, 0.09)
		_rim.cull_mode = BaseMaterial3D.CULL_FRONT   # only its far side shows, round the gem
	return _rim


## Two points base to base over the head, beating: it swells and brightens, then rests.
static func _gem(id: StringName, height: float) -> Node3D:
	var root := Node3D.new()
	root.name = "Primed"
	root.add_to_group(PRIMED_GROUP)
	root.set_meta(&"reaction", id)
	var colour: Color = Reactions.COLOR[id]
	root.ready.connect(func():
		var gem := Node3D.new()
		root.add_child(gem)
		gem.position.y = height + 0.95
		var parts: Array[MeshInstance3D] = []
		for way: float in [-1.0, 1.0]:
			var half := FxKit.part(gem, FxKit.shard(), FxKit.SOLID, colour.lightened(0.25), colour.darkened(0.35))
			half.rotation.x = -PI * 0.5 * way
			half.scale = Vector3(2.0, 2.0, 0.4)
			parts.append(half)
			var rim := MeshInstance3D.new()
			rim.mesh = half.mesh
			rim.material_override = _rim_material()
			rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			rim.rotation = half.rotation
			rim.scale = half.scale * Vector3(1.45, 1.45, 1.28)
			gem.add_child(rim)
		_spin(gem, 0.45)
		var glow := func(v: float) -> void:
			for part in parts:
				part.set_instance_shader_parameter(&"alpha", v)
		var beat := gem.create_tween().set_loops()
		beat.tween_property(gem, "scale", Vector3.ONE * 1.35, 0.16).set_ease(Tween.EASE_OUT)
		beat.parallel().tween_method(glow, 0.5, 1.0, 0.16)
		beat.tween_property(gem, "scale", Vector3.ONE, 0.32).set_ease(Tween.EASE_IN_OUT)
		beat.parallel().tween_method(glow, 1.0, 0.5, 0.32)
		beat.tween_interval(0.55), CONNECT_ONE_SHOT)
	return root


## The statuses to draw now, from the ones active: buffs, and the MAX_DEBUFFS that matter most.
static func shown(active: Array) -> Array:
	var out := []
	var debuffs := 0
	for k in PRIORITY:
		if k in active and debuffs < MAX_DEBUFFS:
			out.append(k)
			debuffs += 1
	for k in [Enums.Status.RALLIED, Enums.Status.FORTIFIED, Enums.Status.HASTENED]:
		if k in active:
			out.append(k)
	return out


## A looping effect for a status (a Node3D to hang on the body at its feet), or null.
static func make(kind: int, height: float, radius: float) -> Node3D:
	if not FxKit.enabled or not LOOK.has(kind):
		return null
	var root := Node3D.new()
	root.name = "StatusFx"
	var core: Color = LOOK[kind][0]
	var edge: Color = LOOK[kind][1]
	var h := maxf(height, 0.8)
	var r := maxf(radius, 0.35)
	root.ready.connect(func(): _build(root, kind, h, r, core, edge), CONNECT_ONE_SHOT)
	return root


## Lets an effect erode away and free itself (a status ending), instead of vanishing.
static func end(fx: Node3D) -> void:
	if fx == null or not is_instance_valid(fx):
		return
	fx.name = "StatusFxEnding"
	var tw := fx.create_tween().set_parallel()
	for g in fx.find_children("*", "GeometryInstance3D", true, false):
		var gi: GeometryInstance3D = g
		var a0 = gi.get_instance_shader_parameter(&"alpha")
		var from: float = a0 if a0 != null else 1.0
		var gi_ref: WeakRef = weakref(gi)
		var set_alpha := func(v: float) -> void:
			var gn = gi_ref.get_ref()
			if gn != null:
				gn.set_instance_shader_parameter(&"alpha", v)
		tw.tween_method(set_alpha, from, 0.0, 0.3)
	tw.chain().tween_callback(fx.queue_free)


static func _build(root: Node3D, kind: int, h: float, r: float, core: Color, edge: Color) -> void:
	match kind:
		Enums.Status.BLEED:
			for i in 3:
				var a := TAU * i / 3.0 + 0.4
				var start := Vector3(cos(a) * r * 0.7, h * 0.62, sin(a) * r * 0.7)
				var d := FxKit.part(root, FxKit.shard(), FxKit.SOLID, core, edge, start)
				d.rotation = Vector3(PI * 0.5, 0, 0)   # tip down
				d.scale = Vector3(2.0, 2.0, 0.6)
				_drip(d, start, Vector3(start.x * 1.15, 0.05, start.z * 1.15), 0.9, i * 0.3)
			var stain := FxKit.part(root, FxKit.ring(), FxKit.RIBBON, core, edge, Vector3(0, 0.05, 0))
			stain.scale = Vector3.ONE * r * 1.1
			stain.set_instance_shader_parameter(&"alpha", 0.6)
		Enums.Status.BIND:
			for i in 2:
				var y := h * (0.12 + 0.2 * i)
				var band := FxKit.part(root, FxKit.ribbon(_circle(r * (1.2 - 0.1 * i), y, 0.08 * (1 - 2 * i)), 0.14), FxKit.RIBBON, core, edge)
				_spin(band, (0.6 if i == 0 else -0.8))
		Enums.Status.BLIND:
			var band := FxKit.part(root, FxKit.ribbon(_circle(r * 0.95, h * 0.82, 0.06), 0.3), FxKit.RIBBON, core, edge)
			band.set_instance_shader_parameter(&"alpha", 0.8)
			_spin(band, 0.9)
			for i in 2:
				var p := FxKit.part(root, FxKit.puff(), FxKit.PUFF, core, edge, Vector3((i * 2 - 1) * r * 0.5, h * 0.85, 0))
				p.scale = Vector3.ONE * r * 1.1
				p.set_instance_shader_parameter(&"alpha", 0.45)
		Enums.Status.WEAKEN:
			for i in 3:
				var a := TAU * i / 3.0
				var start := Vector3(cos(a) * r * 0.6, h * 0.75, sin(a) * r * 0.6)
				var p := FxKit.part(root, FxKit.puff(), FxKit.PUFF, core, edge, start)
				p.scale = Vector3.ONE * r * 1.2
				p.set_instance_shader_parameter(&"alpha", 0.4)
				_drip(p, start, Vector3(start.x * 1.4, h * 0.1, start.z * 1.4), 1.6, i * 0.5)
			for i in 2:   # grey rings sinking down the body: strength draining out
				var ring := FxKit.part(root, FxKit.ring(), FxKit.RIBBON, core, edge, Vector3(0, h * 0.8, 0))
				ring.scale = Vector3.ONE * r * 1.25
				ring.set_instance_shader_parameter(&"alpha", 0.7)
				_drip(ring, Vector3(0, h * 0.85, 0), Vector3(0, 0.08, 0), 1.3, i * 0.65)
		Enums.Status.EXPOSED:
			var ring := Node3D.new()
			root.add_child(ring)
			ring.position.y = h * 0.5
			for i in 4:
				var a := TAU * i / 4.0
				var d := Vector3(cos(a), 0, sin(a))
				var s := FxKit.part(ring, FxKit.shard(), FxKit.SOLID, core, edge, d * (r + 0.75))
				s.look_at(ring.to_global(Vector3.ZERO), Vector3.UP, true)
				s.scale = Vector3(2.1, 2.1, 0.7)
			_spin(ring, 0.7)
			var tw := ring.create_tween().set_loops()
			tw.tween_property(ring, "scale", Vector3.ONE * 0.82, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
			tw.tween_property(ring, "scale", Vector3.ONE, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		Enums.Status.SUNDERED:   # step 234: three amber X marks round the body, slowly turning, beating like a pulse
			var ring := Node3D.new()
			root.add_child(ring)
			ring.position.y = h * 0.55
			for i in 3:
				var a := TAU * i / 3.0
				var d := Vector3(cos(a), 0, sin(a))
				for tilt in [0.8, -0.8]:
					var s := FxKit.part(ring, FxKit.shard(), FxKit.SOLID, core, edge, d * (r + 0.55))
					s.look_at(ring.to_global(Vector3.ZERO), Vector3.UP, true)
					s.rotate_object_local(Vector3.FORWARD, tilt)
					s.scale = Vector3(0.35, 4.2, 0.5)
			_spin(ring, 0.5)
			var tw := ring.create_tween().set_loops()
			tw.tween_property(ring, "scale", Vector3.ONE * 1.12, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
			tw.tween_property(ring, "scale", Vector3.ONE, 0.5).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
		Enums.Status.BURN:   # flame tongues licking up the skin, staggered, eroding as they climb
			for i in 5:
				var a := TAU * i / 5.0 + 0.3
				var start := Vector3(cos(a) * r * 0.85, h * 0.2, sin(a) * r * 0.85)
				var f := FxKit.part(root, FxKit.shard(), FxKit.SOLID, core, edge, start)
				f.rotation = Vector3(-PI * 0.5, 0, 0)   # tip up
				f.scale = Vector3(2.2, 2.2, clampf(h * 0.55, 0.7, 1.4) * 1.2)
				f.set_instance_shader_parameter(&"alpha", 0.8)
				_drip(f, start, Vector3(start.x * 0.9, h * 0.62, start.z * 0.9), 0.85, i * 0.17)
		Enums.Status.SHOCK:   # jagged arcs crackling round the torso, flickering on and off
			for i in 2:
				var a0 := PI * i + randf() * 2.0
				var pts := []
				for k in 8:
					var a := a0 + k * 0.32
					pts.append(Vector3(cos(a) * r * 1.05 + randf_range(-0.07, 0.07), h * (0.3 + 0.28 * i) + randf_range(-0.12, 0.12),
						sin(a) * r * 1.05 + randf_range(-0.07, 0.07)))
				var arc := FxKit.part(root, FxKit.ribbon(pts, 0.09), FxKit.RIBBON, core, edge)
				_flicker(arc, 0.07 + 0.03 * i, 0.38 + 0.2 * i, i * 0.21)
		Enums.Status.CHILL:   # a see-through frost crust over the body, crystals standing off the shoulders
			var crust := FxKit.part(root, FxKit.shell(), FxKit.SOLID, core, edge, Vector3(0, h * 0.5, 0))
			crust.scale = Vector3(r * 1.2, h * 0.58, r * 1.2)
			crust.set_instance_shader_parameter(&"alpha", 0.2)
			for i in 4:
				var a := TAU * i / 4.0 + 0.5
				var d := Vector3(cos(a), 0.7, sin(a)).normalized()
				var c := FxKit.part(root, FxKit.shard(), FxKit.SOLID, core, edge, Vector3(cos(a) * r * 0.9, h * 0.7, sin(a) * r * 0.9))
				c.look_at(root.to_global(c.position + d), Vector3.UP, true)
				c.scale = Vector3(1.4, 1.4, 0.9)
				c.set_instance_shader_parameter(&"alpha", 0.8)
		Enums.Status.NUMB:   # pale rings settle slowly over the lower body, heavy and slow: feeling drains
			for i in 2:
				var ring := FxKit.part(root, FxKit.ring(), FxKit.RIBBON, core, edge, Vector3(0, h * 0.55, 0))
				ring.scale = Vector3.ONE * r * 1.15
				ring.set_instance_shader_parameter(&"alpha", 0.6)
				_drip(ring, Vector3(0, h * 0.6, 0), Vector3(0, 0.1, 0), 2.2, i * 1.1)
			for i in 2:
				var a := PI * i
				var s := FxKit.part(root, FxKit.shard(), FxKit.SOLID, core, edge, Vector3(cos(a) * r * 0.9, h * 0.12, sin(a) * r * 0.9))
				s.rotation = Vector3(-PI * 0.5, 0, 0)
				s.scale = Vector3(1.3, 1.3, 0.6)
				s.set_instance_shader_parameter(&"alpha", 0.7)
		Enums.Status.POISON:   # a stain at the feet and sick green clouds rising off the body
			var stain := FxKit.part(root, FxKit.ring(), FxKit.RIBBON, core, edge, Vector3(0, 0.05, 0))
			stain.scale = Vector3.ONE * r * 1.2
			stain.set_instance_shader_parameter(&"alpha", 0.5)
			for i in 3:
				var a := TAU * i / 3.0 + 0.6
				var start := Vector3(cos(a) * r * 0.6, h * 0.4, sin(a) * r * 0.6)
				var p := FxKit.part(root, FxKit.puff(), FxKit.PUFF, core, edge, start)
				p.scale = Vector3.ONE * r * 0.9
				p.set_instance_shader_parameter(&"alpha", 0.5)
				_drip(p, start, Vector3(start.x * 1.2, h * 1.05, start.z * 1.2), 1.4, i * 0.45)
		Enums.Status.RALLIED:
			var pts := []
			for i in 25:
				var t := i / 24.0
				pts.append(Vector3(cos(t * TAU * 1.5) * r * 1.1, h * (0.1 + 0.85 * t), sin(t * TAU * 1.5) * r * 1.1))
			var sp := FxKit.part(root, FxKit.ribbon(pts, 0.16, 1.0), FxKit.RIBBON, core, edge)
			sp.set_instance_shader_parameter(&"alpha", 0.8)
			_spin(sp, 1.4)
		Enums.Status.FORTIFIED:
			var ring := Node3D.new()
			root.add_child(ring)
			ring.position.y = h * 0.45
			for i in 4:
				var a := TAU * i / 4.0
				var plate := FxKit.part(ring, FxKit.shard(), FxKit.SOLID, core, edge, Vector3(cos(a), 0, sin(a)) * (r + 0.3))
				plate.rotation.y = -a
				plate.scale = Vector3(2.6, 3.4, 0.25)   # a tall flat plate facing out
				plate.set_instance_shader_parameter(&"alpha", 0.6)
			_spin(ring, 0.5)
		Enums.Status.HASTENED:
			for i in 3:
				var a0 := TAU * i / 3.0
				var pts := []
				for k in 7:
					var a := a0 + k * 0.22
					pts.append(Vector3(cos(a) * r * 1.15, 0.12 + 0.05 * k, sin(a) * r * 1.15))
				var st := FxKit.part(root, FxKit.ribbon(pts, 0.12, 1.0), FxKit.RIBBON, core, edge)
				_spin(st, 4.0)


## A closed circle of points at height y, radius r, wobbling `wob` up and down twice round.
static func _circle(r: float, y: float, wob: float) -> Array:
	var pts := []
	for i in 25:
		var a := TAU * i / 24.0
		pts.append(Vector3(cos(a) * r, y + sin(a * 2.0) * wob, sin(a) * r))
	return pts


## A piece that shows for `on` seconds then hides for `off`, forever (crackling), starting after `delay`.
static func _flicker(g: GeometryInstance3D, on: float, off: float, delay: float) -> void:
	g.set_instance_shader_parameter(&"alpha", 0.0)
	var g_ref: WeakRef = weakref(g)
	var set_a := func(v: float) -> void:
		var gn = g_ref.get_ref()
		if gn != null:
			gn.set_instance_shader_parameter(&"alpha", v)
	var tw := g.create_tween().set_loops()
	tw.tween_interval(delay)
	tw.tween_callback(set_a.bind(1.0))
	tw.tween_interval(on)
	tw.tween_callback(set_a.bind(0.0))
	tw.tween_interval(off)


static func _spin(n: Node3D, turns_per_s: float) -> void:
	var start := n.rotation.y
	var n_ref: WeakRef = weakref(n)
	var turn := func(v: float) -> void:
		var nn = n_ref.get_ref()
		if nn != null:
			nn.rotation.y = start + v
	n.create_tween().set_loops().tween_method(turn, 0.0, TAU * signf(turns_per_s), 1.0 / absf(turns_per_s))


## A piece that runs from a to b over `secs`, fading in at the start and eroding away at the end, forever.
static func _drip(g: GeometryInstance3D, a: Vector3, b: Vector3, secs: float, delay: float) -> void:
	g.set_instance_shader_parameter(&"erode", 1.0)
	var g_ref: WeakRef = weakref(g)
	var step := func(t: float) -> void:
		var gn = g_ref.get_ref()
		if gn == null:
			return
		gn.position = a.lerp(b, t * t)
		var fade := clampf(t * 6.0, 0.0, 1.0) * clampf((1.0 - t) * 3.0, 0.0, 1.0)
		gn.set_instance_shader_parameter(&"erode", 1.0 - fade * 0.95)
	var tw := g.create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(func():
		var gn = g_ref.get_ref()
		if gn != null:
			gn.create_tween().set_loops().tween_method(step, 0.0, 1.0, secs))
