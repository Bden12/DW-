class_name Loadouts
extends RefCounted
## Three saved sets of what you wear (step 382, GDD 06 "Loadouts"): weapon, Armor Core, Armor Board, both
## relics and both spells. Chips are not part of one: they stay in the gear they are socketed in.
##
## A slot of PlayerProgress.loadouts is null or {"gear": [weapon, core, board] GearItem or null,
## "names": [String x3], "relic": StringName, "relic2": StringName, "spells": [StringName x2]}. A name of ""
## means that slot was empty when saved, so wearing the loadout empties it. A piece that has left the bag
## keeps its name, so it can be named as gone.

const SLOTS := 3
const GEAR_LABELS := ["Weapon", "Armor Core", "Armor Board"]


static func get_slot(p: PlayerProgress, i: int) -> Variant:
	return p.loadouts[i] if i >= 0 and i < p.loadouts.size() else null


static func filled_count(p: PlayerProgress) -> int:
	return p.loadouts.filter(func(l): return l != null).size()


## Saves what the player wears now into slot `i`, over whatever was there.
static func store(player: PlayerController, i: int) -> void:
	var eq := player.progress.equipment
	var gear: Array = [eq.weapon, eq.core, eq.board]
	player.progress.loadouts[i] = {
		"gear": gear,
		"names": gear.map(func(g): return "" if g == null else g.full_name()),
		"relic": player.relic.id if player.relic else &"",
		"relic2": player.relic2.id if player.relic2 else &"",
		"spells": player.caster.slots.map(func(s): return s.id),
	}


## A saved piece still in the bag, or null.
static func _held(p: PlayerProgress, lo: Dictionary, s: int) -> GearItem:
	var g = lo.gear[s]
	return g if g != null and p.inventory.gear.has(g) else null


## The saved piece's name now (as saved if it has left the bag).
static func piece_name(p: PlayerProgress, lo: Dictionary, s: int) -> String:
	var g := _held(p, lo, s)
	return g.full_name() if g else String(lo.names[s])


static func relic_name(id: StringName) -> String:
	for r in SliceContent.known_relics():
		if r.id == id:
			return r.display_name
	return String(id)


static func spell_name(id: StringName) -> String:
	var s := SliceContent.spell(id)
	return s.display_name if s and s.display_name != "" else String(id)


## What wearing `lo` now would do, without doing it: {"gear": Equipment as it would be, "set_relic",
## "relic", "set_relic2", "relic2", "spells": [[slot, id]], "skipped": ["name (why)"]}. A piece that is gone
## or can't be used keeps what is worn in its place.
static func plan(player: PlayerController, lo: Dictionary) -> Dictionary:
	var p := player.progress
	var now := p.equipment
	var eq := Equipment.new()
	eq.weapon = now.weapon
	eq.core = now.core
	eq.board = now.board
	eq.relic = now.relic
	eq.relic2 = now.relic2
	var skipped: Array[String] = []
	for s in 3:
		if String(lo.names[s]) == "":
			if s == 1:
				eq.core = null
			elif s == 2:
				eq.board = null
			continue
		var g := _held(p, lo, s)
		if g == null:
			skipped.append("%s (gone)" % lo.names[s])
		elif Equipment.blocker(g, p) != "":
			skipped.append("%s (%s)" % [g.full_name(), Equipment.blocker(g, p)])
		elif s == 0:
			eq.weapon = g
		elif s == 1:
			eq.core = g
		else:
			eq.board = g

	var owned := RelicDef.owned_list(SliceContent.known_relics(), p)
	var out := {"gear": eq, "set_relic": false, "relic": null, "set_relic2": false, "relic2": null,
		"spells": [], "skipped": skipped}
	for n in [1, 2]:
		var key := "relic" if n == 1 else "relic2"
		var id: StringName = lo[key]
		if id == &"":
			out["set_" + key] = true
			eq.set(key, null)
			continue
		var found: RelicDef = null
		for r in owned:
			if r.id == id:
				found = r
		var why := ""
		if found == null:
			why = "not yours"
		elif n == 1 and (found.slot != 1 or not found.active_for(eq.weapon.weapon)):
			why = "doesn't fit a %s weapon" % Enums.WEAPON_TYPE_NAMES[eq.weapon.weapon.type]
		elif n == 2 and not RelicDef.slot2_open(p):
			why = "relic slot 2 is locked"
		if why != "":
			skipped.append("%s (%s)" % [relic_name(id), why])
			continue
		out["set_" + key] = true
		out[key] = found
		eq.set(key, found)

	var pool: Array = player.form.spells.duplicate()
	pool.append_array(eq.granted_spells())
	for slot in mini(lo.spells.size(), 2):
		var id: StringName = lo.spells[slot]
		if pool.has(id):
			out.spells.append([slot, id])
		else:
			skipped.append("%s (not one of your spells now)" % spell_name(id))
	return out


