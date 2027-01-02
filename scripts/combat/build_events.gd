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
const ATTACK := &"attack"   ## a melee blow landing on its contact frame, or (step 520) a gun's trigger pulled: hit or miss, charged or not
const STUN := &"stun"   ## step 170: your weapon blow stunned an enemy (not parries, reactions or bursts)
const STATUS := &"status"        ## step 223 (R3-18): you put a status on an enemy (ctx: enemy, status); never from a relic's own chain
const REACTION := &"reaction"    ## step 223: a reaction went off on an enemy (ctx: enemy, reaction id, damage basis)
const REACTION_BURST := &"reaction_burst"  ## step 285 (R1): a reaction's burst went off (ctx: enemy = its target, reaction id, base, hit = enemies it damaged)
const DOT_KILL := &"dot_kill"    ## step 507: damage over time you put on an enemy killed it (ctx: enemy, dots); never KILL, so on-kill pieces stay as they were
const RUN := &"run"              ## step 507: Tuning.RUN_TRIGGER_SECS of unbroken running (no swing, aim, guard or stop), and again each time after
const SHOT_HIT := &"shot_hit"    ## step 511: a gun shot's first unblocked hit (ctx as HIT): once per pull of the trigger, however many pellets or enemies
const AIM_END := &"aim_end"      ## step 527: you let go of Aim with a gun in hand (a lens does not count)
const SIGNATURE := &"signature"  ## step 724: the worn core's signature went off (ctx: times, 2 for a parry); boards answer to it (LinkPlay)
const ALL := [SIGNATURE, AIM_END, HIT, CRIT, FINISHER, CHARGED, PARRY, GUARD, KILL, SPELL_CAST, SPELL_HIT, TAKEN, DISK, DODGE, ATTACK, STUN, STATUS, REACTION, REACTION_BURST, DOT_KILL, RUN, SHOT_HIT]

## Step 241 (tree rework T1): MODIFIERS ride the same list. A rule with "mod" instead of "trigger" is a standing
## value, read by gameplay code at its own moment with `mod(key, ctx)`; `fire` never runs it, `clear_source` drops it:
##   {"mod": StringName, "v": float, "status": S (only for status keys), "conds": [...], "per": {"status", "radius", "max"},
##    "source": &"x"}
## "per" multiplies v by how many enemies near you have that status (up to max). With no mod rules every hook reads
## 0 and the game plays as before. Keys (the hook that reads each):
const MOD_HIT_DMG := &"hit_dmg"           ## +share on your weapon hits (ctx: enemy, charged) · weapon_strike
const MOD_CRIT_CHANCE := &"crit_chance"   ## +chance (ctx: enemy) · weapon_strike, and spells with spell_crit
const MOD_CRIT_DMG := &"crit_dmg"         ## +crit multiplier (ctx: enemy) · weapon_strike
const MOD_DMG_TAKEN := &"dmg_taken"       ## +share of damage taken, negative cuts it (ctx: enemy = attacker) · modify_incoming
const MOD_DODGE := &"dodge"               ## +passive dodge chance (any weapon; total capped at Tuning.DODGE_CAP) · receive
const MOD_GUARD := &"guard_block"         ## scales what your guard takes off: -0.5 blocks half as much · receive
const MOD_PARRY := &"parry_window"        ## +share of the parry window · guard_up
const MOD_CHARGE := &"charge_speed"       ## +share of charge speed · charge_needed
const MOD_SPELL_COST := &"spell_cost"     ## +share of spell MP cost, negative cuts it · SpellCaster.cost_mult
const MOD_SPELL_DMG := &"spell_dmg"       ## +share of spell damage · spell_strike
const MOD_SPELL_CRIT := &"spell_crit"     ## lock: spells roll your crit chance and fire CRIT · spell_strike
const MOD_SPELL_SWAP := &"spell_status_swap"  ## {"status": from, "to": S}: statuses from spells become `to` · apply_status, spell_strike
const MOD_STATUS_SECS := &"status_secs"   ## +share of a status's duration (status) · inflict
const MOD_STATUS_DMG := &"status_dmg"     ## +share of a status's damage over time, checked when it lands (status) · inflict
const MOD_STATUS_SLOW := &"status_slow"   ## enemies with the status move this much slower (status) · inflict
const MOD_CHARGE_READY := &"charge_ready" ## one-shot: the next charge starts full (Loaded Parry) · the hold
const MOD_EMBER_TRAIL := &"ember_trail"   ## lock-style flag: v > 0 lays fire patches behind you as you run (Ember Trail, with conds [self_has HASTENED]) · PlayerController
const MOD_BURST_RADIUS := &"burst_radius"  ## +metres on your reactions' bursts, hurt and drawn alike (step 507) · Reactions.burst_radius
const MOD_REACT_CD := &"react_cd"         ## +share of the pause before an enemy you made react can react again, negative cuts it (step 507) · Reactions.react_cd
const MOD_AIM_SPEED := &"aim_speed"        ## +share of your speed while aiming a gun (step 511) · move_mult
const MOD_BLAST_WIDTH := &"blast_width"    ## +share of the radius of a gun's blasts, and of any nova marked "blast" (step 527) · PlayerController.blast_mult
const MOD_CHARGE_COST := &"charge_cost"   ## share of max HP each charged blow or shot costs, once, hit or miss (step 511) · charge_attack
const MOD_REACT_DMG := &"react_dmg"        ## +share of what your reactions do: hit, burst and the damage over time they leave (ctx: enemy, reaction, by_spell; step 538) · Reactions.run
const MOD_HEALING := &"healing"           ## +share of the healing you get, negative cuts it: heals, leech, Lifebloom (step 538) · heal
const MOD_HIT_MP := &"hit_mp"             ## +share of the MP your weapon hits give back (step 538) · SpellCaster.on_weapon_hit
const LOCK_BLOOD_CAST := &"blood_cast"    ## keystone lock: HP pays for the MP a spell is short of (Tuning.BLOOD_CAST_HP; step 538) · PlayerController._pay_in_blood
const LOCK_NO_BARRIER := &"no_barrier"    ## keystone lock: you can never gain a barrier · gain_barrier
const LOCK_NO_HOLD_GUARD := &"no_hold_guard"  ## keystone lock: a held guard blocks nothing (the parry still works) · receive
const LOCK_COMBO_CAP := &"combo_cap"      ## keystone lock: v = the last combo hit; light combos restart after it · swing

