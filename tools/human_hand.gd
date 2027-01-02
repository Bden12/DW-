extends RefCounted
## A pair of hands for a bot (step 598): it sees what a player sees, late, makes mistakes, and presses the real buttons.
## The bot says where it wants to walk and what it wants to hit (`stick`, `swing`, `spell`); `finish` puts the defence on top
## and presses. Nothing here touches the player's body, HP or MP, so what a fight costs is what it cost.
##
## It answers three things, each noticed `react` s after it shows:
##   marks  - red ground shapes (AttackTelegraph): step out the shortest way, or stay and parry one that can be parried;
##   blows  - what regular enemies booked on the player (GroupTactics): parry, guard, or miss it;
##   shots  - an enemy projectile on its way here that nobody booked (bosses): guard or parry it.
## Live floor hazards are walked off and waited for.
## A low laser that will reach it is jumped (step 665: the room's sweeping beams and Specimen Zero's own), his tall turn is met in the blue ring.
## Taught in step 687: the Zenith Sovereign's low hands and the Lunarch's sea (jumped), Patient Nine's wall lines (stepped off) and the Custodian's curtain (met in its dry gap).
## Taught in step 711: the Gloam Matriarch's mudwaves (jumped), her gloom and rot tide (walked round and out of) and her shots (`GloamShots`: a gap is
## walked to, else the guard goes up). A volley is noticed as one thing, late, and now and then not at all.
## Taught in step 738: the low waves a boss gains from Hard up (HardStrike RINGS: the Leviathan's Riptide, the Sluiceguard's Undertow; jumped), the Sovereign's
## lance (its circle is orange) and the Citadel's flares, falling stars and glare (stepped out of).
## Not taught: a gate's still beam across a corridor (it walks through as it always did).
##
## The numbers in SKILLS are assumptions until they are fitted to real play. Reaction: about 0.25 s for a good gamer, 0.30 average,
## 0.35 for someone who doesn't play, half as much again when there is a choice to make (WPI, reaction times in games).
## The parry error and the misses start from tools/ordeal_bot.gd's (0.09, 0.08, slip 0.12).
## What it can't do: bait, kite, use cover, or learn a boss. It plays like someone who knows the buttons, not the fight.

## react, jitter: s until it answers, and how much that varies. err: how far off a parry's press is (s, standard deviation).
## miss: blows it doesn't answer. slip: marks it misjudges. parry: the share of blows it tries to parry (the rest it guards).
## stand: the same for marks. greed: how often it finishes its swing first. gap: s lost between two swings at most.
## heal: it drinks a disk below this share of HP.
## "fitted": a person's, from their fight log (tools/fight_fit.py writes FITTED).
const FITTED := "res://tools/fitted_hands.json"
const SKILLS := {
	"new": {"react": 0.52, "jitter": 0.12, "err": 0.14, "miss": 0.25, "slip": 0.28, "parry": 0.15, "stand": 0.0, "greed": 0.5, "gap": 0.30, "heal": 0.5},
	"average": {"react": 0.45, "jitter": 0.09, "err": 0.09, "miss": 0.12, "slip": 0.12, "parry": 0.40, "stand": 0.15, "greed": 0.3, "gap": 0.15, "heal": 0.45},
	"skilled": {"react": 0.38, "jitter": 0.06, "err": 0.055, "miss": 0.05, "slip": 0.05, "parry": 0.70, "stand": 0.3, "greed": 0.12, "gap": 0.06, "heal": 0.35},
}
const NOTICE_MIN := 0.18       # nobody answers faster than this
const CLEAR := 0.35            # how far past a mark's edge it goes to stand
const GUARD_EARLY := 0.45       # it raises the guard this long before a blow it means to hold (inside Tuning.PARRY_WINDOW it would be a parry)
const HOLD_AFTER := 0.08       # and keeps it up this long after
const FAR := 5.0               # a blow booked from further off than this won't reach
const HAZARD_PATIENCE := 4.0   # s it waits for a hazard on its way before it runs through
const HEADINGS := 24
const STILL_HOT := 0.5        # s it keeps off a line that has landed (a beam burns on)
const LOOK_AGAIN := 0.12      # s it keeps to the way out it chose
const BEAM_LOOK := 1.2         # s ahead it can judge where a moving beam will be
const BEAM_STEP := 0.04
const CURTAIN_LOOK := 1.6     # s ahead of the coolant curtain it makes for the gap
const JUMP_LEAD := 0.14        # s before a low beam arrives that a jump clears it
const WAVE_EARLY := 0.08       # ... and a mudwave, as high as a knee, that much sooner
const JUMP_HOLD := 0.35        # s the jump button stays down
const SHOT_LOOK := 1.3         # s ahead it can judge where slow shots will be
const SHOT_WAYS := 12
const SHOT_SPARE := 0.18       # how far clear of a shot it means to pass, give or take SHOT_ERR
const SHOT_ERR := 0.16
const JUST := 0.3             # s a mark is remembered after it lands (to say why a hit got through)

var skill: Dictionary
var dice: RandomNumberGenerator
## What the bot wants this frame (cleared by `begin`).
var stick := Vector3.ZERO      # which way to walk (world, length up to 1)
var swing := false             # press attack when the weapon is ready
var charge := false            # ... as a charged blow
var face_at := Vector3.INF     # what it is attacking
var spell := -1                # a spell slot to cast
## What came of it: marks, blows and shots seen, and how each was answered.
var tally := {"marks": 0, "blows": 0, "shots": 0, "missed": 0, "late": 0, "step": 0, "parry_try": 0, "guard_try": 0, "parried": 0, "guarded": 0, "waited": 0.0, "swings": 0, "casts": 0, "beams": 0, "hops": 0, "volleys": 0, "weaved": 0}

