class_name Encounter
extends RefCounted
## Encounter recipes (GDD 17 G, step 41): fights authored as data, not code. A recipe names its
## kinds (each has a role, and the role a cost), how they arrive (wave entries in AmbushRoom's
## format: {kind, count, style, at, variant, affinity}), an optional commander, an optional forced
## affinity, and extras that Hard adds while the budget allows.
##
## Budget: a recipe is authored for Normal, every wave at most BUDGET[Normal] (11) points. On Hard and up each wave grows by the
## budgets' ratio (11 → 15 → 17 → 18): extras are added in turn while the wave still fits, so a small fight stays small and a
## big one gets one or two more bodies. Points are per kind and measured (THREAT, step 396; until then a guess per role), and a
## recipe's "size" says how hard it means to press (SIZES).
##
## Recipes and where region 1 uses them (SaltmereFlats, DrownedSpire):
##   warband        Warcaller + its underling + 3 Gristlehops + Rustcarapace + Stormwing  last field pack; Ambush C
##                  (step 67: one Stormwing fewer, to pay for the underling: 9 points)
##   burrow_ambush  4 Siltmaws come up under you, then a Gristlehop drops   field event; Spire path 1
##   swarm          a Gullrake flock and a Hexlantern warding it            the chasm bridge
##   kill_zone      3 Reedlashes and a Mirebulb, mire round them            the marsh crossing
##   treasure_trap  a Tidepot among real urns; 2 Siltmaws when it wakes     the Spire's dead end
##   colour_pack    a whole pack in one affinity (one of three line-ups)    random field event
##                  or, 35% of the time, a clash of two colours whose fields react (GDD 17 H)
## plus the smaller field fights (skirmish, crossfire, guard), the Elite event, the rockslide, the
## lake's trip zone and the pass. "commander": "roll" (also the Elite pack and the colour pack since
## step 67; swarm, burrow_ambush and treasure_trap stay "never") puts a Warcaller at the head of the first
## wave Tuning.COMMANDER_CHANCE of the time (ambush waves and events, GDD 17 C).
##
## Step 45 (C): every fight about 30% bigger than step 41's (rounded, at least one more body), the
## budget with it (8 → 11). Per-spawn variant odds are unchanged, so Rares and Elites rise with
## the crowd; the Elite-led pack grew the same. Attack tokens (EnemyProfiles) still cap how many
## strike at once, so a bigger crowd means more to manage, not more simultaneous hits.

const ROLES := {
	"Gristlehop": "skirmisher", "Rustcarapace": "brute", "Mirebulb": "caster", "Stormwing": "ranged",
	"Hexlantern": "support", "Warcaller": "commander", "Siltmaw": "emerger",
	"Brinecrab Sentinel": "brute", "Gullrake": "swarm", "Tidepot": "mimic", "Reedlash": "ranged",
	"Warden": "underling", "Mender": "underling", "Guard Drone": "underling", "Repair Drone": "underling",
	"Overseer": "commander",   # step 225 (region 3)
	"Sentry": "ranged", "Bulwark": "brute",   # step 226: the robots join the Grounds' recipes
	"Gloomtoad": "brute", "Leechling": "swarm",   # step 127: new kinds (region 2)
	"Rootstalker": "emerger",   # step 128: new kind 2 (region 2)
	"Sporewing": "ranged", "Hollowstump": "mimic", "Bogmarshal": "commander",   # step 125: evolved kinds (region 2)
	"Voltoad": "brute", "Splicerling": "swarm", "Cablestalker": "emerger",   # step 222: evolved experiments (region 3)
	"Cloudmaw": "emerger", "Starshell Sentinel": "brute", "Skyrake": "swarm",   # step 311: Ascended batch 1 (region 4)
	"Aurorawing": "ranged", "Zenith Marshal": "commander", "Starmote": "swarm",   # step 304: Ascended batch 2 (region 4)
	"Comet Toad": "brute", "Voidstalker": "emerger", "Prism Sentry": "ranged",   # step 312: Ascended batch 3 (region 4)
	"Dawn Lion": "brute", "Tidemoth": "ranged", "Starstag": "caster",   # step 346: Royal guards (R4-09 placement)
}
## Region 2's own kinds (steps 125-128): met in Gloamfen and Blightroot Hollow, not in Saltmere or
## the Spire. The region 1 bot (`--full`, `--spire`) does not expect to meet them; a new region 2 kind
## goes here as well as in ROLES (a unit test holds the list inside ROLES).
const REGION2_KINDS := ["Gloomtoad", "Leechling", "Rootstalker", "Sporewing", "Hollowstump", "Bogmarshal"]
## Region 3's own kinds met so far (R3-07; R3-05/06 add the robots): the Aetherworks Grounds and the Crucible.
const REGION3_KINDS := ["Voltoad", "Splicerling", "Cablestalker", "Overseer", "Guard Drone", "Repair Drone", "Sentry", "Bulwark"]
## Region 4's own kinds met so far (R4-07; R4-06/08/09 add the rest). Not in any region 1-3 recipe.
const REGION4_KINDS := ["Cloudmaw", "Starshell Sentinel", "Skyrake", "Aurorawing", "Zenith Marshal", "Starmote", "Comet Toad", "Voidstalker", "Prism Sentry",
	"Dawn Lion", "Tidemoth", "Starstag"]
