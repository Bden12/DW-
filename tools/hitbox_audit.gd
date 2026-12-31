extends SceneTree
## Hitbox audit (step 32): spawns every player form and every enemy kind at every variant size,
## and compares the model's mesh bounds with its collision capsule and its hit radius.
##   $GODOT --headless --path . --script res://tools/hitbox_audit.gd [-- names]
## One row per body (world metres, after the variant's scale):
##   model   - half-width / half-depth / height of the model's meshes (held weapons left out)
##   core    - the horizontal radius that holds 80% of the model's volume (a tail tip, a crest or
##             a wing tip doesn't count as body); hits should reach about this far
##   capsule - the collision capsule's radius / height (what walls and bodies push against)
##   hit     - Combatant.hit_radius() (what blows, shots and blasts reach)
## A hit radius or capsule more than 25% off the core is flagged, unless KNOWN gives a reason.
## tests/unit/test_step28.gd runs measure() on every body too.

const TOLERANCE := 0.25
## Deliberate differences, by body name prefix: what is allowed and why.
const KNOWN := {
	"Gullrake": {"capsule": "a flyer like the Stormwing: a narrow capsule so it flies round pillars; the hit radius covers the wings"},
	"Mirebulb": {"hit": "step 319: the thin spread leaf arms' mesh boxes count as solid; the bulb itself is 0.45 wide, as before",
		"capsule": "step 319: the thin spread leaf arms' mesh boxes count as solid; the bulb itself is 0.45 wide, as before"},
	"Stormwing": {"capsule": "a flyer: a narrow capsule so it orbits round pillars; hits reach the wings"},
	"Tidemoth": {"capsule": "a flyer: a narrow capsule so it drifts round pillars; hits reach the wings"},
	"Sporewing": {"capsule": "the evolved Stormwing: the same narrow flyer capsule; hits reach the wings"},
	"Vesper": {"capsule": "a great bat, as the Lunarch: a narrow flyer capsule; hits reach the wings (step 445)"},
	"Lunarch": {"capsule": "the Tidemoth's wings and a flying body: a narrow flyer capsule; hits reach the wings (step 330)",
		"hit": "the two silver crescent moons past the wingtips are decoration: the hit area stays the body's (step 658)"},
	"Starstag": {"hit": "step 327: the open antlers and long neck count as solid boxes; the body itself is as narrow as before",
		"capsule": "step 327: the open antlers and long neck count as solid boxes; the body itself is as narrow as before"},
	"Cloudmaw": {"capsule": "the Ascended Siltmaw: the same collar-and-head body; the capsule matches its reach"},
	"Starshell Sentinel": {"capsule": "the Ascended Brinecrab Sentinel: the same wide shell and claw"},
	"Skyrake": {"capsule": "the Ascended Gullrake: the same narrow flyer capsule; hits reach the wings"},
	"Aurorawing": {"capsule": "the Ascended Stormwing: the same narrow flyer capsule; hits reach the wings"},
	"player ashveil": {"hit": "step 521: the smoke mane and the long curling tail count as body and pull the volume core back; the torso and arms reach 0.34 m to each side",
		"capsule": "step 521: the smoke mane and the long curling tail count as body and pull the volume core back; the torso and arms reach 0.34 m to each side"},
	"Zenith Sovereign": {"hit": "step 638: the armillary behind its head, the planet ring and the mantle's tails widen the one body mesh; hits reach the robe's hem (2 m)",
		"capsule": "step 638: the same rings and tails; the capsule is the robe"},
	"Solarch": {"capsule": "step 329: the spread wings and the corona mane widen the model; the capsule is the body (a 20 m court)"},
	"Wickgulper": {"capsule": "step 474: long and low, all head and tail; the capsule is as wide as its shoulders, so you can stand at its flank while it chokes"},
	"Patient Nine": {"capsule": "step 655: the tank rim it wears is open but counts as solid, and the ears hang over it; the capsule is the body, so you can stand under the rim"},
	"Lode Warden": {"capsule": "step 435: long and low, with a tail; the capsule is as wide as its shoulders, so you can stand at its flanks"},
	"Spire Leviathan": {"hit": "the long snout reaches 1.6 m forward of the capsule (its body is a separate tube)"},
}

var _frame := 0


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame < 2:
		return false
	var names := "names" in OS.get_cmdline_user_args()
	var rows := []
	for c in bodies():
		root.add_child(c.node)
		rows.append(measure(c.name, c.node, names))
		c.node.queue_free()
	print("%-28s %20s %6s %13s %6s  %s" % ["body", "model w/d/h", "core", "capsule r/h", "hit", "flags"])
	var bad := 0
	for r in rows:
		print("%-28s %6.2f %6.2f %6.2f %6.2f %6.2f %6.2f %6.2f  %s" % [r.name, r.w, r.d, r.h, r.core,
			r.cap_r, r.cap_h, r.hit, " ".join(r.flags + r.known)])
		bad += r.flags.size()
	print("HITBOX_AUDIT %d bodies, %d flagged" % [rows.size(), bad])
	return true