var leads: Array = []          # how long before it lands each blow could first be seen
var _clock := 0.0
var _marks := {}               # telegraph id -> its plan
var _shots: Array = []         # live enemy projectiles
var _shot_plans := {}
var _winds := {}               # boss id -> the plain blow it is winding up (bosses book nothing)
var _way := Vector3.ZERO
var _way_until := -1.0
var _way_far := 0.0
var _hazards := {}             # hazard id -> when it will be noticed as live
var _beams := {}               # what throws a beam -> its plan for this pass
var _jump_until := -1.0
var _curtain := -1             # the pass it has seen coming, and when it noticed
var _curtain_at := INF
var _volleys := {}             # a volley of slow shots -> its plan
var _weave := Vector3.ZERO     # the way through them it is taking
var _weave_until := -1.0
var _weaving := false
var _down := {}                # action -> the time it is let go
var _next_swing := 0.0
var _ready_since := -1.0
var _charging := false
var _waited := 0.0
var _was_caught := false
var _heal_at := -1.0
var _guarding := false


func _init(level: String, rng: RandomNumberGenerator) -> void:
	skill = known(level)
	dice = rng


## The numbers of a level ({} when there is no such level): one of SKILLS, "fitted", or a .json file of the same shape.
static func known(level: String) -> Dictionary:
	if SKILLS.has(level):
		return SKILLS[level]
	var file := FITTED if level == "fitted" else level
	var d = JSON.parse_string(FileAccess.get_file_as_string(file)) if file.ends_with(".json") and FileAccess.file_exists(file) else null
	return d.hands if d is Dictionary and d.get("hands") is Dictionary and d.hands.has_all(SKILLS.average.keys()) else {}


## Shots are met as they enter the world: connect this to SceneTree.node_added.
func saw(n: Node) -> void:
	if n is Projectile:
		_shots.append(n)


func begin() -> void:
	stick = Vector3.ZERO
	swing = false
	charge = false
	face_at = Vector3.INF
	spell = -1


## Time to drink a disk? Noticed late, like everything else.
func wants_heal(p: PlayerController) -> bool:
	if p.hp >= p.max_hp * float(skill.heal):
		_heal_at = -1.0
		return false
	if _heal_at < 0.0:
		_heal_at = _clock + _late()
	return _clock >= _heal_at


## The frame's answer: defence first, then what the bot wanted.
func finish(p: PlayerController, tree: SceneTree, delta: float) -> void:
	_clock += delta
	if p.is_dead() or tree.paused:
		let_go(p)
		return
	if p._window_caught and p._parry_t > 0.0 and not _was_caught:
		tally.parried += 1
	_was_caught = p._window_caught and p._parry_t > 0.0
	var marks := _see_marks(p, tree)
	var holds := _see_blows(p) + _see_winds(p, tree) + _see_shots(p)   # [press, until, lands, greedy, is a parry]
	var out := _way_out(p, marks, holds)
	var through := _through_the_shots(p, tree, marks, holds, out)
	if out != Vector3.ZERO:   # guarding is a slow walk: only for a blow about to land
		holds = holds.filter(func(h): return h[2] < 0.2 or h[4])
	var block := _wants_guard(holds)
	var soon := _threat_within(holds, _swing_length(p) + 0.12)
	if out != Vector3.ZERO:
		stick = out
	else:
		_mind_the_floor(p, tree, marks, delta)
		_mind_the_curtain(p, tree)
		_mind_the_gloom(p, tree)
		if _weaving:
			stick = through
	if _mind_the_beams(p, tree, out == Vector3.ZERO):
		block = false   # nobody jumps with the guard up
	_lean(p, stick)
	_button(p, "block", block)
	_button(p, "jump", _clock < _jump_until)
	if block or out != Vector3.ZERO or soon or _weaving:
		_let_go_attack(p)
	else:
		_attack(p)
	_cast(p, block or out != Vector3.ZERO or _weaving)


func let_go(p: PlayerController) -> void:
	for a in ["left", "right", "up", "down", "attack", "block", "spell", "spell_swap", "jump"]:
		Input.action_release(PlayerInput.action(p.player_id, a))
	_charging = false


# --- Seeing ------------------------------------------------------------------------------------------

func _late() -> float:
	return maxf(NOTICE_MIN, dice.randfn(float(skill.react), float(skill.jitter)))