## Wears slot `i` through the player's own equip functions, gear first so granted spells are on offer.
## Returns what was skipped, as "name (why)"; everything else is applied.
static func apply(player: PlayerController, i: int) -> Array[String]:
	var lo = get_slot(player.progress, i)
	var none: Array[String] = []
	if lo == null:
		return none
	var what := plan(player, lo)
	var target: Equipment = what.gear
	var eq := player.progress.equipment
	var mp := player.caster.mp
	if target.weapon != player.weapon_item:
		player.equip_weapon(target.weapon)
	if target.core != eq.core:
		player.toggle_armor(target.core if target.core else eq.core)
	if target.board != eq.board:
		player.toggle_armor(target.board if target.board else eq.board)
	player.refresh_relics()
	if what.set_relic:
		player.set_relic(what.relic)
	if what.set_relic2:
		player.set_relic2(what.relic2)
	player.refresh_spells()
	for pick in what.spells:
		player.pick_spell(pick[0], pick[1])
	# A lower maximum between two swaps must not cost MP the finished loadout has room for.
	player.caster.mp = minf(mp, player.caster.max_mp)
	return what.skipped


## True when wearing slot `i` would change nothing and skip nothing.
static func is_worn(player: PlayerController, i: int) -> bool:
	var lo = get_slot(player.progress, i)
	if lo == null:
		return false
	var what := plan(player, lo)
	var eq := player.progress.equipment
	var t: Equipment = what.gear
	if not what.skipped.is_empty() or t.weapon != eq.weapon or t.core != eq.core or t.board != eq.board \
			or t.relic != player.relic and (t.relic == null or player.relic == null or t.relic.id != player.relic.id) \
			or t.relic2 != player.relic2 and (t.relic2 == null or player.relic2 == null or t.relic2.id != player.relic2.id):
		return false
	return what.spells.all(func(s): return s[0] < player.caster.slots.size() and player.caster.slots[s[0]].id == s[1])


# --- Pieces in a loadout ----------------------------------------------------------------

## The loadout numbers (1-3) that hold this piece.
static func numbers_of(p: PlayerProgress, g: GearItem) -> Array:
	var out: Array = []
	for i in p.loadouts.size():
		if p.loadouts[i] != null and p.loadouts[i].gear.has(g) and g != null:
			out.append(i + 1)
	return out


## The row tag, "LOADOUT 1" or "LOADOUT 1+3" ("" = in none).
static func badge(p: PlayerProgress, g: GearItem) -> String:
	var n := numbers_of(p, g)
	return "" if n.is_empty() else "LOADOUT " + "+".join(n.map(func(v): return str(v)))


## The sentence a sell, dismantle or destroy question adds ("" = in none).
static func note(p: PlayerProgress, g: GearItem) -> String:
	var n := numbers_of(p, g)
	if n.is_empty():
		return ""
	return "It is in loadout%s %s." % ["" if n.size() == 1 else "s", " and ".join(n.map(func(v): return str(v)))]