## Every body to check: {name, node}, set up but not in the tree.
static func bodies() -> Array:
	var out := []
	for id in [&"cindrel", &"pyrefang", &"magmaul", &"flarelock", &"ashveil"]:
		var pc := PlayerController.new()
		pc.setup(PlayerProgress.new(), SliceContent.form(id))
		out.append({"name": "player " + String(id), "node": pc})
	for kind in SliceContent.ENEMIES.keys() + SliceContent.BOSSES.keys():
		var variants: Array = [Enums.Variant.NORMAL] if SliceContent.BOSSES.has(kind) else Enums.Variant.values()
		for v in variants:
			var e := SliceContent.make_enemy(kind)
			e.setup(kind, 5, v, 11)
			out.append({"name": "%s %s" % [kind, Enums.VARIANT_NAMES[v]], "node": e})
	return out


## Measures one body (it needn't be in the tree). Returns {name, w, d, h, core, cap_r, cap_h,
## hit, flags: [...], known: [...]}.
static func measure(label: String, c: Combatant, print_parts: bool = false) -> Dictionary:
	var s := c.scale.x
	var box := AABB()
	var first := true
	var parts: Array = []   # [distance from the centre to the part's far side, volume]
	for mi in _meshes(c.model if c.model else c.body_mesh):
		var a: AABB = mi.mesh.get_aabb()
		if a.size == Vector3.ZERO:
			continue
		var xf := _to_body(mi, c)
		for i in 8:
			var p: Vector3 = xf * a.get_endpoint(i) * s
			box = AABB(p, Vector3.ZERO) if first else box.expand(p)
			first = false
		var ctr: Vector3 = xf * a.get_center() * s
		var ext := (xf.basis * a.size).abs() * s
		parts.append([Vector2(ctr.x, ctr.z).length() + 0.5 * minf(ext.x, ext.z), ext.x * ext.y * ext.z])
		if print_parts:
			print("  ", label, " ", mi.name, " centre ", ctr, " size ", ext)
	var cap: CapsuleShape3D = null
	for n in c.get_children():
		if n is CollisionShape3D and n.shape is CapsuleShape3D:
			cap = n.shape
	var r := {"name": label,
		"w": maxf(absf(box.position.x), absf(box.end.x)), "d": maxf(absf(box.position.z), absf(box.end.z)),
		"h": box.size.y, "core": core_radius(parts),
		"cap_r": cap.radius * s if cap else 0.0, "cap_h": cap.height * s if cap else 0.0,
		"hit": c.hit_radius(), "flags": [], "known": []}
	for key in ["hit", "capsule"]:
		var v: float = r.hit if key == "hit" else r.cap_r
		if r.core <= 0.0 or absf(v - r.core) <= TOLERANCE * r.core:
			continue
		# A hit radius at the floor (Tuning.MIN_HIT_RADIUS) on a body narrower than that is deliberate.
		if key == "hit" and v <= Tuning.MIN_HIT_RADIUS + 0.001 and r.core < v:
			continue
		var why := _known(label, key)
		var note := "%s %+.0f%%" % [key.to_upper(), 100.0 * (v - r.core) / r.core]
		if why != "":
			r.known.append("(%s ok: %s)" % [note, why])
		else:
			r.flags.append(note)
	return r


## The radius that holds 80% of the model's volume, part by part, from the centre out.
static func core_radius(parts: Array) -> float:
	if parts.is_empty():
		return 0.0
	parts.sort_custom(func(a, b): return a[0] < b[0])
	var total := 0.0
	for p in parts:
		total += p[1]
	var acc := 0.0
	for p in parts:
		acc += p[1]
		if acc >= 0.8 * total:
			return p[0]
	return parts[-1][0]


static func _known(label: String, key: String) -> String:
	for prefix in KNOWN:
		if label.begins_with(prefix) and KNOWN[prefix].has(key):
			return KNOWN[prefix][key]
	return ""


## A mesh's transform in the body's frame (unscaled), from the local transforms up the tree.
static func _to_body(n: Node3D, c: Combatant) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var at: Node = n
	while at != null and at != c:
		if at is Node3D and not at is DrawnFrame:   # it stands where the body stands, the body's scale included (step 389)
			xf = (at as Node3D).transform * xf
		at = at.get_parent()
	return xf


## Every visible mesh under `n`, leaving out held weapons.
static func _meshes(n: Node) -> Array:
	var out := []
	if n == null:
		return out
	for ch in n.get_children():
		if ch.name in ["Weapon", "WeaponOff"]:
			continue
		if ch is MeshInstance3D and ch.visible and ch.mesh:
			out.append(ch)
		out.append_array(_meshes(ch))
	return out
