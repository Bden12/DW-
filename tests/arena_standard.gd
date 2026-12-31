class_name ArenaStandard
extends RefCounted
## The boss arena standard, measured (step 663; GDD 18 "The boss arena standard"). Puts a boss in its hall with nothing cast and asks what the ROOM does:
##   wakes()      seconds until a room hazard first warns in phase 1, with the boss doing nothing
##   opening()    what reaches the boss's side while it is open, and how much of its edge stays safe
## A rebuilt boss gets a line in `dangers()`: the footprints its room has on the floor right now, warning or live. Nothing the boss casts belongs there.

const SIDE := 3.0        # m past its hit radius that still counts as its side
const EDGE_POINTS := 36
const STEP := 0.05

## Not rebuilt yet: known failures, each with its row of docs/PLAN-playtest-6.md. A row that rebuilds one gives it a line in `dangers()` and takes it off here.
const NOT_YET := {"Sluiceguard": "B7", "Bellwether": "B7", "Wickgulper": "B7", "Lunarch": "B7", "Zenith Sovereign": "B7"}
## Passed by the review of the plan, by reading, not by this check: their hazards belong to their dungeon's room, which it doesn't build.
const BY_REVIEW := ["Gloam Matriarch", "Spire Leviathan", "Solarch"]
const REBUILT := ["Klaxon", "Vesper", "Patient Nine", "Specimen Zero", "Astrarch", "Lode Warden", "Tolmarrow", "Thornwarden", "Custodian"]


## [{key, at, half (a square's half-size) or r (a circle's), live}], or a line: [{key, a, b, w, live}]
static func dangers(e: Enemy) -> Array:
	var out := []
	if e is Klaxon:
		for h: FloorHazard in e.panels:
			if h.look() in ["warn", "live"]:
				out.append({"key": h, "at": h.global_position, "half": h.size * 0.5, "live": h.look() == "live"})
	elif e is Vesper:
		for c in e.comets:
			out.append({"key": c.node, "at": e.comet_at(c), "r": ThreeRings.COMET_R, "live": c.wake <= 0.0})
	elif e is PatientNine:   # its wall lasers, as wide as they reach a body, and its two vents
		for l: PenLaser in (e.lasers.lines if e.lasers else []):
			if l.look() != &"idle":
				var reach := LaserHazard.BEAM_W * 0.5 + LaserHazard.BODY_R
				var way := Vector2.from_angle(l.heading) * l.length * 0.5
				out.append({"key": l, "at": l.global_position + Vector3(way.x, 0, way.y), "half": way.abs() + Vector2.ONE * reach, "live": l.look() == &"live"})
		for v: FloorHazard in e.vents:
			if v.look() == "warn":
				out.append({"key": v, "at": v.global_position, "r": FloorHazard.GEYSER_RADIUS, "live": false})
	elif e is LodeWarden:
		out = e.hall.room.shapes()
	elif e is Thornwarden:
		out = e.bed.shapes() if is_instance_valid(e.bed) else []
	elif e is Custodian:
		out = e.wash.shapes() if is_instance_valid(e.wash) else []
	elif e is SpecimenZero:
		out = _zero(e)
	elif e is Astrarch:
		out = e.sky.lines()
	elif e is Tolmarrow:
		for r in e._rings:
			if r.radius() > 0.0:
				out.append({"key": r, "at": r.global_position, "r": r.radius(), "band": Tuning.RK_TIDE_WIDTH * 0.5, "live": true})
			else:
				out.append({"key": r, "at": r.global_position, "r": Tuning.KB_RING_MARK, "live": false})
	return out


## Specimen Zero's: its low lines (a body's half width counted in) and the coolant vents, live for the moment they erupt.
static func _zero(e: SpecimenZero) -> Array:
	var out := []
	for h in [e.line, e.reactor] + e.patterns:
		if not is_instance_valid(h) or not h.look() in ["warn", "live"]:
			continue
		for b in h.pose_at(h._t).beams:
			var half: Vector2 = (b.b - b.a).abs() * 0.5 + Vector2.ONE * (LaserHazard.BEAM_W * 0.5 + LaserHazard.BODY_R)
			var mid: Vector2 = (b.a + b.b) * 0.5
			out.append({"key": h, "at": Vector3(mid.x, 0, mid.y), "half": half, "live": h.look() == &"live"})
	for h: FloorHazard in e.coolant:
		if h._clock() >= h.geyser_period() - FloorHazard.GEYSER_WARN or h._clock() < 0.15:
			out.append({"key": h, "at": h.global_position, "r": FloorHazard.GEYSER_RADIUS, "live": h._clock() < 0.15})
	return out


## How far `p` is from a footprint's edge (0 inside it).
static func off(d: Dictionary, p: Vector3) -> float:
	if d.has("a"):
		return maxf(ConstellationLines._seg_dist(p, d.a, d.b) - d.w * 0.5, 0.0)
	var v := Vector2(p.x - d.at.x, p.z - d.at.z)
	if d.has("band"):   # a ring running out: only its band hurts, `band` either side of `r`
		return maxf(absf(v.length() - d.r) - d.band, 0.0)
	if d.has("r"):
		return maxf(v.length() - d.r, 0.0)
	return Vector2(maxf(absf(v.x) - d.half.x, 0.0), maxf(absf(v.y) - d.half.y, 0.0)).length()


## Seconds until the room first warns; INF if it hasn't after `most`.
static func wakes(e: Enemy, most := 10.0) -> float:
	var t := 0.0
	while t < most:
		e._physics_process(STEP)
		t += STEP
		if not dangers(e).is_empty():
			return t
	return INF


## Runs an opening the caller has just begun, for `seconds`. `events`: hazards that were live at its side; `safe`: the smallest share of its edge, where
## you stand to hit it, that was free of live ones; `was_open`: it stayed open throughout.
static func opening(e: Enemy, seconds: float) -> Dictionary:
	var seen := {}
	var safe := 1.0
	var was_open := true
	var t := 0.0
	var stand := (e.body_radius + 0.5 + e.hit_radius()) * 0.5
	while t < seconds - STEP * 0.5:
		e._physics_process(STEP)
		t += STEP
		was_open = was_open and (e.is_open() or t > seconds - STEP * 2.0)
		var live := dangers(e).filter(func(d): return d.live)
		for d in live:
			if off(d, e.global_position) <= e.hit_radius() + SIDE:
				seen[d.key] = true
		var free := 0
		for i in EDGE_POINTS:
			var p := e.global_position + Vector3(sin(TAU * i / EDGE_POINTS), 0, cos(TAU * i / EDGE_POINTS)) * stand
			if live.all(func(d): return off(d, p) > 0.0):
				free += 1
		safe = minf(safe, float(free) / EDGE_POINTS)
	return {"events": seen.size(), "safe": safe, "was_open": was_open}
