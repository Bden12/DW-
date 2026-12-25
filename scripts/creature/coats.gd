class_name Coats
extends RefCounted
## Coats: colours for your creature, earned from goals and the job board (step 468, GDD 21 G3). Looks only, never stats.
## The fur is painted white with black markings, so a coat washes the white and leaves markings, eyes and flame alone;
## one coat fits every form. What you own is read from what you have done, so old saves have theirs at once.

const PLAIN := &"snow"
## id: [name, colour of the fur, the goal it comes with (or jobs collected, or step 545 the burden of a finished Challenge Run), what it is like]
const ALL := {
	&"snow": ["Snow", Color.WHITE, null, "The coat you were born with."],
	&"russet": ["Russet", Color(1.0, 0.56, 0.3), &"spire_clear", "Autumn fox. It suits the flame."],
	&"tide": ["Tide", Color(0.46, 0.7, 0.86), &"secret_all", "The blue-grey of the Spire's drowned stone."],
	&"moss": ["Moss", Color(0.58, 0.72, 0.4), &"hollow_clear", "Soft fen green. Leechlings are not fooled."],
	&"brass": ["Brass", Color(0.8, 0.62, 0.38), &"crucible_clear", "Old machine metal, gone warm."],
	&"dusk": ["Dusk", Color(0.62, 0.5, 0.84), &"zenith_sovereign", "The sky over the Citadel after the crown fell."],
	&"sand": ["Sand", Color(0.95, 0.84, 0.6), 5, "Dusty, from all that running about."],
	&"rose": ["Rose", Color(0.98, 0.7, 0.74), 15, "The camp dyed it for you. They meant well."],
	&"cinder": ["Cinder", Color(0.98, 0.42, 0.26), {"burden": 0}, "Still warm from the run."],
	&"slate": ["Slate", Color(0.34, 0.37, 0.45), {"burden": 8}, "Worn by those who asked for it to be harder."],
	&"gold": ["Gold", Color(1.0, 0.78, 0.22), &"spire_nightmare", "Nobody will miss you coming."],
}


static func owns(p: PlayerProgress, id: StringName) -> bool:
	if not ALL.has(id):
		return false
	var from: Variant = ALL[id][2]
	if from == null:
		return true
	if from is Dictionary:   # step 545: from the record book, so it is worn in the story too
		return ChallengeRecords.finished(from.burden) > 0
	return int(p.kills.get(Jobs.DONE, 0)) >= from if from is int else p.goals_claimed.has(from)


## The coat a goal comes with, &"" for none.
static func of_goal(goal: StringName) -> StringName:
	for id in ALL:
		if ALL[id][2] is StringName and ALL[id][2] == goal:
			return id
	return &""


## The coat the `n`th job collected brings, &"" for none.
static func of_job(n: int) -> StringName:
	for id in ALL:
		if ALL[id][2] is int and ALL[id][2] == n:
			return id
	return &""


## The coat worn: Snow if the saved one is unknown or not owned.
static func worn(p: PlayerProgress) -> StringName:
	return p.coat if owns(p, p.coat) else PLAIN


static func color(p: PlayerProgress) -> Color:
	return ALL[worn(p)][1]


static func owned_count(p: PlayerProgress) -> int:
	return ALL.keys().filter(func(id): return owns(p, id)).size()


## How to earn it; "" while its goal is still hidden from the ledger.
static func how(p: PlayerProgress, id: StringName) -> String:
	var from: Variant = ALL[id][2]
	if from == null:
		return "Yours from the start."
	if from is Dictionary:
		return "Finish any Challenge Run (title screen)." if from.burden <= 0 else "Finish a Challenge Run with a burden of %d or more (title screen)." % from.burden
	if from is int:
		return "Collect %d jobs from the job board in camp (%d so far)." % [from, int(p.kills.get(Jobs.DONE, 0))]
	var g := Goals.find(from)
	return "Claim the goal \"%s\" at the Shardkeeper. %s" % [g.title, g.desc] if Goals.is_visible(p, g) else ""
