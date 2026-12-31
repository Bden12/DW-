class_name QuestLog
extends RefCounted
## The story, a chapter a region (steps 458, 476, 478 and 479, roadmap Phase 3 item 11): what to do next, who tells you why, and the
## page that remembers it. A step reads flags the game already keeps (quests_done, the dungeons' records, deep_open); the only
## new ones are the talks, reaching a gate, Gloamfen's idols and the Aetherworks' relays, also in quests_done. The words live here and nowhere else.
## To add a chapter: its steps, road and pages, a row in CHAPTERS, its talks in `beat`, its reward in PAID, its gate in GATES, its scout
## in SCOUTS, a line in `settle`.

const KEEPER := &"q1_keeper"
const TAMSIN := &"q1_tamsin"
const GATE := &"q1_gate"
const TOLD := &"q1_told"
const WREN := &"q2_wren"
const IDOLS := &"q2_idols"
const GATE2 := &"q2_gate"
## Region -> the flag its siege sets as it wakes.
const GATES := {&"saltmere_flats": GATE, &"gloamfen": GATE2, &"aetherworks": GATE3}
## Who `beat` knows a scout as.
const SCOUTS := {"Scout Tamsin": "tamsin", "Scout Wren": "wren", "Scout Imre": "imre", "Aurelle, a Celestial": "aurelle"}
const SIEGE2 := &"siege_gloamfen"
const HOLLOW := Goals.HOLLOW
const TOLD2 := &"q2_told"
const IMRE := &"q3_imre"
const RELAYS := &"q3_relays"
const GATE3 := &"q3_gate"
const SIEGE3 := AetherworksField.SIEGE_FLAG
const CRUCIBLE := AetherworksField.CRUCIBLE_ID
const TOLD3 := &"q3_told"
const AURELLE := &"q4_aurelle"
const HOOK := SkyreachField.TRIAL_FLAG
const SUN := SkyreachField.SEAL_DAWN
const MOON := SkyreachField.SEAL_MOONWELL
const STAR := SkyreachField.SEAL_STARFALL
const CITADEL := SkyreachField.CITADEL_ID
const TOLD4 := &"q4_told"   # the ending
## What the Shardkeeper gives you at a chapter's end (banked; the ledger pays for the fights themselves).
const TOLD_SHARDS := 300
const PAID := {TOLD: TOLD_SHARDS, TOLD2: 600, TOLD3: 1000, TOLD4: 2000}

## Saltmere, "The Drowned Light". [id, the goal line, what the log says while it is next, what it says once done]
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
## Steps nobody has to take (step 550): they stay in the log, but the road on to the next region leads the goal line.
const ERRANDS: Array[StringName] = [&"deep"]
## Steps you can walk past: getting further along the road settles the ones before.
const ROAD := [GATE, GateSiege.FLAG, Goals.SPIRE]