## Every trigger that fires, for listeners that want them all (the HUD, tests).
signal fired(trigger: StringName, ctx: Dictionary)

var rules: Array = []
var counts := {}          # trigger -> times fired (the "every Nth" counter)
var _owner: Node
var rng := Sim.dice()
## Timed modifiers from the effect "timed_mod": {mod, v, until (Reactions.now())}.
var timed: Array = []


func _init(p_owner: Node = null) -> void:
	_owner = p_owner
	Sim.reseed(rng)


func add_rule(rule: Dictionary) -> void:
	rules.append(rule)


## Drops every rule a source added (a weapon swap, an unequipped chip), keeping the others.
func clear_source(source: StringName) -> void:
	rules = rules.filter(func(r): return r.get("source", &"") != source)


## Step 241: the sum of every mod rule for `key` whose conditions hold (and the timed ones still running).
## A status key only counts rules for that status.
func mod(key: StringName, ctx: Dictionary = {}, status: int = -1) -> float:
	var total := 0.0
	for r in rules:
		if r.get("mod", &"") != key:
			continue
		if r.has("status") and int(r.status) != status:
			continue
		if not conditions_hold(r.get("conds", []), ctx):
			continue
		var v := float(r.get("v", 0.0))
		var per: Dictionary = r.get("per", {})
		if not per.is_empty():
			v *= mini(near_with(int(per.get("status", -1)), float(per.get("radius", 6.0))), int(per.get("max", 99)))
		if r.has("per_own"):   # step 676: times the stacks of that status on you
			v *= (_owner as Combatant).statuses.stacks(int(r.per_own)) if _owner is Combatant else 0
		total += v
	if not timed.is_empty():
		var now := Reactions.now()
		timed = timed.filter(func(t): return float(t.until) > now)
		for t in timed:
			if t.mod == key:
				total += float(t.v)
	return total


## A keystone lock is on (a mod above 0).
func locked(key: StringName) -> bool:
	return mod(key) > 0.0


## Ends the timed mods for `key` (a one-shot like Loaded Parry, used up by the charge it readied).
func consume(key: StringName) -> void:
	timed = timed.filter(func(t): return t.mod != key)


