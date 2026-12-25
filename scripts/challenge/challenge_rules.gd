class_name ChallengeRules
## Challenge Runs (step 545, GDD 24): the rules a run can carry, the finish lines it can race to, and the named challenges
## built from them. Data and words only; ChallengeRun holds one run's choice and answers "may I?" for the rest of the game.
## Every rule changes how you play, not only how much you are hit for, and any of them can be worn together.

## id: name, icon (UiIcon), burden per rank (one entry a rank), ranks (the words the setup row shows; empty = just On), what it does.
## `lines` are the same rule in a few words, one per rank, for the HUD and the cards.
const ALL := {
	&"one_life": {"name": "One Life", "icon": "heart", "burden": [3], "ranks": [],
		"lines": ["One knock-out ends the run"],
		"desc": "There is no getting back up. The first knock-out ends the run for good, wherever it happens."},
	&"tier": {"name": "Weapon tier", "icon": "weapon", "burden": [1, 2, 3], "ranks": ["Gamma or lower", "Beta or lower", "Alpha only"],
		"lines": ["Weapons up to Gamma", "Weapons up to Beta", "Alpha weapons only"],
		"desc": "Weapons above this tier can't be wielded, however high your tech. Chips, relics and the Forge still work."},
	&"sworn": {"name": "Sworn arm", "icon": "slash", "burden": [1, 1, 1, 1, 1, 1, 1, 1], "ranks": Enums.WEAPON_TYPE_NAMES,
		"lines": ["Slash weapons only", "Pierce weapons only", "Blunt weapons only", "Crush weapons only", "Shot weapons only",
			"Blast weapons only", "Force weapons only", "Cast weapons only"],
		"desc": "You swear to one weapon type and start with its Alpha weapons. Nothing else fits your hand until the run is over."},
	&"fickle": {"name": "Fickle weapon", "icon": "dice", "burden": [2], "ranks": [],
		"lines": ["Your weapon changes every minute"],
		"desc": "Every minute out in the world, the weapon in your hand turns into another. It grows with your best tech, every type shares that tech, and chips drop back into your bag. You can't wield anything else."},
	&"bare": {"name": "Bare fur", "icon": "core", "burden": [3], "ranks": [],
		"lines": ["No armor core or board"],
		"desc": "No core and no board, ever. Only your weapon, your relics and your footwork."},
	&"small": {"name": "Stay small", "icon": "evolve", "burden": [2], "ranks": [],
		"lines": ["You can't evolve"],
		"desc": "You stay a Cindrel to the end. Levels, tech and trees still grow; your body doesn't."},
	&"untaught": {"name": "Untaught", "icon": "stats", "burden": [2], "ranks": [],
		"lines": ["No skill tree nodes"],
		"desc": "The passive trees, element trees and ascendancy are closed. Shards still pay for chips."},
	&"found": {"name": "Found, not bought", "icon": "gold", "burden": [2], "ranks": [],
		"lines": ["Nothing can be bought"],
		"desc": "Every shop and trader keeps its stock. You use what the world drops for you."},
	&"dry": {"name": "No mending", "icon": "disk_hp", "burden": [3], "ranks": [],
		"lines": ["Only shrines and camp heal you"],
		"desc": "Repair disks, spells, leech and perks give no HP back. Only a shrine, the camp or a new level's bigger bar helps."},
	&"ember": {"name": "Last ember", "icon": "st_burn", "burden": [3], "ranks": [],
		"lines": ["Your ember burns down; kills feed it"],
		"desc": "Your flame holds one minute and burns outside camp. Kills feed it, stronger enemies more, and so does every blow on a boss. It burns at half speed with nothing hunting you. When it goes out, so do you."},
	&"glass": {"name": "Glass shard", "icon": "st_sundered", "burden": [2], "ranks": [],
		"lines": ["All damage doubled, both ways"],
		"desc": "Everything you hit takes double. So do you."},
	&"ranks": {"name": "Raised ranks", "icon": "enemy", "burden": [3], "ranks": [],
		"lines": ["Every enemy one rank higher"],
		"desc": "Normal enemies come as Rares, Rares as Elites, Elites as Super Elites. They hit harder, and they drop better."},
}