## Gloamfen, "What the Mere Swallowed".
const STEPS2 := [
	[WREN, "Take the portal to Gloamfen and find Wren", "Wren is camped in the stilt village, north along the boardwalk from Gloamfen's portal.",
		"Stilthome was a village of healers. A shard fell in the mere, the water turned, and they left."],
	[IDOLS, "Light the three Bloom Idols", "North to the lilies, west into the Tanglewood, east to the spore flats. Clear each idol's guards and touch it, all three in one visit.",
		"Three lights over bad water, and the causeway rose."],
	[GATE2, "Reach the Hollow's gate", "Cross the causeway to the dead tree in the north-east, and touch the waystone by its gate.",
		"There is a door in the dead tree, and something was waiting on the step."],
	[SIEGE2, "Break the blight at the gate", "Touch the waystone, build wards beside the red lanes and keep the Wardheart standing. One lane floods each wave from the third.",
		"The blight let go. The gate stands open."],
	[HOLLOW, "Quiet Blightroot Hollow", "Something under the tree croaks at night, and the houses shake. Go down and find it.",
		"The Gloam Matriarch is at rest, and the mere is clearing."],
	[TOLD2, "Tell the Shardkeeper about the Hollow", "Go back to camp and talk to the Shardkeeper.",
		"She drank the rot so the fen would not drown in it. The portal opens on the Aetherworks now."],
]
const ROAD2 := [IDOLS, GATE2, SIEGE2, HOLLOW]
## The Aetherworks, "The One They Left".
const STEPS3 := [
	[IMRE, "Find Scout Imre at the Field Office", "Imre has a room on the Cargo Dock, just in from the Aetherworks portal.",
		"The founders gathered shards here, and learned to wake creatures on purpose. Then it soured, and they locked the doors."],
	[RELAYS, "Wake the three power relays", "West to the Gardens, north to the Test Range, east to the Reactor Yard. Each one wakes its guards. Light all three in one visit.",
		"Three relays humming. The blast doors have power for the first time in years."],
	[GATE3, "Reach the Crucible's blast doors", "Take the service lane up the east edge from the Reactor Yard, and touch the waystone by the doors.",
		"The doors knew you were there. So did everything else."],
	[SIEGE3, "Break the Lockdown", "Touch the waystone, build wards beside the amber lanes and keep the Wardheart standing. The switch by each lane raises a fence across it.",
		"The last order has run out. The blast doors stand open."],
	[CRUCIBLE, "Quiet the Crucible", "Something under the dome has been awake since the founders left. Go down and find it.",
		"Specimen Zero is at rest, and the harness is off."],
	[TOLD3, "Tell the Shardkeeper about the Crucible", "Go back to camp and talk to the Shardkeeper.",
		"The founders left one behind. The portal opens on the Skyreach Isles now, where the shards fall from."],
]
const ROAD3 := [RELAYS, GATE3, SIEGE3, CRUCIBLE]
## The Skyreach, "The Hand That Held the Sky". The Moon and Star seals come in either order, so neither is on the road.
const STEPS4 := [
	[AURELLE, "Speak to Aurelle in the Skyreach", "Aurelle waits on the isle where the portal sets you down.",
		"The Zenith Sovereign loved the sky too well to let any of it set. What it could not hold fell as shards."],
	[HOOK, "Win the Starhook", "Take it from the altar on the isle west of the hub, and pass its three rooms.",
		"A hook, for crossing a sky that is mostly gaps."],
	[SUN, "Win the Sun seal", "Follow the star anchors north from the hub to the Dawn Sanctum. The Solarch keeps the seal, and the Sunlens.",
		"The sun over the Dawn Sanctum went down, for the first time in an age."],
	[MOON, "Win the Moon seal", "The Sunlens fades the veil on the Moon's bridge. The Lunarch keeps the Moonwell Sanctum. The Star seal can come first if you like.",
		"The tide has gone out in the Moonwell."],
	[STAR, "Win the Star seal", "The Sunlens fades the veil on the Star's bridge. The Astrarch keeps the Starfall Sanctum.",
		"The stars over Starfall have stopped falling."],
	[CITADEL, "Enter the Orrery Citadel", "Its gate stands open on the north rim of the Skyreach hub, under the great orrery, and it is marked on your map. The Zenith Sovereign is at the top.",
		"The Zenith Sovereign let go, and the orrery stopped."],
	[TOLD4, "Go home", "The Shardkeeper asked to be told this one in person.",
		"The sky is quiet, and nobody is throwing it down any more."],
]
## Stands in for the citadel's step until its gate has opened before you (step 673).
const HOME_WITH_SEALS := [CITADEL, "Bring the three seals to the hub", "The Sun, Moon and Star seals are yours. Go back to the hub in the Skyreach Isles.",
	"The Zenith Sovereign let go, and the orrery stopped."]
