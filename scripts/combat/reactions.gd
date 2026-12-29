class_name Reactions
extends RefCounted
## Step 150 (Builds B2, GDD 22): status reactions, "aura + consume". The first status on an enemy
## is its aura; landing the matching second status consumes both and fires the reaction. Order does
## not matter. Player-side only: PlayerController.inflict is the one way in, so enemy fields and
## hazards never react. Statuses a reaction itself creates never react again (no chains).
## Bosses and mini-bosses take the damage (which fills their break gauge, GDD 18) but never the
## control part (stagger, Numb). After a reaction an enemy can't react again for REACTION_CD.

const S := Enums.Status
## id -> [name, status A, status B]. Checked in this order; Numb does not count as Chill.
const PAIRS := [
	[&"shatter", "Shatter", S.CHILL, S.BURN],
	[&"conduct", "Conduct", S.SHOCK, S.CHILL],
	[&"blight", "Blight Flare", S.POISON, S.BURN],
	[&"sunder", "Sunder", S.WEAKEN, S.EXPOSED],
	[&"arc_bleed", "Arc Bleed", S.SHOCK, S.BLEED],
	[&"overload", "Overload", S.SHOCK, S.BURN],   # step 219 (R3-04): the lab's answer; wrecks robots' plates
]
## Step 234: what each reaction leaves behind, for the Compendium and tests (every reaction leaves one;
## Shatter, Sunder and Overload read theirs from Tuning.REACTIONS "leaves").
const LEAVES := {&"shatter": [S.EXPOSED], &"conduct": [S.NUMB], &"blight": [S.BURN, S.POISON],
	&"sunder": [S.SUNDERED], &"arc_bleed": [S.BLEED], &"overload": [S.WEAKEN]}
## Each reaction's synthesised sound (SfxSynth) and colour (also drawn as a shape, never colour alone).
const SOUND := {&"shatter": "react_shatter", &"conduct": "react_conduct", &"blight": "react_blight",
	&"sunder": "react_sunder", &"arc_bleed": "react_arc_bleed",
	&"overload": "react_overload"}
const COLOR := {&"shatter": Color(0.75, 0.95, 1.0), &"conduct": Color(1.0, 0.95, 0.45),
	&"blight": Color(0.65, 0.9, 0.3), &"sunder": Color(1.0, 0.7, 0.3), &"arc_bleed": Color(0.95, 0.55, 0.85),
	&"overload": Color(1.0, 0.8, 0.35)}   # rose, not red: red means danger

## Tests set this to step time by hand; -1 reads the real clock.
static var clock_override := -1.0
## Readout for tools/balance_run.gd: {area: {"reaction id" or "status:NAME": count}}. Only counted while
## tally_area is set (the balance bot sets it each frame), so the game itself does nothing extra.
static var tally := {}
static var tally_area := ""


static func count(what: String) -> void:
	if tally_area == "":
		return
	var t: Dictionary = tally.get_or_add(tally_area, {})
	t[what] = int(t.get(what, 0)) + 1


static func now() -> float:
	return clock_override if clock_override >= 0.0 else Time.get_ticks_msec() / 1000.0


## Step 507: how far this player's bursts reach, and how long an enemy they made react waits (the Catalyst Board's
## Volatile and Chain Lab). The burst is hurt and drawn at this one radius.
static func burst_radius(player: PlayerController) -> float:
	return Tuning.REACTION_BURST_RADIUS + (player.build.mod(BuildEvents.MOD_BURST_RADIUS) if player.build != null else 0.0)


static func react_cd(player: PlayerController) -> float:
	return Tuning.REACTION_CD * maxf(0.0, 1.0 + (player.build.mod(BuildEvents.MOD_REACT_CD) if player.build != null else 0.0))


static func is_big(c: Combatant) -> bool:
	return c is Enemy and (c as Enemy).boss_rank != ""


static func ready(c: Combatant) -> bool:
	return now() >= float(c.get_meta(&"react_until", 0.0))


## Which reaction would `kind` set off on `target` right now (the id), or &"".
static func pending(target: Combatant, kind: Enums.Status) -> StringName:
	if target == null or target.is_dead() or not ready(target):
		return &""
	if target is OrdealGuardian and not (target as OrdealGuardian).drinks(kind):   # step 572: its shell takes only its own pair
		return &""
	for p in PAIRS:
		var other: int = p[3] if kind == p[2] else (p[2] if kind == p[3] else -1)
		if other >= 0 and target.statuses.has(other as Enums.Status):
			return p[0]
	return &""


# --- Step 561: the pairs in words, for the cards and the popup ------------------------------------------

const PAIR_SHOWN := 3   ## the popup names a reaction's pair the first few times you set it off


