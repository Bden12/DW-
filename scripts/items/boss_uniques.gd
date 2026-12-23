class_name BossUniques
extends RefCounted
## Step 206 (grind pass, GDD 06 Relics): each boss has its own unique relics (SliceContent.relics, `boss` set) that
## drop on its kill: Tuning.BOSS_UNIQUE_CHANCE by mode (mini-bosses x MINI_MULT), plus a pity per boss that resets
## when one drops. Only uniques you don't have can drop; once a boss's are all found it stops rolling, so the chase ends.


## Mini-bosses roll at Tuning.BOSS_UNIQUE_MINI_MULT (the kill passes its own rank; this list is for the Compendium).
const MINI: Array[StringName] = [&"sluiceguard", &"thornwarden", &"patient_nine", &"custodian", &"wickgulper"]


## The uniques of a boss (by its Goals kill key).
static func of_boss(boss: StringName) -> Array:
	return SliceContent.relics().filter(func(r): return r.boss == boss)


## The kill key of the boss whose name is `kind` (an Enemy's kind), or &"" if it has no uniques.
static func boss_for_kind(kind: String) -> StringName:
	for r in SliceContent.relics():
		if r.boss != &"" and r.boss_name == kind:
			return r.boss
	return &""


## Every boss with uniques, in relic order (the collection page).
static func bosses() -> Array:
	var out: Array = []
	for r in SliceContent.relics():
		if r.boss != &"" and not out.has(r.boss):
			out.append(r.boss)
	return out


static func missing(p: PlayerProgress, boss: StringName) -> Array:
	return of_boss(boss).filter(func(r): return not p.relics_found.has(r.id))


## This kill's chance (0 when nothing is left to find).
static func chance(p: PlayerProgress, boss: StringName, mode: Enums.Mode, p_mini: bool) -> float:
	if missing(p, boss).is_empty():
		return 0.0
	var c: float = Tuning.BOSS_UNIQUE_CHANCE[int(mode)] * (Tuning.BOSS_UNIQUE_MINI_MULT if p_mini else 1.0)
	return minf(1.0, c + Tuning.BOSS_UNIQUE_PITY * int(p.unique_pity.get(boss, 0)))


## Rolls a kill of `boss`. Returns the RelicDef found (now owned) or null; a miss raises that boss's pity.
static func roll(rng: RandomNumberGenerator, p: PlayerProgress, boss: StringName, mode: Enums.Mode, p_mini: bool) -> RelicDef:
	var c := chance(p, boss, mode, p_mini)
	if c <= 0.0:
		return null
	if rng.randf() >= c:
		p.unique_pity[boss] = int(p.unique_pity.get(boss, 0)) + 1
		return null
	var left := missing(p, boss)
	var r: RelicDef = left[rng.randi() % left.size()]
	p.relics_found[r.id] = true
	p.unique_pity[boss] = 0
	return r
