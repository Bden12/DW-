class_name ElementBurst
extends RefCounted
## Step 167 (Builds B14, GDD 22 Element trees): the five keystone bursts, run by the BuildEvents effect
## {"kind": "element_burst", "burst": id}. Each is an area hit around the enemy of the trigger (or around you
## when there is none) with its own shape (ElementFx) and sound (SfxSynth `elem_<id>`):
##   pyre   Fire: hits on a Burning enemy build heat, at Tuning heat it DETONATES (damage, Burn on all near)
##   tide   Water: a wave: damage, Chill on all near, heals you
##   storm  Thunder: lightning on the enemy, forking to the nearest others; Shock on each
##   maw    Dark: an implosion where the enemy fell: damage, Weaken, restores HP
##   quake  Ground: a shockwave from your feet: damage and a stagger (never a boss's)
## Damage is a multiple of the triggering hit (or Strength when it had none), through `receive`, so wards,
## Exposed and a boss's break gauge all see it. Bursts never trigger more bursts or reactions of their own
## (no chains); each has a pause (Tuning.ELEMENT_BURSTS cd) so a swarm of hits can't machine-gun it.

const S := Enums.Status
const ELEMENT := {&"pyre": Enums.Element.FIRE, &"tide": Enums.Element.WATER, &"storm": Enums.Element.THUNDER,
	&"maw": Enums.Element.DARK, &"quake": Enums.Element.GROUND}


## Runs burst `id`. Returns true if it went off (heat building and cooldowns return false).
static func run(player: PlayerController, id: StringName, ctx: Dictionary) -> bool:
	if player == null or not Tuning.ELEMENT_BURSTS.has(id) or not player.is_inside_tree():
		return false
	var cfg: Dictionary = Tuning.ELEMENT_BURSTS[id]
	var now := Reactions.now()
	var key := StringName("burst_until_" + String(id))
	if now < float(player.get_meta(key, 0.0)):
		return false
	var foe: Combatant = BuildEvents.foe(ctx)
	if foe != null and not is_instance_valid(foe):
		foe = null
	if id == &"pyre":
		if foe == null or foe.is_dead():
			return false
		var heat := int(foe.get_meta(&"pyre_heat", 0)) + 1
		foe.set_meta(&"pyre_heat", heat)
		if heat < int(cfg.heat):
			return false
		foe.set_meta(&"pyre_heat", 0)
	player.set_meta(key, now + float(cfg.cd))
	var result: Dictionary = ctx.get("result", {})
	var hit_dmg := float(result.get("damage", 0))
	var base := (hit_dmg if hit_dmg > 0.0 else player.stats.strength * Tuning.REACTION_STR_BASIS) * float(cfg.mult)
	var origin: Vector3 = (foe.global_position if foe != null and foe.is_inside_tree() else player.global_position)
	if id == &"quake":
		origin = player.global_position
	var near := _near(player, origin, float(cfg.radius), foe)
	var victims: Array = near.duplicate()
	if foe != null and id != &"quake":
		victims.append(foe)
	var parent := player.get_parent()
	Sfx.play("elem_" + String(id), origin + Vector3(0, 1.0, 0), -1.0, 1.0, true)
	match id:
		&"pyre":
			for v in victims:
				_hit(player, v, base)
				player.inflict(v, S.BURN, base, false, false)
		&"tide":
			for v in victims:
				_hit(player, v, base)
				player.inflict(v, S.CHILL, base, false, false)
			player.heal(player.max_hp * float(cfg.heal))
		&"storm":
			var chain: Array = near.duplicate()
			chain.sort_custom(func(a, b): return a.global_position.distance_to(origin) < b.global_position.distance_to(origin))
			victims = ([foe] if foe != null else []) + chain.slice(0, int(cfg.jumps))
			for v in victims:
				_hit(player, v, base)
				player.inflict(v, S.SHOCK, base, false, false)
		&"maw":
			for v in victims:
				_hit(player, v, base)
				player.inflict(v, S.WEAKEN, base, false, false)
			player.heal(player.max_hp * float(cfg.heal))
		&"quake":
			for v in victims:
				_hit(player, v, base)
				if v is Enemy and not Reactions.is_big(v) and not v.is_dead() and (v as Enemy).can_be_stunned():
					(v as Enemy).stun(float(cfg.stagger), "Quaked!")
	if parent != null and parent.is_inside_tree():
		ElementFx.play(parent, id, origin, victims, float(cfg.radius))
	return true


static func _hit(player: PlayerController, who: Combatant, dmg: float) -> void:
	if who == null or who.is_dead():
		return
	who.receive({"damage": maxi(1, roundi(dmg)), "crit": false, "blocked": false, "reaction": true,
		"sfx": "impact_spirit"}, player)


## Living enemies within `radius` of `at` (not `except`).
static func _near(player: PlayerController, at: Vector3, radius: float, except: Combatant) -> Array:
	var out: Array = []
	for e in player.get_tree().get_nodes_in_group("enemies"):
		var c := e as Combatant
		if c != null and c != except and not c.is_dead() and c.global_position.distance_to(at) <= radius:
			out.append(c)
	return out