## The marks it has noticed and believes: [its plan, seconds left]. A plan holds the mark's shape (`g`) and what it means to do (`how`).
func _see_marks(p: PlayerController, tree: SceneTree) -> Array:
	var out: Array = []
	var live := {}
	for t in tree.get_nodes_in_group(AttackTelegraph.GROUP):
		if not t is AttackTelegraph or not (t.is_danger() or _is_lance(t, tree)) or absf(t.global_position.y - p.global_position.y) > 4.0:
			continue
		if _is_ring_mark(t, tree):
			continue   # jumped, not walked out of
		var id: int = t.get_instance_id()
		live[id] = true
		if not _marks.has(id):
			tally.marks += 1
			var how := "step"
			if dice.randf() < float(skill.slip):
				how = "miss"
			elif t.parryable() and dice.randf() < float(skill.stand):
				how = "parry"
			_marks[id] = {"at": _clock + _late(), "how": how, "err": dice.randfn(0.0, float(skill.err)), "in": false,
				"covered": -1.0, "lands": t.duration, "room": -1.0, "parryable": t.parryable()}
		var plan: Dictionary = _marks[id]
		plan["g"] = t.outline()
		plan.lands = t.duration - t._t
		if AttackTelegraph.inside(plan.g, p.global_position, p.telegraph_margin()):
			plan.covered = _clock
		if _clock >= plan.at:
			if plan.room < 0.0:
				plan.room = plan.lands   # what it had left when it saw it
			out.append([plan, plan.lands])
	for h in tree.get_nodes_in_group("hazards"):   # the Sun and Star rooms: flares and falling stars are red circles, a glare a place to step out of once it hums
		var o := {}
		var left := 0.0
		if h is SunHazard and h.active and h.kind == SunHazard.Kind.FLARE and h.look() in [&"warn", &"live"]:
			o = {"shape": AttackTelegraph.Shape.CIRCLE, "o": h.global_position, "r": SunHazard.FLARE_RADIUS}
			left = h.seconds_until_live() if h.look() == &"warn" else 0.0
		elif h is StarHazard and h.active and h.kind == StarHazard.Kind.STAR and h.look() in [&"warn", &"live"]:
			o = {"shape": AttackTelegraph.Shape.CIRCLE, "o": h.global_position, "r": StarHazard.STAR_RADIUS}
			left = h.seconds_until_live() if h.look() == &"warn" else 0.0
		elif h is SunHazard and h.active and h.kind == SunHazard.Kind.GLARE and h.heat_of(p) >= SunHazard.GLARE_HEAT * 0.6 and not h.in_shade(p.global_position.x, p.global_position.z):
			o = {"shape": AttackTelegraph.Shape.LINE, "o": h.global_position - Vector3(0, 0, h.size.y * 0.5), "dir": Vector3(0, 0, 1), "len": h.size.y, "w": h.size.x}
			left = maxf(SunHazard.GLARE_HEAT - h.heat_of(p), 0.0)
		if o.is_empty() or absf(h.global_position.y - p.global_position.y) > 4.0:
			continue
		var hid: int = h.get_instance_id()
		live[hid] = true
		if not _marks.has(hid):
			tally.marks += 1
			_marks[hid] = {"at": _clock + _late(), "how": "miss" if dice.randf() < float(skill.slip) else "step", "err": 0.0, "in": false,
				"covered": -1.0, "lands": 0.0, "room": -1.0, "parryable": false}
		var hp: Dictionary = _marks[hid]
		hp["g"] = o
		hp.lands = left
		if _clock >= hp.at:
			out.append([hp, left])
	for l in tree.get_nodes_in_group("hazards"):   # a wall line warns its whole length, then burns: a red mark in all but name
		if not l is PenLaser or l.look() == &"idle":
			continue
		var id: int = l.get_instance_id()
		live[id] = true
		if not _marks.has(id):
			tally.marks += 1
			_marks[id] = {"at": _clock + _late(), "how": "miss" if dice.randf() < float(skill.slip) else "step", "err": 0.0, "in": false,
				"covered": -1.0, "lands": 0.0, "room": -1.0, "parryable": false}
		var plan: Dictionary = _marks[id]
		var from: Vector3 = l.global_position
		plan["g"] = {"shape": AttackTelegraph.Shape.LINE, "o": Vector3(from.x, 0, from.z), "dir": Vector3(cos(l.heading), 0, sin(l.heading)), "len": l.length,
			"w": LaserHazard.BEAM_W + 0.1}
		plan.lands = float(l.tell().left)
		if _clock >= plan.at:
			if plan.room < 0.0:
				plan.room = plan.lands
			out.append([plan, plan.lands])
	for id in _marks.keys():
		if live.has(id):
			continue
		var plan: Dictionary = _marks[id]
		if not plan.has("gone"):
			plan["gone"] = _clock
		elif _clock - plan.gone > STILL_HOT:
			_marks.erase(id)
			continue
		if plan.g.shape == AttackTelegraph.Shape.LINE and _clock >= plan.at and plan.how != "miss":
			plan.how = "step"
			out.append([plan, 0.0])
	for w in tree.get_nodes_in_group("water_tornado"):   # it drifts after the player and drags: a person keeps well clear of its ring
		out.append([{"how": "step", "in": false, "err": 0.0, "parryable": false,
			"g": {"shape": AttackTelegraph.Shape.CIRCLE, "o": w.global_position, "r": WaterTornado.RADIUS * w.size + 1.6}}, 0.0])
	return out


## Why did a hit get through? The last mark or blow it belongs to, and what the hand did about it (`why` in the run's output).
func why(p: PlayerController, r: Dictionary) -> String:
	if r.get("hazard", false):
		return "floor"
	if r.get("dot", false):
		return "status"
	if r.get("guarded", false):
		return "guarded"
	if r.has("shot"):
		var v: Dictionary = _volleys.get(load("res://scripts/enemies/gloam_shots.gd").last_volley, {})
		return "shot: %s" % ("not noticed" if v.is_empty() or v.miss else ("not seen yet" if v.at > _clock - 0.02 else ("swinging" if p._swing_cd > Tuning.GUARD_CUT else "no way through")))
	if r.get("telegraphed", false) and not r.get("guardable", false):   # a caster's bolt is both: a blow
		var best := {}
		for m in _marks.values():
			if m.covered >= _clock - STILL_HOT and m.lands <= JUST and (best.is_empty() or m.lands < best.lands):
				best = m
		if best.is_empty():
			return "mark: none on it"
		if best.how != "step":
			return "mark: " + ("misjudged" if best.how == "miss" else "parry mistimed")
		if best.at > _clock - 0.02:
			return "mark: not seen yet"
		return "mark: no time (%s)" % ("under 0.3 s" if best.room < 0.3 else "0.3 s or more")
	var best := {}
	var now := GroupTactics.now()
	for b in GroupTactics._booked.get(p.get_instance_id(), []):
		var who = b.who.get_ref()
		if not b.has("plan") or who is Enemy and r.has("by") and who.kind != r.by:
			continue
		var off := maxf(maxf(b.hits[0][0] - now, now - b.hits[b.hits.size() - 1][1]), 0.0)
		if off < 0.35 and (best.is_empty() or off < best.off):
			best = {"off": off, "plan": b.plan, "first": b.hits[0][0] - now}
	if not best.is_empty():
		if best.plan.how == "miss":
			return "blow: missed"
		if best.plan.at > _clock - 0.02:
			return "blow: not seen yet"
		return "blow: %s" % ("swinging" if not p.can_guard() else best.plan.how + " mistimed")
	for w in _winds.values():
		if absf(w.first - _clock) < 0.35 or w.first < _clock and w.last > _clock - 0.2:
			return "wind-up: %s" % ("missed" if w.plan.how == "miss" else ("not seen yet" if w.plan.at > _clock - 0.02 else ("swinging" if not p.can_guard() else w.plan.how + " mistimed")))
	return "no warning"