## The PlayerProgress.kills counter of one reaction (all of them together: &"reaction").
static func counter(id: StringName) -> StringName:
	return StringName("reacted:" + String(id))


## "Reacts with Chill (Shatter), Poison (Blight Flare)", or "" for a status that reacts with nothing.
static func reacts_text(kind: int) -> String:
	var out: Array[String] = []
	for p in PAIRS:
		if kind == p[2] or kind == p[3]:
			out.append("%s (%s)" % [Enums.STATUS_NAMES[p[3] if kind == p[2] else p[2]], p[1]])
	return "" if out.is_empty() else "Reacts with %s" % ", ".join(out)


## "Poison, 6% per hit" ("per critical hit"); a sure one is the name alone.
static func applies_text(kind: int, chance: float, on_crit := false) -> String:
	var per := "critical hit" if on_crit else "hit"
	return Enums.STATUS_NAMES[kind] if chance <= 0.0 or chance >= 1.0 else "%s, %d%% per %s" % [Enums.STATUS_NAMES[kind], roundi(chance * 100), per]


## "Poison + Burn"
static func pair_text(id: StringName) -> String:
	for p in PAIRS:
		if p[0] == id:
			return "%s + %s" % [Enums.STATUS_NAMES[p[2]], Enums.STATUS_NAMES[p[3]]]
	return ""


## What pops up over the enemy: the name, and under it the pair while it is still new to you.
static func popup(player: PlayerController, id: StringName) -> String:
	var seen: int = int(player.progress.kills.get(counter(id), 0)) if player.progress != null else PAIR_SHOWN + 1
	return title(id) + ("\n" + pair_text(id) if seen <= PAIR_SHOWN else "")


static func title(id: StringName) -> String:
	for p in PAIRS:
		if p[0] == id:
			return p[1]
	return ""


## If `kind` landing on `target` completes a pair, consumes both and fires the reaction; true if so.
static func try(player: PlayerController, target: Combatant, kind: Enums.Status, hit_damage: float) -> bool:
	var id := pending(target, kind)
	if id == &"":
		return false
	var pair: Array = []
	for p in PAIRS:
		if p[0] == id:
			pair = p
	target.statuses.active.erase(pair[2])
	target.statuses.active.erase(pair[3])
	target.set_meta(&"react_until", now() + react_cd(player))
	if player.progress != null:   # step 561: the first-reaction goal, and how often the popup spells the pair out
		player.progress.add_kill(&"reaction")
		player.progress.add_kill(counter(id))
	player.last_reaction = id
	var base := hit_damage if hit_damage > 0.0 else player.stats.strength * Tuning.REACTION_STR_BASIS
	run(player, target, id, base)
	if target is OrdealGuardian:
		(target as OrdealGuardian).reacted(id)
	return true


