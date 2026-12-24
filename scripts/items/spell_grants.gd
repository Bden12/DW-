class_name SpellGrants
extends RefCounted
## Step 155 (Builds B8, GDD 05/06/22): utility spells that come from gear. A piece of armor can carry one
## (GearItem.spell, saved by id); it is granted while the piece is worn. Never sold in shops: shop pieces
## have none. Relics grant one through RELIC (id -> spell id), ready for the universal relics of plan row B5.

## What each armor family can grant. Sage Boards own the whole list; the others a themed one or two.
const POOLS := {
	"Sage Board": [&"guard_up", &"quickstep", &"root_snare", &"purge", &"frost_breath"],
	"Bark Plate": [&"guard_up", &"root_snare"],
	"Tide Mail": [&"purge", &"frost_breath"],
	"Scout Board": [&"quickstep"],
	"Cinder Coat": [&"quickstep"],
	"Bulwark Board": [&"guard_up", &"purge"],
	# slot: Storm Harness
	"Storm Harness": [&"quickstep"],
	# slot: Gloam Shroud
	"Gloam Shroud": [&"root_snare"],
	# slot: Bloodrust Cage
	# slot: Catalyst Board
	"Catalyst Board": [&"frost_breath"],
	# slot: Siege Board
	"Siege Board": [&"guard_up"],
	# slot: Longsight Board
	"Longsight Board": [&"quickstep"],
}
## Relic id -> the spell it grants while it is the worn relic.
const RELIC := {}   # B5 fills this when the universal relics land, e.g. {&"some_relic": &"guard_up"}


static func valid(id: StringName) -> bool:
	return SliceContent.UTILITY_SPELLS.has(id)


## A saved id this family can carry (an unknown or removed one loads as none).
static func valid_for(family: String, id: StringName) -> bool:
	return POOLS.get(family, []).has(id)


## A drop's roll: "" most of the time for non-Sage families.
static func roll(rng: RandomNumberGenerator, family: String) -> StringName:
	var pool: Array = POOLS.get(family, [])
	if pool.is_empty() or rng.randf() >= float(Tuning.SPELL_GRANT_CHANCE.get(family, 0.0)):
		return &""
	return pool[rng.randi() % pool.size()]


static func describe(id: StringName) -> String:
	var s := SliceContent.spell(id)
	return "%s - %s" % [s.display_name, s.blurb]


## The two spell slots: each slot keeps its pick if that spell is on offer (form spells plus granted
## ones) and not already in the other slot; otherwise the form's own spell for that slot, otherwise the
## first one left. Unequipping the item that granted a pick therefore drops it back to a form spell.
static func resolve(form_ids: Array, granted: Array, picks: Array, slot_count: int = 2) -> Array[StringName]:
	var pool: Array = form_ids.duplicate()
	for g in granted:
		if not pool.has(g):
			pool.append(g)
	var out: Array[StringName] = []
	for i in slot_count:
		var pick: StringName = picks[i] if i < picks.size() else &""
		var choice: StringName = &""
		if pick != &"" and pool.has(pick) and not out.has(pick):
			choice = pick
		elif i < form_ids.size() and not out.has(form_ids[i]):
			choice = form_ids[i]
		else:
			for id in pool:
				if not out.has(id):
					choice = id
					break
		if choice != &"":
			out.append(choice)
	return out