## Threat points (step 396, GDD 08 "Threat points"): how much pressure one enemy puts on a player of its own level, a
## Gristlehop = 1. Measured by `tools/threat_table.gd` (sqrt of its damage a second x how long it lasts), so level and mode
## are NOT in it: they scale the whole fight. A new kind needs a row here (unit test); measure it, don't guess.
const THREAT := {
	"Gristlehop": 1.0, "Rustcarapace": 0.8, "Mirebulb": 1.9, "Stormwing": 1.2, "Hexlantern": 1.2, "Warcaller": 1.3,
	"Siltmaw": 1.1, "Brinecrab Sentinel": 1.1, "Gullrake": 0.5, "Tidepot": 0.6, "Reedlash": 0.8, "Warden": 0.4, "Mender": 0.0,
	"Gloomtoad": 1.2, "Leechling": 0.3, "Rootstalker": 0.8, "Sporewing": 1.6, "Hollowstump": 1.3, "Bogmarshal": 1.8,
	"Guard Drone": 0.4, "Repair Drone": 0.0, "Overseer": 1.8, "Sentry": 1.3, "Bulwark": 1.5, "Voltoad": 1.7,
	"Splicerling": 0.5, "Cablestalker": 1.2,
	"Cloudmaw": 1.8, "Starshell Sentinel": 1.4, "Skyrake": 0.5, "Aurorawing": 1.6, "Zenith Marshal": 2.0, "Starmote": 0.6,
	"Comet Toad": 1.8, "Voidstalker": 1.4, "Prism Sentry": 1.5, "Dawn Lion": 1.3, "Tidemoth": 0.6, "Starstag": 0.9,
}
## What a fight on its own can't show, set by hand and added to THREAT: orders (a commander), wards and heals (a support or
## an underling), Bind (the pack piles in while you can't move) and a front guard you have to get round.
const THREAT_BONUS := {
	"Warcaller": 1.5, "Bogmarshal": 1.5, "Overseer": 1.5, "Zenith Marshal": 1.5,
	"Hexlantern": 0.8, "Warden": 1.1, "Mender": 1.1, "Guard Drone": 1.1, "Repair Drone": 1.1,
	"Rootstalker": 0.5, "Cablestalker": 0.5, "Voidstalker": 0.5, "Hollowstump": 0.2,
	"Brinecrab Sentinel": 0.5, "Bulwark": 0.5, "Starshell Sentinel": 0.5,
}
## A rank's points over a Normal's (Enums.Variant order), measured the same way over nine kinds.
const VARIANT_THREAT := [1.0, 1.9, 3.5, 7.8]
## Points a wave may cost, by mode (step 396: Nightmare has its own; it used Very Hard's 17).
const BUDGET := [11.0, 15.0, 17.0, 18.0]
## How hard a recipe presses, by its "size": [least, most) points of its heaviest wave on Normal, a standing commander counted
## and a rolled one not. What a fight costs grows with the SQUARE of its points: a skilled player loses about 0.9% of max HP x
## points x points (`tools/threat_table.gd -- packs`), so light is up to about 18%, standard 18-57%, heavy 57-110%. A unit test
## holds every recipe inside its size; heavy ends at the budget (region 3's is 25% higher).
const SIZES := {"light": [2.0, 4.5], "standard": [4.5, 8.0], "heavy": [8.0, 11.0]}

