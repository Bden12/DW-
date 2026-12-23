class_name QuestLog
extends RefCounted
## Region 1's story in seven steps (step 458, roadmap Phase 3 item 11): what to do next, who tells you why, and the page
## that remembers it. A step reads flags the game already keeps (quests_done, the Spire's record, deep_open); the only new
## ones are the talks and reaching the gate, also in quests_done. The words live here and nowhere else.

const CHAPTER := "The Drowned Light"
const KEEPER := &"q1_keeper"
const TAMSIN := &"q1_tamsin"
const GATE := &"q1_gate"
const TOLD := &"q1_told"
## What the Shardkeeper gives you for quieting the Spire (banked; the ledger pays for the fights themselves).
const TOLD_SHARDS := 300

## [id, the goal line, what the log says while it is next, what it says once done]
const STEPS := [
	[KEEPER, "Talk to the Shardkeeper", "The Shardkeeper tends the spring in the Frontier Camp, and wants a word with you.",
		"The sky is breaking, and what falls wakes things. Most of them wake sour. You didn't."],
	[TAMSIN, "Find Scout Tamsin in Saltmere", "Tamsin keeps watch on the far side of the Realm Portal, just inside Saltmere Flats.",
		"A Rotbloom has shut the Spire's gate: shards nobody gathered, gone sour in the drowned roots, and grown."],
	[GATE, "Reach the Drowned Spire's gate", "Follow the track: west, up past the marsh, then east along the river to the pass. Touch the waystone by the gate.",
		"You found the gate, and woke what was sleeping on it."],
	[GateSiege.FLAG, "Break the Rotbloom at the gate", "Touch the waystone, build wards beside the red lanes and keep the Wardheart standing.",
		"The Rotbloom withered. The gate stands open."],
	[Goals.SPIRE, "Quiet the Drowned Spire", "Something under the Spire is souring the water. Go down and end it.",
		"The Spire Leviathan is gone, and the humming has stopped."],
	[TOLD, "Tell the Shardkeeper it is done", "The spring will have felt it. Go back to camp and talk to the Shardkeeper.",
		"The spring runs clear, but the sky is still falling. The portal opens on Gloamfen now."],
	[&"deep", "Find the old mine under the Spire", "Lamps creak somewhere below the Spire's lever room, where the floor gave way.",
		"The way down into the Lantern Deep. Someone has kept a lamp lit at the bottom."],
]
## Steps you can walk past: getting further along the road settles the ones before.
const ROAD := [GATE, GateSiege.FLAG, Goals.SPIRE]

const KEEPER_PAGES := [
	"\"There you are. The spring has been restless since you landed. Let me look at you... Yes. Awake, and not sour. That is rare.\"",
	"\"The sky is breaking, a little more each night. Something up there took hold of it long ago, and what it cannot keep falls as shards. Where they land, things wake.\"",
	"\"Most wake sour. The water under the Drowned Spire turned first, and now something has grown over its gate. Scout Tamsin is watching it, through the portal in Saltmere. Find Tamsin. And bring me the shards you gather: I can make you stronger.\"",
]
const TAMSIN_PAGES := [
	"\"The Shardkeeper sent you? Good. I have been out here counting packs for a week, and the count only goes up.\"",
	"\"It is called a Rotbloom. Shards fell among the drowned roots at the Spire's gate and nobody gathered them. They soured, and they grew. Now it calls the valley's own creatures in and marches them.\"",
	"\"Touch the waystone by the gate and it will come for you. Build wards beside its lanes and keep the Wardheart standing. The track winds: west, up past the marsh, then east along the river. Shout if you need directions. I have plenty.\"",
]
const TOLD_PAGES := [
	"\"Listen. ...Nothing. The Spire has hummed for as long as I have tended this spring, and it stopped the hour you came back.\"",
	"\"You did a kind thing down there, as well as a hard one. But look up. The shards are still falling. Whatever took the sky has not noticed you yet. It will.\"",
	"\"The portal opens on Gloamfen now, when you are ready. And Tamsin swears there are lamps creaking in the old mine, under the Spire's lever room. Nobody should be down there. Take these, and go and see.\"",
]


static func is_done(p: PlayerProgress, id: StringName) -> bool:
	match id:
		Goals.SPIRE: return p.dungeon_records.has(Goals.SPIRE)
		&"deep": return p.deep_open
	return p.quests_done.has(id)


static func is_past(p: PlayerProgress, i: int) -> bool:
	if is_done(p, STEPS[i][0]):
		return true
	return ROAD.any(func(id): return is_done(p, id) and i < index_of(id))


static func index_of(id: StringName) -> int:
	for i in STEPS.size():
		if STEPS[i][0] == id:
			return i
	return -1


## The step you are on ([] once the chapter is over).
static func current(p: PlayerProgress) -> Array:
	for i in STEPS.size():
		if not is_past(p, i):
			return STEPS[i]
	return []


## What the HUD's line says in place of goal `g` ("" = leave the goal). A pinned goal, the First steps and a goal waiting
## to be claimed come first.
static func line(p: PlayerProgress, g: Dictionary) -> String:
	var step := current(p)
	if step.is_empty():
		return ""
	if not g.is_empty() and (g.id == p.goal_pinned or g.id in Goals.FIRST_STEPS or Goals.is_done(p, g)):
		return ""
	return step[1]


## What someone has to tell you now: {"pages", "flag", "reply"}, or {} for nothing new. `who` = "keeper" or "tamsin".
static func beat(p: PlayerProgress, who: String) -> Dictionary:
	if who == "tamsin":
		if not p.quests_done.has(TAMSIN) and not is_done(p, GateSiege.FLAG) and not is_done(p, Goals.SPIRE):
			return {"pages": TAMSIN_PAGES, "flag": TAMSIN, "reply": "I'll break it"}
	elif is_done(p, Goals.SPIRE):
		if not p.quests_done.has(TOLD):
			return {"pages": TOLD_PAGES, "flag": TOLD, "reply": "I'll go and see"}
	elif not p.quests_done.has(KEEPER):
		return {"pages": KEEPER_PAGES, "flag": KEEPER, "reply": "I'll find Tamsin"}
	return {}


## Heard to the end: returns the shards it paid (banked), once.
static func hear(p: PlayerProgress, flag: StringName) -> int:
	if p.quests_done.has(flag):
		return 0
	p.quests_done[flag] = true
	if flag != TOLD:
		return 0
	p.quests_done[KEEPER] = true
	p.shards_banked += TOLD_SHARDS
	return TOLD_SHARDS


## A save from before step 458 that has cleared the Spire heard all this long ago (nothing paid). One that hasn't picks
## the chapter up where it stands.
static func settle(p: PlayerProgress) -> void:
	if is_done(p, Goals.SPIRE):
		for f in [KEEPER, TAMSIN, GATE, TOLD]:
			p.quests_done[f] = true
