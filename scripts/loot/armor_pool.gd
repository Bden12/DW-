class_name ArmorPool
## Which armor families a save can find, and how often (step 510, docs/PLAN-armor-builds.md). The families added after the
## first six open with the first Spire Leviathan clear, as relic slot 2 does; from then on each region's drops lean to
## its own two (RegionDef.armor).

const ORIGINAL := ["Bark Plate", "Tide Mail", "Cinder Coat", "Scout Board", "Sage Board", "Bulwark Board"]


## The families open to `p` (null: the first six), in SliceContent.ARMOR_FAMILIES order.
static func open(p: PlayerProgress) -> Array:
	return SliceContent.ARMOR_FAMILIES if p != null and RelicDef.slot2_open(p) else ORIGINAL


## A region's favourites that exist in this build.
static func favourites(region: RegionDef) -> Array:
	return region.armor.filter(func(f): return SliceContent.ARMOR_FAMILIES.has(f)) if region != null else []


## Family -> weight for a drop in `region`. Empty until the new families open: an even pick of the first six.
static func weights(p: PlayerProgress, region: RegionDef) -> Dictionary:
	var out := {}
	var fams := open(p)
	if fams == ORIGINAL:
		return out
	var liked := favourites(region)
	for f in fams:
		out[f] = Tuning.ARMOR_FAVOURITE_WEIGHT if liked.has(f) else 1
	return out


## One family by its weights, on one roll of `rng` (so a seeded drop without weights rolls as it always did).
static func pick(rng: RandomNumberGenerator, w: Dictionary = {}) -> String:
	if w.is_empty():
		return ORIGINAL[rng.randi() % ORIGINAL.size()]
	var total := 0
	for f in w:
		total += int(w[f])
	var r := rng.randi() % total
	for f in w:
		r -= int(w[f])
		if r < 0:
			return f
	return ORIGINAL[0]
