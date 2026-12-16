class_name WardDef
extends RefCounted
## The Gate Siege's wards (GDD 19, step 9) as data: six kinds, three tiers bought with sap, and a
## fork at tier 3 into one of two specialisations. `Ward` reads `stats()`; `GateSiege` reads the
## costs. Damage is a share of the target's max HP, so a ward keeps its worth as walkers level.

## Sap to reach tier 1, 2 and 3 (the fork). The starting 40 sap builds two tier-1 wards (GDD 19).
const COST := [20, 30, 50]
## Selling returns this share of everything spent on the ward.
const SELL_SHARE := 0.5
const ORDER: Array[StringName] = [&"frost", &"spark", &"ember", &"thorn", &"beacon", &"sentinel"]

## Per ward: name, the blue-white tint of its shots, what it does, and its stats by tier.
## `tiers` is [t1, t2, t3-base]; a fork overrides keys of the tier-3 stats.
## Keys: range (m), interval (s between pulses), dmg (share of target max HP), targets (how many
## it hits per pulse), stacks (status stacks per pulse), radius (area), jumps (spark), guards.
const DATA := {
	&"frost": {
		"name": "Frost Spire", "tint": Color(0.55, 0.85, 1.0), "attacks": true,
		"desc": "Chills everything in a ring; enough stacks turn to Numb.",
		"tiers": [
			{"range": 7.0, "interval": 1.2, "dmg": 0.0, "targets": 8, "stacks": 1},
			{"range": 8.5, "interval": 1.0, "dmg": 0.0, "targets": 10, "stacks": 1},
			{"range": 9.5, "interval": 1.0, "dmg": 0.0, "targets": 12, "stacks": 1},
		],
		"forks": {
			&"rime": {"name": "Rime", "desc": "Stronger slow: two stacks a pulse, Numb comes at once.",
				"over": {"stacks": 2, "interval": 0.8}},
			&"hail": {"name": "Hail", "desc": "Ice shards that also hit three walkers.",
				"over": {"dmg": 0.025, "targets": 3, "interval": 1.1}},
		},
	},
	&"spark": {
		"name": "Spark Coil", "tint": Color(0.75, 0.88, 1.0), "attacks": true,
		"desc": "A jumping bolt, short range; Shock stacks stagger.",
		"tiers": [
			{"range": 6.0, "interval": 1.4, "dmg": 0.05, "targets": 1, "jumps": 1, "stacks": 1},
			{"range": 6.5, "interval": 1.2, "dmg": 0.07, "targets": 1, "jumps": 2, "stacks": 1},
			{"range": 7.0, "interval": 1.2, "dmg": 0.08, "targets": 1, "jumps": 2, "stacks": 1},
		],
		"forks": {
			&"chain": {"name": "Chain", "desc": "The bolt jumps five times.", "over": {"jumps": 5}},
			&"overload": {"name": "Overload", "desc": "One big jolt that staggers.",
				"over": {"dmg": 0.22, "jumps": 0, "stacks": 3, "interval": 3.2}},
		},
	},
	&"ember": {
		"name": "Ember Brazier", "tint": Color(0.8, 0.9, 1.0), "attacks": true,
		"desc": "Lobs fire onto the lane: a burst that burns.",
		"tiers": [
			{"range": 9.0, "interval": 2.6, "dmg": 0.06, "radius": 2.2, "targets": 6, "stacks": 1},
			{"range": 10.0, "interval": 2.3, "dmg": 0.08, "radius": 2.5, "targets": 6, "stacks": 1},
			{"range": 10.5, "interval": 2.2, "dmg": 0.09, "radius": 2.6, "targets": 6, "stacks": 1},
		],
		"forks": {
			&"wildfire": {"name": "Wildfire", "desc": "Wider fields.", "over": {"radius": 4.2, "dmg": 0.08}},
			&"kiln": {"name": "Kiln", "desc": "One heavy burst.",
				"over": {"dmg": 0.28, "radius": 2.0, "interval": 4.2, "targets": 4}},
		},
	},
	&"thorn": {
		"name": "Thorn Snare", "tint": Color(0.7, 0.95, 0.85), "attacks": true,
		"desc": "Roots the walker furthest along its lane.",
		"tiers": [
			{"range": 6.5, "interval": 3.4, "dmg": 0.0, "targets": 1, "stacks": 1},
			{"range": 7.0, "interval": 3.0, "dmg": 0.0, "targets": 1, "stacks": 1},
			{"range": 7.5, "interval": 3.0, "dmg": 0.0, "targets": 1, "stacks": 1},
		],
		"forks": {
			&"bramble": {"name": "Bramble", "desc": "Roots up to four walkers.", "over": {"targets": 4}},
			&"spike": {"name": "Spike", "desc": "Roots and hurts.", "over": {"dmg": 0.12, "targets": 2}},
		},
	},
	&"beacon": {
		"name": "Beacon", "tint": Color(1.0, 0.98, 0.85), "attacks": false,
		"desc": "Lifts the power of wards near it by 20%.",
		"tiers": [
			{"range": 10.0, "power": 1.2, "nrange": 1.0, "nrate": 1.0},
			{"range": 12.0, "power": 1.2, "nrange": 1.0, "nrate": 1.0},
			{"range": 14.0, "power": 1.2, "nrange": 1.0, "nrate": 1.0},
		],
		"forks": {
			&"lens": {"name": "Lens", "desc": "Neighbours reach 25% further.", "over": {"nrange": 1.25}},
			&"rally": {"name": "Rally", "desc": "Neighbours pulse 20% faster.", "over": {"nrate": 0.8}},
		},
	},
	&"sentinel": {
		"name": "Sentinel Post", "tint": Color(0.6, 0.85, 1.0), "attacks": true,
		"desc": "Shard sentinels block the lane beside it and strike what they hold.",
		"tiers": [
			{"range": 5.2, "interval": 1.4, "dmg": 0.035, "targets": 2, "guards": 2},
			{"range": 5.5, "interval": 1.3, "dmg": 0.05, "targets": 2, "guards": 2},
			{"range": 5.75, "interval": 1.2, "dmg": 0.055, "targets": 2, "guards": 2},
		],
		"forks": {
			&"garrison": {"name": "Garrison", "desc": "Three sentinels.", "over": {"targets": 3, "guards": 3}},
			&"bulwark": {"name": "Bulwark", "desc": "Tougher sentinels: heavier blows, a wider hold.",
				"over": {"dmg": 0.09, "range": 6.9}},
		},
	},
}


