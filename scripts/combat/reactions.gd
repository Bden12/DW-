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
	# Step 597: every other pair. After the first six, so those still win on an enemy that holds several statuses.
	[&"cauterize", "Cauterize", S.BURN, S.BLEED],
	[&"slag", "Slag", S.BURN, S.WEAKEN],
	[&"immolate", "Immolate", S.BURN, S.EXPOSED],
	[&"black_ice", "Black Ice", S.CHILL, S.POISON],
	[&"frostbite", "Frostbite", S.CHILL, S.BLEED],
	[&"deep_freeze", "Deep Freeze", S.CHILL, S.WEAKEN],
	[&"brittle", "Brittle", S.CHILL, S.EXPOSED],
	[&"neurotoxin", "Neurotoxin", S.SHOCK, S.POISON],
	[&"short_out", "Short Out", S.SHOCK, S.WEAKEN],
	[&"lightning_rod", "Lightning Rod", S.SHOCK, S.EXPOSED],
	[&"septic", "Septic", S.POISON, S.BLEED],
	[&"wither", "Wither", S.POISON, S.WEAKEN],
	[&"blister", "Blister", S.POISON, S.EXPOSED],
	[&"exsanguinate", "Exsanguinate", S.BLEED, S.WEAKEN],
	[&"rupture", "Rupture", S.BLEED, S.EXPOSED],
]
## Step 234: what each reaction leaves behind, for the Compendium and tests (every reaction leaves one;
## those with a "leaves" in Tuning.REACTIONS read theirs from there).
const LEAVES := {&"shatter": [S.EXPOSED], &"conduct": [S.NUMB], &"blight": [S.BURN, S.POISON],
	&"sunder": [S.SUNDERED], &"arc_bleed": [S.BLEED], &"overload": [S.WEAKEN],
	&"cauterize": [S.WEAKEN], &"slag": [S.EXPOSED], &"immolate": [S.WEAKEN], &"black_ice": [S.NUMB],
	&"frostbite": [S.BIND], &"deep_freeze": [S.NUMB], &"brittle": [S.BLEED], &"neurotoxin": [S.BLIND],
	&"short_out": [S.EXPOSED], &"lightning_rod": [S.WEAKEN], &"septic": [S.WEAKEN], &"wither": [S.POISON],
	&"blister": [S.WEAKEN], &"exsanguinate": [S.EXPOSED], &"rupture": [S.BLEED]}
## Step 597: whose look and sounds a reaction borrows until it has its own (part 2): drawn in its own COLOR, its
## sounds shifted by PITCH. The first six, and since step 599 Cauterize, Septic and Rupture, are their own.
const LOOK := {&"slag": &"overload", &"immolate": &"blight", &"black_ice": &"conduct",
	&"frostbite": &"shatter", &"deep_freeze": &"shatter", &"brittle": &"sunder", &"neurotoxin": &"conduct",
	&"short_out": &"overload", &"lightning_rod": &"conduct", &"wither": &"blight",
	&"blister": &"overload", &"exsanguinate": &"arc_bleed"}
const PITCH := {&"slag": 0.84, &"immolate": 0.9, &"black_ice": 0.82, &"frostbite": 1.12,
	&"deep_freeze": 0.84, &"brittle": 1.18, &"neurotoxin": 0.9, &"short_out": 1.16, &"lightning_rod": 1.14,
	&"wither": 0.8, &"blister": 1.08, &"exsanguinate": 1.12}
## Each reaction's synthesised sound (SfxSynth) and colour (also drawn as a shape, never colour alone).
const SOUND := {&"shatter": "react_shatter", &"conduct": "react_conduct", &"blight": "react_blight",
	&"sunder": "react_sunder", &"arc_bleed": "react_arc_bleed",
	&"overload": "react_overload", &"cauterize": "react_cauterize", &"septic": "react_septic",
	&"rupture": "react_rupture"}   # the rest: sound()