## The blows booked on the player, as guard holds. One with a red shape is a mark's business.
func _see_blows(p: PlayerController) -> Array:
	var out: Array = []
	for b in GroupTactics._booked.get(p.get_instance_id(), []):
		if not b.shapes.is_empty() or b.hits.is_empty():
			continue
		var first: float = b.hits[0][0]
		var last: float = b.hits[b.hits.size() - 1][1]
		var now := GroupTactics.now()
		if not b.has("plan"):
			tally.blows += 1
			b["plan"] = _plan_blow(first - now)
		if b.plan.how == "miss" or _clock < b.plan.at or last < now - HOLD_AFTER:
			continue
		var who = b.who.get_ref()
		if not b.flying and not b.sure and who is Node3D and _flat(who.global_position, p.global_position).length() > FAR:
			continue
		out.append(_hold(b.plan, first - now, last - now))
	return out


## A boss's plain blow, read off its wind-up: bosses keep their own timing and book nothing.
func _see_winds(p: PlayerController, tree: SceneTree) -> Array:
	var out: Array = []
	for n in tree.get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e == null or e.boss_rank == "" or e.is_dead() or e._state != Enemy.State.WINDUP or e.target != p:
			continue
		if _flat(e.global_position, p.global_position).length() > FAR + e.hit_radius():
			continue
		var id := e.get_instance_id()
		var span: Array = e._blow_span(e._timer)
		if not _winds.has(id) or _winds[id].last < _clock - 0.1:
			tally.blows += 1
			_winds[id] = {"plan": _plan_blow(span[0])}
		_winds[id]["first"] = _clock + span[0]
		_winds[id]["last"] = _clock + span[1]
	for id in _winds.keys():
		var w: Dictionary = _winds[id]
		if w.last < _clock - STILL_HOT:
			_winds.erase(id)
		elif w.plan.how != "miss" and _clock >= w.plan.at and w.last > _clock - HOLD_AFTER:
			out.append(_hold(w.plan, w.first - _clock, w.last - _clock))
	return out


func _see_shots(p: PlayerController) -> Array:
	var out: Array = []
	_shots = _shots.filter(func(s): return is_instance_valid(s) and not s.is_queued_for_deletion())
	var booked: Array = GroupTactics._booked.get(p.get_instance_id(), [])
	for s: Projectile in _shots:
		if s.target_group != &"players" or s.lob or s.speed <= 0.0 or not s.is_inside_tree():
			continue
		var rel := _flat(s.global_position, p.global_position)
		var along := rel.dot(s.direction)
		if along <= 0.0 or (rel - s.direction * along).length() > s.size + p.hit_radius() + 0.15:
			continue
		var lands := along / s.speed
		if booked.any(func(b): return b.flying):
			continue   # the one who fired it booked it
		var id := s.get_instance_id()
		if not _shot_plans.has(id):
			tally.shots += 1
			_shot_plans[id] = _plan_blow(lands)
		var plan: Dictionary = _shot_plans[id]
		if plan.how != "miss" and _clock >= plan.at:
			out.append(_hold(plan, lands, lands))
	return out


func _plan_blow(lands: float) -> Dictionary:
	leads.append(snappedf(lands, 0.01))
	var how := "guard"
	if dice.randf() < float(skill.miss):
		how = "miss"
		tally.missed += 1
	elif dice.randf() < float(skill.parry):
		how = "parry"
	var late := _late()
	if how != "miss" and late > lands:
		tally.late += 1
	elif how != "miss":
		tally[how + "_try"] += 1
	return {"at": _clock + late, "how": how, "err": dice.randfn(0.0, float(skill.err)), "greedy": dice.randf() < float(skill.greed)}


## When the guard goes up and comes down for a blow landing `first`..`last` s from now: [press, until, lands, greedy, parry?].
func _hold(plan: Dictionary, first: float, last: float) -> Array:
	var press := first - GUARD_EARLY + float(plan.err)
	if plan.how == "parry":
		press = first - Tuning.PARRY_WINDOW * 0.5 + float(plan.err)   # the middle of the window, give or take
	return [press, last + HOLD_AFTER, first, plan.get("greedy", false), plan.how == "parry"]


# --- Answering ---------------------------------------------------------------------------------------

func _wants_guard(holds: Array) -> bool:
	for h in holds:
		if h[4] and h[0] > 0.0 and h[0] < 0.06 and _guarding:   # a parry needs a fresh press
			return false
	return holds.any(func(h): return h[0] <= 0.0 and h[1] > 0.0)


