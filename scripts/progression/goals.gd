class_name Goals
extends RefCounted
## The Shardkeeper's ledger (GDD 21 §7, G1): small region 1 goals with rewards claimed in camp.
## Data-driven: each goal reads one existing counter (PlayerProgress.kills, the records, the
## attuned stones) and the claimed ones are saved (PlayerProgress.goals_claimed).
##
## A goal: id, title, desc, kind, key, need, hidden, reward {shards, disk, count, relic}; a relic reward is owned the moment the goal is done (RelicDef.owned_by).
## kinds: "count" (progress.kills[key]), "prefix" (how many kills keys start with key),
## "level", "clear_mode" (best mode cleared + 1), "clear_under" (1 if the best time <= need s),
## "flag" (progress.quests_done has key).

const ENEMY_KINDS := ["Gristlehop", "Rustcarapace", "Mirebulb", "Stormwing", "Hexlantern",
	"Warcaller", "Siltmaw", "Reedlash", "Brinecrab Sentinel", "Gullrake", "Tidepot"]
const SPIRE := &"drowned_spire"
const HOLLOW := &"blightroot_hollow"
## First steps (step 454, PLAN-first-ten T6): quests_done flags the scene sets, and the goals that read them.
const FIRST_CAMP := &"first_camp"
const FIRST_PORTAL := &"first_portal"
const FIRST_PACK := &"first_pack"
const FIRST_STEPS := [FIRST_CAMP, FIRST_PORTAL, FIRST_PACK]


static func kill_key(kind: String) -> StringName:
	return StringName("kill:" + kind)


static func secret_key(mark: String) -> StringName:
	return StringName("secret:" + mark)


static func _g(id: String, title: String, desc: String, kind: String, key, p_need: int, reward: Dictionary,
		hidden := false) -> Dictionary:
	return {"id": StringName(id), "title": title, "desc": desc, "kind": kind, "key": key, "need": p_need,
		"hidden": hidden, "reward": reward}


## A hidden goal that shows once `flag` is in quests_done (before it is met), so it can say what to do next.
static func _after(g: Dictionary, flag: StringName) -> Dictionary:
	g["after"] = flag
	return g


