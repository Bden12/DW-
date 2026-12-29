class_name Ordeals
extends RefCounted
## The Ordeals' rules (step 571, revision 1 O1; GDD 22 "Ordeals"): one optional challenge a region, at a landmark in its open field
## (the kit is scripts/world/ordeal.gd). Winning any one opens the keystones of every form tree; each pays ascendancy points, once,
## and its Hard version (Hard mode and up) once more. The points are Tuning's. Nothing here is lost by failing.
## A later region adds its row to LIST and nothing else: the blocker, the points, the pages and the quest log read it from there.
## What is won is `PlayerProgress.ordeals`: id -> 1 (won) or 2 (its Hard version too).

const LIST := [
	{"id": &"saltmere", "chapter": 0, "name": "The Tide Bell", "region": "Saltmere Flats",
		"where": "on the river's south bank in Saltmere Flats, beside the track west of the bridge",
		"tests": "parrying", "how": "Parry blow after blow without a slip to ring six drowned bells. Kills count for nothing.",
		"hard_how": "Faster, with longer chains, and red circles from the first bell to the last."},
	{"id": &"gloamfen", "chapter": 1, "name": "The Lantern Rite", "region": "Gloamfen", "cry": "The lanterns answer",
		"where": "at the south of Gloamfen, on the meadow west of the track, just before the boardwalk",
		"tests": "status combos", "how": "No blow marks a husk. Strike it beside one lantern, then beside a second before the first light goes out, and the combo cracks its shell.",
		"hard_how": "Two husks at once, thicker shells, less time to hold a light, and the lights move with every crack."},
	{"id": &"aetherworks", "chapter": 2, "name": "The Cold Core", "region": "Aetherworks Grounds", "cry": "The core wakes",
		"where": "in the Cargo Dock at the south of the Aetherworks, a few steps west of the arrival pad",
		"tests": "movement", "how": "Run the ring of plates over the pit, past the turning laser fences, and throw four breakers before the clock runs out. There is nothing to fight.",
		"hard_how": "Faster fences and more of them, grates that hold you half as long, and a shorter clock."},
	{"id": &"skyreach", "chapter": 3, "name": "The Star Stair", "region": "Skyreach Isles", "cry": "The orrery turns",
		"where": "on the landing isle at the south of the Skyreach, a few steps from where the portal sets you down",
		"tests": "all three: parrying, combos and movement", "how": "On each of three isles, parry the sealed guardian open, crack it with the combo it is named for before it seals again, then cross to the next.",
		"hard_how": "More parries to open each, less time while it is open, thicker shells, and plates that hold you half as long."},
]
## Feats that were only "beat this boss", dropped in step 571. A save from before keeps the points they gave (settle).
const OLD_FEATS := [&"leviathan", &"matriarch", &"zero"]


static func find(id: StringName) -> Dictionary:
	for o in LIST:
		if o.id == id:
			return o
	return {}


static func won(p: PlayerProgress, id: StringName, hard := false) -> bool:
	return int(p.ordeals.get(id, 0)) >= (2 if hard else 1)


static func any_won(p: PlayerProgress) -> bool:
	return LIST.any(func(o): return won(p, o.id))


## The ascendancy points the wins give.
static func points(p: PlayerProgress) -> int:
	var n := 0
	for o in LIST:
		n += (Tuning.ORDEAL_POINTS if won(p, o.id) else 0) + (Tuning.ORDEAL_HARD_POINTS if won(p, o.id, true) else 0)
	return n


## Writes a win down. The Hard version holds everything the first one asks, so it counts as both. Returns the new points (0: won before).
static func win(p: PlayerProgress, id: StringName, hard: bool) -> int:
	var before := points(p)
	p.ordeals[id] = maxi(int(p.ordeals.get(id, 0)), 2 if hard else 1)
	return points(p) - before


## May a form tree's keystones be bought?
static func keystones_open(p: PlayerProgress) -> bool:
	return p.keystones_kept or any_won(p)


## Why not ("" = they may): it says where to go.
static func keystone_blocker(p: PlayerProgress) -> String:
	return "" if keystones_open(p) else "win an Ordeal first: %s, %s" % [LIST[0].name, LIST[0].where]


## A save from before the Ordeals loses nothing: the points its boss feats gave stay, and a keystone owned keeps the rest open.
static func settle(p: PlayerProgress, owned_keystone: bool) -> void:
	p.old_feat_points = OLD_FEATS.filter(func(id): return Goals.is_done(p, Goals.find(id))).size()
	p.keystones_kept = owned_keystone
