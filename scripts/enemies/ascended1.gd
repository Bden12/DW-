class_name Ascended1
extends RefCounted
## Step 311 (PLAN-region4 R4-06, GDD 08): the new mechanics of Ascended batch 1, kept out of enemy.gd.
##   Cloudmaw         `breach`: a shadow (red circle) fills for the tell where you stand; near an isle edge it is
##                    the bigger edge breach. It hurts whoever stays in it and NEVER shoves: no move here pushes
##                    or drags a player off an isle.
##   Starshell Sentinel  a shell that reflects shots (`shell_guards`, `reflect`); the Starhook's pull tears it
##                    off (`tear_shell`): it is Exposed and open for `shell_off` s, then the shell regrows.
##   Skyrake          `cross_partner`: on Hard and up a second Skyrake dives down a line that crosses yours.
## Enemy owns the state (`_shell_t`, counters) and calls these from `_surface`, `_rake`, `claw_guards`, `_physics_process`.

const SHELL_GLINT := Color(0.8, 0.9, 1.0)


# --- Cloudmaw ------------------------------------------------------------------------------------------

## The nearest isle edge to `spot` within `probe` m, as {dist, dir}; empty if the ground under `spot` is missing
## or no edge is that near. 12 directions, 0.5 m steps (a ray down at each).
static func nearest_edge(e: Enemy, spot: Vector3, probe: float) -> Dictionary:
	if not RoyalGuards.has_ground(e, spot):
		return {}
	var best := {}
	for i in 12:
		var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 12.0)
		var d := 0.5
		while d <= probe:
			if not RoyalGuards.has_ground(e, spot + dir * d):
				if best.is_empty() or d < float(best.dist):
					best = {"dist": d, "dir": dir}
				break
			d += 0.5
	return best


## Where and how big the breach is: under you inland (`breach_radius`), or pulled toward the nearest edge and
## bigger (`breach_edge_radius`) when you stand within `breach_probe` m of one. Returns {spot, radius, edge}.
static func breach_plan(e: Enemy, at: Vector3) -> Dictionary:
	var r := float(e.profile.breach_radius) * e.scale.x
	var edge := nearest_edge(e, at, float(e.profile.breach_probe))
	if edge.is_empty():
		return {"spot": at, "radius": r, "edge": false}
	var spot: Vector3 = at + edge.dir * maxf(float(edge.dist) - 1.0, 0.0)
	return {"spot": spot, "radius": float(e.profile.breach_edge_radius) * e.scale.x, "edge": true}


## The Cloudmaw's special: a shadow fills under the plan's spot for the tell while the ripple runs in, then it
## breaches (damage, no shove) and climbs out for `burst_punish` s.
static func breach(e: Enemy, tell: float) -> void:
	var at := e._circle_spot(tell)
	at.y = e.global_position.y
	var plan := breach_plan(e, at)
	var spot: Vector3 = plan.spot
	tell = e._book_tell(tell, spot)
	if tell < 0.0:
		return
	var r: float = plan.radius
	AttackTelegraph.circle(e.get_parent(), spot, r, tell)
	Sfx.play("cloud_shadow", spot, -2.0, 1.0)
	if plan.edge:
		e.popup_text("Edge!", Color(1.0, 0.6, 0.4))
	e._queued = func(): _breach_up(e, spot, r)
	var to := spot - e.global_position
	to.y = 0.0
	var run := tell * 0.75
	if to.length() > 0.2:
		e._begin_travel(to.normalized(), to.length(), to.length() / run, "", 0.0, Callable(), Enemy.State.SPECIAL, tell - run)
	else:
		e._timer = tell


static func _breach_up(e: Enemy, spot: Vector3, r: float) -> void:
	if not e.is_inside_tree() or e.is_dead():
		return
	e.breaches += 1
	Sfx.play("cloud_breach", e.global_position)
	ImpactFx.burst(e.get_parent(), e.global_position + Vector3(0, 0.2, 0), Vector3.UP, Color(0.85, 0.92, 1.0), 10)
	e.get_tree().call_group("camera_rig", "add_trauma", 0.25)
	for pc in e._players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, spot, r, p.telegraph_margin())):
		e._deal(pc, DamageCalc.unblockable(e.stats.strength * e.dmg_mult * float(e.profile.breach_mult), pc.stats.spirit,
			pc.stats.get_res(e._elem(Enums.Element.GROUND))), false)
	e.emerge("burrow", float(e.profile.burst_punish) * e._recover_mult())


# --- Starshell Sentinel --------------------------------------------------------------------------------