const ROAD4 := [HOOK, SUN, CITADEL]
## In order. A later chapter leads as soon as any of its steps is done, so the last errand of the one before never holds it up.
const CHAPTERS := [
	{"title": "The Drowned Light", "steps": STEPS, "road": ROAD, "after": &""},
	{"title": "What the Mere Swallowed", "steps": STEPS2, "road": ROAD2, "after": Goals.SPIRE},
	{"title": "The One They Left", "steps": STEPS3, "road": ROAD3, "after": HOLLOW},
	{"title": "The Hand That Held the Sky", "steps": STEPS4, "road": ROAD4, "after": CRUCIBLE},
]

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
	"\"Tamsin swears there are lamps creaking in the old mine, under the Spire's lever room. Nobody should be down there, and it will keep. But the portal opens on Gloamfen now, and Scout Wren is waiting on the other side. Take these, and go and see.\"",
]
const WREN_PAGES := [
	"\"Tamsin's friend? Then mind the third plank. This is Stilthome. It was a village once: healers, mostly, and a clean pond with small frogs in it. I sleep in somebody's kitchen.\"",
	"\"Then a shard fell in the mere. The water turned and the people left. The frogs stayed. See the dead tree, off to the north-east? The Hollow is under it, and so is whatever turned the water. It croaks at night, and the houses shake.\"",
	"\"There is no way over while the moat is up. The healers left three Bloom Idols, north, west and east, each at the end of a bad jump. Clear the guards and light it. Light all three and the water lets you by.\"",
]
const TOLD2_PAGES := [
	"\"You are quiet. Sit by the water a moment. Wren sent word ahead of you: the mere is clearing, and something small is singing in it.\"",
	"\"She was a frog, you know. The smallest one there. She swallowed a shard, and year after year she drank the rot, so the fen would not drown in it. You did not kill a monster. You let somebody put down something heavy.\"",
	"\"Shards fall where they fall. That is weather. But past the fen there is a place where people gathered them up, locked the doors and learned to make creatures on purpose. The portal opens on the Aetherworks now. Scout Imre is at the dock. Go carefully.\"",
]
const IMRE_PAGES := [
	"\"You're the one from the fen. Wren's letter got here first. Come in, and wipe your feet: I have one clean room and I am fond of it.\"",
	"\"This is the Aetherworks. The founders built it before they built your camp. They wanted creatures to wake on purpose, so they gathered up shards and tried. It worked once. I have read what they wrote that week, and nobody sounds happy. Then the aether soured, and they locked the doors and left.\"",
	"\"Something under the dome is still awake. I feel it through the floor, about suppertime. Three power relays run the blast doors: west in the Gardens, north on the Test Range, east in the Reactor Yard. Wake one and you wake the robots that guard it. Don't take it to heart. Nobody ever told them they could stop.\"",
]
const TOLD3_PAGES := [
	"\"Imre says the floor has stopped shaking. Sit down. There is something I should have told you before you went.\"",
	"\"I knew the founders. When they left that place they carried out the lamps and the little drones, and built this camp beside a spring they swore never to touch. They told me nothing had been left behind. I believed them, because I wanted to. It woke the way you did. But it woke in a harness, and you woke under the sky. That is all the difference there is.\"",
	"\"I told you once that whatever took the sky had not noticed you. It has now. The portal opens on the Skyreach Isles, where the shards fall from. Three Royals keep them, and above the Royals sits the one who took it all. Take these. And come home after. I would like to be told this one in person.\"",
]
const AURELLE_PAGES := [
	"\"You came up by the door. Most things only ever leave here the other way. Forgive me for staring. I have watched shards fall all my life, and never once saw where one landed.\"",
	"\"All of this was the sky. We kept a great orrery that turned the stars, slowly, as you would wind a clock. Then one of us loved the light too well to let any of it set. The Zenith Sovereign closed a hand on the sky, and turned the orrery faster to hold it. The light ground down to shards, and the shards fell between its fingers.\"",
	"\"Three Royals kept the watch: Sun, Moon and Star. They have soured, and each still wears a seal. The Citadel opens to all three. Begin with the altar to the west, and win the Starhook. You will want it. The sky is mostly gaps now.\"",
]
const TOLD4_PAGES := [
	"\"You came home. No, don't tell me yet. Come and look at the spring.\"",
	"\"It is flat. All the years I have tended it, there was a ring on the water every time a shard came down somewhere. I thought that was simply what water did.\"",
	"\"There will be more. What was shaken loose is still up there, and it will come down when it comes down. But nobody is throwing it any more. That is only weather, and we can live with weather.\"",
	"\"You had the whole sky in reach, you know. You let it go, and came back here to tell somebody. I said on the first day that waking without going sour was rare. I never knew what it was for. I think it was for that.\"",
	"\"Now go and rest. The Mode Stone woke when the orrery stopped, but it will keep. And if you hear a bell in the night, from somewhere under the Spire, then your ears are better than mine, and we will talk about it in the morning.\"",
]


static func is_done(p: PlayerProgress, id: StringName) -> bool:
	match id:
		Goals.SPIRE, HOLLOW, CRUCIBLE, CITADEL: return p.dungeon_records.has(id)
		&"deep": return p.deep_open
	return p.quests_done.has(id)


## Step `i` of chapter `c` is behind you: done, or something further along its road is.
static func is_past(p: PlayerProgress, i: int, c := 0) -> bool:
	var steps: Array = CHAPTERS[c].steps
	if is_done(p, steps[i][0]):
		return true
	return CHAPTERS[c].road.any(func(id): return is_done(p, id) and i < index_of(id, c))


static func index_of(id: StringName, c := 0) -> int:
	var steps: Array = CHAPTERS[c].steps
	for i in steps.size():
		if steps[i][0] == id:
			return i
	return -1


## What the log page is called: the chapter's name while there is only one to read.
static func page_title(p: PlayerProgress) -> String:
	return "Quest log" if is_open(p, 1) else CHAPTERS[0].title


## Its region is open to you.
static func is_open(p: PlayerProgress, c: int) -> bool:
	return CHAPTERS[c].after == &"" or is_done(p, CHAPTERS[c].after)


## Something of the chapter that opens `after` that dungeon is done.
static func begun(p: PlayerProgress, after: StringName) -> bool:
	return CHAPTERS.any(func(ch): return ch.after == after and ch.steps.any(func(s): return is_done(p, s[0])))


static func is_over(p: PlayerProgress, c: int) -> bool:
	return range(CHAPTERS[c].steps.size()).all(func(i): return is_past(p, i, c))


