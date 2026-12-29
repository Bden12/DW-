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