static func all() -> Array:
	var out: Array = [
		_g("first_camp", "Reach the Frontier Camp", "Find your way to the camp.", "flag", FIRST_CAMP, 1, {"shards": 30}),
		_g("first_portal", "Step through the Realm Portal", "Take the lit portal in camp to Saltmere Flats.", "flag",
			FIRST_PORTAL, 1, {"shards": 30}),
		_g("first_pack", "Beat your first pack", "Defeat every enemy in a pack.", "flag", FIRST_PACK, 1, {"shards": 30}),
	]
	for k in ENEMY_KINDS:
		out.append(_g("kill_" + k.to_snake_case().replace(" ", "_"), "Hunt: %s" % k,
			"Defeat 10 %s." % k, "count", kill_key(k), 10, {"shards": 60}))
	out.append_array([
		_g("first_reaction", "Two at Once", "Make two statuses meet on an enemy: Burn a poisoned one for a Blight Flare.", "count", &"reaction", 1, {"shards": 80}),   # step 561
		_g("elite_5", "Pick on someone your size", "Defeat 5 Elites.", "count", &"elite", 5, {"shards": 120}),
		_g("super_elite", "Something Worse", "Defeat a Super Elite.", "count", &"super_elite", 1,
			{"shards": 200}, true),
		_g("sluiceguard", "Open the Gate", "Defeat the Sluiceguard.", "count", &"sluiceguard", 1, {"shards": 150}),
		_g("leviathan", "Spire Leviathan", "Defeat the Spire Leviathan.", "count", &"spire_leviathan", 1,
			{"shards": 300}),
		_g("crown", "Crowned No More", "Shatter the Leviathan's crown.", "count", &"crown_broken", 1,
			{"shards": 200, "relic": &"sinkhole_seal", "respec": 1}, true),
		_g("no_disk", "Bare Hands", "Beat the Leviathan without using a disk.", "count", &"leviathan_no_disk", 1,
			{"shards": 400, "disk": &"hp_disk_a", "count": 3, "relic": &"bare_hands_brand", "chest": 1}, true),
		_g("spire_clear", "Through the Spire", "Clear the Drowned Spire.", "clear_mode", SPIRE, 1, {"shards": 250, "chest": 1}),
		_g("spire_hard", "The Spire, Harder", "Clear the Drowned Spire on Hard.", "clear_mode", SPIRE, 2,
			{"shards": 600, "disk": &"hp_disk_a", "count": 3, "relic": &"reapers_fang", "respec": 1, "chest": 1}, true),
		_g("spire_fast", "Quick Tide", "Clear the Drowned Spire in 12 minutes.", "clear_under", SPIRE, 720,
			{"shards": 300, "relic": &"stormneedle"}),
		_g("spire_very_hard", "The Spire, Harder Still", "Clear the Drowned Spire on Very Hard.", "clear_mode", SPIRE, 3,
			{"shards": 800, "relic": &"bounce_core"}, true),
		_g("spire_nightmare", "The Spire, Nightmare", "Clear the Drowned Spire on Nightmare.", "clear_mode", SPIRE, 4,
			{"shards": 1200, "relic": &"arc_lattice"}, true),
		_g("chests_25", "Treasure Trove", "Open 25 chests.", "count", &"chest", 25,
			{"shards": 250, "relic": &"ricochet_rig", "chest": 1}),
		_g("parry_10", "Steady Shield", "Parry 10 hits.", "count", &"parry", 10, {"shards": 80}),
		_g("parry_50", "Wall of Aether", "Parry 50 hits.", "count", &"parry", 50,
			{"shards": 250, "disk": &"hp_disk_a", "count": 2, "relic": &"undertow_maul"}),
		_g("secret_1", "A Crack in the Wall", "Find a secret.", "prefix", &"secret:", 1, {"shards": 100}),
		_g("secret_all", "Nothing Hidden", "Find every secret in the Spire.", "prefix", &"secret:", 4,
			{"shards": 400, "relic": &"hunters_lens"}, true),
		_g("chests_10", "Treasure Hunter", "Open 10 chests.", "count", &"chest", 10, {"shards": 120}),
		_g("waystone", "Lit the Way", "Attune the waystone at the Spire's gate.", "flag",
			&"waystone_spire_gate", 1, {"shards": 50}),
		# Region 2 (Gloamfen): hidden until met, so a player who hasn't reached it sees nothing new.
		_g("gloamfen_stone", "Lamp in the Fen", "Attune the waystone at the Hollow's gate.", "flag",
			GloamfenField.WAYSTONE_ID, 1, {"shards": 80}, true),
		_g("gloamfen_siege", "The Blight Lifted", "Win the Blight Siege at the Hollow's gate.", "flag",
			&"siege_gloamfen", 1, {"shards": 400}, true),
		# Step 157: the Gloam Matriarch and the Hollow's clears (as the Spire's; hidden until met).
		_g("matriarch", "Queen of the Mere", "Defeat the Gloam Matriarch.", "count", &"gloam_matriarch", 1,
			{"shards": 400}, true),
		_g("sac", "Drained Dry", "Burst the Gloam Matriarch's venom sac.", "count", &"sac_burst", 1,
			{"shards": 250}, true),
		_g("hollow_clear", "Through the Hollow", "Clear Blightroot Hollow.", "clear_mode", HOLLOW, 1,
			{"shards": 350}, true),
		_g("hollow_hard", "The Hollow, Harder", "Clear Blightroot Hollow on Hard.", "clear_mode", HOLLOW, 2,
			{"shards": 800, "disk": &"hp_disk_a", "count": 3, "relic": &"answering_star"}, true),
		_g("hollow_fast", "Quick Rot", "Clear Blightroot Hollow in 15 minutes.", "clear_under", HOLLOW, 900,
			{"shards": 400}, true),
		# Region 3 (Aetherworks, step 232): hidden until met. The Crucible's clears come with R3-17.
		_g("aetherworks_stone", "Lamp in the Works", "Attune the waystone at the Crucible's gate.", "flag",
			AetherworksField.WAYSTONE_ID, 1, {"shards": 120}, true),
		_g("aetherworks_siege", "Lockdown Lifted", "Win the Lockdown Siege at the Crucible's gate.", "flag",
			AetherworksField.SIEGE_FLAG, 1, {"shards": 600}, true),
		# Step 258 (R3-17): Specimen Zero and the Crucible's clears (as the Hollow's; hidden until met).
		_g("zero", "Specimen Zero", "Defeat Specimen Zero.", "count", &"specimen_zero", 1,
			{"shards": 600}, true),
		_g("zero_array", "Dead Emitters", "Shatter Specimen Zero's emitter array.", "count", &"array_broken", 1,
			{"shards": 350}, true),
		# Step 331 (R4-20): the Astrarch (hidden until met); the Star seal is `SkyreachField.SEAL_STARFALL`.
		_g("astrarch", "Star Royal", "Defeat the Astrarch.", "count", &"astrarch", 1,
			{"shards": 800}, true),
		_g("astrarch_crown", "Crownless", "Shatter the Astrarch's antler crown.", "count", &"astrarch_crown", 1,
			{"shards": 450}, true),
		# Step 427 (PLAN-knellborn): the Knellborn and the second floors (hidden until met).
		_g("tolmarrow", "The Drowned Bell", "Defeat Tolmarrow under the Drowned Spire.", "count", &"tolmarrow", 1,
			{"shards": 1500}, true),
		_g("tolmarrow_bell", "Cracked", "Break the bell on Tolmarrow's back.", "count", &"tolmarrow_bell", 1,
			{"shards": 800}, true),
		# Step 435 (GDD 20): the Lantern Deep's gate boss (hidden until met).
		_g("lode_warden", "Lights On", "Defeat the Lode Warden in the Lantern Deep.", "count", &"lode_warden", 1,
			{"shards": 800}, true),
		_g("lode_lamps", "Give Them Back", "Break all five great lamps off the Lode Warden's back in one fight.", "count", &"lode_lamps", 1,
			{"shards": 450}, true),
		# Step 482 (GDD 20): the endless Deep's colossus (hidden until met).
		_g("wickgulper", "What Ate the Lamps", "Defeat the Wickgulper below the Drowned Gate.", "count", &"wickgulper", 1,
			{"shards": 800}, true),
		_g("knell_broken", "Silenced", "Break a Knell before its third toll.", "count", &"knell_broken", 1,
			{"shards": 600}, true),
		_g("belfry_fast", "Before the Water Rises", "Clear the Sunken Belfry in 16 minutes.", "clear_under",
			&"sunken_belfry", 960, {"shards": 1000}, true),
		# Step 434 (PLAN-knellborn row K2)
		_g("bellwether", "The Rot Shepherd", "Defeat Bellwether under Blightroot Hollow.", "count", &"bellwether", 1,
			{"shards": 1700}, true),
		_g("bellwether_bell", "Unbelled", "Break the bell on Bellwether's shoulders.", "count", &"bellwether_bell", 1,
			{"shards": 900}, true),
		_g("barrow_fast", "Counting Sheep", "Clear the Wether Barrow in 18 minutes.", "clear_under",
			&"wether_barrow", 1080, {"shards": 1100}, true),
		# Step 438 (PLAN-knellborn row K3)
		_g("klaxon", "Off the Clock", "Defeat Klaxon under the Crucible.", "count", &"klaxon", 1,
			{"shards": 1900}, true),
		_g("klaxon_bell", "Out of Tune", "Break the bell in Klaxon's back.", "count", &"klaxon_bell", 1,
			{"shards": 1000}, true),
		_g("strike_fast", "Double Shift", "Clear the Strike Floor in 20 minutes.", "clear_under",
			&"strike_floor", 1200, {"shards": 1200}, true),
		# Step 445 (PLAN-knellborn row K4)
		_g("vesper", "Lights Out", "Defeat Vesper under the Orrery Citadel.", "count", &"vesper", 1,
			{"shards": 2100}, true),
		_g("vesper_bell", "Uncrowned Night", "Break the bell on Vesper's shoulders.", "count", &"vesper_bell", 1,
			{"shards": 1100}, true),
		_g("nadir_fast", "Straight Down", "Clear the Nadir in 20 minutes.", "clear_under",
			&"nadir", 1200, {"shards": 1300}, true),
		_g("whole_bell", "The Whole Bell", "Defeat all four Knellborn, in any order.", "count", &"whole_bell", 1,
			{"shards": 3000, "relic": &"whole_bell"}, true),
		# Step 340 (R4-24): the Zenith Sovereign and the Orrery Citadel's clears (hidden until met).
		_g("zenith_sovereign", "Master of the Orrery", "Defeat the Zenith Sovereign.", "count", &"zenith_sovereign", 1,
			{"shards": 1500}, true),
		_g("sovereign_crownless", "Uncrowned", "Shatter all three gems of the Sovereign's crown.", "count",
			&"sovereign_crownless", 1, {"shards": 800}, true),
		_g("citadel_hard", "The Citadel, Harder", "Clear the Orrery Citadel on Hard.", "clear_mode",
			SkyreachField.CITADEL_ID, 2, {"shards": 1800, "disk": &"hp_disk_a", "count": 3}, true),
		_g("citadel_fast", "Quick Orbit", "Clear the Orrery Citadel in 34 minutes.", "clear_under",
			SkyreachField.CITADEL_ID, 2040, {"shards": 900}, true),
		_g("crucible_clear", "Through the Crucible", "Clear the Crucible.", "clear_mode", AetherworksField.CRUCIBLE_ID, 1,
			{"shards": 500}, true),
		_g("crucible_hard", "The Crucible, Harder", "Clear the Crucible on Hard.", "clear_mode",
			AetherworksField.CRUCIBLE_ID, 2, {"shards": 1100, "disk": &"hp_disk_a", "count": 3}, true),
		_g("crucible_fast", "Clean Room", "Clear the Crucible in 17 minutes.", "clear_under",
			AetherworksField.CRUCIBLE_ID, 1020, {"shards": 550}, true),
		# Step 332 (R4-14): Skyreach (hidden until met). The seals are quests_done flags, so old saves need no field.
		_g("skyreach_stone", "Lamp in the Clouds", "Attune the waystone on the Skyreach Isles.", "flag",
			SkyreachField.WAYSTONE_ID, 1, {"shards": 150}, true),
		_g("skyreach_trial", "Hooked on the Stars", "Pass the Starhook trial.", "flag",
			SkyreachField.TRIAL_FLAG, 1, {"shards": 300}, true),
		# Step 356 (playtest 4, R1): shown as soon as the trial is passed, so the ledger says where to go next.
		_after(_g("skyreach_dawn_way", "Follow the Stars", "Follow the star anchors to the Dawn Sanctum.", "flag",
			SkyreachField.DAWN_REACHED, 1, {"shards": 100}, true), SkyreachField.TRIAL_FLAG),
		_g("seal_dawn", "Dawn Seal", "Win the Dawn Sanctum's Royal seal.", "flag",
			SkyreachField.SEAL_DAWN, 1, {"shards": 700}, true),
		_g("seal_moonwell", "Moonwell Seal", "Win the Moonwell Sanctum's Royal seal.", "flag",
			SkyreachField.SEAL_MOONWELL, 1, {"shards": 800}, true),
		_g("seal_starfall", "Starfall Seal", "Win the Starfall Sanctum's Royal seal.", "flag",
			SkyreachField.SEAL_STARFALL, 1, {"shards": 900}, true),
		_g("disks_10", "Spent Aether", "Use 10 disks.", "count", &"disk_used", 10, {"shards": 100}),
		_g("level_10", "Seasoned", "Reach level 10.", "level", &"", 10, {"shards": 150}),
		_g("level_20", "Veteran", "Reach level 20.", "level", &"", 20, {"shards": 300, "relic": &"hex_echo", "chest": 1}),
	])
	return out