## What a status from a spell becomes (Hunter's Flame: Burn -> Bleed).
func spell_status(status: int) -> int:
	for r in rules:
		if r.get("mod", &"") == MOD_SPELL_SWAP and int(r.get("status", -1)) == status:
			return int(r.get("to", status))
	return status


## Living enemies within `radius` of the owner that have `status` (any status when -1).
func near_with(status: int, radius: float) -> int:
	var o := _owner as Node3D
	if o == null or not o.is_inside_tree():
		return 0
	var n := 0
	for e in o.get_tree().get_nodes_in_group("enemies"):
		var c := e as Combatant
		if c != null and not c.is_dead() and c.global_position.distance_to(o.global_position) <= radius \
				and (status < 0 or c.statuses.has(status)):
			n += 1
	return n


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


## The enemy a ctx names, or null once it has died and been freed (a burn tick or a floor hazard can land
## long after the last attacker is gone; a freed one in a typed variable stops the game).
static func foe(ctx: Dictionary) -> Combatant:
	var e: Variant = ctx.get("enemy")
	return e if is_instance_valid(e) else null


## Conditions: {"k": "enemy_has", "status": S} · {"k": "boss"} (boss or mini-boss) ·
## {"k": "elite"} (Elite or higher, by variant: never a boss) · {"k": "elite_or_boss"} (step 727) · {"k": "hp_below"/"hp_above", "v": share of your HP) ·
## {"k": "enemy_hp_below", "v": share} · {"k": "unblocked"} · {"k": "stacks_on_you", "status": S, "v": n}.
## Step 241: {"k": "enemy_full_hp"} · {"k": "has_barrier"} · {"k": "enemy_stunned"} · {"k": "charging"} (holding a
## charge) · {"k": "self_has", "status": S} (you have it) · {"k": "charged"} (ctx: this hit is a charged blow) · {"k": "heavy"} (that, or a finisher) · {"k": "spell"} (ctx: from a spell) ·
## {"k": "near", "status": S, "radius": r, "v": n} (at least n enemies near you have S).
## Step 507: {"k": "moving"} (you are walking or running right now).
## Step 511, guns (ctx "shot": PlayerController._shot; false for melee, spells and a round's after-effects):
## {"k": "gun"} · {"k": "shot_first"} (this shot's first round on this enemy) · {"k": "shot_full_hp"} (this enemy was at full
## health when the shot first reached it, so every pellet agrees). Any hit: {"k": "enemy_within"/"enemy_beyond", "v": metres}
## (you to its edge, along the ground).
## Step 527: {"k": "aiming"} (you are aiming a gun right now) · {"k": "aimed"} (this shot was fired while aiming; false for everything else).
## Step 538: {"k": "mp_above"/"mp_below", "v": share of your max MP} (for a spell: what you had as you cast it, before paying) ·
## {"k": "by_spell"} (a spell, or a status or reaction that came straight from one). "enemy_has" on DOT_KILL also counts what the last tick used up.
## Step 676 (DeepGear): {"k": "self_harmed"} (a harmful status is on you; the Hush doesn't count) · {"k": "blow"} (damage taken that is not over
## time) · {"k": "branded"} (a Lantern Warhammer lit it) · {"k": "in_deep"} · {"k": "enemy_in_dark"} (it stands out of every light in the Deep).
func conditions_hold(conds: Array, ctx: Dictionary) -> bool:
	var enemy: Combatant = BuildEvents.foe(ctx)
	for c in conds:
		match str(c.get("k", "")):
			"enemy_has":
				if enemy == null or not (enemy.statuses.has(c.status) or ctx.get("dots", {}).has(int(c.status))):
					return false
			"boss":
				if not (enemy is Enemy and (enemy as Enemy).boss_rank != ""):
					return false
			"elite":
				if not (enemy is Enemy and (enemy as Enemy).variant >= Enums.Variant.ELITE):
					return false
			"elite_or_boss":
				if not (enemy is Enemy and ((enemy as Enemy).variant >= Enums.Variant.ELITE or (enemy as Enemy).boss_rank != "")):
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
			"mp_below", "mp_above":
				var mage := _owner as PlayerController
				if mage == null:
					return false
				if (c.k == "mp_below") != (float(ctx.get("mp_at", mage.mp_share())) < float(c.get("v", 0.5))):
					return false
			"by_spell":
				if not (ctx.has("spell") or ctx.get("by_spell", false)):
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
			"enemy_full_hp":
				if enemy == null or enemy.hp < enemy.max_hp - 0.5:
					return false
			"has_barrier":
				var bq := _owner as Combatant
				if bq == null or bq.barrier <= 0.0:
					return false
			"enemy_stunned":
				if not (enemy is Enemy and (enemy as Enemy).is_stunned()):
					return false
			"self_has":   # step 250 (Ember Trail): you carry status S (Hastened)
				var sq := _owner as Combatant
				if sq == null or not sq.statuses.has(int(c.status)):
					return false
			"charging":
				var cq := _owner as PlayerController
				if cq == null or not cq.is_charging():
					return false
			"moving":
				var mq := _owner as PlayerController
				if mq == null or not mq.is_moving():
					return false
			"charged":
				if not ctx.get("charged", false):
					return false
			"heavy":   # step 736: a charged blow or a combo's finisher
				if not (ctx.get("charged", false) or ctx.get("finisher", false)):
					return false
			"spell":
				if not ctx.has("spell"):
					return false
			"gun":
				if not ctx.has("shot"):
					return false
			"aiming":
				var aq := _owner as PlayerController
				if aq == null or not aq.is_aiming_gun():
					return false
			"aimed":
				if not ctx.get("shot", {}).get("aimed", false):
					return false
			"shot_first", "shot_full_hp":
				var seen: Dictionary = ctx.get("shot", {}).get("seen", {})
				if enemy == null or not seen.get(enemy.get_instance_id(), {}).get("first" if c.k == "shot_first" else "full", false):
					return false
			"enemy_within", "enemy_beyond":
				var gap := gap_to(enemy)
				if gap < 0.0 or (c.k == "enemy_within") != (gap <= float(c.get("v", 5.0))):
					return false
			"near":
				if near_with(int(c.get("status", -1)), float(c.get("radius", 6.0))) < int(c.get("v", 1)):
					return false
			"self_harmed":
				var hq := _owner as Combatant
				if hq == null or not hq.statuses.active.keys().any(func(s): return s != Enums.Status.HUSH and not StatusEffects.is_buff(s)):
					return false
			"blow":
				if ctx.get("dot", false):
					return false
			"caught":   # step 732: the Tide Mail's parry caught it
				if not LinkPlay.is_caught(enemy):
					return false
			"branded":
				if not DeepGear.is_branded(enemy):
					return false
			"in_deep":
				if _owner == null or not _owner.is_inside_tree() or DeepLight.here(_owner.get_tree()) == null:
					return false
			"enemy_in_dark":
				if enemy == null or not enemy.is_inside_tree() or not DeepLight.is_dark(enemy.get_tree(), enemy.global_position):
					return false
			"stacks_on_you":
				var q := _owner as Combatant
				if q == null or q.statuses.stacks(c.status) < int(c.get("v", 1)):
					return false
	return true