## Only errands are left of it (step 550): it no longer holds the goal line.
static func is_told(p: PlayerProgress, c: int) -> bool:
	return range(CHAPTERS[c].steps.size()).all(func(i): return is_past(p, i, c) or CHAPTERS[c].steps[i][0] in ERRANDS)


## The chapter you are in: the furthest one you have begun and not finished, else the first unfinished one that is open, else one
## with an errand left (-1: none).
static func chapter(p: PlayerProgress) -> int:
	var first := -1
	var errand := -1
	for c in CHAPTERS.size():
		if not is_open(p, c) or is_over(p, c):
			continue
		if is_told(p, c):
			errand = c if errand < 0 else errand
		elif first < 0 or CHAPTERS[c].steps.any(func(s): return is_done(p, s[0])):
			first = c
	return first if first >= 0 else errand


## The step you are on ([] once the story so far is told).
static func current(p: PlayerProgress) -> Array:
	var c := chapter(p)
	return step_in(p, c) if c >= 0 else []


static func step_in(p: PlayerProgress, c: int) -> Array:
	for i in CHAPTERS[c].steps.size():
		if not is_past(p, i, c):
			var step: Array = CHAPTERS[c].steps[i]
			return HOME_WITH_SEALS if step[0] == CITADEL and not p.quests_done.has(SkyreachField.CITADEL_OPENED) else step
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


## What someone has to tell you now: {"pages", "flag", "reply"}, or {} for nothing new ("end": the story's last words). `who` = "keeper" or one of SCOUTS.
## The Shardkeeper tells the oldest news first; what a later chapter has overtaken is left unsaid.
static func beat(p: PlayerProgress, who: String) -> Dictionary:
	match who:
		"tamsin":
			if not p.quests_done.has(TAMSIN) and not is_done(p, GateSiege.FLAG) and not is_done(p, Goals.SPIRE):
				return {"pages": TAMSIN_PAGES, "flag": TAMSIN, "reply": "I'll break it"}
		"wren":
			if not is_past(p, 0, 1):
				return {"pages": WREN_PAGES, "flag": WREN, "reply": "I'll light them"}
		"imre":
			if not is_past(p, 0, 2):
				return {"pages": IMRE_PAGES, "flag": IMRE, "reply": "I'll wake them"}
		"aurelle":
			if not is_past(p, 0, 3):
				return {"pages": AURELLE_PAGES, "flag": AURELLE, "reply": "I'll win the Starhook"}
		"keeper":
			if is_done(p, Goals.SPIRE) and not p.quests_done.has(TOLD):
				return {"pages": TOLD_PAGES, "flag": TOLD, "reply": "I'll go and see"}
			if is_done(p, HOLLOW) and not p.quests_done.has(TOLD2):
				return {"pages": TOLD2_PAGES, "flag": TOLD2, "reply": "I'll be careful"}
			if is_done(p, CRUCIBLE) and not p.quests_done.has(TOLD3):
				return {"pages": TOLD3_PAGES, "flag": TOLD3, "reply": "I'll come back"}
			if is_done(p, CITADEL) and not p.quests_done.has(TOLD4):
				return {"pages": TOLD4_PAGES, "flag": TOLD4, "reply": "Good night", "end": true}
			if not is_done(p, Goals.SPIRE) and not p.quests_done.has(KEEPER):
				return {"pages": KEEPER_PAGES, "flag": KEEPER, "reply": "I'll find Tamsin"}
	return {}


## Heard to the end: returns the shards it paid (banked), once.
static func hear(p: PlayerProgress, flag: StringName) -> int:
	if p.quests_done.has(flag):
		return 0
	p.quests_done[flag] = true
	if flag == TOLD:
		p.quests_done[KEEPER] = true
	var paid: int = PAID.get(flag, 0)
	p.shards_banked += paid
	return paid


## A save from before a chapter was written (`aware` chapters known to it) that has finished its dungeon heard all this long
## ago: nothing paid. One that hasn't picks the chapter up where it stands.
static func settle(p: PlayerProgress, aware := 0) -> void:
	if aware < 1 and is_done(p, Goals.SPIRE):
		for f in [KEEPER, TAMSIN, GATE, TOLD]:
			p.quests_done[f] = true
	if aware < 2 and is_done(p, HOLLOW):
		for f in [WREN, IDOLS, GATE2, TOLD2]:
			p.quests_done[f] = true
	if aware < 3 and is_done(p, CRUCIBLE):
		for f in [IMRE, RELAYS, GATE3, TOLD3]:
			p.quests_done[f] = true
	if aware < 4 and is_done(p, CITADEL):   # but never the ending: everyone gets to hear that
		p.quests_done[AURELLE] = true