const RECIPES := {
	"warband": {"name": "Warband", "size": "heavy", "commander": "always",
		"waves": [[{"kind": "Warcaller", "count": 1, "variant": Enums.Variant.NORMAL},
			{"kind": "Gristlehop", "count": 3}, {"kind": "Rustcarapace", "count": 1},
			{"kind": "Stormwing", "count": 1}]],
		"extras": ["Gristlehop", "Mirebulb"]},
	"burrow_ambush": {"name": "Burrow ambush", "size": "light", "commander": "never",
		"waves": [[{"kind": "Siltmaw", "count": 4, "style": "burrow"}],
			[{"kind": "Gristlehop", "count": 1}]],
		"extras": ["Siltmaw", "Gristlehop"]},
	"swarm": {"name": "Swarm", "size": "standard", "commander": "never",
		"waves": [[{"kind": "Gullrake", "count": 7}, {"kind": "Hexlantern", "count": 1}]],
		"extras": ["Gullrake", "Gullrake", "Stormwing"]},
	"kill_zone": {"name": "Kill zone", "size": "light", "commander": "never", "hazard": "mire",
		"waves": [[{"kind": "Reedlash", "count": 3}, {"kind": "Mirebulb", "count": 1}]],
		"extras": ["Mirebulb", "Reedlash"]},
	"treasure_trap": {"name": "Treasure trap", "size": "light", "commander": "never", "mimic": "Tidepot",
		"waves": [[{"kind": "Siltmaw", "count": 2, "style": "burrow"}]],
		"extras": ["Siltmaw"]},
	"colour_pack": {"name": "Colour pack", "size": "standard", "commander": "roll", "affinity": "pack", "clash_chance": 0.35,
		"pools": [
			[[{"kind": "Gristlehop", "count": 3}, {"kind": "Rustcarapace", "count": 1}, {"kind": "Mirebulb", "count": 1}]],
			[[{"kind": "Siltmaw", "count": 1}, {"kind": "Gristlehop", "count": 2}, {"kind": "Stormwing", "count": 1},
				{"kind": "Hexlantern", "count": 1}]],
			[[{"kind": "Brinecrab Sentinel", "count": 1}, {"kind": "Stormwing", "count": 1}, {"kind": "Gristlehop", "count": 3}]],
		],
		"extras": ["Gristlehop", "Mirebulb"]},
	# The smaller field fights, so no two in a row ask the same question.
	"skirmish": {"name": "Skirmish", "size": "standard", "commander": "roll",
		"waves": [[{"kind": "Gristlehop", "count": 3}, {"kind": "Mirebulb", "count": 1}]],
		"extras": ["Gristlehop"]},
	"crossfire": {"name": "Crossfire", "size": "standard", "commander": "roll",
		"waves": [[{"kind": "Rustcarapace", "count": 1}, {"kind": "Stormwing", "count": 2}, {"kind": "Mirebulb", "count": 1}]],
		"extras": ["Stormwing", "Gristlehop"]},
	"guard": {"name": "Guard", "size": "standard", "commander": "roll",
		"waves": [[{"kind": "Brinecrab Sentinel", "count": 1}, {"kind": "Gristlehop", "count": 2},
			{"kind": "Stormwing", "count": 1}]],
		"extras": ["Gristlehop", "Stormwing"]},
	"elite": {"name": "Elite pack", "size": "standard", "commander": "roll",
		"waves": [[{"kind": "Rustcarapace", "count": 1, "variant": Enums.Variant.ELITE},
			{"kind": "Gristlehop", "count": 3}]],
		"extras": ["Gristlehop"]},
	"rockslide": {"name": "Rockslide", "size": "light", "commander": "roll",
		"waves": [[{"kind": "Gristlehop", "count": 2}, {"kind": "Stormwing", "count": 1}],
			[{"kind": "Gristlehop", "count": 2}, {"kind": "Gullrake", "count": 3}]],
		"extras": ["Gristlehop", "Stormwing"]},
	"rise": {"name": "Rising", "size": "standard", "commander": "never",
		"waves": [[{"kind": "Mirebulb", "count": 2, "style": "rise"}, {"kind": "Gristlehop", "count": 2, "style": "burrow"}]],
		"extras": ["Siltmaw"]},
	"pass": {"name": "Pass ambush", "size": "light", "commander": "roll",
		"waves": [[{"kind": "Stormwing", "count": 2}, {"kind": "Gristlehop", "count": 2}]],
		"extras": ["Gristlehop", "Gullrake"]},

	# --- Region 2 (step 128, PLAN-region2): the Gloamfen and Blightroot Hollow set ---------------
	# The same questions as region 1's, asked by region 2's cast (no Warcaller, Tidepot,
	# Rustcarapace, Gullrake or plain Stormwing); the rolled commander is a Bogmarshal. Rootstalkers
	# never come with "hazard": "roots" (the Bind rule; roots_allowed). Ids start "fen_".
	"fen_warband": {"name": "Warband", "size": "heavy", "commander": "always", "commander_kind": "Bogmarshal",
		"waves": [[{"kind": "Bogmarshal", "count": 1, "variant": Enums.Variant.NORMAL},
			{"kind": "Gristlehop", "count": 2}, {"kind": "Rootstalker", "count": 1},
			{"kind": "Gloomtoad", "count": 1}, {"kind": "Sporewing", "count": 1}]],
		"extras": ["Gristlehop", "Leechling"]},
	"fen_burrow_ambush": {"name": "Root ambush", "size": "standard", "commander": "never",
		# Wave 0 carries its own pilers-in: a field pack is wave 0 alone (Encounter.pack).
		"waves": [[{"kind": "Rootstalker", "count": 2, "style": "burrow"}, {"kind": "Gristlehop", "count": 2}],
			[{"kind": "Rootstalker", "count": 1, "style": "burrow"}, {"kind": "Leechling", "count": 2}]],
		"extras": ["Rootstalker", "Gristlehop"]},
	"fen_swarm": {"name": "Leechling nest", "size": "light", "commander": "never",
		"waves": [[{"kind": "Leechling", "count": 7, "style": "hatch"}, {"kind": "Hexlantern", "count": 1}]],
		"extras": ["Leechling", "Leechling", "Sporewing"]},
	"fen_kill_zone": {"name": "Kill zone", "size": "light", "commander": "never", "hazard": "toxic",
		"waves": [[{"kind": "Reedlash", "count": 3}, {"kind": "Mirebulb", "count": 1}]],
		"extras": ["Mirebulb", "Reedlash"]},
	"fen_treasure_trap": {"name": "Treasure trap", "size": "light", "commander": "never", "mimic": "Hollowstump",
		"waves": [[{"kind": "Siltmaw", "count": 2, "style": "burrow"}]],
		"extras": ["Siltmaw"]},
	"fen_colour_pack": {"name": "Colour pack", "size": "standard", "commander": "roll", "commander_kind": "Bogmarshal",
		"affinity": "pack", "clash_chance": 0.35,
		"pools": [
			[[{"kind": "Gristlehop", "count": 2}, {"kind": "Gloomtoad", "count": 1}, {"kind": "Mirebulb", "count": 1}]],
			[[{"kind": "Rootstalker", "count": 1}, {"kind": "Gristlehop", "count": 2}, {"kind": "Sporewing", "count": 1},
				{"kind": "Hexlantern", "count": 1}]],
			[[{"kind": "Brinecrab Sentinel", "count": 1}, {"kind": "Sporewing", "count": 1}, {"kind": "Leechling", "count": 5}]],   # step 396: 4 left it light
		],
		"extras": ["Gristlehop", "Mirebulb"]},
	"fen_skirmish": {"name": "Skirmish", "size": "standard", "commander": "roll", "commander_kind": "Bogmarshal",
		"waves": [[{"kind": "Gristlehop", "count": 2}, {"kind": "Leechling", "count": 2}, {"kind": "Mirebulb", "count": 1}]],
		"extras": ["Gristlehop", "Leechling"]},
	"fen_crossfire": {"name": "Crossfire", "size": "standard", "commander": "roll", "commander_kind": "Bogmarshal",
		"waves": [[{"kind": "Gloomtoad", "count": 1}, {"kind": "Sporewing", "count": 2}, {"kind": "Mirebulb", "count": 1}]],
		"extras": ["Sporewing", "Gristlehop"]},
	"fen_guard": {"name": "Guard", "size": "standard", "commander": "roll", "commander_kind": "Bogmarshal",
		"waves": [[{"kind": "Brinecrab Sentinel", "count": 1}, {"kind": "Rootstalker", "count": 2},
			{"kind": "Sporewing", "count": 1}]],
		"extras": ["Gristlehop", "Rootstalker"]},
	"fen_elite": {"name": "Elite pack", "size": "standard", "commander": "roll", "commander_kind": "Bogmarshal",
		"waves": [[{"kind": "Gloomtoad", "count": 1, "variant": Enums.Variant.ELITE},
			{"kind": "Gristlehop", "count": 3}]],
		"extras": ["Gristlehop"]},
	"fen_rockslide": {"name": "Rockslide", "size": "light", "commander": "roll", "commander_kind": "Bogmarshal",
		"waves": [[{"kind": "Gristlehop", "count": 2}, {"kind": "Sporewing", "count": 1}],
			[{"kind": "Rootstalker", "count": 2, "style": "burrow"}, {"kind": "Leechling", "count": 3}]],
		"extras": ["Gristlehop", "Sporewing"]},
	"fen_rise": {"name": "Rising", "size": "standard", "commander": "never",
		"waves": [[{"kind": "Mirebulb", "count": 2, "style": "rise"}, {"kind": "Rootstalker", "count": 2, "style": "burrow"}]],
		"extras": ["Siltmaw"]},
	"fen_pass": {"name": "Pass ambush", "size": "light", "commander": "roll", "commander_kind": "Bogmarshal",
		"waves": [[{"kind": "Sporewing", "count": 2}, {"kind": "Leechling", "count": 3}]],
		"extras": ["Gristlehop", "Leechling"]},
	# The Cocooned delver (a dungeon event, step 133): a Rootstalker pack guards the cocoon.
	"fen_cocoon": {"name": "Rootstalker pack", "size": "standard", "commander": "never",
		"waves": [[{"kind": "Rootstalker", "count": 3}, {"kind": "Gristlehop", "count": 1}]],
		"extras": ["Rootstalker", "Leechling"]},

	# --- Region 3 (step 222, PLAN-region3 R3-07): the Aetherworks Grounds and the Crucible ---------
	# Cast so far: the evolved experiments plus the reused kinds. R3-05/06 add the Sentry, Bulwark and
	# Overseer to these (and the Overseer as `commander_kind` for the warband). Ids start "aw_". No Cablestalker
	# in a room with lasers or a Bind hazard on Normal (roots_allowed / lasers_allowed). Fights are sized to
	# SETS.aetherworks.budget_mult (+25%).
	"aw_skirmish": {"name": "Skirmish", "size": "standard", "commander": "never",
		"waves": [[{"kind": "Gristlehop", "count": 2}, {"kind": "Splicerling", "count": 4}, {"kind": "Mirebulb", "count": 1}]],
		"extras": ["Gristlehop", "Splicerling"]},
	"aw_tank_row": {"name": "Specimen tanks", "size": "standard", "commander": "never",
		"waves": [[{"kind": "Splicerling", "count": 10, "style": "hatch"}, {"kind": "Hexlantern", "count": 1}]],
		"extras": ["Splicerling", "Splicerling", "Sporewing"]},
	"aw_crossfire": {"name": "Crossfire", "size": "heavy", "commander": "never",
		"waves": [[{"kind": "Voltoad", "count": 1}, {"kind": "Sentry", "count": 2}, {"kind": "Sporewing", "count": 2},
			{"kind": "Mirebulb", "count": 1}]],
		"extras": ["Sporewing", "Gristlehop"]},
	"aw_overflow": {"name": "Overflow pond", "size": "standard", "commander": "never", "hazard": "puddles",
		"waves": [[{"kind": "Voltoad", "count": 2}, {"kind": "Reedlash", "count": 2}]],
		"extras": ["Reedlash", "Gristlehop"]},
	"aw_conduit_ambush": {"name": "Conduit ambush", "size": "standard", "commander": "never",
		"waves": [[{"kind": "Cablestalker", "count": 2, "style": "burrow"}, {"kind": "Gristlehop", "count": 2}],
			[{"kind": "Cablestalker", "count": 1, "style": "burrow"}, {"kind": "Splicerling", "count": 4}]],
		"extras": ["Cablestalker", "Gristlehop"]},
	"aw_guard": {"name": "Guard", "size": "standard", "commander": "never",
		"waves": [[{"kind": "Bulwark", "count": 2}, {"kind": "Voltoad", "count": 1}, {"kind": "Sentry", "count": 1}]],
		"extras": ["Gristlehop", "Splicerling"]},
	# Step 226: the Gardens' kill zone (coolant vents round it), the doors' warband (an Overseer always leads)
	# and the drop-in ambush; their budgets sit under SETS.aetherworks.budget_mult x BUDGET.
	"aw_kill_zone": {"name": "Kill zone", "size": "standard", "commander": "never", "hazard": "coolant",
		"waves": [[{"kind": "Reedlash", "count": 3}, {"kind": "Mirebulb", "count": 1}, {"kind": "Splicerling", "count": 3}]],
		"extras": ["Reedlash", "Splicerling"]},
	"aw_warband": {"name": "Warband", "size": "heavy", "commander": "always", "commander_kind": "Overseer",
		"waves": [[{"kind": "Bulwark", "count": 1}, {"kind": "Sentry", "count": 2}, {"kind": "Voltoad", "count": 1}]],
		"extras": ["Splicerling", "Gristlehop"]},
	"aw_rockslide": {"name": "Drop-in ambush", "size": "standard", "commander": "never",
		"waves": [[{"kind": "Bulwark", "count": 1}, {"kind": "Splicerling", "count": 4}, {"kind": "Gristlehop", "count": 2}]],
		"extras": ["Splicerling", "Gristlehop"]},
	"aw_elite": {"name": "Elite pack", "size": "heavy", "commander": "never",
		"waves": [[{"kind": "Voltoad", "count": 1, "variant": Enums.Variant.ELITE}, {"kind": "Gristlehop", "count": 2},
			{"kind": "Splicerling", "count": 4}]],
		"extras": ["Splicerling", "Gristlehop"]},
	"aw_colour_pack": {"name": "Colour pack", "size": "standard", "commander": "never",
		"pools": [[[{"kind": "Gristlehop", "count": 3}, {"kind": "Voltoad", "count": 1}, {"kind": "Mirebulb", "count": 1}]],
			[[{"kind": "Cablestalker", "count": 1}, {"kind": "Gristlehop", "count": 2}, {"kind": "Sporewing", "count": 1},
				{"kind": "Splicerling", "count": 3}]]],
		"affinity": "pack", "clash_chance": 0.0,
		"extras": ["Gristlehop", "Splicerling"]},
	"aw_containment": {"name": "Containment breach", "size": "standard", "commander": "never",
		"waves": [[{"kind": "Splicerling", "count": 8, "style": "hatch"}, {"kind": "Voltoad", "count": 1}]],
		"extras": ["Splicerling", "Splicerling"]},
	"aw_treasure_trap": {"name": "Treasure trap", "size": "light", "commander": "never", "mimic": "Hollowstump",
		"waves": [[{"kind": "Hollowstump", "count": 1}, {"kind": "Gristlehop", "count": 2}]],
		"extras": ["Gristlehop"]},
	# --- Region 4 (step 321, PLAN-region4 R4-13): the Skyreach Isles. Ids start "sky_". Cast: the Ascended kinds
	# (REGION4_KINDS). Cloudmaw emerges from the cloud (the "burrow" style); the Zenith Marshal leads the warband.
	"sky_skirmish": {"name": "Skirmish", "size": "standard", "commander": "never",
		"waves": [[{"kind": "Skyrake", "count": 4}, {"kind": "Starmote", "count": 3}, {"kind": "Aurorawing", "count": 1}]],
		"extras": ["Skyrake", "Starmote"]},
	"sky_swarm": {"name": "Swarm", "size": "standard", "commander": "never",
		"waves": [[{"kind": "Skyrake", "count": 6}, {"kind": "Starmote", "count": 4}]],
		"extras": ["Skyrake", "Starmote"]},
	"sky_guard": {"name": "Guard", "size": "standard", "commander": "never",
		"waves": [[{"kind": "Starshell Sentinel", "count": 2}, {"kind": "Aurorawing", "count": 1}, {"kind": "Prism Sentry", "count": 1}]],
		"extras": ["Starmote", "Skyrake"]},
	"sky_crossfire": {"name": "Crossfire", "size": "standard", "commander": "never",
		"waves": [[{"kind": "Aurorawing", "count": 2}, {"kind": "Prism Sentry", "count": 2}, {"kind": "Skyrake", "count": 2}]],
		"extras": ["Skyrake", "Starmote"]},
	"sky_kill_zone": {"name": "Kill zone", "size": "heavy", "commander": "never",
		"waves": [[{"kind": "Comet Toad", "count": 2}, {"kind": "Voidstalker", "count": 2}, {"kind": "Starmote", "count": 3}]],
		"extras": ["Starmote", "Skyrake"]},
	"sky_warband": {"name": "Warband", "size": "heavy", "commander": "always", "commander_kind": "Zenith Marshal",
		"waves": [[{"kind": "Starshell Sentinel", "count": 1}, {"kind": "Comet Toad", "count": 1}, {"kind": "Aurorawing", "count": 1}]],
		"extras": ["Skyrake", "Starmote"]},
	"sky_elite": {"name": "Elite pack", "size": "standard", "commander": "never",
		"waves": [[{"kind": "Comet Toad", "count": 1, "variant": Enums.Variant.ELITE}, {"kind": "Skyrake", "count": 3}]],
		"extras": ["Skyrake"]},
	"sky_rockslide": {"name": "Drop-in ambush", "size": "standard", "commander": "never",
		"waves": [[{"kind": "Skyrake", "count": 4}, {"kind": "Starmote", "count": 2}],
			[{"kind": "Aurorawing", "count": 1}, {"kind": "Voidstalker", "count": 2}]],
		"extras": ["Skyrake", "Starmote"]},
	"sky_burrow_ambush": {"name": "Cloud breach", "size": "standard", "commander": "never",
		"waves": [[{"kind": "Cloudmaw", "count": 3, "style": "burrow"}, {"kind": "Skyrake", "count": 2}]],
		"extras": ["Cloudmaw", "Skyrake"]},
	"sky_colour_pack": {"name": "Colour pack", "size": "standard", "commander": "never",
		"pools": [[[{"kind": "Skyrake", "count": 4}, {"kind": "Comet Toad", "count": 1}, {"kind": "Starmote", "count": 2}]],
			[[{"kind": "Aurorawing", "count": 2}, {"kind": "Skyrake", "count": 3}, {"kind": "Prism Sentry", "count": 1}]]],
		"affinity": "pack", "clash_chance": 0.0,
		"extras": ["Skyrake", "Starmote"]},
}

