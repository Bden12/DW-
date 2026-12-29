class_name KindJob
extends RefCounted
## Step 580 (GDD 17 H "Jobs of their own", docs/PLAN-waiting-jobs.md): what an enemy of one kind does while it waits for its turn
## to attack. One script class a job (scripts/enemies/jobs/), one row a kind in JOBS. `GroupTactics.tick_jobs` hands them out
## (`give`), the enemy steps its own (`Enemy._job_step`) and ends it the moment it gets a slot, is hit or is stunned.
##
## The one rule: an enemy busy with its job is open. Spoil the job and it is caught out (`Enemy.caught_out`): it sprawls, is
## Exposed, and asks for a slot anew. Red shows on a job only where it hurts (`blow`), and those blows are booked like any attack.

## kind -> its job and what is its own about it. An evolved kind has its parent's job with one change.
const JOBS := {
	"Gristlehop": {"job": "dare", "nip": 0.5},
	"Rustcarapace": {"job": "brace"},
	"Mirebulb": {"job": "bud"},
	"Stormwing": {"job": "gust"},
	"Hexlantern": {"job": "ember"},
	"Siltmaw": {"job": "churn", "ground": "mud"},
	"Reedlash": {"job": "thorns"},
	"Brinecrab Sentinel": {"job": "press"},
	"Gullrake": {"job": "snatch"},
	"Tidepot": {"job": "pour", "ground": "water"},
	"Gloomtoad": {"job": "mouthful"},
	"Leechling": {"job": "nurse"},
	"Rootstalker": {"job": "rescue"},
	"Sporewing": {"job": "gust", "clouds": true},
	"Hollowstump": {"job": "pour", "ground": "sap"},
	"Sentry": {"job": "spotlight"},
	"Bulwark": {"job": "shield"},
	"Voltoad": {"job": "mouthful", "land": 0.5, "spark": true, "caught": 1.8},
	"Splicerling": {"job": "nurse", "weld": true},
	"Cablestalker": {"job": "rescue", "wake": 0.5},
	"Skyrake": {"job": "snatch", "relay": true},
	"Starmote": {"job": "nurse", "halo": true},
	"Aurorawing": {"job": "gust", "stream": true},
	"Starshell Sentinel": {"job": "press"},
	"Prism Sentry": {"job": "spotlight", "mirrors": true},
	"Comet Toad": {"job": "mouthful", "land": 0.6, "high": true},
	"Voidstalker": {"job": "rescue", "swap": true},
	"Cloudmaw": {"job": "churn", "ground": "cloud"},
	"Dawn Lion": {"job": "stare", "nip": 0.6},
	"Tidemoth": {"job": "slack"},
	"Starstag": {"job": "star"},
}
const WHERE := {
	"dare": ["face_jobs", "Dare"], "stare": ["face_jobs", "Stare"], "press": ["face_jobs", "Press"], "brace": ["face_jobs", "Brace"],
	"shield": ["face_jobs", "PlantShield"], "spotlight": ["face_jobs", "Spotlight"],
	"ember": ["pack_jobs", "Ember"], "mouthful": ["pack_jobs", "Mouthful"], "nurse": ["pack_jobs", "Nurse"], "rescue": ["pack_jobs", "Rescue"],
	"bud": ["pack_jobs", "Bud"], "snatch": ["pack_jobs", "Snatch"],
	"gust": ["ground_jobs", "Gust"], "churn": ["ground_jobs", "Churn"], "thorns": ["ground_jobs", "Thorns"], "pour": ["ground_jobs", "Pour"],
	"slack": ["ground_jobs", "Slack"], "star": ["ground_jobs", "DimStar"],
}
## Small enough to be carried in a mouth; too small to be nursed.
const SMALL := ["Gristlehop", "Leechling", "Splicerling", "Starmote", "Gullrake", "Skyrake"]
const BUFF := Color(0.55, 0.75, 1.0)      # help for a friend: the wards' blue
const WHITE := Color(0.9, 0.95, 1.0)      # wind and pushes
const POSE := 0.8                         # the least time a job shows before it does anything
const FALLEN_KEEP := 6.0
const BLOW_WAITS := 2.0                   # s a job's blow waits, unseen, for a gap between the real attacks
const BLUFF_AFTER := 2.0                  # nobody had a real job for this long: one bluffs

## What stops the player's shots: anything with `stops(from, to) -> bool` and `struck()`. Mostly empty.
static var covers: Array = []
## Where enemies fell lately: {at, t} (the Hexlantern's ember).
static var fallen: Array = []

var id := ""
var data := {}
var e: Enemy
var pc: PlayerController
var t := 0.0
var stage := 0
## Its bolts wait this long, so the pose isn't cut by the next plain shot.
var lead := POSE
## In the middle of a short pose (about a second): it finishes that, keeping its place in the queue; whoever is next goes first.
var beat := false
## Shown red or already flying: its turn has to wait until this is over.
var locked := false
## It has a push or a blow in the contact schedule.
var booked := false
var nodes: Array = []                     # what goes when the job ends