## Metres along the ground from the owner to `enemy`'s edge (-1 without one).
func gap_to(enemy: Combatant) -> float:
	var o := _owner as Node3D
	if o == null or enemy == null or not o.is_inside_tree() or not enemy.is_inside_tree():
		return -1.0
	var to := enemy.global_position - o.global_position
	return maxf(Vector2(to.x, to.z).length() - enemy.hit_radius(), 0.0)


## Effects: {"kind": "apply_status", "status": S, "add_stack": false} on the enemy (through the
## player's `inflict`, so reactions can fire) · {"kind": "buff_self", "status": S, "secs": n} ·
## step 170: {"kind": "extend_status", "status": S, "secs": n} · {"kind": "heal", "v": share of max HP} · {"kind": "mp", "v": share of max MP} · step 152: {"kind": "damage_buff", "v", "secs"} · {"kind": "barrier", "v": share of max HP} · step 167: {"kind": "element_burst", "burst": id} (ElementBurst).
func run_effect(e: Dictionary, ctx: Dictionary) -> void:
	var p := _owner as PlayerController
	match str(e.get("kind", "")):
		"apply_status":   # step 241: "secs_mult" stretches it; a spell's status follows MOD_SPELL_SWAP
			# Step 538: "of_reaction": sized by the reaction that set it off (ctx base), and it can't start another.
			var enemy: Combatant = BuildEvents.foe(ctx)
			if p != null and enemy != null and not enemy.is_dead():
				var after: bool = e.get("of_reaction", false)
				var dmg := float(ctx.get("base", 0.0)) if after else float(ctx.get("result", {}).get("damage", 0))
				var st := int(e.status)
				if ctx.has("spell"):
					st = spell_status(st)
				var secs := -1.0
				if e.has("secs_mult"):
					secs = float(StatusEffects.cfg(st).get("duration", 0.0)) * float(e.secs_mult)
				p.inflict(enemy, st, dmg, bool(e.get("add_stack", false)), not after, secs, float(e.get("share", 1.0)))   # step 724: "share": a weaker status than the hit would give
		"buff_self":   # step 170: "add_stack": true builds a stack (Fortify from stuns)
			if p != null:
				p.apply_status(e.status, 0.0, bool(e.get("add_stack", false)), float(e.get("secs", -1.0)))
		"extend_status":   # step 170: +secs on a status the enemy already has (crits extend Burn)
			var foe2: Combatant = BuildEvents.foe(ctx)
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
				p.gain_barrier(p.max_hp * float(e.get("v", 0.0)))
		"timed_mod":   # step 241: {mod, v, secs}: a mod for a while (Quick Release, Loaded Parry)
			# Step 536: two pieces with the same mod don't stack; the larger one holds (as damage_buff does).
			var key := StringName(e.get("mod", ""))
			var live := timed.filter(func(t): return t.mod == key and t.until > Reactions.now())
			if not live.is_empty() and float(live[0].v) > float(e.get("v", 1.0)):
				return
			if live.is_empty() and key == MOD_SPELL_DMG and p != null:
				ProcFx.surge(p)
			timed = timed.filter(func(t): return t.mod != key)
			timed.append({"mod": StringName(e.get("mod", "")), "v": float(e.get("v", 1.0)),
				"until": Reactions.now() + float(e.get("secs", 3.0))})
		"dmg_stack":   # step 241 (Ashen Grit): +v damage per stack for secs, up to max stacks
			if p != null:
				p.add_dmg_stack(float(e.get("v", 0.03)), float(e.get("secs", 4.0)), int(e.get("max", 5)))
		"reflect":   # step 241 (Spiked Shell): v x the blow's raw damage back at the attacker
			var at: Combatant = BuildEvents.foe(ctx)
			var raw := float(ctx.get("raw", ctx.get("result", {}).get("damage", 0)))
			if p != null and at != null and not at.is_dead() and raw > 0.0:
				at.receive({"damage": maxi(1, roundi(raw * float(e.get("v", 0.3)))), "crit": false, "blocked": false,
					"reaction": true, "sfx": "impact_spirit"}, p)
		"detonate":   # step 241 (Flash Point): the rest of a status's damage over time at once, then it ends
			var dt: Combatant = BuildEvents.foe(ctx)
			if p != null and dt != null and not dt.is_dead():
				var left := dt.statuses.remaining_dot(int(e.get("status", Enums.Status.BURN))) * float(e.get("mult", 1.0))
				if left > 0.0:
					dt.statuses.active.erase(int(e.get("status", Enums.Status.BURN)))
					dt.receive({"damage": maxi(1, roundi(left)), "crit": false, "blocked": false, "reaction": true,
						"sfx": "impact_spirit"}, p)
					dt.popup_text(String(e.get("name", "Flash!")), Color(1.0, 0.6, 0.2))
		"nova":   # step 241: an area round you ("at": "self") or the enemy: mult x the hit (or STR basis) and/or a status
			if p != null:
				BuildEvents.nova(p, e, ctx)
		"extra_strike":   # step 153 (relics): the hit rings once more at v x its damage after `delay` s; never from an echo
			var enemy: Combatant = BuildEvents.foe(ctx)
			if p != null and enemy != null and not ctx.get("echo", false):
				p.relic_extra_strike(enemy, ctx, float(e.get("v", 0.5)), float(e.get("delay", 0.1)))
		"element_burst":   # step 167 (B14): an element tree keystone's area burst (ElementBurst)
			ElementBurst.run(p, StringName(e.get("burst", "")), ctx)
		"arc":   # step 405 (the Stormcaller): the hit leaps on to `jumps` more enemies for v x its damage; sets nothing off
			var from: Combatant = BuildEvents.foe(ctx)
			if p != null and from != null:
				BuildEvents.arc(p, from, float(ctx.get("result", {}).get("damage", 0)) * float(e.get("v", 0.5)),
					int(e.get("jumps", 2)), float(e.get("radius", 7.0)))
		"chain_status":   # step 223 (Arc Coil): the status just applied jumps to the nearest other enemy within radius
			var src: Combatant = BuildEvents.foe(ctx)
			if p != null and src != null:
				BuildEvents.chain_status(p, src, e.status, float(e.get("radius", 6.0)))
		"next_hit":   # step 507: your next weapon blow within secs is +v and/or a sure crit, then it is used up ("name" shows on it)
			if p != null:
				p.ready_next_hit(String(e.get("name", "")), float(e.get("v", 0.0)), bool(e.get("crit", false)), float(e.get("secs", 3.0)))
		"next_spell":   # step 538: your next damaging spell within secs is +v ("name" shows on it)
			if p != null:
				p.ready_spell(String(e.get("name", "")), float(e.get("v", 0.0)), float(e.get("secs", Tuning.CAST_RELIC_SECS)))
		"crit_window":   # step 540: every pull of a gun's trigger within secs is a sure crit; not again until cd s after the first
			if p != null:
				p.open_crit_window(float(e.get("secs", 1.0)), float(e.get("cd", 0.0)))
		"focus":   # step 527: +v on your hits on this enemy, one step a shot, up to max steps; gone when you stop aiming or shoot another
			var watched: Combatant = BuildEvents.foe(ctx)
			if p != null and watched != null:
				p.add_focus(watched, float(e.get("v", 0.06)), int(e.get("max", 5)))
		"push":   # step 511: shoves the enemy v metres away from you (Elites less; Enemy.knock never moves a boss)
			var pushed := BuildEvents.foe(ctx) as Enemy
			if p != null and pushed != null and p.is_inside_tree():
				pushed.knock(pushed.global_position - p.global_position,
					float(e.get("v", 1.0)) * (Tuning.KNOCKBACK_ELITE_MULT if pushed.variant >= Enums.Variant.ELITE else 1.0))
		"spread_status":   # step 507: a dying enemy passes `status`, as strong as it was, to the nearest other enemy
			var dying: Combatant = BuildEvents.foe(ctx)
			if p != null and dying != null:
				BuildEvents.spread_status(p, dying, int(e.status), float(e.get("radius", 6.0)), ctx.get("dots", {}))
		"reaction_blast":   # step 223 (Meltdown Cell): a smaller second blast of the reaction around its target
			var tgt: Combatant = BuildEvents.foe(ctx)
			if p != null and tgt != null:
				BuildEvents.reaction_blast(p, tgt, float(ctx.get("base", 0.0)) * float(e.get("v", 0.5)), float(e.get("radius", 3.0)))
		"scrap_wreck":   # step 223 (Scrapper's Hook): the robot leaves no wreck (nothing to reboot) and bursts into shards
			var rob: Combatant = BuildEvents.foe(ctx)
			if p != null and rob != null:
				BuildEvents.scrap_wreck(p, rob, int(e.get("shards_per_level", 3)) * maxi(1, rob.level))
		"deep_light":   # step 676: a circle of light in the Lantern Deep (nothing elsewhere), one per "key"; "at": "self", "enemy" (where it stands) or "carried" (on it)
			var lit: Combatant = p if str(e.get("at", "self")) == "self" else BuildEvents.foe(ctx)
			if p != null and lit != null and lit.is_inside_tree():
				DeepLight.gear(lit.get_tree(), StringName(e.key), lit.global_position, float(e.radius), float(e.secs), null if e.at == "enemy" else lit)
		"wager_relic":   # step 736: a Long Wager relic goes off (WagerRelics)
			if p != null:
				p.wager_relics.go(StringName(e.get("id", "")))
		"deep_brand":   # step 676 (Lantern Warhammer)
			var marked: Combatant = BuildEvents.foe(ctx)
			if marked != null and not marked.is_dead():
				DeepGear.brand(marked, float(e.get("secs", 6.0)))
		"mp":
			if p != null and p.caster != null:
				var mp := p.caster.max_mp * float(e.get("v", 0.0))
				if e.get("by_pace", false) and p.weapon != null:   # step 539: a fast weapon hits more often, so each hit pays less
					mp *= minf(p.weapon.swing_time / Tuning.PACE_SWING, 1.0)
				if ctx.get("spell") != null or ctx.get("by_spell", false):
					p.caster.refund(mp)   # step 512: a spell never pays for itself
				else:
					p.caster.give(mp)
				ProcFx.mend(p, true)