## Recipe sets by region key (step 128). Region 1's is RegionDef.saltmere's (kept there, unchanged);
## region 2's is read by its RegionDef when the Gloamfen is built (step 129). `packs` in the order
## a typical route meets them (PLAN-region2 Gloamfen: Stilthome, Lilyreach, Sporefields,
## Tanglewood, the nest on the loop, the causeway); `more` lists the recipes the dungeon and
## events use. Affinities lean Venom (Tuning.AFFINITY_WEIGHTS.swamp).
const SETS := {
	"gloamfen": {
		"packs": ["fen_skirmish", "fen_kill_zone", "fen_crossfire", "fen_guard", "fen_burrow_ambush",
			"fen_swarm", "fen_warband"],
		"events": {&"elite": "fen_elite", &"rockslide": "fen_rockslide", &"burrow": "fen_burrow_ambush",
			&"colour": "fen_colour_pack"},
		"more": ["fen_treasure_trap", "fen_rise", "fen_pass", "fen_cocoon"],
		"affinity": Tuning.AFFINITY_WEIGHTS.swamp,
	},
	"aetherworks": {
		"packs": ["aw_skirmish", "aw_kill_zone", "aw_crossfire", "aw_guard", "aw_tank_row", "aw_warband",
			"aw_overflow", "aw_conduit_ambush"],
		"events": {&"elite": "aw_elite", &"colour": "aw_colour_pack", &"containment": "aw_containment",
			&"rockslide": "aw_rockslide", &"burrow": "aw_conduit_ambush"},
		"more": ["aw_treasure_trap"],
		"affinity": Tuning.AFFINITY_WEIGHTS.default,
		"budget_mult": 1.25,
	},
	"skyreach": {
		"packs": ["sky_swarm", "sky_skirmish", "sky_guard", "sky_crossfire", "sky_kill_zone", "sky_warband"],
		"events": {&"elite": "sky_elite", &"colour": "sky_colour_pack", &"rockslide": "sky_rockslide",
			&"burrow": "sky_burrow_ambush"},
		"more": [],
		"affinity": Tuning.AFFINITY_WEIGHTS.default,
	},
}