## Is something it means to answer about to land, so it starts no new swing? A greedy one is swung through.
func _threat_within(holds: Array, secs: float) -> bool:
	return holds.any(func(h): return not h[3] and h[2] > 0.0 and h[0] < secs)


## The way out of the marks it stands in and means to leave (ZERO: none). One it stays for, or can't get out of, becomes a parry.
func _way_out(p: PlayerController, marks: Array, holds: Array) -> Vector3:
	var at := p.global_position
	var margin := p.telegraph_margin()
	var leave := false
	var left := INF
	for m in marks:
		var plan: Dictionary = m[0]
		if plan.how == "miss" or not AttackTelegraph.inside(plan.g, at, margin + (CLEAR * 0.5 if plan["in"] else 0.05)):
			continue
		if plan.how == "parry":
			holds.append(_hold(plan, m[1], m[1]))
			continue
		if not plan["in"]:
			plan["in"] = true
			tally.step += 1
			_way_until = -1.0   # something new to get out of
		leave = true
		left = minf(left, m[1])
	if not leave:
		_way_until = -1.0
		return Vector3.ZERO
	if _clock >= _way_until:
		_way_until = _clock + LOOK_AGAIN
		_choose_way(p, marks, at, margin + CLEAR)
	if _way_far - CLEAR > left * p.move_speed() * p.move_mult():   # it won't make it: a parry is what is left
		for m in marks:
			if m[0].how == "step" and m[0].parryable and AttackTelegraph.inside(m[0].g, at, margin):
				holds.append(_hold({"how": "parry", "err": m[0].err}, m[1], m[1]))
	return _way


## The heading with the nearest clear spot, walls minded (or, walled in, the nearest whatever is in the way).
func _choose_way(p: PlayerController, marks: Array, at: Vector3, margin: float) -> void:
	var hot_ones := marks.filter(func(m): return m[0].how == "step")
	var ways: Array = []
	for i in HEADINGS:
		var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / HEADINGS)
		ways.append([_out_after(hot_ones, at, dir, margin), dir])
	ways.sort_custom(func(a, b): return a[0] < b[0])
	_way = ways[0][1]
	_way_far = ways[0][0]
	for w in ways:
		if not p.test_move(p.global_transform, w[1] * minf(w[0], 6.0)):
			_way = w[1]
			_way_far = w[0]
			return


## How far along `dir` it is clear of all these marks (12 m: not within reach).
func _out_after(marks: Array, at: Vector3, dir: Vector3, margin: float) -> float:
	var far := 0.0
	while far < 12.0:
		far += 0.4
		var spot := at + dir * far
		if not marks.any(func(m): return AttackTelegraph.inside(m[0].g, spot, margin)):
			return far
	return 12.0


## Doesn't walk into a red mark or a live hazard it has seen, and walks off a hazard it stands on.
func _mind_the_floor(p: PlayerController, tree: SceneTree, marks: Array, delta: float) -> void:
	var at := p.global_position
	var ahead := at + stick.normalized() * 1.0
	var margin := p.telegraph_margin() + 0.1
	var wait := stick != Vector3.ZERO and marks.any(func(m): return m[0].how == "step" and m[1] < 1.5 and AttackTelegraph.inside(m[0].g, ahead, margin))
	for h in tree.get_nodes_in_group("hazards"):
		if not h is FloorHazard or _flat(h.global_position, at).length() > 8.0:
			continue
		var id: int = h.get_instance_id()
		if not hot(h):
			_hazards.erase(id)
			continue
		if not _hazards.has(id):
			_hazards[id] = _clock + _late() if dice.randf() > float(skill.slip) else INF
		if _clock < _hazards[id]:
			continue
		if h.covers(at):
			var off := _flat(h.global_position, at)
			var go := off.normalized() if off.length() > 0.1 else Vector3.RIGHT
			if stick != Vector3.ZERO and stick.normalized().dot(go) > -0.2:
				go = stick.normalized()   # on its way anyway: through
			if not p.test_move(p.global_transform, go * 0.6):
				stick = go
			return
		if stick != Vector3.ZERO and h.covers(ahead):
			wait = true
	if wait and _waited < HAZARD_PATIENCE:
		_waited += delta
		tally.waited += delta
		stick = Vector3.ZERO
	elif not wait:
		_waited = maxf(_waited - delta, 0.0)