## Where a run ends: the boss of a region, by its kill counter. `splits` are the points on the way the clock marks, in order;
## a longer run has every split of the regions before it.
const FINISHES := [&"spire", &"hollow", &"crucible", &"citadel"]
const FINISH := {
	&"spire": {"name": "The Drowned Spire", "short": "Spire", "boss": "the Spire Leviathan", "splits": [
		{"id": &"spire_gate", "name": "Spire's gate", "flag": &"siege_saltmere"},
		{"id": &"sluiceguard", "name": "Sluiceguard", "kills": [&"sluiceguard"]},
		{"id": &"spire_leviathan", "name": "Spire Leviathan", "kills": [&"spire_leviathan"]}]},
	&"hollow": {"name": "Blightroot Hollow", "short": "Hollow", "boss": "the Gloam Matriarch", "splits": [
		{"id": &"hollow_gate", "name": "Hollow's gate", "flag": &"siege_gloamfen"},
		{"id": &"thornwarden", "name": "Thornwarden", "kills": [&"thornwarden"]},
		{"id": &"gloam_matriarch", "name": "Gloam Matriarch", "kills": [&"gloam_matriarch"]}]},
	&"crucible": {"name": "The Crucible", "short": "Crucible", "boss": "Specimen Zero", "splits": [
		{"id": &"crucible_gate", "name": "Crucible's gate", "flag": &"siege_aetherworks"},
		{"id": &"crucible_half", "name": "Custodian and Nine", "kills": [&"custodian", &"patient_nine"]},
		{"id": &"specimen_zero", "name": "Specimen Zero", "kills": [&"specimen_zero"]}]},
	&"citadel": {"name": "The whole story", "short": "Full story", "boss": "the Zenith Sovereign", "splits": [
		{"id": &"starhook", "name": "Starhook trial", "flag": &"starhook_trial"},
		{"id": &"royal_1", "name": "First Royal", "kills": ROYALS, "count": 1},
		{"id": &"royal_2", "name": "Second Royal", "kills": ROYALS, "count": 2},
		{"id": &"royal_3", "name": "Third Royal", "kills": ROYALS, "count": 3},
		{"id": &"zenith_sovereign", "name": "Zenith Sovereign", "kills": [&"zenith_sovereign"]}]},
}
const ROYALS := [&"solarch", &"lunarch", &"astrarch"]

## The named challenges, in the menu's order. `pick` is the rule whose rank the setup page lets you change.
const PRESETS := [
	{"id": &"speedrun", "name": "Speedrun", "icon": "clock", "rules": {}, "strict": true,
		"desc": "No rules but the clock. It starts when you move, stops only for loading, and runs on through every menu."},
	{"id": &"one_life", "name": "One Life", "icon": "heart", "rules": {&"one_life": 1},
		"desc": "Play it like it matters."},
	{"id": &"humble", "name": "Humble Arms", "icon": "weapon", "rules": {&"tier": 3}, "pick": &"tier",
		"desc": "The best weapons in the world, and you leave them where they fell."},
	{"id": &"sworn", "name": "Sworn Arm", "icon": "slash", "rules": {&"sworn": 1}, "pick": &"sworn",
		"desc": "One weapon type, start to finish. Choose well."},
	{"id": &"fickle", "name": "Fickle Arms", "icon": "dice", "rules": {&"fickle": 1},
		"desc": "Never get used to anything."},
	{"id": &"ember", "name": "Last Ember", "icon": "st_burn", "rules": {&"ember": 1},
		"desc": "Keep hunting, or go out."},
	{"id": &"small", "name": "Stay Small", "icon": "evolve", "rules": {&"small": 1},
		"desc": "One small fox against everything."},
	{"id": &"bare", "name": "Bare Fur", "icon": "core", "rules": {&"bare": 1},
		"desc": "Armor is for creatures who get hit."},
	{"id": &"glass", "name": "Glass Shard", "icon": "st_sundered", "rules": {&"glass": 1},
		"desc": "Short fights. One way or the other."},
	{"id": &"hunt", "name": "Elite Hunt", "icon": "enemy", "rules": {&"ranks": 1},
		"desc": "The whole frontier got promoted."},
	{"id": &"nothing", "name": "Nothing Given", "icon": "lock", "rules": {&"one_life": 1, &"found": 1, &"dry": 1, &"untaught": 1},
		"desc": "One life, no shops, no healing, no trees. For when the rest feels kind."},
]
const CUSTOM := &"custom"