# --- Handing them out (GroupTactics.tick_jobs) --------------------------------------------------

static func of(kind: String) -> Dictionary:
	return JOBS.get(kind, {})


## The job `who` would do, or the bluff: a Dare in its own pose, for a job with nothing to work on. Null if it has none.
static func make(who: Enemy, bluff: bool = false) -> KindJob:
	var d := of(who.kind)
	if d.is_empty() or bluff and (d.job == "dare" or who.profile.get("rooted", false) or who.buried):
		return null
	var key: String = "dare" if bluff else d.job
	var j: KindJob = load("res://scripts/enemies/jobs/%s.gd" % WHERE[key][0]).get(WHERE[key][1]).new()
	j.id = key
	j.data = {} if bluff else d
	j.e = who
	j.pc = who.target as PlayerController
	return j


## Gives one waiting enemy its own job. False if none can take one now.
static func give(crowd: Array, st: Dictionary, p: PlayerController, now: float, rng: RandomNumberGenerator) -> bool:
	var going := {}
	for c in crowd:
		if c.job != null:
			going[c.job.id] = true
	for n in p.get_tree().get_nodes_in_group(JobProp.GROUP):
		if n.job_id != "" and n.on_pc == p.get_instance_id() and n.live:
			going[n.job_id] = true
	if going.size() >= Tuning.KIND_JOBS_MAX:
		return false
	var free: Array = crowd.filter(func(c): return waits(c, now))
	for i in range(free.size() - 1, 0, -1):   # a fair shuffle on the enemy's own dice (the tools run on fixed seeds)
		var k := rng.randi_range(0, i)
		var was = free[i]
		free[i] = free[k]
		free[k] = was
	free.sort_custom(func(a, b): return a.asked_since() > b.asked_since())   # who has waited longest is next: its turn would cut the job short
	for bluff in [false, true] if now >= float(st.get("kind", 0.0)) + BLUFF_AFTER else [false]:
		for again in [false, true]:   # not the same job twice running while there is another
			for c in free:
				var j := make(c, bluff)
				if j != null and not going.has(j.id) and (j.id == st.get("last_kind", "")) == again and j.ready_to() and c.take_job(j):
					st["last_kind"] = j.id
					return true
	return false


## Waiting: no slot, no attack of its own about to come, nothing else to do.
static func waits(c: Enemy, now: float) -> bool:
	if not JOBS.has(c.kind) or c.job != null or now < c._job_cd or not GroupTactics._idle(c) or c._in_air or c.boss_rank != "" \
			or GroupTactics._flat(c.global_position - c.target.global_position) > 13.0:
		return false
	for slot in ["melee", "ranged", "special"]:
		if EnemyProfiles.has_token(c.target, c, slot):
			return false
	return c._special_cd > POSE or c.want_rank("special") >= 0 or c.want_rank("melee") >= 0


## Who nurses `host` now.
static func nurses(host: Enemy) -> Array:
	return (host.get_meta(&"nurses", []) as Array).filter(func(n): return is_instance_valid(n) and not n.is_dead())


static func note_fall(who: Enemy) -> void:
	if who.is_inside_tree():
		fallen.append({"at": who.global_position, "t": GroupTactics.now()})
		if fallen.size() > 12:
			fallen.pop_front()


static func clear() -> void:
	covers.clear()
	fallen.clear()


# --- What each job fills in ---------------------------------------------------------------------

## Whether there is something for it to do right now.
func ready_to() -> bool:
	return true


## False if it can't start after all (no room in the contact schedule).
func start() -> bool:
	return true


## One look (dt s) while it waits. False when it is done.
func step(_to: Vector3, _dist: float, _dt: float) -> bool:
	return false


## It is over, however it ended.
func stop() -> void:
	pass


## A blow landed on it. Most jobs are spoiled by any.
func struck(_result: Dictionary, _from: Node) -> void:
	e.caught_out()


func died() -> void:
	pass


func end() -> void:
	for n in nodes:
		if is_instance_valid(n):
			n.queue_free()
	nodes.clear()
	stop()


# --- Shared by them -----------------------------------------------------------------------------

func flat_to(p: Vector3) -> Vector3:
	return Vector3(p.x - e.global_position.x, 0, p.z - e.global_position.z)


func say(sound: String, db: float = -4.0, pitch: float = 1.0) -> void:
	Sfx.play(sound, e.global_position + Vector3(0, 0.8, 0), db, pitch * e.size_pitch())


## The rest of the awake pack round it, nearest first.
func friends(within: float) -> Array:
	var out: Array = GroupTactics.crowd_on(pc).filter(func(c): return c != e and GroupTactics._flat(c.global_position - e.global_position) <= within)
	out.sort_custom(func(a, b): return a.global_position.distance_squared_to(e.global_position) < b.global_position.distance_squared_to(e.global_position))
	return out