## Jumps the low beam about to reach it, each pass noticed late, misjudged now and then, and pressed a little off. True: it is jumping.
func _mind_the_beams(p: PlayerController, tree: SceneTree, free_feet: bool) -> bool:
	var at := p.global_position
	var seen := {}
	for h in tree.get_nodes_in_group("hazards"):
		if h is LaserHazard and h.active and h.is_sweep():
			seen[h] = _reaches(h, at)
		elif h is MoonHazard and h.kind == MoonHazard.Kind.TIDE and h.active and h.wave_radius() >= 0.0:   # the Lunarch's sea: a low ring running out
			var gap: float = _flat(h.global_position, at).length() - h.wave_radius()
			var pad := MoonHazard.TIDE_WIDTH * 0.5 + LaserHazard.BODY_R
			seen[h] = maxf(gap - pad, 0.0) / MoonHazard.TIDE_SPEED if gap > -pad and _flat(h.global_position, at).length() < MoonHazard.TIDE_REACH + pad else INF
	for e in tree.get_nodes_in_group("enemies"):
		if e is SpecimenZero and e.stage in [SpecimenZero.Stage.FLARE, SpecimenZero.Stage.SWEEP]:
			seen[e] = _zero_reaches(e, at)
			if not e.is_array_broken and free_feet and (not e.low_turn or e.stage == SpecimenZero.Stage.FLARE):
				_to_the_ring(p, e)
		if e is GloamMatriarch:
			for w in e._waves:
				if w.node != null and not w.hit.has(p.get_instance_id()):
					seen["wave%d" % w.node.get_instance_id()] = _wave_reaches(w, at)
		for m in e.get("hands") if e.get("hands") is Array else []:   # the Zenith Sovereign's: a low bar that turns round her
			for s in m.shots:
				if s.shape == "turn" and s.low and s.state in [1, 2]:
					seen[m] = _turn_reaches(m, s, at)
	for e in tree.get_nodes_in_group("enemies"):
		var hm: HardMove = e.hard if e is Enemy else null
		if hm == null or not hm.running() or hm.move.shape != HardStrike.Shape.RINGS:
			continue
		for i in hm.move.list.size():
			var s: Dictionary = hm.move.list[i]
			if not s.state in [1, 2] or s.hit.has(p.get_instance_id()):
				continue
			var wait := maxf(i * Tuning.HARD_RINGS_STEP + hm.move.tell_time - hm.move._clock, 0.0) if s.state == 1 else 0.0   # the drawn warning, then the wave
			var far: float = _flat(hm.move.centre, at).length()
			var pad := Tuning.RK_TIDE_WIDTH * 0.5 + p.telegraph_margin()
			if far > hm.move.reach + pad or far < float(s.r) - pad:
				continue
			var secs := wait + maxf(far - pad - float(s.r), 0.0) / Tuning.RK_TIDE_SPEED
			seen["ring%d_%d" % [hm.move.get_instance_id(), i]] = maxf(secs - WAVE_EARLY, 0.0) if secs <= BEAM_LOOK else INF
	for k in _beams.keys():
		if not seen.has(k) or seen[k] == INF:
			_beams.erase(k)   # past, or gone: the next pass is a new one
	for h in seen:
		if seen[h] == INF:
			continue
		if not _beams.has(h):
			tally.beams += 1
			_beams[h] = {"at": _clock + _late(), "miss": dice.randf() < float(skill.slip), "err": dice.randfn(0.0, float(skill.err)), "done": false}
		var plan: Dictionary = _beams[h]
		if plan.miss or plan.done or _clock < plan.at or seen[h] > JUMP_LEAD + plan.err or not p.is_on_floor():
			continue
		plan.done = true
		tally.hops += 1
		_jump_until = _clock + JUMP_HOLD
	return _clock < _jump_until


static func _is_lance(t: AttackTelegraph, tree: SceneTree) -> bool:
	return t.shape == AttackTelegraph.Shape.CIRCLE and is_equal_approx(t.radius, Tuning.ZS_LANCE_RADIUS) \
		and tree.get_nodes_in_group("enemies").any(func(e): return e is ZenithSovereign and e.moves.running.any(func(m): return m.id == "zenith_lance"))


static func _is_ring_mark(t: AttackTelegraph, tree: SceneTree) -> bool:
	for e in tree.get_nodes_in_group("enemies"):
		if e is Enemy and e.hard != null and e.hard.running() and e.hard.move.shape == HardStrike.Shape.RINGS \
				and _flat(e.hard.move.centre, t.global_position).length() < 0.3 and t.outline().get("r", 0.0) >= e.hard.move.reach - 0.1:
			return true
	return false


## Seconds until a sweeping laser reaches `at` (INF: not within BEAM_LOOK).
static func _reaches(h: LaserHazard, at: Vector3) -> float:
	var feet := Vector3(at.x, 0.0, at.z)
	var t := 0.0
	while t <= BEAM_LOOK:
		var pose := h.pose_at(h._t + t)
		if pose.live and pose.beams.any(func(b): return h.beam_hits(b, feet)):
			return t
		t += BEAM_STEP
	return INF


## The same for a mudwave, from the moment it heaps up.
static func _wave_reaches(w: Dictionary, at: Vector3) -> float:
	var far: float = _flat(w.c, at).length()
	var pad := GloamMatriarch.WAVE_WIDTH * 0.5 + LaserHazard.BODY_R
	if far > float(w.reach) + pad or far < float(w.r) - pad:
		return INF
	var secs := maxf(-float(w.t), 0.0) + maxf(far - pad - float(w.r), 0.0) / GloamMatriarch.WAVE_SPEED
	return maxf(secs - WAVE_EARLY, 0.0) if secs <= BEAM_LOOK else INF


static func _matriarch(tree: SceneTree) -> GloamMatriarch:
	for e in tree.get_nodes_in_group("enemies"):
		if e is GloamMatriarch and not e.is_dead():
			return e
	return null


static func _wet(q: Vector3, boss: GloamMatriarch) -> bool:
	q.y = 0.0
	return boss != null and (is_instance_valid(boss.gloom) and boss.gloom.covers(q) or boss.in_tide(q))


## The Matriarch's gloom and rot tide: round them on its way, and out of them unless she lies open in front of it.
func _mind_the_gloom(p: PlayerController, tree: SceneTree) -> void:
	var at := p.global_position
	var boss := _matriarch(tree)
	if boss == null or boss.stage == GloamMatriarch.Stage.FLOOD or not p.is_on_floor():
		return
	var wet := _wet.bind(boss)
	var inside: bool = wet.call(at)
	if inside and boss.is_open() and swing:
		return   # worth a breath of it
	var want := stick.normalized()
	if want == Vector3.ZERO:
		if not inside:
			return
		want = _flat(at, boss.center).normalized()
	elif not inside and not wet.call(at + want * 1.0):
		return
	for reach in ([0.8, 1.6, 2.6, 4.0, 6.0, 8.5] if inside else [1.0]):
		for turn in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.2, -2.2, PI]:
			var way := want.rotated(Vector3.UP, turn)
			if not wet.call(at + way * reach) and not p.test_move(p.global_transform, way * 0.6):
				stick = way
				return