static func preset(id: StringName) -> Dictionary:
	for p in PRESETS:
		if p.id == id:
			return p
	return {"id": CUSTOM, "name": "Custom Run", "icon": "mode", "rules": {}, "desc": "Your own mix of rules. The more you carry, the higher its burden."}


## What a set of rules is called: the named challenge it matches (at any rank of its pick), else a custom run.
static func name_for(rules: Dictionary, strict: bool) -> String:
	for p in PRESETS:
		var want: Dictionary = p.rules
		if bool(p.get("strict", false)) != strict or want.size() != rules.size():
			continue
		var same := true
		for id in want:
			same = same and rules.has(id) and (int(rules[id]) == int(want[id]) or p.get("pick", &"") == id)
		if same:
			return p.name
	return "Custom" if not rules.is_empty() else "No rules"


## The word that tells two runs of one named challenge apart: "Alpha", "Pierce"; "" where there is nothing to pick.
static func pick_word(rules: Dictionary, strict: bool) -> String:
	for p in PRESETS:
		if p.has("pick") and p.name == name_for(rules, strict):
			return rank_name(p.pick, rules[p.pick]).get_slice(" ", 0)
	return ""


## A rule's ranks: how many steps its setup row has besides Off.
static func top(id: StringName) -> int:
	return maxi((ALL[id].ranks as Array).size(), 1)


## "Off", "On" or the rank's own words.
static func rank_name(id: StringName, rank: int) -> String:
	if rank <= 0:
		return "Off"
	var names: Array = ALL[id].ranks
	return "On" if names.is_empty() else names[clampi(rank, 1, names.size()) - 1]


static func line(id: StringName, rank: int) -> String:
	var l: Array = ALL[id].lines
	return l[clampi(rank, 1, l.size()) - 1]


static func burden(rules: Dictionary) -> int:
	var sum := 0
	for id in rules:
		var b: Array = ALL[id].burden
		sum += int(b[clampi(int(rules[id]), 1, b.size()) - 1])
	return sum


## Only rules and ranks this version knows, in the game's own order (so one set of rules always has one key).
static func clean(rules: Variant) -> Dictionary:
	var out := {}
	if rules is Dictionary:
		for id: StringName in ALL:
			var rank := int(rules.get(id, rules.get(String(id), 0)))
			if rank > 0:
				out[id] = mini(rank, top(id))
	return out


## Every split on the way to `finish`, in order.
static func splits(finish: StringName) -> Array:
	var out: Array = []
	for f in FINISHES:
		out.append_array(FINISH[f].splits)
		if f == finish:
			break
	return out


static func split_name(id: StringName) -> String:
	for s in splits(FINISHES[-1]):
		if s.id == id:
			return s.name
	return String(id).capitalize()


## Whether this creature has passed a split: read from what the save already counts, so nothing in the game has to report it.
static func passed(split: Dictionary, p: PlayerProgress) -> bool:
	if split.has("flag"):
		return p.quests_done.has(split.flag)
	var got := 0
	for k in split.kills:
		if int(p.kills.get(k, 0)) > 0:
			got += 1
	return got >= int(split.get("count", (split.kills as Array).size()))