## Books a light blow of `who`'s own into the next gap, up to BLOW_WAITS s off (a crowd leaves few): seconds until it lands, or -1.
## Nothing shows yet: call `show_blow` once `tell` s are left.
func book_blow(who: Enemy, at: Vector3, tell: float, sure: bool = false) -> float:
	var p := GroupTactics.part(who, tell, -1.0, at, sure)
	p.shapes = [[0.01, tell, at, 1]]   # not from now: it moves with the hold
	var hold := GroupTactics.book(pc, [p], e.mode, BLOW_WAITS)
	booked = hold >= 0.0
	return tell + hold if booked else -1.0


func show_blow(at: Vector3, r: float, secs: float) -> void:
	nodes.append(AttackTelegraph.circle(e.get_parent(), at, r, secs))


## Lands it: `share` of a plain blow, which guard, a block or a parry can answer.
func blow(who: Enemy, at: Vector3, r: float, share: float, elem: Enums.Element = Enums.Element.NEUTRAL) -> void:
	for p in who._players_where(func(q): return AttackTelegraph.point_in_circle(q.global_position, at, r, q.telegraph_margin())):
		GroupTactics.job_count.hurt += 1
		who._deal(p, DamageCalc.physical(0.0, who.stats.strength * who.dmg_mult * share, 0.0, 1.0, p.stats.defense, p.stats.get_res(elem)), true)


## Books a push the way a blow is booked, so it never comes in the middle of a parry. Seconds until it comes, or -1.
func book_push(tell: float) -> float:
	var hold := GroupTactics.book(pc, [GroupTactics.part(e, tell)], e.mode)
	booked = hold >= 0.0
	return tell + hold if booked else -1.0


## How far `p` may be pushed along `dir`, at most `far` m: never off an edge, into a red shape or into a hazard.
static func push_room(by: Enemy, p: PlayerController, dir: Vector3, far: float) -> float:
	var d := Vector3(dir.x, 0, dir.z).normalized()
	var out := 0.0
	var circles := GroupTactics.circles(p.get_tree())
	var lines := GroupTactics.lines(p.get_tree())
	var hazards := p.get_tree().get_nodes_in_group("hazards")
	for i in ceili(far / 0.5):
		var go := minf((i + 1) * 0.5, far)
		var q := p.global_position + d * go
		if not RoyalGuards.has_ground(by, q + d * 0.8) \
				or circles.any(func(c): return GroupTactics._flat(c[0] - q) < c[1] + 0.4) \
				or lines.any(func(l): return Geometry3D.get_closest_point_to_segment(Vector3(q.x, 0, q.z), l[0], l[1]).distance_to(Vector3(q.x, 0, q.z)) < l[2] + 0.4) \
				or hazards.any(func(h): return h.has_method("covers") and h.covers(q)):
			break
		out = go
	return out


## Pushes `p` that far (PlayerController.shove loses 30 m/s each second, so v^2 / 60 metres).
static func push(by: Enemy, p: PlayerController, dir: Vector3, far: float) -> float:
	var go := push_room(by, p, dir, far)
	if go > 0.0:
		p.shove(Vector3(dir.x, 0, dir.z).normalized() * sqrt(60.0 * go))
		GroupTactics.job_count.push += 1
	return go


## Level, open floor at `at`, reached in a straight line from `from`.
func room_at(from: Vector3, at: Vector3) -> bool:
	var d := Vector3(at.x - from.x, 0, at.z - from.z)
	return RoyalGuards.has_ground(e, at) and (d.length() < 0.1 or e._wall_ahead(from, d, d.length() + 0.4).is_empty())


## A drop of light (a petal bud, an ember).
static func orb(color: Color, r: float, glow: float = 1.2) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 14
	s.rings = 7
	m.mesh = s
	m.material_override = EnvMaterials.flat(color.darkened(0.2), color, glow)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## A cord of light or root between two points, laid anew by `lay`.
func cord(color: Color, glow: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	m.material_override = EnvMaterials.flat(color, color, glow)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	e.get_parent().add_child(m)
	nodes.append(m)
	return m


static func lay(m: MeshInstance3D, a: Vector3, b: Vector3, wide: float, thick: float = -1.0) -> void:
	var d := b - a
	m.visible = d.length() > 0.05
	if m.visible:
		m.global_transform = Transform3D(ZoneFence._sized(ZoneFence._along(d), Vector3(wide, wide if thick < 0.0 else thick, d.length())), (a + b) * 0.5)


# --- Cover from the player's shots ----------------------------------------------------------------

static func cover_on_path(from: Vector3, to: Vector3) -> bool:
	for c in covers.duplicate():
		if not c.standing():
			covers.erase(c)
		elif c.stops(from, to):
			c.shot_at(to)
			GroupTactics.job_count.stopped += 1
			return true
	return false
