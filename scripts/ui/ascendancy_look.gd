class_name AscendancyLook
extends RefCounted
## Step 674 (playtest 6 row A, GDD 16 "The ascendancy page"): how each form's ascendancy looks. AscendancyMap draws the page
## from one of these: the backdrop, the pose, what the arms are made of, the node's shape, and the capstone's mark.
##   Pyrefang: three tails of fire from its heart.      Magmaul: lava splitting the mountain.
##   Flarelock: three shots and the flares they leave.  Ashveil: candle smoke with writing burning in it.
## A new form needs a row in DATA, spots and glyphs for its ten nodes, and a mark in AscendancyMap._draw_mark.

const SHADERS := "res://scripts/visuals/shaders/"

## spots: where each node stands on the 1600 x 900 canvas (&"start" is the light in its chest, the gun's muzzle, ..).
## bows: how far the link that arrives at a node (or, for "<id>>", leaves it for the capstone) bends to one side, in pixels.
## shift: how far left of the middle the creature stands; cam / look / fov: its camera; at: how far into the pose it holds.
const DATA := {
	&"pyrefang": {
		"back": "asc_back_fire", "link": "asc_fire", "wide": 96.0, "under": "asc_fire", "under_wide": 170.0, "under_gain": 0.5,
		"accent": Color(1.0, 0.5, 0.12), "hot": Color(1.0, 0.86, 0.55), "own": Color(0.62, 0.17, 0.03), "dark": Color(0.055, 0.032, 0.032), "dim": Color(0.62, 0.52, 0.51),
		"shape": "disc", "motes": {"amount": 0.10, "drift": Vector2(1.0, 0.7), "tint": Vector3(1.0, 0.5, 0.15), "soft": 0.12, "streak": 0.8},
		"pose": "evo_stalk", "at": 0.55, "moment": "evo_howl", "secs": 2.6, "step": Vector3(0.19, -0.17, 0), "yaw": -128.0, "cam": Vector3(0.0, 1.35, 3.3), "look": Vector3(0.05, 1.28, 0), "fov": 30.0, "shift": 525.0,
		"key": Color(1.0, 0.45, 0.14), "rim": Color(0.42, 0.5, 1.0), "air": Color(0.30, 0.22, 0.32),
		"arms": ["The hunt", "The fang", "The smoke"],
		"spots": {&"start": Vector2(386, 458), &"pa1": Vector2(640, 118), &"pa2": Vector2(806, 128), &"pa3": Vector2(966, 214), &"pb1": Vector2(640, 412), &"pb2": Vector2(800, 462),
			&"pb3": Vector2(952, 440), &"pc1": Vector2(560, 640), &"pc2": Vector2(748, 742), &"pc3": Vector2(944, 700), &"pcap": Vector2(1108, 440)},
		"bows": {"pa1": -38.0, "pa2": -20.0, "pa3": -16.0, "pb1": 14.0, "pb2": -10.0, "pb3": 8.0, "pc1": 34.0, "pc2": 20.0, "pc3": 16.0, "pa3>": -44.0, "pc3>": 44.0},
		"glyphs": {&"pa1": "st_hastened", &"pa2": "st_burn", &"pa3": "slash", &"pb1": "weapon", &"pb2": "st_bleed", &"pb3": "heart", &"pc1": "evolve", &"pc2": "st_hastened", &"pc3": "st_fortified"}},
	&"magmaul": {
		"back": "asc_back_rock", "link": "asc_lava", "wide": 84.0, "under": "asc_glow", "under_wide": 210.0, "under_gain": 0.6, "crack": 13.0,
		"accent": Color(1.0, 0.36, 0.10), "hot": Color(1.0, 0.82, 0.45), "own": Color(0.86, 0.24, 0.03), "dark": Color(0.060, 0.045, 0.045), "dim": Color(0.66, 0.58, 0.56),
		"shape": "block", "motes": {"amount": 0.05, "drift": Vector2(0.1, 0.45), "tint": Vector3(1.0, 0.38, 0.10), "soft": 0.10, "streak": 1.0},
		"pose": "evo_loom", "at": 0.6, "moment": "evo_slam", "secs": 2.2, "yaw": -128.0, "cam": Vector3(0.0, 1.5, 5.0), "look": Vector3(0.0, 1.38, 0), "fov": 30.0, "shift": 545.0,
		"key": Color(1.0, 0.36, 0.10), "rim": Color(0.75, 0.55, 0.55), "air": Color(0.30, 0.22, 0.22),
		"arms": ["The shell", "The fist", "The core"],
		"spots": {&"start": Vector2(358, 566), &"ma1": Vector2(640, 262), &"ma2": Vector2(790, 142), &"ma3": Vector2(975, 188), &"mb1": Vector2(648, 456), &"mb2": Vector2(806, 416),
			&"mb3": Vector2(956, 458), &"mc1": Vector2(604, 660), &"mc2": Vector2(780, 726), &"mc3": Vector2(962, 676), &"mcap": Vector2(1108, 440)},
		"bows": {"ma3>": -26.0, "mc3>": 26.0},
		"glyphs": {&"ma1": "st_fortified", &"ma2": "board", &"ma3": "ord_hold", &"mb1": "blunt", &"mb2": "st_numb", &"mb3": "st_sundered", &"mc1": "core", &"mc2": "heart", &"mc3": "ord_ward"}},
	&"flarelock": {
		"back": "asc_back_flare", "link": "asc_tracer", "wide": 110.0, "under": "asc_glow", "under_wide": 190.0, "under_gain": 0.22,
		"accent": Color(1.0, 0.68, 0.28), "hot": Color(1.0, 0.90, 0.66), "own": Color(0.66, 0.34, 0.08), "dark": Color(0.030, 0.050, 0.060), "dim": Color(0.56, 0.66, 0.70),
		"shape": "plate", "motes": {"amount": 0.05, "drift": Vector2(0.8, -0.5), "tint": Vector3(1.0, 0.62, 0.28), "soft": 0.08, "streak": 0.8},
		"pose": "evo_aim", "at": 0.7, "moment": "evo_fire", "secs": 2.2, "yaw": -142.0, "cam": Vector3(0.0, 1.35, 4.2), "look": Vector3(0.0, 1.2, 0), "fov": 30.0, "shift": 610.0,
		"hold": "Handcannon", "key": Color(1.0, 0.60, 0.28), "rim": Color(0.36, 0.75, 0.85), "air": Color(0.24, 0.32, 0.36),
		"arms": ["Aim", "Powder", "Nerve"],
		"spots": {&"start": Vector2(492, 450), &"fa1": Vector2(640, 214), &"fa2": Vector2(800, 128), &"fa3": Vector2(972, 196), &"fb1": Vector2(660, 402), &"fb2": Vector2(812, 416),
			&"fb3": Vector2(960, 432), &"fc1": Vector2(620, 610), &"fc2": Vector2(780, 706), &"fc3": Vector2(956, 676), &"fcap": Vector2(1108, 440)},
		"bows": {"fa1": -18.0, "fa2": -14.0, "fa3": -20.0, "fa3>": -34.0, "fc1": 18.0, "fc2": 14.0, "fc3": 20.0, "fc3>": 34.0},
		"glyphs": {&"fa1": "stats", &"fa2": "search", &"fa3": "shot", &"fb1": "material", &"fb2": "st_burn", &"fb3": "hazard", &"fc1": "st_hastened", &"fc2": "flag", &"fc3": "st_fortified"}},
	&"ashveil": {
		"back": "asc_back_ash", "link": "asc_script", "wide": 120.0, "under": "asc_glow", "under_wide": 200.0, "under_gain": 0.20,
		"accent": Color(0.80, 0.66, 1.0), "hot": Color(1.0, 0.88, 0.66), "own": Color(0.34, 0.22, 0.50), "dark": Color(0.045, 0.036, 0.070), "dim": Color(0.62, 0.58, 0.74),
		"shape": "eye", "motes": {"amount": 0.09, "drift": Vector2(0.25, -0.30), "tint": Vector3(0.62, 0.56, 0.72), "soft": 0.05, "streak": 1.0},
		"pose": "evo_oracle", "at": 0.6, "moment": "evo_lift", "secs": 2.4, "yaw": -128.0, "cam": Vector3(0.0, 1.35, 3.6), "look": Vector3(0.05, 1.24, 0), "fov": 30.0, "shift": 545.0,
		"hold": "Staff", "key": Color(1.0, 0.66, 0.36), "rim": Color(0.62, 0.45, 1.0), "air": Color(0.30, 0.27, 0.42),
		"arms": ["The hand", "The reading", "The vigil"],
		"spots": {&"start": Vector2(521, 448), &"oa1": Vector2(626, 236), &"oa2": Vector2(782, 204), &"oa3": Vector2(954, 124), &"ob1": Vector2(676, 482), &"ob2": Vector2(806, 404),
			&"ob3": Vector2(958, 462), &"oc1": Vector2(596, 660), &"oc2": Vector2(772, 688), &"oc3": Vector2(950, 764), &"ocap": Vector2(1108, 440)},
		"bows": {"oa1": -14.0, "oa2": 22.0, "oa3": -16.0, "oa3>": -60.0, "ob1": 12.0, "ob2": -18.0, "ob3": 18.0, "oc1": -20.0, "oc2": -22.0, "oc3": 16.0, "oc3>": 60.0},
		"glyphs": {&"oa1": "cast", &"oa2": "weapon", &"oa3": "book", &"ob1": "stats", &"ob2": "search", &"ob3": "st_burn", &"oc1": "heart", &"oc2": "disk_mp", &"oc3": "lamp"}},
}


