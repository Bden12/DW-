class_name BuildEvents
extends RefCounted
## Step 150 (Builds B2, GDD 22): the trigger bus every build piece talks through. The player owns one.
## Gameplay code calls `fire(trigger, ctx)` at the moment something happens; pieces (family and
## element statuses now; chips, perks, relics and tree nodes later) are RULES, plain data:
##   {"trigger": StringName, "chance": 1.0, "every": 0, "conds": [{...}], "effect": {...}, "source": &"x"}
## `every` > 0 makes it fire on every Nth attack. Conditions (all must hold) and effects are below.
## ArmorPerks keep their own code for now and are not migrated.

## Triggers. Per hit (ctx has "enemy" and the hit "result"): HIT, CRIT, FINISHER, CHARGED, KILL,
## SPELL_HIT. Per event (no enemy): PARRY, GUARD, TAKEN, DISK, DODGE, SPELL_CAST, ATTACK.
const HIT := &"hit"
const CRIT := &"crit"
const FINISHER := &"finisher"
const CHARGED := &"charged"
const PARRY := &"parry"
const GUARD := &"guard"
const KILL := &"kill"
const SPELL_CAST := &"spell_cast"
const SPELL_HIT := &"spell_hit"
const TAKEN := &"taken"
const DISK := &"disk"
const DODGE := &"dodge"
const ATTACK := &"attack"
const STUN := &"stun"   ## step 170: your weapon blow stunned an enemy (not parries, reactions or bursts)
const STATUS := &"status"        ## step 223 (R3-18): you put a status on an enemy (ctx: enemy, status); never from a relic's own chain
const REACTION := &"reaction"    ## step 223: a reaction went off on an enemy (ctx: enemy, reaction id, damage basis)
const ALL := [HIT, CRIT, FINISHER, CHARGED, PARRY, GUARD, KILL, SPELL_CAST, SPELL_HIT, TAKEN, DISK, DODGE, ATTACK, STUN, STATUS, REACTION]

## Every trigger that fires, for listeners that want them all (the HUD, tests).
signal fired(trigger: StringName, ctx: Dictionary)

var rules: Array = []
var counts := {}          # trigger -> times fired (the "every Nth" counter)
var _owner: Node
var rng := RandomNumberGenerator.new()


func _init(p_owner: Node = null) -> void:
	_owner = p_owner
	rng.randomize()


func add_rule(rule: Dictionary) -> void:
	rules.append(rule)


## Drops every rule a source added (a weapon swap, an unequipped chip), keeping the others.
func clear_source(source: StringName) -> void:
	rules = rules.filter(func(r): return r.get("source", &"") != source)


func count(trigger: StringName) -> int:
	return int(counts.get(trigger, 0))


## Something happened. Counts it, tells listeners, and runs the rules for it.
func fire(trigger: StringName, ctx: Dictionary = {}) -> void:
	var n := count(trigger) + 1
	counts[trigger] = n
	fired.emit(trigger, ctx)
	for r in rules:
		if r.get("trigger", &"") != trigger:
			continue
		var every := int(r.get("every", 0))
		if every > 0 and n % every != 0:
			continue
		if not conditions_hold(r.get("conds", []), ctx):
			continue
		var chance := float(r.get("chance", 1.0))
		if chance < 1.0 and rng.randf() >= chance:
			continue
		run_effect(r.get("effect", {}), ctx)


## Conditions: {"k": "enemy_has", "status": S} · {"k": "boss"} (boss or mini-boss) ·
## {"k": "elite"} (Elite or higher) · {"k": "hp_below"/"hp_above", "v": share of your HP) ·
## {"k": "enemy_hp_below", "v": share} · {"k": "unblocked"} · {"k": "stacks_on_you", "status": S, "v": n}.
func conditions_hold(conds: Array, ctx: Dictionary) -> bool:
	var enemy: Combatant = ctx.get("enemy")
	for c in conds:
		match str(c.get("k", "")):
			"enemy_has":
				if enemy == null or not enemy.statuses.has(c.status):
					return false
			"boss":
				if not (enemy is Enemy and (enemy as Enemy).boss_rank != ""):
					return false
			"elite":
				if not (enemy is Enemy and (enemy as Enemy).variant >= Enums.Variant.ELITE):
					return false
			"enemy_hp_below":   # step 153: the enemy is under v of its HP
				if enemy == null or enemy.hp >= enemy.max_hp * float(c.get("v", 0.25)):
					return false
			"unblocked":
				if ctx.get("result", {}).get("blocked", false):
					return false
			"hp_below", "hp_above":
				var p := _owner as Combatant
				if p == null:
					return false
				var share := p.hp / maxf(p.max_hp, 1.0)
				if (c.k == "hp_below") != (share < float(c.get("v", 0.5))):
					return false
			"status_is":   # step 223: the status that just landed (STATUS trigger)
				if int(ctx.get("status", -1)) != int(c.status):
					return false
			"reaction_is":   # step 223: the reaction that just went off (REACTION trigger)
				if StringName(ctx.get("reaction", &"")) != StringName(c.get("id", "")):
					return false
			"robot":   # step 223: the enemy is a robot (region 3)
				if not RobotRules.is_robot(enemy):
					return false
			"stacks_on_you":
				var q := _owner as Combatant
				if q == null or q.statuses.stacks(c.status) < int(c.get("v", 1)):
					return false
	return true


