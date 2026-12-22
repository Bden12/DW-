class_name Rampage
## The Rampager (GDD 08 Rampaging Elite): an Elite brute that goes berserk at every other enemy
## near it. Each different enemy it hits teaches it one of that enemy's telegraphed specials (it
## keeps its own and cycles through them) and a random Elite trait it doesn't have, up to MAX_GAINS.
## Its specials are only used on players; on other enemies it fights with its basic blow.

const TITLE := "Rampaging"
const WAKE_RANGE := 34.0       # idle until a player is this close, so it doesn't clear the field alone
const PREY_RANGE := 14.0       # it goes for the nearest other enemy within this
const MAX_GAINS := 3
const ENEMY_DMG := 0.6         # its blows on other enemies (they are meant to survive a few)
const LEVEL_BONUS := 1
const GROW_PER_KILL := 0.09    # each enemy it kills makes it this much bigger (of its starting size)
const MAX_GROW_KILLS := 8      # growth stops here (+72%)
## The specials it can learn, with the profile keys each one reads.
const SPECIAL_KEYS := {
	"pounce": ["relay_gap", "relay_range", "relay_max"],
	"roll": ["roll_speed", "dazed", "bounce_max", "stomp_range", "stomp_radius", "stomp_tell"],
	"slam": ["open_time", "slam_ahead", "slam_mult", "slam_radius"],
	"jet": ["jet_length", "jet_mult", "jet_push", "jet_recover", "jet_width"],
	"bulbs": ["combo_delay", "patterns", "trail_count", "trail_gap", "trail_tell"],
}
const BASE_KEYS := ["special", "special_range", "special_cd", "tell"]
const RAGE := Color(1.0, 0.35, 0.15)
const AURA_ENERGY := 5.0       # its red-orange aura (an Elite's gold one is 3.5, range 2.5)
const AURA_RANGE := 4.0
const ANNOUNCE := "A Rampaging %s is tearing through the packs nearby. It grows with every kill: reach it before it feeds."


## Any ordinary kind can rampage; bosses, leaders, plants, burrowers and mimics cannot (they
## cannot go looking for prey).
static func can_rampage(kind: String) -> bool:
	if not SliceContent.ENEMIES.has(kind):
		return false
	var d: Dictionary = SliceContent.enemy_data(kind)
	var p: Dictionary = EnemyProfiles.of(kind)
	return d.get("boss", "") == "" and d.role != "commander" and not p.get("underling", false) \
		and not p.get("rooted", false) and p.get("pattern", "") not in ["burrow", "mimic", "rooted", "post", "command"]


## A Rampager of `kind` (a free Enemy; the caller adds it to the scene).
static func make(kind: String, p_level: int, p_mode: Enums.Mode, seed_value: int = 0,
		p_overload: int = 0) -> Enemy:
	var e := Enemy.new()
	e.overload = p_overload
	e.title = TITLE
	e.setup(kind, p_level + LEVEL_BONUS, Enums.Variant.ELITE, seed_value, p_mode, 0)
	e.make_rampager()
	return e


## Its own special's numbers, whatever the kind (kept so the rotation can come back to it).
static func own_ability(e: Enemy) -> Dictionary:
	var out := ability_of(e)
	for k in BASE_KEYS:
		if e.profile.has(k):
			out[k] = e.profile[k]
	return out


## What a victim could teach: its special's keys, or {} if it has none we can use.
static func ability_of(victim: Enemy) -> Dictionary:
	var sp: String = str(victim.profile.get("special", ""))
	if not SPECIAL_KEYS.has(sp):
		return {}
	var out := {}
	for k in BASE_KEYS + SPECIAL_KEYS[sp]:
		if victim.profile.has(k):
			out[k] = victim.profile[k]
	if sp == "pounce":
		out["relay_max"] = 0   # no relay: it has no pack to lead
	return out


## True if `v` can be attacked (and may teach something).
static func is_prey(host: Enemy, v: Node) -> bool:
	var e := v as Enemy
	return e != null and e != host and not e.is_dead() and not e.rampager and e.boss_rank == "" \
		and e.hit_radius() > 0.0 and e.role != "commander" and not e.profile.get("underling", false)


## The nearest other enemy in reach of its rage, or null.
static func prey(host: Enemy) -> Enemy:
	var best: Enemy = null
	var best_d := PREY_RANGE
	for n in host.get_tree().get_nodes_in_group("enemies"):
		if not is_prey(host, n):
			continue
		var d := host.global_position.distance_to((n as Node3D).global_position)
		if d < best_d:
			best_d = d
			best = n
	return best


## Traits it could still take.
static func free_traits(host: Enemy) -> Array:
	return EliteTraits.Trait.values().filter(func(t): return not host.traits.has(t))


## Its blow landed on `victim`: the first time it hits each kind it learns something.
## Returns what it gained ("" if nothing).
static func on_hit(host: Enemy, victim: Enemy) -> String:
	if host.rampage_gains >= MAX_GAINS or host.rampage_seen.has(victim.kind):
		return ""
	host.rampage_seen.append(victim.kind)
	host.rampage_gains += 1
	var parts: Array = []
	var ab := ability_of(victim)
	if not ab.is_empty() and not host.rampage_abilities.any(func(a): return a.special == ab.special):
		host.rampage_abilities.append(ab)
		parts.append(str(ab.special).capitalize())
	var pool := free_traits(host)
	if not pool.is_empty():
		var t: int = pool[host.rng.randi() % pool.size()]
		host.gain_trait(t)
		parts.append(EliteTraits.NAMES[t])
	if parts.is_empty():
		return ""
	var text := "Gained: " + ", ".join(parts)
	host.popup_text(text, RAGE.lightened(0.3))
	host.refresh_plate()
	return text


## It killed another enemy: it swells (its hit size, nameplate and reach grow with it).
static func on_kill(host: Enemy) -> void:
	if host.rampage_kills >= MAX_GROW_KILLS:
		return
	host.rampage_kills += 1
	host.grow_to(host.rampage_base_scale * (1.0 + GROW_PER_KILL * host.rampage_kills))
	host.popup_text("Bigger!", RAGE.lightened(0.3))