static func has(id: StringName) -> bool:
	return DATA.has(id)


static func ward_name(id: StringName) -> String:
	return String(DATA[id].name)


static func attacks(id: StringName) -> bool:
	return bool(DATA[id].attacks)


## The forks of a ward: fork id -> {name, desc, over}.
static func forks(id: StringName) -> Dictionary:
	return DATA[id].forks


## Stats for a ward at a tier (1-3) and fork (&"" until tier 3 picks one).
static func stats(id: StringName, tier: int, fork: StringName = &"") -> Dictionary:
	var t: Array = DATA[id].tiers
	var s: Dictionary = (t[clampi(tier, 1, 3) - 1] as Dictionary).duplicate()
	if tier >= 3 and fork != &"" and (DATA[id].forks as Dictionary).has(fork):
		for k in DATA[id].forks[fork].over:
			s[k] = DATA[id].forks[fork].over[k]
	return s


## Sap to take a ward from `tier` to the next one.
static func cost_to(tier_next: int) -> int:
	return int(COST[clampi(tier_next, 1, 3) - 1])


## Everything spent to stand a ward at `tier`.
static func invested(tier: int) -> int:
	var total := 0
	for i in clampi(tier, 0, 3):
		total += int(COST[i])
	return total


static func sell_value(tier: int) -> int:
	return int(floor(invested(tier) * SELL_SHARE))