static func find(id: StringName) -> Dictionary:
	for g in all():
		if g.id == id:
			return g
	return {}


## How far along: current value (not clamped).
static func value(p: PlayerProgress, g: Dictionary) -> int:
	match g.kind:
		"count":
			return int(p.kills.get(g.key, 0))
		"prefix":
			var n := 0
			for k in p.kills:
				if String(k).begins_with(String(g.key)) and int(p.kills[k]) > 0:
					n += 1
			return n
		"level":
			return p.level
		"clear_mode":
			var r: Dictionary = p.dungeon_records.get(g.key, {})
			return 0 if r.is_empty() else int(r.best_mode) + 1
		"clear_under":
			var r: Dictionary = p.dungeon_records.get(g.key, {})
			return 1 if not r.is_empty() and float(r.best_time) <= float(g.need) else 0
		"flag":
			return 1 if p.quests_done.has(g.key) else 0
	return 0


static func need(g: Dictionary) -> int:
	return 1 if g.kind == "clear_under" else int(g.need)


static func is_done(p: PlayerProgress, g: Dictionary) -> bool:
	return value(p, g) >= need(g)


static func is_claimed(p: PlayerProgress, g: Dictionary) -> bool:
	return p.goals_claimed.has(g.id)


## Hidden goals stay hidden until they are met (or, with "after", until that flag is set).
static func is_visible(p: PlayerProgress, g: Dictionary) -> bool:
	return not g.hidden or is_done(p, g) or is_claimed(p, g) or (g.has("after") and p.quests_done.has(g.after))