## Step 241: the "nova" effect. Comet (a fire burst when you dodge), Quake Step and Fault Wall (Numb round you).
## Step 529: "blast": it grows with MOD_BLAST_WIDTH; "whole_shot": a gun's hit counts for all the pellets of its shot.
static func nova(p: PlayerController, e: Dictionary, ctx: Dictionary) -> void:
	if not p.is_inside_tree():
		return
	var struck: Combatant = BuildEvents.foe(ctx)
	if struck != null and not is_instance_valid(struck):
		struck = null
	var at_self: bool = str(e.get("at", "self")) == "self" or struck == null
	var origin: Vector3 = p.global_position if at_self else struck.global_position
	var radius := float(e.get("radius", 4.0)) * (p.blast_mult() if e.get("blast", false) else 1.0)
	var mult := float(e.get("mult", 0.0))
	var hit_dmg := float(ctx.get("result", {}).get("damage", 0))
	if e.get("whole_shot", false) and ctx.has("shot") and p.weapon != null:
		hit_dmg *= maxi(p.weapon.pellets, 1)   # step 529: sized by the shot, not by one pellet of it
	var dmg := (hit_dmg if hit_dmg > 0.0 else p.stats.strength * Tuning.REACTION_STR_BASIS) * mult
	var status := int(e.get("status", Enums.Status.NONE))
	for n in p.get_tree().get_nodes_in_group("enemies"):
		var o := n as Combatant
		if o == null or o.is_dead() or o.global_position.distance_to(origin) > radius:
			continue
		if dmg > 0.0:
			Reactions._hit(p, o, dmg)
		if status != Enums.Status.NONE:
			p.inflict(o, status as Enums.Status, dmg, false, false)
	p._show_ring_at(origin, radius, Color(1.0, 0.55, 0.2) if dmg > 0.0 else Color(0.8, 0.8, 1.0))