## Fires reaction `id` on `target` with damage basis `base` (no checks: tests and `try` call it).
static func run(player: PlayerController, target: Combatant, id: StringName, base: float) -> void:
	var cfg: Dictionary = Tuning.REACTIONS[id]
	count(String(id))
	var by_spell := player.spell_landing   # step 538
	if player.build != null:
		base *= maxf(0.0, 1.0 + player.build.mod(BuildEvents.MOD_REACT_DMG, {"enemy": target, "reaction": id, "by_spell": by_spell}))
	var inside := target.is_inside_tree()
	var at := target.global_position if inside else target.position
	# Steps 565, 569: a combo's moment breaks whoever it kills, and a dead enemy has already handed its model to its corpse.
	var known := {}
	if inside and FxKit.enabled:
		for c in _near(target, maxf(float(cfg.get("radius", 0.0)), burst_radius(player))) + [target]:
			known[c] = ComboFx.remember(c)
	var words := popup(player, id)   # in front of the statuses it leaves, and longer while it still explains itself
	target.popup_text(words, COLOR[id], 1.2, 0.9 if words.contains("\n") else 0.0)
	if inside:
		Sfx.play(SOUND[id], at + Vector3(0, 1.0, 0), -2.0, 1.0, true)
	var hit := _hit(player, target, base * float(cfg.mult))
	var others := _near(target, float(cfg.get("radius", 0.0)))
	var linked: Array = []
	var hurt: Array = [target]   # everything the reaction itself damaged: the burst skips these
	match id:
		&"shatter":
			for o in others:
				_hit(player, o, base * float(cfg.mult) * float(cfg.splash))
				linked.append(o)
				hurt.append(o)
			player.inflict(target, cfg.leaves, 0.0, false, false)   # step 234: the ice cracks it open
		&"conduct":
			for o in others:
				if o.statuses.has(S.CHILL):
					o.statuses.active.erase(S.CHILL)
					o.set_meta(&"react_until", now() + react_cd(player))
					_hit(player, o, base * float(cfg.mult))
					_numb(o, player)
					linked.append(o)
					hurt.append(o)
			_numb(target, player)
		&"blight":
			for o in others + [target]:
				player.inflict(o, S.BURN, base, false, false)
				player.inflict(o, S.POISON, base, false, false)
				if o != target:
					linked.append(o)
		&"sunder":
			if target is Enemy and not is_big(target) and (target as Enemy).can_be_stunned():
				(target as Enemy).stun(float(cfg.stagger), "Staggered!")
			# Step 234: a real status (icon, sweep, Compendium); a boss takes it too (it is not control).
			player.inflict(target, cfg.leaves, 0.0, false, false, float(cfg.secs))
			RobotRules.strip(target)   # step 219: Sunder strips every plate
		&"overload":
			# A 3 m arc blast: the target takes the full hit, the rest a share. Robots caught in it lose a
			# plate and short-circuit for twice as long (a boss: break gauge).
			for o in others:
				_hit(player, o, base * float(cfg.mult) * float(cfg.splash))
				linked.append(o)
				hurt.append(o)
			for o in others + [target]:
				player.inflict(o, cfg.leaves, 0.0, false, false)   # step 234: scorched circuits and flesh
				if RobotRules.is_robot(o):
					RobotRules.break_plates(o, int(cfg.plates))
					RobotRules.short_circuit(o as Enemy, float(cfg.stun_mult))
		&"arc_bleed":
			others.sort_custom(func(a, b): return a.position.distance_to(target.position) < b.position.distance_to(target.position))
			for o in others.slice(0, int(cfg.jumps)):
				player.inflict(o, S.BLEED, base, false, false)
				linked.append(o)
	var burst := _burst(player, target, id, base * float(cfg.mult), hurt)
	if inside:
		ReactionFx.play(target.get_parent(), id, at, linked, target,
			{"burst": burst, "radius": burst_radius(player), "known": known})
		Sfx.play("react_burst_" + String(id), at + Vector3(0, 0.6, 0), -1.0, 1.0, true)
	if player.build != null:   # step 223: Meltdown Cell rides Overload
		player.build.fire(BuildEvents.REACTION, {"enemy": target, "reaction": id, "base": base * float(cfg.mult), "by_spell": by_spell, "result": {}})
	if player.build != null:   # step 285 (R1): tree nodes and chips can hook the burst
		player.build.fire(BuildEvents.REACTION_BURST, {"enemy": target, "reaction": id, "base": base * float(cfg.mult), "hit": burst, "by_spell": by_spell, "result": {}})
	if hit and player.build != null:
		player.build.fire(BuildEvents.KILL, {"enemy": target, "result": {}, "reaction": id})


## Damage from a reaction: no crit, no tech, no status proc; goes through receive so Exposed, wards
## and a boss's break gauge all see it. True if it killed.
static func _hit(player: PlayerController, who: Combatant, dmg: float) -> bool:
	if who.is_dead():
		return false
	who.receive({"damage": maxi(1, roundi(dmg)), "crit": false, "blocked": false, "reaction": true,
		"sfx": "impact_spirit"}, player)
	return who.is_dead()


## Step 285 (R1): the burst. Every enemy within REACTION_BURST_RADIUS (burst_radius) the reaction did not already hit takes
## REACTION_BURST_SHARE of its damage, and the control part where the reaction has one (Sunder staggers,
## Conduct Numbs; a boss takes the damage only). Damage only goes through `receive`: no status is applied
## that could react. Returns the enemies it damaged.
static func _burst(player: PlayerController, target: Combatant, id: StringName, dmg: float, hurt: Array) -> Array:
	var out: Array = []
	for o in _near(target, burst_radius(player)):
		if o in hurt:
			continue
		_hit(player, o, dmg * Tuning.REACTION_BURST_SHARE)
		out.append(o)
		if is_big(o) or o.is_dead():
			continue
		if id == &"sunder" and o is Enemy and (o as Enemy).can_be_stunned():
			(o as Enemy).stun(float(Tuning.REACTIONS[id].stagger), "Staggered!")
		elif id == &"conduct":
			_numb(o, player)
	return out


static func _numb(who: Combatant, player: PlayerController) -> void:
	if not is_big(who):
		player.inflict(who, S.NUMB, 0.0, false, false, float(Tuning.REACTIONS[&"conduct"].numb))


## Living enemies within `radius` of `target` (not the target itself).
static func _near(target: Combatant, radius: float) -> Array:
	var out: Array = []
	if radius <= 0.0 or not target.is_inside_tree():
		return out
	for e in target.get_tree().get_nodes_in_group("enemies"):
		var c := e as Combatant
		if c != null and c != target and not c.is_dead() and c.global_position.distance_to(target.global_position) <= radius:
			out.append(c)
	return out