static func claimable(p: PlayerProgress) -> Array:
	return all().filter(func(g): return is_done(p, g) and not is_claimed(p, g))


## Pays the reward once. Returns false if it isn't met or is already claimed.
static func claim(p: PlayerProgress, id: StringName) -> bool:
	var g := find(id)
	if g.is_empty() or is_claimed(p, g) or not is_done(p, g):
		return false
	var r: Dictionary = g.reward
	p.shards_banked += int(r.get("shards", 0))
	if r.has("respec"):
		p.items_held[PassiveTree.RESPEC_ITEM] = PassiveTree.respec_stones(p) + int(r.respec)
	if r.has("disk"):
		p.inventory.add_disk(SliceContent.disk(r.disk), int(r.get("count", 1)))
	if r.has("chest"):   # step 165 (B10): a targeted chest, opened at the Forge
		p.items_held[BuildTargets.CHEST_ITEM] = BuildTargets.chests(p) + int(r.chest)
	p.goals_claimed[id] = true
	if p.goal_pinned == id:
		p.goal_pinned = &""
	return true


# --- The HUD's goal line (step 383, UI polish U6) ------------------------------------------

## Goals that send you into the Drowned Spire: the default pick leaves them out until it has been found.
const SPIRE_GOALS := [&"sluiceguard", &"leviathan", &"spire_clear", &"spire_fast", &"waystone"]