const COLOR := {&"shatter": Color(0.75, 0.95, 1.0), &"conduct": Color(1.0, 0.95, 0.45),
	&"blight": Color(0.65, 0.9, 0.3), &"sunder": Color(1.0, 0.7, 0.3), &"arc_bleed": Color(0.95, 0.55, 0.85),
	&"overload": Color(1.0, 0.8, 0.35),   # rose, not red: red means danger
	&"cauterize": Color(1.0, 0.62, 0.25), &"slag": Color(0.95, 0.6, 0.12), &"immolate": Color(1.0, 0.68, 0.2),
	&"black_ice": Color(0.3, 0.8, 0.75), &"frostbite": Color(0.72, 0.7, 1.0), &"deep_freeze": Color(0.4, 0.65, 1.0),
	&"brittle": Color(0.55, 0.85, 1.0), &"neurotoxin": Color(0.6, 0.95, 0.35), &"short_out": Color(0.95, 1.0, 0.5),
	&"lightning_rod": Color(0.7, 0.62, 1.0), &"septic": Color(0.7, 0.8, 0.25), &"wither": Color(0.68, 0.45, 0.9),
	&"blister": Color(0.8, 0.95, 0.25), &"exsanguinate": Color(0.95, 0.4, 0.9), &"rupture": Color(1.0, 0.55, 0.75)}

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


## The reaction whose look `id` wears (its own, for the first six).
static func look(id: StringName) -> StringName:
	return LOOK.get(id, id)


static func sound(id: StringName) -> String:
	return SOUND[look(id)]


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


## What `kind` reacts with: [[the other status, the reaction's id]], none for a status that reacts with nothing. Cards
## don't list them (step 597): they open the status's Compendium page, which does.
static func partners(kind: int) -> Array:
	var out: Array = []
	for p in PAIRS:
		if kind == p[2] or kind == p[3]:
			out.append([p[3] if kind == p[2] else p[2], p[0]])
	return out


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
	var owed := owed_dot(player, target, pair, kind, hit_damage) if Tuning.REACTIONS[id].get("payout", false) else 0.0
	target.statuses.active.erase(pair[2])
	target.statuses.active.erase(pair[3])
	target.set_meta(&"react_until", now() + react_cd(player))
	if player.progress != null:   # step 561: the first-reaction goal, and how often the popup spells the pair out
		player.progress.add_kill(&"reaction")
		player.progress.add_kill(counter(id))
	player.last_reaction = id
	var base := hit_damage if hit_damage > 0.0 else player.stats.strength * Tuning.REACTION_STR_BASIS
	run(player, target, id, base, owed)
	if target is OrdealGuardian:
		(target as OrdealGuardian).reacted(id)
	return true


## Step 597: what the two statuses of `pair` still had to deal, for a reaction that pays it out at once: what is left
## on `target`, and all that the `kind` landing now (from a hit of `hit_damage`) would have done. Each counts for its normal
## length at most: a Burn your gear stretches to three times that, paid out every 3 s, was a third more damage than ever.
static func owed_dot(player: PlayerController, target: Combatant, pair: Array, kind: Enums.Status, hit_damage: float) -> float:
	var cfg := StatusEffects.cfg(kind)
	var fresh := hit_damage * float(cfg.get("share", 0.0)) * float(cfg.duration)
	if fresh > 0.0:
		fresh *= StatusEffects.duration_mult(target.stats.get_res(cfg.get("res", Enums.Element.NEUTRAL)))
		if target is Enemy:
			var secs := RobotRules.status_seconds(target, kind, -1.0)
			if secs > 0.0:
				fresh *= secs / float(cfg.duration)
		if player.build != null:
			var ctx := {"enemy": target, "by_spell": player.spell_landing}
			fresh *= maxf(0.0, 1.0 + player.build.mod(BuildEvents.MOD_STATUS_DMG, ctx, kind))
			fresh *= clampf(1.0 + player.build.mod(BuildEvents.MOD_STATUS_SECS, ctx, kind), 0.0, 1.0)
	var other: int = pair[3] if kind == pair[2] else pair[2]
	var held := target.statuses.remaining_dot(kind, float(cfg.duration))   # a refresh keeps the stronger; Poison adds a stack
	return target.statuses.remaining_dot(other, float(StatusEffects.cfg(other as Enums.Status).duration)) + (held + fresh if cfg.get("own_timers", false) else maxf(held, fresh))


