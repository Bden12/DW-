class_name DeepBiome
extends RefCounted
## What a stretch of the Lantern Deep is made of (step 422, GDD 20): its rock, floor, air, and which pieces stand in for
## the mine kit's. The map, the fights and the footprints are the same whatever the biome. The Flooded Workings are the
## look the owner approved in step 402: they add nothing and swap nothing.

const WORKINGS := &"workings"
const CRYSTAL := &"crystal"
const FOSSIL := &"fossil"
const BASALT := &"basalt"      # below the Drowned Gate (step 446)

const NAMES := {WORKINGS: "Flooded Workings", CRYSTAL: "Crystal Galleries", FOSSIL: "Fossil Beds", BASALT: "Basalt Organ"}
const ABOUT := {
	WORKINGS: "The Flooded Workings: black water, geysers under the floor, and mire that holds your feet.",
	CRYSTAL: "The Crystal Galleries: quartz that holds a charge underfoot, and fangs of it that let go of the roof.",
	FOSSIL: "The Fossil Beds: old bones, spore mounds that burst when stepped on, and a roof that comes down in runs.",
	BASALT: "The Basalt Organ: black stone in six-sided pipes, some that slam up out of the floor, and a breath from the wall that carries you off."}

## Mine piece -> what stands there instead: [pieces to choose from, size].
const SWAP := {
	WORKINGS: {},
	CRYSTAL: {
		&"frame": [[&"quartz_arch"], 0.85], &"half_frame": [[&"quartz_half"], 1.0], &"column": [[&"quartz_column"], 1.0],
		&"stalagmites": [[&"quartz_cluster"], 1.0], &"rubble": [[&"quartz_chips", &"rubble"], 1.0], &"boulder": [[&"geode", &"boulder"], 0.9],
		&"ribs": [[&"quartz_log"], 1.0], &"planks": [[&"quartz_chips"], 0.8]},
	FOSSIL: {
		&"frame": [[&"rib_arch"], 0.8], &"half_frame": [[&"rib_half"], 1.0], &"column": [[&"spine_column"], 1.0],
		&"stalagmites": [[&"tusks"], 1.0], &"rubble": [[&"bone_rubble", &"rubble"], 1.0], &"boulder": [[&"ammonite", &"vertebra", &"boulder"], 0.95],
		&"hoist": [[&"skull"], 1.0], &"planks": [[&"bone_rubble"], 0.8]},
	BASALT: {
		&"frame": [[&"pipe_arch"], 0.85], &"half_frame": [[&"pipe_half"], 1.0], &"column": [[&"pipe_column"], 1.0],
		&"stalagmites": [[&"pipe_steps"], 1.0], &"rubble": [[&"pipe_rubble"], 1.0], &"boulder": [[&"pipe_drum", &"pipe_steps"], 0.95],
		&"ribs": [[&"pipe_log"], 1.0], &"hoist": [[&"pipe_organ"], 1.0], &"planks": [[&"pipe_rubble"], 0.8]},
}
## Uniforms over the approved ones of deep_rock.gdshader and deep_floor.gdshader.
const ROCK := {
	WORKINGS: {},
	CRYSTAL: {"rock_color": Color(0.23, 0.24, 0.30), "band_color": Color(0.33, 0.31, 0.34), "pale_color": Color(0.60, 0.585, 0.57),
		"wetness": 0.45, "quartz": 1.0},
	FOSSIL: {"rock_color": Color(0.335, 0.285, 0.225), "band_color": Color(0.41, 0.315, 0.22), "pale_color": Color(0.60, 0.53, 0.42),
		"wetness": 0.0, "strata": 1.0, "fossils": 1.0},
	BASALT: {"rock_color": Color(0.165, 0.165, 0.175), "band_color": Color(0.22, 0.185, 0.16), "pale_color": Color(0.47, 0.455, 0.43),
		"wetness": 0.0, "basalt": 1.0},
}
const FLOOR := {
	WORKINGS: {},
	CRYSTAL: {"silt_color": Color(0.225, 0.23, 0.265), "rock_color": Color(0.215, 0.225, 0.285), "slab_color": Color(0.34, 0.345, 0.385),
		"water_color": Color(0.016, 0.026, 0.040), "chips": 1.0},
	FOSSIL: {"silt_color": Color(0.315, 0.275, 0.225), "rock_color": Color(0.27, 0.235, 0.19), "slab_color": Color(0.38, 0.345, 0.295),
		"dry": 1.0, "shells": 1.0},
	BASALT: {"silt_color": Color(0.36, 0.345, 0.325), "rock_color": Color(0.215, 0.215, 0.23), "slab_color": Color(0.40, 0.385, 0.365),
		"dry": 1.0, "pipes": 1.0},
}
## What else grows from the walls, over the mine's own dressing: [piece, share of wall edges, smallest, largest, how far
## it leans out (radians), how far back up the rock it may sit (m)]. Nothing here reaches the floor you fight on.
const GROWTH := {
	WORKINGS: [],
	CRYSTAL: [[&"quartz_cluster", 0.75, 0.8, 1.7, 0.7, 1.1], [&"quartz_cluster", 0.6, 0.5, 1.1, 0.9, 0.5], [&"quartz_half", 0.25, 0.8, 1.3, 0.0, 0.0],
		[&"quartz_column", 0.3, 0.6, 0.95, 0.55, 1.6]],
	FOSSIL: [[&"tusks", 0.25, 0.7, 1.2, 0.7, 0.8], [&"vertebra", 0.2, 0.5, 0.9, 0.9, 1.0], [&"ammonite", 0.2, 0.7, 1.1, 0.6, 0.9]],
	BASALT: [[&"pipe_half", 0.3, 0.8, 1.25, 0.0, 0.0], [&"pipe_steps", 0.3, 0.7, 1.1, 0.0, 0.4]],
}
## The air over DEEP_LOOK: [ambient, fog, volumetric albedo, volumetric density].
const AIR := {
	WORKINGS: [],
	CRYSTAL: [Color(0.60, 0.61, 0.74), Color(0.045, 0.047, 0.075), Color(0.86, 0.85, 0.92), 0.007],
	FOSSIL: [Color(0.66, 0.58, 0.52), Color(0.070, 0.053, 0.038), Color(0.90, 0.82, 0.70), 0.011],
	BASALT: [Color(0.62, 0.62, 0.62), Color(0.050, 0.049, 0.046), Color(0.88, 0.86, 0.78), 0.009],
}


## Below 16 (step 446) every four depths draw one from all four by your chart's seed, never the same twice running.
static func at(depth: int, chart_seed := 0) -> StringName:
	if depth > 12:
		var is_now := BASALT
		for band in range(4, floori((depth - 1) / 4.0) + 1):
			var others: Array = NAMES.keys().filter(func(b: StringName) -> bool: return b != is_now)
			is_now = others[absi(hash([chart_seed, "band", band])) % others.size()]
		return is_now
	return WORKINGS if depth <= 4 else (CRYSTAL if depth <= 8 else FOSSIL)


## No standing water down there.
static func is_dry(biome: StringName) -> bool:
	return biome in [FOSSIL, BASALT]


## [piece, size] for a mine piece placed `at` (the same spot always gets the same one).
static func piece(biome: StringName, id: StringName, spot: Vector3) -> Array:
	var swap: Array = SWAP[biome].get(id, [])
	if swap.is_empty():
		return [id, 1.0]
	var from: Array = swap[0]
	return [from[absi(hash(Vector2i(roundi(spot.x * 10.0), roundi(spot.z * 10.0)))) % from.size()], swap[1]]