static func _spire_found(p: PlayerProgress) -> bool:
	return p.quests_done.has(SaltmereFlats.WAYSTONE_ID) or p.dungeon_records.has(SPIRE) \
		or int(p.kills.get(&"sluiceguard", 0)) > 0 or int(p.kills.get(&"spire_leviathan", 0)) > 0


## A save from before step 454 took its first steps long ago: done and claimed, so nothing pops up.
static func settle_first_steps(p: PlayerProgress) -> void:
	for id in FIRST_STEPS:
		p.quests_done[id] = true
		p.goals_claimed[id] = true


## A first step that is done gives the line to the next one instead of waiting to be claimed.
static func _steps_on(p: PlayerProgress, g: Dictionary) -> bool:
	return g.id in FIRST_STEPS and FIRST_STEPS.any(func(id): return not p.quests_done.has(id))


## The goal the line shows ({} for none): the pinned one; else `current` (what it showed last) while that
## waits to be claimed; else the first unfinished goal the player can see.
static func tracked(p: PlayerProgress, current: StringName = &"") -> Dictionary:
	var goals := all()
	for id in [p.goal_pinned, current]:
		for g in goals:
			if g.id == id and not is_claimed(p, g) and is_visible(p, g) and (id == p.goal_pinned or (is_done(p, g) and not _steps_on(p, g))):
				return g
	var found := _spire_found(p)
	for g in goals:
		if is_visible(p, g) and not is_done(p, g) and not is_claimed(p, g) and (found or not g.id in SPIRE_GOALS):
			return g
	return {}


static func line_text(p: PlayerProgress, g: Dictionary) -> String:
	if g.is_empty():
		return ""
	if is_done(p, g):
		return "%s  ·  Done: claim it at the Shardkeeper" % g.title
	return "%s  %d / %d" % [g.title, mini(value(p, g), need(g)), need(g)]


static func reward_text(g: Dictionary) -> String:
	var r: Dictionary = g.reward
	var s := "%d shards" % int(r.get("shards", 0))
	if r.has("respec"):
		s += " + %d× respec stone" % int(r.respec)
	if r.has("disk"):
		s += " + %d× %s" % [int(r.get("count", 1)), SliceContent.disk(r.disk).display_name]
	if r.has("chest"):
		s += " + %d× targeted chest (you choose the theme at the Forge)" % int(r.chest)
	if r.has("relic"):
		for rl in SliceContent.relics():
			if rl.id == r.relic:
				s += " + the relic %s" % rl.display_name
	var coat := Coats.of_goal(g.id)   # step 468
	if coat != &"":
		s += " + the %s coat" % Coats.ALL[coat][0]
	return s