# --- Slow shots (step 711) --------------------------------------------------------------------------------

## The shots it has noticed, as [flat place from the player, flat velocity, s until it flies, s it flies, clearance, plan].
func _see_volleys(p: PlayerController, tree: SceneTree) -> Array:
	var out: Array = []
	var live := {}
	for g in tree.get_nodes_in_group(&"gloam_shots"):
		for s in g.seen():
			if not live.has(s.volley):
				live[s.volley] = true
				if not _volleys.has(s.volley):
					tally.volleys += 1
					_volleys[s.volley] = {"at": _clock + _late(), "miss": dice.randf() < float(skill.slip), "spare": dice.randfn(SHOT_SPARE, SHOT_ERR),
						"err": dice.randfn(0.0, float(skill.err)), "how": "parry" if dice.randf() < float(skill.parry) else "guard", "greedy": false}
			var plan: Dictionary = _volleys[s.volley]
			if plan.miss or _clock < plan.at:
				continue
			var at: Vector2 = s.at - Vector2(p.global_position.x, p.global_position.z)
			if at.length() < 13.0:
				out.append([at, s.vel, s.wait, s.left, float(g.reach_to(p)) + plan.spare, plan])
	for v in _volleys.keys():
		if not live.has(v) and _clock - _volleys[v].at > 3.0:
			_volleys.erase(v)
	return out


## Seconds until a body walking at `vel` meets one of them (INF: not within SHOT_LOOK), and whose it is.
static func _meets(shots: Array, vel: Vector2) -> Array:
	var best := INF
	var whose = null
	for s in shots:
		var from: float = s[2]
		var upto := minf(SHOT_LOOK, from + s[3])
		if from >= upto:
			continue
		var w: Vector2 = s[1] - vel
		var o: Vector2 = s[0] - s[1] * from   # where it would have been now, had it flown all along
		var a := w.length_squared()
		var b := o.dot(w)
		var c: float = o.length_squared() - s[4] * s[4]
		var d := b * b - a * c
		if a < 0.0001 or d <= 0.0:
			continue
		var root := sqrt(d)
		var t := maxf((-b - root) / a, from)
		if t <= (-b + root) / a and t <= upto and t < best:
			best = t
			whose = s[5]
	return [best, whose]


## Keeps going as it meant to while that is clear; else the nearest heading to it that is; else it stays and guards. Sets `_weaving`.
func _through_the_shots(p: PlayerController, tree: SceneTree, marks: Array, holds: Array, out: Vector3) -> Vector3:
	_weaving = false
	var shots := _see_volleys(p, tree)
	if shots.is_empty():
		_weave_until = -1.0
		return Vector3.ZERO
	var pace := p.move_speed() * maxf(p.move_mult(), 0.3)
	var want := out if out != Vector3.ZERO else stick
	var as_is := _meets(shots, Vector2(want.x, want.z) * pace)
	if as_is[0] == INF:
		if _clock >= _weave_until:
			return Vector3.ZERO
	elif out == Vector3.ZERO and not _on_a_pad(tree) and _clock >= _weave_until:
		_weave_until = _clock + LOOK_AGAIN
		var best := -INF
		var at := p.global_position
		var boss := _matriarch(tree)
		var steps := marks.filter(func(m): return m[0].how == "step")
		for i in SHOT_WAYS + 1:
			var way := Vector3.ZERO if i == SHOT_WAYS else Vector3.FORWARD.rotated(Vector3.UP, TAU * i / SHOT_WAYS)
			var t: float = _meets(shots, Vector2(way.x, way.z) * pace)[0]
			var score := minf(t, SHOT_LOOK) * 10.0 + (want.normalized().dot(way) if want != Vector3.ZERO else -way.length() * 0.5)
			if steps.any(func(m): return AttackTelegraph.inside(m[0].g, at + way * pace * minf(m[1], 0.6), p.telegraph_margin() + 0.1)):
				score -= 8.0
			if _wet(at + way * 1.4, boss):   # not out of a shot into the gloom, if there is another way
				score -= 4.0
			if way != Vector3.ZERO and p.test_move(p.global_transform, way * 1.2):
				score -= 9.0
			if score > best:
				best = score
				_weave = way
		tally.weaved += 1
	if out == Vector3.ZERO and _clock < _weave_until:
		_weaving = true
		want = _weave
	var hit := _meets(shots, Vector2(want.x, want.z) * pace)
	if hit[0] < GUARD_EARLY + 0.1:
		holds.append(_hold(hit[1], hit[0], hit[0]))
	return want


## On her lily pads nobody walks: a shot is held or parried there.
static func _on_a_pad(tree: SceneTree) -> bool:
	return tree.get_nodes_in_group("enemies").any(func(e): return e is GloamMatriarch and (e.stage == GloamMatriarch.Stage.FLOOD or e._flood_next))


## The same for a PatternMove's turning bar.
static func _turn_reaches(m: PatternMove, s: Dictionary, at: Vector3) -> float:
	var was: float = m._clock - s.at - s.tell
	var t := 0.0
	while t <= BEAM_LOOK:
		var on := was + t
		if on >= 0.0 and on <= s.live and AttackTelegraph.point_in_line(at, s.pos, (s.dir as Vector3).rotated(Vector3.UP, s.rate * on), s.len, s.w, LaserHazard.BODY_R):
			return t
		t += BEAM_STEP
	return INF