## Fires reaction `id` on `target` with damage basis `base`, and `owed` on top of it for the target alone (no checks:
## tests and `try` call it).
static func run(player: PlayerController, target: Combatant, id: StringName, base: float, owed := 0.0) -> void:
	var cfg: Dictionary = Tuning.REACTIONS[id]
	count(String(id))
	var by_spell := player.spell_landing   # step 538
	if player.build != null:
		var more := maxf(0.0, 1.0 + player.build.mod(BuildEvents.MOD_REACT_DMG, {"enemy": target, "reaction": id, "by_spell": by_spell}))
		base *= more
		owed *= more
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
		Sfx.play(sound(id), at + Vector3(0, 1.0, 0), -2.0, PITCH.get(id, 1.0), true)
	var blow := base * float(cfg.mult)
	if cfg.has("staggered") and target is Enemy and (target as Enemy).is_stunned():   # Brittle
		blow *= float(cfg.staggered)
	var hp_was := target.hp
	var hit := _hit(player, target, blow + owed)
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
			linked = _spread(player, target, others, int(cfg.jumps), S.BLEED, base)
		# Step 597. A status it leaves on the target that is control (Numb, Bind, Blind) goes through _control: never a boss.
		&"cauterize", &"immolate", &"brittle":
			player.inflict(target, cfg.leaves, base, false, false)
		&"slag", &"blister":
			for o in others:
				_hit(player, o, base * float(cfg.mult) * float(cfg.splash))
				linked.append(o)
				hurt.append(o)
			player.inflict(target, cfg.leaves, 0.0, false, false)
			if cfg.has("plates"):
				for o in others + [target]:
					RobotRules.break_plates(o, int(cfg.plates))
		&"black_ice":
			linked = _spread(player, target, others, int(cfg.jumps), S.POISON, base)
			_control(player, target, cfg.leaves, float(cfg.secs))
		&"frostbite", &"neurotoxin":
			_control(player, target, cfg.leaves, float(cfg.secs))
		&"deep_freeze":
			for o in others + [target]:
				_control(player, o, cfg.leaves, float(cfg.secs))
			linked = others
		&"short_out":
			if target is Enemy and not is_big(target) and (target as Enemy).can_be_stunned():
				(target as Enemy).stun(float(cfg.stagger), "Staggered!")
			player.inflict(target, cfg.leaves, 0.0, false, false)
		&"lightning_rod":
			for o in _nearest(target, others, int(cfg.jumps)):
				_hit(player, o, base * float(cfg.mult) * float(cfg.splash))
				linked.append(o)
				hurt.append(o)
			player.inflict(target, cfg.leaves, 0.0, false, false)
		&"septic":
			linked = _spread(player, target, others, int(cfg.jumps), S.POISON, base)
			player.inflict(target, cfg.leaves, 0.0, false, false)
		&"wither":
			for i in int(StatusEffects.cfg(S.POISON).stacks):
				player.inflict(target, S.POISON, base, true, false)
		&"exsanguinate":
			var drunk := minf((hp_was - target.hp) * float(cfg.heal), player.max_hp * float(cfg.heal_cap))
			if drunk > 0.0:
				player.heal(drunk)
			player.inflict(target, cfg.leaves, 0.0, false, false)
		&"rupture":
			for o in others + [target]:
				player.inflict(o, S.BLEED, base, false, false)
				if o != target:
					linked.append(o)
	var burst := _burst(player, target, id, base * float(cfg.mult), hurt)
	if inside:
		ReactionFx.play(target.get_parent(), id, at, linked, target,
			{"burst": burst, "radius": burst_radius(player), "known": known})
		Sfx.play("react_burst_" + String(look(id)), at + Vector3(0, 0.6, 0), -1.0, PITCH.get(id, 1.0), true)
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
	_control(player, who, S.NUMB, float(Tuning.REACTIONS[&"conduct"].numb))


## A status that takes an enemy's control away (Numb, Bind, Blind): never on a boss or mini-boss.
static func _control(player: PlayerController, who: Combatant, kind: Enums.Status, secs: float) -> void:
	if not is_big(who):
		player.inflict(who, kind, 0.0, false, false, secs)


## The `n` of `others` closest to `target`.
static func _nearest(target: Combatant, others: Array, n: int) -> Array:
	others.sort_custom(func(a, b): return a.position.distance_to(target.position) < b.position.distance_to(target.position))
	return others.slice(0, n)


## `kind` jumps to the `n` nearest of `others`; returns who got it.
static func _spread(player: PlayerController, target: Combatant, others: Array, n: int, kind: Enums.Status, base: float) -> Array:
	var got := _nearest(target, others, n)
	for o in got:
		player.inflict(o, kind, base, false, false)
	return got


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