static func of(form: StringName) -> Dictionary:
	return DATA.get(form, DATA[&"pyrefang"])


static func shader(file: String) -> Shader:
	return load(SHADERS + file + ".gdshader")


## The sound of a point spent here, and of the capstone.
static func sound(form: StringName, cap: bool) -> String:
	return ("ascend_cap_" if cap else "ascend_") + String(form)


## The path of a link, bent `bow` pixels to one side; `crack`: broken stone doesn't split in a smooth curve.
static func path(a: Vector2, b: Vector2, bow: float, crack := 0.0, seed_at := 0) -> PackedVector2Array:
	var out := PackedVector2Array()
	var side := (b - a).normalized().orthogonal()
	var c := (a + b) * 0.5 + side * bow * 2.0
	var n := 24
	for i in n + 1:
		var t := float(i) / n
		var p := a.lerp(c, t).lerp(c.lerp(b, t), t)
		if crack > 0.0:
			var k := t * 5.0
			var from := sin(floorf(k) * 12.9 + seed_at * 7.7) if floorf(k) > 0.0 else 0.0
			var to := sin(ceilf(k) * 12.9 + seed_at * 7.7) if ceilf(k) < 5.0 else 0.0
			p += side * lerpf(from, to, k - floorf(k)) * crack
		out.append(p)
	return out