static func role(kind: String) -> String:
	return ROLES.get(kind, "skirmisher")


## The measured part of a kind's threat (a kind without a row counts as a Gristlehop; the unit test allows none).
static func threat_measured(kind: String) -> float:
	return float(THREAT.get(kind, 1.0))


static func variant_mult(variant: int) -> float:
	return VARIANT_THREAT[clampi(variant, 0, VARIANT_THREAT.size() - 1)]


## A kind's threat points at a rank: what a wave pays for it.
static func cost_of(kind: String, variant: int = Enums.Variant.NORMAL) -> float:
	return (threat_measured(kind) + float(THREAT_BONUS.get(kind, 0.0))) * variant_mult(variant)


static func wave_cost(wave: Array) -> float:
	var total := 0.0
	for entry in wave:
		total += cost_of(entry.kind, entry.get("variant", Enums.Variant.NORMAL)) * int(entry.get("count", 1))
	return total


## The heaviest wave of each of a recipe's line-ups on Normal, in points: a standing commander and its underling counted,
## a rolled one not (it is trimmed to the budget when it comes).
static func recipe_points(id: String) -> Array:
	var r: Dictionary = RECIPES[id]
	var out: Array = []
	for lineup in ([r.waves] if r.has("waves") else r.pools):
		var top := 0.0
		for i in lineup.size():
			var pts := wave_cost(lineup[i])
			if i == 0 and r.get("commander", "never") == "always":
				if not lineup[i].any(func(e): return EnemyProfiles.is_commander(e.kind)):
					pts += cost_of(commander_kind(id))
				pts += cost_of("Warden")   # every underling costs about the same
			top = maxf(top, pts)
		out.append(top)
	return out


