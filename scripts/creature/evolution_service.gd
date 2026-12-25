class_name EvolutionService
## Checks evolution requirements and applies the permanent form change (GDD 02).


## `stats` is the player's current total StatBlock (form + level + purchases + gear).
static func is_met(req: EvolutionRequirement, p: PlayerProgress, stats: StatBlock) -> bool:
	match req.kind:
		EvolutionRequirement.Kind.LEVEL:
			return p.level >= req.amount
		EvolutionRequirement.Kind.TECH:
			return p.tech.get_tech(req.weapon_type) >= req.amount
		EvolutionRequirement.Kind.TECH_ANY:
			return req.weapon_types.any(func(t): return p.tech.get_tech(t) >= req.amount)
		EvolutionRequirement.Kind.BEST_TECH:   # step 399: a form's weapon group spans types, so any type counts
			return p.tech.best_tech() >= req.amount
		EvolutionRequirement.Kind.TECH_DOMINANT:
			return p.tech.get_tech(req.weapon_type) > 0.0 and p.tech.dominant_type() == req.weapon_type
		EvolutionRequirement.Kind.STAT:
			return stats.get_stat(req.stat) >= req.amount
		EvolutionRequirement.Kind.QUEST:
			return p.quests_done.has(req.id)
		EvolutionRequirement.Kind.DUNGEON_TIME:
			return p.dungeon_records.has(req.id) and p.dungeon_records[req.id].best_time <= req.amount
		EvolutionRequirement.Kind.DUNGEON_MODE:
			return p.dungeon_records.has(req.id) and p.dungeon_records[req.id].best_mode >= req.mode
		EvolutionRequirement.Kind.KILLS:
			return p.kills.get(req.id, 0) >= req.amount
		EvolutionRequirement.Kind.ITEM:
			# Boss materials (a Gloam Core) live in the bag's materials, other held items in items_held.
			return p.items_held.get(req.id, 0) > 0 or p.inventory.materials.get(req.id, 0) > 0
	return false


## Returns [met_count, total] for a progress bar.
static func progress(evo: EvolutionDef, p: PlayerProgress, stats: StatBlock) -> Array:
	var met := 0
	for r in evo.requirements:
		if is_met(r, p, stats):
			met += 1
	return [met, evo.requirements.size()]


static func can_evolve(evo: EvolutionDef, p: PlayerProgress, stats: StatBlock) -> bool:
	if evo.from_form != p.form_id or p.locked_forms.has(evo.to_form):
		return false
	if p.challenge != null and p.challenge.evolve_blocker() != "":   # step 545
		return false
	var pr := progress(evo, p, stats)
	return pr[0] == pr[1]


## Evolutions that start from the player's current form.
static func options(all: Array, p: PlayerProgress) -> Array:
	return all.filter(func(e): return e.from_form == p.form_id)


## Permanently evolves. Sibling branches from the same form are locked for good.
## Level, tech, gear and shards carry over (they live on PlayerProgress).
static func evolve(evo: EvolutionDef, all: Array, p: PlayerProgress, stats: StatBlock) -> bool:
	if not can_evolve(evo, p, stats):
		return false
	for other in options(all, p):
		if other.to_form != evo.to_form:
			p.locked_forms[other.to_form] = true
	p.form_id = evo.to_form
	return true