## The Custodian's curtain is too tall to jump: into its blue lane, once it is seen coming. (By group and name: older games have no WashDown.)
func _mind_the_curtain(p: PlayerController, tree: SceneTree) -> void:
	for w in tree.get_nodes_in_group(&"wash_down"):
		if w.boom == 0:
			_curtain = -1
			continue
		if _curtain != w.passes:
			_curtain = w.passes
			_curtain_at = _clock + _late() if dice.randf() > float(skill.slip) else INF
		var here: Vector3 = p.global_position - w.global_position
		var ahead: float = (here.x - (w.x if w.boom == 2 else w._from)) * w.way
		var off: float = w.gap - here.z
		if _clock < _curtain_at or ahead < -1.0 or ahead > CURTAIN_LOOK * Tuning.CU_BOOM_SPEED or absf(off) < Tuning.CU_BOOM_GAP * 0.5 - 0.8:
			continue
		stick = Vector3(0, 0, signf(off))
		swing = false


## The same for Specimen Zero's low turn (its tall one can't be jumped).
static func _zero_reaches(e: SpecimenZero, at: Vector3) -> float:
	if e.stage != SpecimenZero.Stage.SWEEP or not (e.low_turn or e.is_array_broken):
		return INF
	var rel := _flat(e.global_position, at)
	var limit := deg_to_rad(SpecimenZero.ARC_HALF * 2.0) if e.is_array_broken else TAU
	var rate := limit / (SpecimenZero.ARC_TIME if e.is_array_broken else SpecimenZero.SWEEP_TURN)
	var a := atan2(rel.z, rel.x)
	if rel.length() > e.reach(a) + SpecimenZero.BEAM_FROM:
		return INF
	var pad := (SpecimenZero.BEAM_W + LaserHazard.BODY_R) / maxf(rel.length(), 0.5)
	var gone := fposmod((a - e.beam_angle) * e._spin + pad, TAU)
	if gone <= pad * 2.0:
		return 0.0
	gone -= pad * 2.0
	return gone / rate if gone <= limit - e._turned and gone / rate <= BEAM_LOOK else INF


## Into the blue ring, where the tall turn has its gap.
func _to_the_ring(p: PlayerController, e: SpecimenZero) -> void:
	var out := _flat(e.global_position, p.global_position)
	var off := e.gap_from + SpecimenZero.GAP_WIDTH * 0.5 - out.length()
	if absf(off) < 0.7 or out.length() < 0.1:
		stick = Vector3.ZERO
	else:
		stick = out.normalized() * signf(off)


## Is this hazard hurting, or warning that it is about to?
static func hot(h: FloorHazard) -> bool:
	if not h.active:
		return false
	match h.kind:
		FloorHazard.Kind.SHOCK:
			return h.phase() != FloorHazard.Phase.OFF
		FloorHazard.Kind.GEYSER, FloorHazard.Kind.COOLANT:
			return h._clock() >= h.geyser_period() - FloorHazard.GEYSER_WARN
		FloorHazard.Kind.POISON, FloorHazard.Kind.ROOTS:
			return h.trap in [FloorHazard.Trap.HISSING, FloorHazard.Trap.CLOUD]
	return false


# --- Pressing ----------------------------------------------------------------------------------------

func _swing_length(p: PlayerController) -> float:
	return p.weapon.swing_time / maxf(p.attack_speed(), 0.1)


func _attack(p: PlayerController) -> void:
	if _charging:
		if p._hold >= p.charge_needed() + 0.03 or not charge:
			_button(p, "attack", false)
			_charging = false
			tally.swings += 1
		return
	if _down.get("attack", false):
		_button(p, "attack", false)   # a tap
		return
	if not swing or p._swing_cd > 0.0 or p._cast_lock > 0.0 or p.is_jolted():
		_ready_since = -1.0
		return
	if _ready_since < 0.0:
		_ready_since = _clock
		_next_swing = _clock + dice.randf() * float(skill.gap)
	if _clock < _next_swing:
		return
	if face_at != Vector3.INF:
		var to := _flat(p.global_position, face_at)
		if to.length() > 0.05:
			p.rotation.y = atan2(-to.x, -to.z)
	_button(p, "attack", true)
	_ready_since = -1.0
	if charge:
		_charging = true
	else:
		tally.swings += 1


func _let_go_attack(p: PlayerController) -> void:
	_charging = false
	_ready_since = -1.0
	_button(p, "attack", false)


func _cast(p: PlayerController, busy: bool) -> void:
	for i in PlayerInput.SPELL_ACTIONS.size():
		var act: String = PlayerInput.SPELL_ACTIONS[i]
		var press: bool = i == spell and not busy and not _down.get(act, false) and p._cast_lock <= 0.0
		_button(p, act, press)
		if press:
			tally.casts += 1


func _button(p: PlayerController, what: String, on: bool) -> void:
	if what == "block":
		_guarding = on
	if _down.get(what, false) == on:
		return
	_down[what] = on
	if on:
		Input.action_press(PlayerInput.action(p.player_id, what))
	else:
		Input.action_release(PlayerInput.action(p.player_id, what))


## Leans the stick so the player walks toward `dir` in the world, whichever way the camera looks. ZERO lets go.
func _lean(p: PlayerController, dir: Vector3) -> void:
	var v := dir.limit_length(1.0)
	if p.camera_rig:
		v = v.rotated(Vector3.UP, -p.camera_rig.rotation.y)
	for a in [["left", -v.x], ["right", v.x], ["up", -v.z], ["down", v.z]]:
		if a[1] > 0.02:
			Input.action_press(PlayerInput.action(p.player_id, a[0]), a[1])
		else:
			Input.action_release(PlayerInput.action(p.player_id, a[0]))


static func _flat(a: Vector3, b: Vector3) -> Vector3:
	return Vector3(b.x - a.x, 0, b.z - a.z)