## The points a recipe's size allows it: SIZES, with heavy reaching its region's own Normal budget (region 3's +25%).
static func size_range(id: String) -> Array:
	var band: Array = SIZES[RECIPES[id].size].duplicate()
	if is_equal_approx(band[1], BUDGET[0]):
		for key in SETS:
			if id in set_ids(key):
				band[1] = set_budget(key, Enums.Mode.NORMAL)
	return band


static func budget(mode: int) -> float:
	return BUDGET[clampi(mode, 0, BUDGET.size() - 1)]


## A recipe's waves for one fight: a deep copy, a line-up picked from its pools, a commander
## rolled (or always there), its forced colour put on every entry, grown for Hard.
## `place` (a key of Tuning.EXTRA_BODIES): where the fight is, for the one more enemy it brings; without one it is the recipe as authored
## (a dungeon's rooms add theirs in DungeonBase._hard_mix).
static func waves(id: String, rng: RandomNumberGenerator, mode: int,
		weights: Array = Tuning.AFFINITY_WEIGHTS.saltmere, place: StringName = &"") -> Array:
	var r: Dictionary = RECIPES[id]
	var src: Array = r.waves if r.has("waves") else r.pools[rng.randi_range(0, r.pools.size() - 1)]
	var out: Array = []
	for w in src:
		var copy: Array = []
		for entry in w:
			copy.append((entry as Dictionary).duplicate())
		out.append(copy)
	var led: bool = r.get("commander", "never") == "always"
	var rolled := false
	if r.get("commander", "never") == "roll" and rng.randf() < Tuning.COMMANDER_CHANCE:
		out[0].push_front({"kind": commander_kind(id), "count": 1, "variant": Enums.Variant.NORMAL})
		led = true
		rolled = true
	elif led and not out[0].any(func(e): return EnemyProfiles.is_commander(e.kind)):
		# Step 395: an "always" recipe whose line-up doesn't name its commander still brings it (the Overseer's
		# and the Zenith Marshal's warbands stood leaderless).
		out[0].push_front({"kind": commander_kind(id), "count": 1, "variant": Enums.Variant.NORMAL})
	if led:   # step 67: every commander comes with one underling, right behind it in the wave
		add_underling(out[0], rng)
	if rolled:
		trim_to_budget(out[0], mode)
	out = fill(out, mode, r.get("extras", []))
	out = add_extra(out, place, r.get("extras", []))
	if r.get("affinity", "") == "pack":
		# Now and then a clash (GDD 17 H): two colours whose fields react, taking turns down the
		# line-up, so their pools meet and flash over (fire + poison) or boil off (fire + frost).
		if rng.randf() < float(r.get("clash_chance", 0.0)):
			var pair: Array = CLASHES[rng.randi_range(0, CLASHES.size() - 1)]
			var i := 0
			for w in out:
				for entry in w:
					entry["affinity"] = pair[i % 2]
					i += 1
			return out
		var k := Affinity.pick(rng, weights)
		for w in out:
			for entry in w:
				entry["affinity"] = k
	return out


