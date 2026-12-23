class_name DeepFights
extends RefCounted
## What comes out of the walls on a trip down the Lantern Deep (step 408, GDD 20), in AmbushRoom's wave format. Everything
## burrows or rises: nothing drops from a mine's roof. The first stop is one wave, later ones two, the last stand three
## and ends on an Elite, or a Super Elite where the chart says something big sleeps (`den`). The same seed always rolls the same fights.

const OPENERS := [
	[[{"kind": "Siltmaw", "count": 1, "style": "burrow"}, {"kind": "Gristlehop", "count": 2, "style": "rise"}]],
	[[{"kind": "Gristlehop", "count": 4, "style": "rise"}]],
	[[{"kind": "Rustcarapace", "count": 1, "style": "burrow"}, {"kind": "Gristlehop", "count": 1, "style": "rise"}]],
	[[{"kind": "Siltmaw", "count": 2, "style": "burrow"}, {"kind": "Mirebulb", "count": 1, "style": "rise"}]],
]
const MIDS := [
	[[{"kind": "Gristlehop", "count": 3, "style": "rise"}],
		[{"kind": "Rustcarapace", "count": 1, "style": "burrow"}, {"kind": "Hexlantern", "count": 1, "style": "rise"}]],
	[[{"kind": "Siltmaw", "count": 2, "style": "burrow"}],
		[{"kind": "Gristlehop", "count": 2, "style": "rise"}, {"kind": "Mirebulb", "count": 1, "style": "rise"}]],
	[[{"kind": "Rustcarapace", "count": 1, "style": "burrow"}],
		[{"kind": "Siltmaw", "count": 1, "style": "burrow"}, {"kind": "Gristlehop", "count": 2, "style": "rise"}]],
	[[{"kind": "Gristlehop", "count": 2, "style": "rise"}, {"kind": "Siltmaw", "count": 1, "style": "burrow"}],
		[{"kind": "Rustcarapace", "count": 1, "style": "burrow"}, {"kind": "Mender", "count": 1, "style": "rise"}]],
]
const STANDS := [
	[[{"kind": "Siltmaw", "count": 3, "style": "burrow"}],
		[{"kind": "Gristlehop", "count": 3, "style": "rise"}, {"kind": "Hexlantern", "count": 1, "style": "rise"}],
		[{"kind": "Rustcarapace", "count": 1, "style": "burrow", "variant": Enums.Variant.ELITE}, {"kind": "Siltmaw", "count": 2, "style": "burrow"}]],
	[[{"kind": "Gristlehop", "count": 4, "style": "rise"}],
		[{"kind": "Rustcarapace", "count": 2, "style": "burrow"}, {"kind": "Mirebulb", "count": 1, "style": "rise"}],
		[{"kind": "Siltmaw", "count": 1, "style": "burrow", "variant": Enums.Variant.ELITE}, {"kind": "Gristlehop", "count": 2, "style": "rise"}]],
	[[{"kind": "Rustcarapace", "count": 1, "style": "burrow"}, {"kind": "Gristlehop", "count": 2, "style": "rise"}],
		[{"kind": "Siltmaw", "count": 3, "style": "burrow"}],
		[{"kind": "Gristlehop", "count": 1, "style": "rise", "variant": Enums.Variant.ELITE}, {"kind": "Rustcarapace", "count": 1, "style": "burrow"},
			{"kind": "Hexlantern", "count": 1, "style": "rise"}]],
]
## What the Drowned Gate's third lamp wakes (step 441).
const GATE_LAMP := [[{"kind": "Siltmaw", "count": 2, "style": "burrow"}, {"kind": "Gristlehop", "count": 2, "style": "rise"}],
	[{"kind": "Rustcarapace", "count": 1, "style": "burrow", "variant": Enums.Variant.ELITE}, {"kind": "Hexlantern", "count": 1, "style": "rise"}]]
## A colossus cave's last stand (step 477): it alone.
const COLOSSUS := "Wickgulper"
## Asleep in the dark pockets.
const LURKS := [
	[[{"kind": "Gristlehop", "count": 2, "style": "rise"}]],
	[[{"kind": "Siltmaw", "count": 2, "style": "burrow"}]],
	[[{"kind": "Siltmaw", "count": 1, "style": "burrow"}, {"kind": "Gristlehop", "count": 1, "style": "rise"}]],
	[[{"kind": "Rustcarapace", "count": 1, "style": "burrow"}]],
]


## {"stops": [waves for each stop], "stead": waves}. `first`: the ones your first trip always meets.
static func roll(seed_value: int, stops: int, first := false, den := false) -> Dictionary:
	if first:
		return {"stops": [OPENERS[0], MIDS[0]], "stead": STANDS[0]}
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 1
	var out: Array = [OPENERS[rng.randi_range(0, OPENERS.size() - 1)]]
	var start := rng.randi_range(0, MIDS.size() - 1)
	for i in stops - 1:      # round the list, so no two stops of a trip are the same fight
		out.append(MIDS[(start + i) % MIDS.size()])
	var stand: Array = STANDS[rng.randi_range(0, STANDS.size() - 1)]
	if den:
		stand = stand.duplicate(true)
		for entry: Dictionary in stand[-1]:
			if entry.get("variant", 0) == Enums.Variant.ELITE:
				entry.variant = Enums.Variant.SUPER_ELITE
	return {"stops": out, "stead": stand}


static func lurk(i: int) -> Array:
	return LURKS[i % LURKS.size()]