## Effects: {"kind": "apply_status", "status": S, "add_stack": false} on the enemy (through the
## player's `inflict`, so reactions can fire) · {"kind": "buff_self", "status": S, "secs": n} ·
## step 170: {"kind": "extend_status", "status": S, "secs": n} · {"kind": "heal", "v": share of max HP} · {"kind": "mp", "v": share of max MP} · step 152: {"kind": "damage_buff", "v", "secs"} · {"kind": "barrier", "v": share of max HP} · step 167: {"kind": "element_burst", "burst": id} (ElementBurst).
func run_effect(e: Dictionary, ctx: Dictionary) -> void:
	var p := _owner as PlayerController
	match str(e.get("kind", "")):
		"apply_status":
			var enemy: Combatant = ctx.get("enemy")
			if p != null and enemy != null and not enemy.is_dead():
				var dmg := float(ctx.get("result", {}).get("damage", 0))
				p.inflict(enemy, e.status, dmg, bool(e.get("add_stack", false)))
		"buff_self":   # step 170: "add_stack": true builds a stack (Fortify from stuns)
			if p != null:
				p.apply_status(e.status, 0.0, bool(e.get("add_stack", false)), float(e.get("secs", -1.0)))
		"extend_status":   # step 170: +secs on a status the enemy already has (crits extend Burn)
			var foe2: Combatant = ctx.get("enemy")
			if foe2 != null and not foe2.is_dead():
				foe2.statuses.extend(e.status, float(e.get("secs", 2.0)))
		"heal":
			if p != null:
				p.heal(p.max_hp * float(e.get("v", 0.0)))
				ProcFx.mend(p)
		"damage_buff":   # step 152: +v damage on your weapon hits for secs (does not stack, takes the larger)
			if p != null:
				if p.chip_dmg_t <= 0.0:   # step 187: the surge shows when the buff starts, not on each refresh
					ProcFx.surge(p)
				p.chip_dmg_v = maxf(p.chip_dmg_v if p.chip_dmg_t > 0.0 else 0.0, float(e.get("v", 0.0)))
				p.chip_dmg_t = float(e.get("secs", 4.0))
		"barrier":   # step 152: a ward of v x max HP (kept if you already have a bigger one)
			if p != null:
				p.barrier = maxf(p.barrier, p.max_hp * float(e.get("v", 0.0)))
		"extra_strike":   # step 153 (relics): the hit rings once more at v x its damage after `delay` s; never from an echo
			var foe: Combatant = ctx.get("enemy")
			if p != null and foe != null and not ctx.get("echo", false):
				p.relic_extra_strike(foe, ctx, float(e.get("v", 0.5)), float(e.get("delay", 0.1)))
		"element_burst":   # step 167 (B14): an element tree keystone's area burst (ElementBurst)
			ElementBurst.run(p, StringName(e.get("burst", "")), ctx)
		"chain_status":   # step 223 (Arc Coil): the status just applied jumps to the nearest other enemy within radius
			var src: Combatant = ctx.get("enemy")
			if p != null and src != null:
				BuildEvents.chain_status(p, src, e.status, float(e.get("radius", 6.0)))
		"reaction_blast":   # step 223 (Meltdown Cell): a smaller second blast of the reaction around its target
			var tgt: Combatant = ctx.get("enemy")
			if p != null and tgt != null:
				BuildEvents.reaction_blast(p, tgt, float(ctx.get("base", 0.0)) * float(e.get("v", 0.5)), float(e.get("radius", 3.0)))
		"scrap_wreck":   # step 223 (Scrapper's Hook): the robot leaves no wreck (nothing to reboot) and bursts into shards
			var rob: Combatant = ctx.get("enemy")
			if p != null and rob != null:
				BuildEvents.scrap_wreck(p, rob, int(e.get("shards_per_level", 3)) * maxi(1, rob.level))
		"mp":
			if p != null and p.caster != null:
				p.caster.mp = minf(p.caster.mp + p.caster.max_mp * float(e.get("v", 0.0)), p.caster.max_mp)
				ProcFx.mend(p, true)


## Arc Coil: `status` jumps to the nearest other living enemy within `radius` of `src` (one stack, no reaction, no
## second jump: react=false keeps it from firing STATUS again).
static func chain_status(p: PlayerController, src: Combatant, status: int, radius: float) -> void:
	if not p.is_inside_tree():
		return
	var best: Combatant = null
	var best_d := radius
	for n in p.get_tree().get_nodes_in_group("enemies"):
		var o := n as Combatant
		if o == null or o == src or o.is_dead():
			continue
		var d := o.global_position.distance_to(src.global_position)
		if d < best_d:
			best_d = d
			best = o
	if best != null:
		p.inflict(best, status as Enums.Status, 0.0, true, false)


## Meltdown Cell: `dmg` to every enemy within `radius` of `tgt` (the reaction's own hit is already done).
static func reaction_blast(p: PlayerController, tgt: Combatant, dmg: float, radius: float) -> void:
	if dmg <= 0.0 or not p.is_inside_tree():
		return
	for n in p.get_tree().get_nodes_in_group("enemies"):
		var o := n as Combatant
		if o != null and not o.is_dead() and o.global_position.distance_to(tgt.global_position) <= radius:
			Reactions._hit(p, o, dmg)


## Scrapper's Hook: no wreck, and a burst of shards where the robot fell.
static func scrap_wreck(p: PlayerController, rob: Combatant, shards: int) -> void:
	rob.set_meta(&"no_wreck", true)
	for n in p.get_tree().get_nodes_in_group("breakables") if p.is_inside_tree() else []:   # the wreck is already down
		var w := n as RobotWreck
		if w != null and not w.scrapped and w.global_position.distance_to(rob.global_position) < 1.0:
			w.strike()
	if p.progress != null:
		p.progress.shards_carried += shards
	rob.popup_text("Scrapped +%d" % shards, Color(1.0, 0.72, 0.25))