## Two colours whose fields react (GroupTactics.REACTIONS): a colour pack's clash.
const CLASHES := [[Affinity.Kind.EMBER, Affinity.Kind.VENOM], [Affinity.Kind.EMBER, Affinity.Kind.FROST]]


## Grows each wave for Hard and up: extras in turn while the wave stays within its own cost ×
## the budgets' ratio. Boss and mini-boss waves (an entry pinned with "at" and a fixed variant)
## are left alone.
static func fill(src: Array, mode: int, extras: Array) -> Array:
	if mode <= Enums.Mode.NORMAL or extras.is_empty():
		return src
	var ratio := budget(mode) / budget(Enums.Mode.NORMAL)
	var out: Array = []
	var next := 0
	for w in src:
		var copy: Array = (w as Array).duplicate()
		if is_boss_wave(copy):
			out.append(copy)
			continue
		var target := wave_cost(copy) * ratio
		var cost := wave_cost(copy)
		var added := true
		while added:   # the next extra in turn that still fits; stop when none does
			added = false
			for k in extras.size():
				var kind: String = extras[(next + k) % extras.size()]
				if cost + cost_of(kind) <= target + 0.01:
					copy.append({"kind": kind, "count": 1})
					cost += cost_of(kind)
					next += k + 1
					added = true
					break
		out.append(copy)
	return out


## Step 570: the one more enemy (Tuning.EXTRA_BODIES[place]) each wave of a regular fight brings, on top of its budget, as a rolled
## commander is. The body is one of the recipe's `extras`, or else more of the wave's most common regular kind, so the fight keeps its
## idea. It joins its kind's entry (and so arrives as they do) or comes on its own, out of the ground if others do. The entry it is in carries "extra": a wave that
## has one is never given another. Boss and mini-boss waves get none. Nothing is rolled: no other placement moves.
static func add_extra(src: Array, place: StringName, extras: Array = []) -> Array:
	var n := Tuning.extra_bodies(place)
	if n <= 0:
		return src
	var out: Array = []
	for i in src.size():
		var kind := "" if is_boss_wave(src[i]) or extra_in(src[i]) > 0 else _extra_kind(src[i], extras, i)
		if kind == "":
			out.append(src[i])
			continue
		var w: Array = (src[i] as Array).duplicate(true)
		var joined := false
		for e in w:
			if e.kind == kind and _plain(e) and (not e.has("at") or e.get("style", "drop") in ["hatch", "swarm"]):
				e["count"] = int(e.get("count", 1)) + n
				e["extra"] = n
				joined = true
				break
		if not joined:
			var one := {"kind": kind, "count": n, "extra": n}
			for e in w:   # out of the ground where the rest are
				if e.get("style", "") in ["burrow", "rise"]:
					one["style"] = e.style
			if w[0].has("affinity"):
				one["affinity"] = w[0].affinity
			w.append(one)
		out.append(w)
	return out


## How many of a wave's bodies are the extra ones, and what they cost.
static func extra_in(wave: Array) -> int:
	return wave.reduce(func(a, e): return a + int(e.get("extra", 0)), 0)


static func extra_cost(wave: Array) -> float:
	return wave.reduce(func(a, e): return a + cost_of(e.kind) * int(e.get("extra", 0)), 0.0)


## A wave with a boss or a mini-boss in it: someone who is no regular kind, or a Normal pinned to its spot.
static func is_boss_wave(wave: Array) -> bool:
	return wave.any(func(e): return not ROLES.has(e.kind) or (e.has("at") and e.get("variant", -1) == Enums.Variant.NORMAL))


## Fodder: no commander, underling or mimic, and no Elite.
static func _plain(entry: Dictionary) -> bool:
	return not role(entry.kind) in ["commander", "underling", "mimic"] and int(entry.get("variant", Enums.Variant.NORMAL)) <= Enums.Variant.NORMAL


## Who the extra one is ("" for nobody). A kind that Binds or drags only where the wave already has it (roots_allowed, lasers_allowed).
static func _extra_kind(wave: Array, extras: Array, index: int) -> String:
	for k in extras.size():
		var kind: String = extras[(index + k) % extras.size()]
		if _plain({"kind": kind}) and (not kind in ["Rootstalker", "Cablestalker", "Voidstalker"] or wave.any(func(e): return e.kind == kind)):
			return kind
	var best := ""
	var most := 0
	for e in wave:
		if _plain(e) and int(e.get("count", 1)) > most:
			most = int(e.get("count", 1))
			best = e.kind
	return best


## Puts one underling right behind the wave's Warcaller (none if it has no Warcaller or already has one).
static func add_underling(wave: Array, rng: RandomNumberGenerator) -> void:
	var at := -1
	for i in wave.size():
		if EnemyProfiles.is_commander(wave[i].kind):
			at = i + 1
		elif role(wave[i].kind) == "underling":
			return
	if at >= 0:
		wave.insert(at, {"kind": underling(rng, String(wave[at - 1].kind)), "count": 1, "variant": Enums.Variant.NORMAL})