## Whether the shell catches a blow: a shot (SHOT or BLAST weapon) from any side while it is on. Melee is the
## claw's business (`claw_guards`); spells are never caught.
static func shell_guards(e: Enemy, shot: bool) -> bool:
	return shot and e.profile.has("shell_off") and e._shell_t <= 0.0 and not e.is_dead() \
		and e._state != Enemy.State.DAZED and e._state != Enemy.State.EMERGE


## A shot the shell caught is thrown back: a small unblockable hit on the shooter (reflect_mult of a blow), at
## most once per reflect_gap s so a stream of shots stays readable. Returns whether it reflected.
static func reflect(e: Enemy, shooter: Combatant) -> bool:
	var now := e._now()
	if now < e.reflect_until or shooter == null or not e.is_inside_tree():
		return false
	e.reflect_until = now + float(e.profile.reflect_gap)
	e.reflects += 1
	e.popup_text("Reflected!", SHELL_GLINT)
	Sfx.play("shell_reflect", e.global_position + Vector3(0, 1.0, 0), -2.0, 1.0)
	ImpactFx.burst(e.get_parent(), e.global_position + Vector3(0, 1.0, 0), Vector3.UP, SHELL_GLINT, 6)
	e._deal(shooter, DamageCalc.unblockable(e.stats.strength * e.dmg_mult * float(e.profile.reflect_mult),
		shooter.stats.spirit, shooter.stats.get_res(e._elem(Enums.Element.NEUTRAL))), false)
	return true


## Whether the Starhook's pull can tear this one's shell now (the shell is on, it is alive and awake).
static func can_tear(e: Enemy) -> bool:
	return e.profile.has("shell_off") and e._shell_t <= 0.0 and not e.is_dead() and e._state != Enemy.State.DAZED


## The pull lands: the shell comes off (a plate flies to `puller`), it is Exposed and open for `shell_off` s,
## then the shell regrows. The Sentinel does not move and neither does the puller.
static func tear_shell(e: Enemy, puller: Node3D) -> bool:
	if not can_tear(e):
		return false
	var t := float(e.profile.shell_off)
	e._shell_t = t
	e._open_t = maxf(e._open_t, t)   # the claw guard is down too: its whole front is open
	e.shell_tears += 1
	e.apply_status(Enums.Status.EXPOSED, 0.0, false, t)
	e.popup_text("Shell off!", Color(0.7, 0.95, 1.0))
	e.animate("bc_ready_off", 0.6)
	Sfx.play("shell_tear", e.global_position + Vector3(0, 1.0, 0), -2.0, 1.0)
	ImpactFx.burst(e.get_parent(), e.global_position + Vector3(0, 1.2, 0), Vector3.UP, SHELL_GLINT, 9)
	if e.model != null:
		ShellPlate.bare(e.model, true)      # step 558: it is really off
	ShellPlate.fly(e.get_parent(), e.global_position + Vector3(0, 1.1, 0), puller, t)
	return true


## Every frame: the shell regrows when its time is up.
static func tick(e: Enemy, delta: float) -> void:
	if e._shell_t > 0.0:
		e._shell_t -= delta
		if e._shell_t <= 0.0:
			if e.model != null:
				ShellPlate.bare(e.model, false)
			e.popup_text("Shell back", Color(0.8, 0.9, 1.0))
			Sfx.play("shell_regrow", e.global_position + Vector3(0, 1.0, 0), -8.0, 1.0)


# --- Skyrake -------------------------------------------------------------------------------------------

## On Hard and up, a second Skyrake of the flock dives at the same moment down a line that crosses yours
## (its own position makes the line: it needs a bearing of at least `cross_angle` degrees from the leader's).
## Returns the partner, or null. Both lines are drawn red for the same tell.
static func cross_partner(e: Enemy, tell: float) -> Enemy:
	var p := cross_mate(e)
	if p != null:
		start_cross(e, p, tell)
	return p


static func start_cross(e: Enemy, p: Enemy, tell: float) -> void:
	p._state = Enemy.State.SPECIAL
	p._special_cd = e.rng.randf_range(e.profile.special_cd[0], e.profile.special_cd[1])
	p._rake(tell)
	e.crosses += 1


## Who would cross it (Enemy._book_rake times the two to reach you together, step 562), or null.
static func cross_mate(e: Enemy) -> Enemy:
	if e.mode < Enums.Mode.HARD or not e.profile.get("cross", false) or e.target == null:
		return null
	var c: Vector3 = e.target.global_position
	var lead := e.global_position - c
	lead.y = 0.0
	for m in e.flock_mates():
		var p := m as Enemy
		if p == null or p.raking or p._state != Enemy.State.MOVE or p.target == null:
			continue
		var rel := p.global_position - c
		rel.y = 0.0
		if rel.length() < 2.0 or lead.length() < 0.1:
			continue
		if rad_to_deg(lead.angle_to(rel)) < float(e.profile.cross_angle):
			continue
		return p
	return null