## Arc Coil: `status` jumps to the nearest other living enemy within `radius` of `src` (one stack, no reaction, no
## second jump: react=false keeps it from firing STATUS again).
static func chain_status(p: PlayerController, src: Combatant, status: int, radius: float) -> void:
	var best := nearest_other(p, src, radius)
	if best != null:
		p.inflict(best, status as Enums.Status, 0.0, true, false)


## Step 507: `status` passes from `src` to the nearest other enemy at the strength of its strongest stack (chain_status
## carries no damage). `dots` is what `src` had before the tick that killed it (its last stack may have run out on it).
## No reaction and no STATUS event, and your status-damage mods don't count twice.
static func spread_status(p: PlayerController, src: Combatant, status: int, radius: float, dots: Dictionary = {}) -> void:
	var dps := maxf(src.statuses.top_dps(status), float(dots.get(status, 0.0)))
	var share := float(StatusEffects.cfg(status).get("share", 0.0))
	if dps <= 0.0 or share <= 0.0:
		return
	var best := nearest_other(p, src, radius)
	if best != null:
		best.dot_by = p.get_instance_id()
		best.apply_status(status as Enums.Status, dps / share)


## The nearest living enemy to `src` within `radius`, not `src` itself.
static func nearest_other(p: PlayerController, src: Combatant, radius: float) -> Combatant:
	if not p.is_inside_tree():
		return null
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
	return best


## The Stormcaller: `dmg` leaps from `src` to the nearest other enemy within `radius`, then on from there, `jumps` times.
static func arc(p: PlayerController, src: Combatant, dmg: float, jumps: int, radius: float) -> void:
	if dmg <= 0.0 or not p.is_inside_tree():
		return
	var done: Array = [src]
	var at := src.global_position
	for i in jumps:
		var best: Combatant = null
		var best_d := radius
		for n in p.get_tree().get_nodes_in_group("enemies"):
			var o := n as Combatant
			if o == null or o.is_dead() or done.has(o):
				continue
			var d := o.global_position.distance_to(at)
			if d < best_d:
				best_d = d
				best = o
		if best == null:
			return
		var to := best.global_position
		FinisherFx.streak(p.get_parent(), at + Vector3(0, 0.9, 0), to + Vector3(0, 0.9, 0), Color(0.6, 0.85, 1.0), 0.07, 0.25)
		Sfx.play("finish_ricochet", to, -10.0, 1.25 - 0.08 * i, true)
		Reactions._hit(p, best, dmg)
		done.append(best)
		at = to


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