## A rolled commander and its underling ride on a recipe authored without them (4.5 points): the
## filler at the back of the wave gives way until it fits the budget (the Elite pack loses its
## Gristlehops; Elites and pinned entries stay).
static func trim_to_budget(wave: Array, mode: int) -> void:
	while wave_cost(wave) > budget(mode) + 0.5:
		var at := -1
		for i in wave.size():
			var e: Dictionary = wave[i]
			if not EnemyProfiles.is_commander(e.kind) and role(e.kind) != "underling" and not e.has("at") \
					and e.get("variant", Enums.Variant.NORMAL) == Enums.Variant.NORMAL:
				at = i
		if at < 0:
			return
		if int(wave[at].get("count", 1)) > 1:
			wave[at].count = int(wave[at].count) - 1
		else:
			wave.remove_at(at)


## The underling a commander brings: a Warden or a Mender by Tuning.UNDERLING_ODDS, or (step 225) the
## odds its own profile names (`underlings`: the Overseer's Guard Drone or Repair Drone).
static func underling(rng: RandomNumberGenerator, lead_kind: String = "") -> String:
	var odds: Dictionary = Tuning.UNDERLING_ODDS
	if lead_kind != "" and EnemyProfiles.lookup(lead_kind).has("underlings"):
		odds = EnemyProfiles.lookup(lead_kind).underlings
	var total := 0.0
	for k in odds:
		total += float(odds[k])
	var roll := rng.randf() * total
	for k in odds:
		roll -= float(odds[k])
		if roll <= 0.0:
			return k
	return odds.keys()[0]


## A field pack's line-up: the first wave flattened to kind names (the commander, if any, is
## left to FieldArea._pack, which stands it off the squad). Returns {kinds, commander, affinity,
## variants}.
static func pack(id: String, rng: RandomNumberGenerator, mode: int,
		weights: Array = Tuning.AFFINITY_WEIGHTS.saltmere, place: StringName = &"") -> Dictionary:
	var w: Array = waves(id, rng, mode, weights, place)[0]
	var kinds: Array = []
	var variants: Array = []
	var lead := false
	var under := ""
	var aff := -1
	for entry in w:
		if EnemyProfiles.is_commander(entry.kind):
			lead = true
			continue
		if role(entry.kind) == "underling":
			under = entry.kind
			continue
		for _i in int(entry.get("count", 1)):
			kinds.append(entry.kind)
			variants.append(entry.get("variant", -1))
		aff = entry.get("affinity", aff)
	return {"kinds": kinds, "commander": lead, "commander_kind": commander_kind(id), "underling": under,
		"affinity": aff, "variants": variants}


## The commander a recipe rolls or brings (step 128: region 2's recipes name the Bogmarshal).
static func commander_kind(id: String) -> String:
	return String(RECIPES[id].get("commander_kind", "Warcaller"))


## A region's recipe set (step 128): {packs: recipe ids in reading order, events: {event kind: recipe
## id}, affinity: weights}, the shape RegionDef.recipes takes. Region 1's lives in RegionDef.saltmere.
static func recipe_set(key: String) -> Dictionary:
	return SETS[key].duplicate(true)


## Every recipe id a set uses (its packs, events and extras), for the tests.
static func set_ids(key: String) -> Array:
	var out: Array = []
	for id in SETS[key].packs + SETS[key].events.values() + SETS[key].get("more", []):
		if not id in out:
			out.append(id)
	return out


## Every kind a recipe can put in a fight: its waves or pools, its extras, its commander (and the
## underlings that come with one) and its mimic.
static func kinds_of(id: String) -> Array:
	var r: Dictionary = RECIPES[id]
	var out: Array = []
	var waves_all: Array = []
	if r.has("waves"):
		waves_all.append_array(r.waves)
	for p in r.get("pools", []):
		waves_all.append_array(p)
	for w in waves_all:
		for e in w:
			if not e.kind in out:
				out.append(e.kind)
	for k in r.get("extras", []):
		if not k in out:
			out.append(k)
	if r.get("commander", "never") != "never":
		for k in [commander_kind(id)] + Tuning.UNDERLING_ODDS.keys():
			if not k in out:
				out.append(k)
	if r.has("mimic") and not r.mimic in out:
		out.append(r.mimic)
	return out


## The Bind rule (PLAN-region2): on Normal no Rootstalker shares a room with grasping roots, so
## Bind comes from one source at a time. False when `waves` hold a Rootstalker and it's Normal.
static func roots_allowed(waves_in: Array, mode: int) -> bool:
	if mode > Enums.Mode.NORMAL:
		return true
	for w in waves_in:
		for e in w:
			if e.kind == "Rootstalker" or e.kind == "Cablestalker" or e.kind == "Voidstalker":
				return false
	return true


## Region 3 (R3-07): on Normal no Cablestalker fights in a room with lasers either (its drag must not
## pull you into a beam). Same shape as roots_allowed: false when `waves_in` hold one and it's Normal.
static func lasers_allowed(waves_in: Array, mode: int) -> bool:
	if mode > Enums.Mode.NORMAL:
		return true
	for w in waves_in:
		for e in w:
			if e.kind == "Cablestalker":
				return false
	return true


## The budget a recipe set's fights use on `mode` (R3-07): region 3's sets carry `budget_mult` (+25%),
## attack slots (EnemyProfiles tokens) stay as they are, so a bigger crowd means more to manage.
static func set_budget(key: String, mode: int) -> float:
	return budget(mode) * float(SETS.get(key, {}).get("budget_mult", 1.0))
