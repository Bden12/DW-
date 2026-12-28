class_name AmbienceSynth
extends RefCounted
## Synthesised ambience beds, one-shots and stingers (docs/audio/README.md, "Ambience and
## stingers"). No sample files. 16 kHz mono floats; `to_wav` makes streams (looping or not).
## Loops are seamless: noise is filtered twice round the same buffer and tones are snapped to
## whole cycles, so the end meets the start.

const RATE := 16000

## Per area: loops (name → seconds, gain in dB, kind) and one-shots (name → seconds).
## kind: "bed" plain, "river" follows nearby water, "portal" is positional at the Realm Portal.
const BEDS := {
	&"camp": {
		"loops": {
			"hum": {"len": 10.0, "db": -12.0, "kind": "bed"},
			"whine": {"len": 12.0, "db": -26.0, "kind": "bed"},
			"vent": {"len": 14.0, "db": -22.0, "kind": "bed"},
			"portal": {"len": 8.0, "db": -8.0, "kind": "portal"},
		},
		"shots": {"relay_click": 0.25, "steam_puff": 1.2, "far_chime": 2.5},
	},
	&"flats": {
		"loops": {
			"wind": {"len": 13.0, "db": -13.0, "kind": "bed"},
			"grass": {"len": 11.0, "db": -22.0, "kind": "bed"},
			"shore": {"len": 14.0, "db": -26.0, "kind": "bed"},
			"river": {"len": 9.0, "db": -10.0, "kind": "river"},
		},
		"shots": {"gull": 1.4, "whistle": 2.0, "reeds": 1.0},
	},
	&"spire": {
		"loops": {
			"hum": {"len": 12.0, "db": -11.0, "kind": "bed"},
			"water": {"len": 10.0, "db": -19.0, "kind": "bed"},
			"air": {"len": 14.0, "db": -21.0, "kind": "bed"},
			"drips": {"len": 11.0, "db": -14.0, "kind": "bed"},
		},
		"shots": {"drip": 0.9, "splash": 1.2, "groan": 2.5},
	},
	# Step 557, region 2: Gloamfen's field and Blightroot Hollow.
	&"fen": {
		"loops": {
			"mist": {"len": 14.0, "db": -15.0, "kind": "bed"},
			"insects": {"len": 9.0, "db": -30.0, "kind": "bed"},
			"frogs": {"len": 13.0, "db": -17.0, "kind": "bed"},
			"mere": {"len": 11.0, "db": -9.0, "kind": "river"},
		},
		"shots": {"bubble": 1.0, "croak": 1.1, "bittern": 2.8, "stilt": 1.7},
	},
	&"hollow": {
		"loops": {
			"roots": {"len": 13.0, "db": -11.0, "kind": "bed"},
			"vat": {"len": 12.0, "db": -14.0, "kind": "bed"},
			"spores": {"len": 10.0, "db": -26.0, "kind": "bed"},
			"seep": {"len": 11.0, "db": -17.0, "kind": "bed"},
		},
		"shots": {"gulp": 1.4, "root_creak": 2.2, "sigh": 3.0},
	},
	# Step 560, regions 3 and 4. A hazard's tell must stay its own: no rising hum or beep in the lab (lasers), no high chime in
	# the sanctums and the citadel (a moonlight bridge chimes before it fades).
	&"grounds": {
		"loops": {
			"ducts": {"len": 13.0, "db": -14.0, "kind": "bed"},
			"transformer": {"len": 10.0, "db": -23.0, "kind": "bed"},
			"overgrowth": {"len": 11.0, "db": -25.0, "kind": "bed"},
			"coolant": {"len": 9.0, "db": -12.0, "kind": "river"},
		},
		"shots": {"sheet_metal": 1.8, "servo": 1.3, "static": 0.9},
	},
	&"crucible": {
		"loops": {
			"reactor": {"len": 12.0, "db": -11.0, "kind": "bed"},
			"vents": {"len": 14.0, "db": -21.0, "kind": "bed"},
			"tanks": {"len": 11.0, "db": -18.0, "kind": "bed"},
			"lamps": {"len": 9.0, "db": -34.0, "kind": "bed"},
		},
		"shots": {"clank": 2.0, "tank": 1.3, "pipe": 1.9},
	},
	&"isles": {
		"loops": {
			"high_wind": {"len": 14.0, "db": -14.0, "kind": "bed"},
			"cloud_sea": {"len": 12.0, "db": -17.0, "kind": "bed"},
			"star_glass": {"len": 13.0, "db": -29.0, "kind": "bed"},
		},
		"shots": {"glass_tree": 2.6, "gust": 2.4, "sky_call": 2.4},
	},
	&"sanctum": {
		"loops": {
			"vault": {"len": 13.0, "db": -15.0, "kind": "bed"},
			"stone_song": {"len": 12.0, "db": -21.0, "kind": "bed"},
			"dust": {"len": 10.0, "db": -30.0, "kind": "bed"},
		},
		"shots": {"far_bell": 4.0, "stone": 1.6, "breath": 3.0},
	},
	&"citadel": {
		"loops": {
			"orrery": {"len": 12.0, "db": -12.0, "kind": "bed"},
			"gears": {"len": 10.0, "db": -23.0, "kind": "bed"},
			"heights": {"len": 14.0, "db": -19.0, "kind": "bed"},
		},
		"shots": {"great_bell": 4.5, "gear": 1.5, "chain": 1.4},
	},
}
const SHOT_VARIANTS := 3
## Stingers: name → seconds.
const STINGERS := {
	&"ambush": 2.0, &"cleared": 2.2, &"boss_phase": 2.6,
	&"level_up": 2.0, &"evolution": 4.2, &"chest": 1.4,
}


static func midi_hz(n: float) -> float:
	return 440.0 * pow(2.0, (n - 69.0) / 12.0)


# --- Streams ---------------------------------------------------------------------------------

static func to_wav(buf: PackedFloat32Array, p_loop: bool) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(buf.size() * 2)
	for i in buf.size():
		bytes.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	if p_loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = buf.size()
	return w


## Every loop and one-shot of an area as streams: {"loops": {name: stream}, "shots": {name: [streams]}}.
## `scale` shortens loops for tests.
static func area_streams(area: StringName, scale: float = 1.0) -> Dictionary:
	var out := {"loops": {}, "shots": {}}
	var bed: Dictionary = BEDS[area]
	for nm in bed.loops:
		out.loops[nm] = to_wav(loop(area, nm, scale), true)
	for nm in bed.shots:
		var list := []
		for v in SHOT_VARIANTS:
			list.append(to_wav(shot(area, nm, v), false))
		out.shots[nm] = list
	return out


# --- Loops -----------------------------------------------------------------------------------

static func loop(area: StringName, name: String, scale: float = 1.0) -> PackedFloat32Array:
	var secs: float = BEDS[area].loops[name].len * scale
	var n := int(secs * RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s/%s" % [area, name])
	var b := PackedFloat32Array()
	b.resize(n)
	match "%s/%s" % [area, name]:
		"camp/hum":
			var f1 := _snap(50.0, secs)
			var f2 := f1 + 3.0 / secs   # a slow beat between two near tones
			var mid := _band(n, rng, 180.0, 700.0)
			for i in n:
				var t := float(i) / RATE
				var rip := 0.65 + 0.35 * sin(TAU * 2.0 * i / n)
				b[i] = 0.5 * sin(TAU * f1 * t) + 0.4 * sin(TAU * f2 * t) + 0.22 * sin(TAU * 2.0 * f1 * t) \
					+ 0.08 * sin(TAU * 3.0 * f1 * t) + mid[i] * 0.5 * rip
		"camp/whine":
			var fa := _snap(1400.0, secs)
			var fb := _snap(2110.0, secs)
			for i in n:
				var t := float(i) / RATE
				var sa := pow(0.5 + 0.5 * sin(TAU * 1.0 * i / n), 2.0)
				var sb := pow(0.5 + 0.5 * sin(TAU * 2.0 * i / n + 1.7), 2.0)
				b[i] = sin(TAU * fa * t) * sa * 0.6 + sin(TAU * fb * t) * sb * 0.45 \
					+ sin(TAU * _snap(2800.0, secs) * t) * sa * sb * 0.2
		"camp/vent":
			var air := _band(n, rng, 700.0, 3200.0)
			for i in n:
				var br := pow(0.5 + 0.5 * sin(TAU * 1.0 * i / n), 2.0) * 0.7 + 0.3 * (0.5 + 0.5 * sin(TAU * 3.0 * i / n))
				b[i] = air[i] * br
		"camp/portal":
			var f := _snap(110.0, secs)
			for i in n:
				var t := float(i) / RATE
				var trem := 0.7 + 0.3 * sin(TAU * 5.0 * i / n)
				b[i] = 0.5 * sin(TAU * f * t) + 0.32 * sin(TAU * f * 1.5 * t) + 0.25 * sin(TAU * (f + 2.0 / secs) * t) \
					+ 0.12 * sin(TAU * _snap(880.0, secs) * t) * trem
		"flats/wind":
			var low := _band(n, rng, 0.0, 420.0)
			var upper := _band(n, rng, 420.0, 1400.0)
			for i in n:
				var g := _gust(i, n, 2.0, 3.0, 0.4)
				b[i] = low[i] * (0.25 + 0.75 * g) + upper[i] * 0.35 * g * g
		"flats/grass":
			var hiss := _band(n, rng, 3000.0, 7200.0)
			for i in n:
				b[i] = hiss[i] * (0.15 + 0.85 * _gust(i, n, 3.0, 4.0, 2.1))
		"flats/shore":
			var surf := _band(n, rng, 0.0, 900.0)
			var foam := _band(n, rng, 2000.0, 5200.0)
			for i in n:
				var sw := 0.5 + 0.5 * sin(TAU * 3.0 * i / n)
				b[i] = surf[i] * (0.3 + 0.7 * sw) + foam[i] * 0.4 * sw * sw
		"flats/river":
			var body := _band(n, rng, 300.0, 2500.0)
			var spark := _band(n, rng, 1800.0, 5600.0)
			var flick := _band(n, rng, 0.0, 7.0)
			for i in n:
				b[i] = body[i] * 0.7 + spark[i] * 0.5 * (0.55 + 0.45 * flick[i] * 3.0)
		"spire/hum":
			var f := _snap(38.0, secs)
			var f2 := _snap(57.0, secs)
			for i in n:
				var t := float(i) / RATE
				var d := 0.7 + 0.3 * sin(TAU * 2.0 * i / n)
				b[i] = 0.7 * sin(TAU * f * t) * d + 0.4 * sin(TAU * f2 * t) * (1.7 - d) \
					+ 0.2 * sin(TAU * _snap(76.0, secs) * t)
		"spire/water":
			var far := _band(n, rng, 100.0, 900.0)
			var hi := _band(n, rng, 900.0, 2600.0)
			var slow := _band(n, rng, 0.0, 1.5)
			for i in n:
				b[i] = far[i] * (0.6 + 0.4 * slow[i] * 3.0) + hi[i] * 0.18
		"spire/air":
			var low := _band(n, rng, 0.0, 260.0)
			var f := _snap(310.0, secs)
			for i in n:
				var t := float(i) / RATE
				b[i] = low[i] * 0.8 + 0.05 * sin(TAU * f * t) * (0.5 + 0.5 * sin(TAU * 2.0 * i / n))
		"spire/drips":
			var drops := 7
			for k in drops:
				var at := (float(k) + rng.randf_range(0.1, 0.9)) / drops * secs
				_drip(b, at, rng.randf_range(900.0, 2200.0), rng.randf_range(0.04, 0.09), rng.randf_range(0.6, 1.0), true)
			var low2 := _band(n, rng, 0.0, 90.0)
			for i in n:
				b[i] += low2[i] * 0.05
		"fen/mist":   # still, close air over the marsh, a thin hollow note coming and going in it
			var low := _band(n, rng, 0.0, 240.0)
			var reeds := _band(n, rng, 500.0, 1300.0)
			var f := _snap(196.0, secs)
			for i in n:
				var t := float(i) / RATE
				var g := _gust(i, n, 1.0, 2.0, 0.9)
				b[i] = low[i] * (0.45 + 0.55 * g) + reeds[i] * 0.16 * g * g + 0.05 * sin(TAU * f * t) * (1.0 - g)
		"fen/insects":   # two choirs of crickets, one answering the other
			var fa := _snap(3650.0, secs)
			var fb := _snap(4420.0, secs)
			var ra := _snap(27.0, secs)
			var rb := _snap(38.0, secs)
			for i in n:
				var t := float(i) / RATE
				var ca := smoothstep(0.35, 0.75, 0.5 + 0.5 * sin(TAU * 7.0 * i / n))
				var cb := smoothstep(0.3, 0.8, 0.5 + 0.5 * sin(TAU * 5.0 * i / n + 2.0))
				b[i] = sin(TAU * fa * t) * pow(0.5 + 0.5 * sin(TAU * ra * t), 2.0) * (0.12 + 0.88 * ca) * 0.6 \
					+ sin(TAU * fb * t) * pow(0.5 + 0.5 * sin(TAU * rb * t), 2.0) * (0.1 + 0.9 * cb) * 0.4
		"fen/frogs":   # a far chorus: three voices that call in turn, and small peepers over them
			for k in 9:
				var at := (float(k) + rng.randf_range(0.05, 0.75)) / 9.0 * secs
				var voice := k % 3
				_croak(b, at, [225.0, 290.0, 365.0][voice] * rng.randf_range(0.97, 1.03), [9, 7, 12][voice], [31.0, 24.0, 44.0][voice],
					rng.randf_range(0.45, 0.9), true)
			for k in 11:
				_peep(b, rng.randf() * secs, rng.randf_range(2150.0, 2500.0), rng.randf_range(0.06, 0.16))
		"fen/mere":   # thick water nosing at the stilts, and gas coming up through it
			var body := _band(n, rng, 90.0, 520.0)
			var lap := _band(n, rng, 500.0, 1900.0)
			for i in n:
				var sw := _gust(i, n, 5.0, 8.0, 0.3)
				b[i] = body[i] * (0.3 + 0.7 * sw) + lap[i] * 0.3 * sw * sw * sw
			for k in 8:
				_drip(b, (float(k) + rng.randf()) / 8.0 * secs, rng.randf_range(230.0, 480.0), rng.randf_range(0.05, 0.1), rng.randf_range(0.6, 1.1), true)
		"hollow/roots":   # the dead tree's weight: two low tones that rub, and the wood taking the strain
			var f := _snap(41.0, secs)
			var f2 := f + 2.0 / secs
			var f3 := _snap(61.5, secs)
			var strain := _band(n, rng, 70.0, 330.0)
			for i in n:
				var t := float(i) / RATE
				var g := _gust(i, n, 1.0, 3.0, 1.4)
				b[i] = 0.5 * sin(TAU * f * t) + 0.4 * sin(TAU * f2 * t) + 0.25 * sin(TAU * f3 * t) * g + strain[i] * 0.5 * g * g
		"hollow/vat":   # something thick, simmering a long way down
			var deep := _band(n, rng, 0.0, 170.0)
			for i in n:
				b[i] = deep[i] * 0.35 * (0.6 + 0.4 * sin(TAU * 2.0 * i / n))
			for k in 26:
				_drip(b, rng.randf() * secs, rng.randf_range(85.0, 260.0), rng.randf_range(0.06, 0.15), rng.randf_range(0.3, 1.0), true)
		"hollow/spores":   # the place breathes: in, a rest, out
			var hiss := _band(n, rng, 1700.0, 4800.0)
			var body := _band(n, rng, 350.0, 900.0)
			for i in n:
				var u := fposmod(2.0 * i / n, 1.0)
				var br := pow(sin(PI * clampf(u / 0.42, 0.0, 1.0)), 2.0) * 0.6 + pow(sin(PI * clampf((u - 0.48) / 0.52, 0.0, 1.0)), 2.0)
				b[i] = hiss[i] * (0.08 + 0.7 * br) + body[i] * 0.5 * br
		"hollow/seep":   # slow, heavy drops: sap, not water
			for k in 6:
				var at := (float(k) + rng.randf_range(0.1, 0.9)) / 6.0 * secs
				var f := rng.randf_range(420.0, 900.0)
				var g := rng.randf_range(0.6, 1.0)
				_drip(b, at, f, rng.randf_range(0.05, 0.09), g, true)
				_drip(b, at + 0.23, f * 0.98, 0.07, g * 0.3, true)   # the hall gives it back, twice
				_drip(b, at + 0.51, f * 0.96, 0.08, g * 0.14, true)
			var low3 := _band(n, rng, 0.0, 110.0)
			for i in n:
				b[i] += low3[i] * 0.06
		"grounds/ducts":   # wind that has found the ductwork
			var low := _band(n, rng, 0.0, 330.0)
			var pipe := _band(n, rng, 260.0, 520.0)
			for i in n:
				var g := _gust(i, n, 2.0, 3.0, 1.1)
				b[i] = low[i] * (0.3 + 0.7 * g) + pipe[i] * 0.4 * g * g
		"grounds/transformer":   # one substation still live
			var f := _snap(60.0, secs)
			for i in n:
				var t := float(i) / RATE
				var sw := 0.75 + 0.25 * sin(TAU * 2.0 * i / n)
				b[i] = 0.35 * sin(TAU * f * t) + 0.5 * sin(TAU * 2.0 * f * t) + 0.28 * sin(TAU * 4.0 * f * t) * sw + 0.12 * sin(TAU * 6.0 * f * t) * sw
		"grounds/overgrowth":
			var leaf := _band(n, rng, 2600.0, 6500.0)
			for i in n:
				b[i] = leaf[i] * (0.12 + 0.88 * _gust(i, n, 3.0, 5.0, 1.5))
		"grounds/coolant":
			var body := _band(n, rng, 250.0, 1800.0)
			for i in n:
				b[i] = body[i] * (0.7 + 0.3 * sin(TAU * 4.0 * i / n))
			for k in 9:
				_drip(b, rng.randf() * secs, rng.randf_range(500.0, 1100.0), 0.05, rng.randf_range(0.4, 0.8), true)
		"crucible/reactor":   # it never shut down: a level, slow throb (never rising)
			var f := _snap(44.0, secs)
			var bed := _band(n, rng, 0.0, 140.0)
			for i in n:
				var t := float(i) / RATE
				var p := 0.55 + 0.45 * pow(0.5 + 0.5 * sin(TAU * 9.0 * i / n), 2.0)
				b[i] = (0.6 * sin(TAU * f * t) + 0.35 * sin(TAU * 2.0 * f * t) + 0.12 * sin(TAU * 3.0 * f * t)) * p + bed[i] * 0.35
		"crucible/vents":
			var air := _band(n, rng, 300.0, 1700.0)
			for i in n:
				b[i] = air[i] * (0.75 + 0.25 * sin(TAU * 2.0 * i / n))
		"crucible/tanks":   # bubbles climbing the specimen tanks, in strings
			for k in 7:
				var at := (float(k) + rng.randf_range(0.0, 0.7)) / 7.0 * secs
				var f := rng.randf_range(300.0, 620.0)
				for m in rng.randi_range(3, 7):
					_drip(b, at + 0.09 * m + rng.randf_range(0.0, 0.03), f * (1.0 + 0.07 * m), 0.04, rng.randf_range(0.4, 0.9), true)
		"crucible/lamps":
			var f := _snap(120.0, secs)
			for i in n:
				var t := float(i) / RATE
				var fl := 0.7 + 0.3 * sin(TAU * 3.0 * i / n) * sin(TAU * 7.0 * i / n)
				b[i] = (0.5 * sin(TAU * f * 4.0 * t) + 0.35 * sin(TAU * f * 9.0 * t) + 0.25 * sin(TAU * f * 14.0 * t)) * fl
		"isles/high_wind":   # thin, wide air with nothing in its way
			var mid := _band(n, rng, 220.0, 900.0)
			var hi := _band(n, rng, 900.0, 2600.0)
			for i in n:
				var g := _gust(i, n, 1.0, 3.0, 0.2)
				b[i] = mid[i] * (0.3 + 0.7 * g) + hi[i] * 0.35 * g * g
		"isles/cloud_sea":   # the clouds roll below like surf with no shore
			var roll := _band(n, rng, 0.0, 210.0)
			for i in n:
				b[i] = roll[i] * (0.35 + 0.65 * pow(0.5 + 0.5 * sin(TAU * 2.0 * i / n), 1.5))
		"isles/star_glass":   # the star-glass trees ring faintly in the wind
			for k in 10:
				var note: int = [74, 77, 81, 84, 86][rng.randi() % 5]
				_bell(b, rng.randf() * secs, midi_hz(note), rng.randf_range(1.0, 1.8), rng.randf_range(0.2, 0.7), true)
			var air := _band(n, rng, 2500.0, 6000.0)
			for i in n:
				b[i] += air[i] * 0.05
		"sanctum/vault":
			var low := _band(n, rng, 0.0, 190.0)
			var mid := _band(n, rng, 200.0, 620.0)
			for i in n:
				b[i] = low[i] * 0.8 + mid[i] * 0.22 * (0.5 + 0.5 * sin(TAU * 1.0 * i / n))
		"sanctum/stone_song":   # the walls hold an old note: D and A, swelling by turns
			var fa := _snap(146.8, secs)
			var fb := _snap(220.0, secs)
			for i in n:
				var t := float(i) / RATE
				var sw := 0.5 + 0.5 * sin(TAU * 2.0 * i / n)
				b[i] = (sin(TAU * fa * t) + 0.6 * sin(TAU * (fa + 2.0 / secs) * t)) * (0.25 + 0.75 * sw) + 0.6 * sin(TAU * fb * t) * (1.0 - 0.8 * sw)
		"sanctum/dust":
			var air := _band(n, rng, 1800.0, 5200.0)
			for i in n:
				b[i] = air[i] * (0.5 + 0.5 * _gust(i, n, 2.0, 3.0, 0.7))
		"citadel/orrery":   # great rings turning: two low tones that lean on each other
			var f := _snap(36.7, secs)
			var f2 := _snap(55.0, secs)
			var rub := _band(n, rng, 80.0, 300.0)
			for i in n:
				var t := float(i) / RATE
				var turn := 0.5 + 0.5 * sin(TAU * 2.0 * i / n)
				b[i] = 0.6 * sin(TAU * f * t) + 0.45 * sin(TAU * f2 * t) * (0.4 + 0.6 * turn) + 0.2 * sin(TAU * 2.0 * f2 * t) * (1.0 - turn) + rub[i] * 0.25 * turn
		"citadel/gears":   # a slow escapement: tick, and a lower tock
			for k in 10:
				var at := float(k) / 10.0 * secs + 0.05
				_bell(b, at, 620.0 if k % 2 == 0 else 465.0, 0.07, 0.9 if k % 2 == 0 else 0.7, true)
				_bell(b, at + 0.06, 1240.0, 0.03, 0.25, true)
			var hush := _band(n, rng, 200.0, 800.0)
			for i in n:
				b[i] += hush[i] * 0.03
		"citadel/heights":
			var mid := _band(n, rng, 160.0, 700.0)
			for i in n:
				b[i] = mid[i] * (0.25 + 0.75 * _gust(i, n, 1.0, 2.0, 2.0))
	_normalize(b, 0.8)
	return b


# --- One-shots -------------------------------------------------------------------------------

static func shot(area: StringName, name: String, variant: int = 0) -> PackedFloat32Array:
	var secs: float = BEDS[area].shots[name]
	var n := int(secs * RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s/%s" % [area, name]) ^ (variant * 7919 + 3)
	var b := PackedFloat32Array()
	b.resize(n)
	var j := func(x: float, a: float = 0.1) -> float: return x * (1.0 + rng.randf_range(-a, a))
	match "%s/%s" % [area, name]:
		"camp/relay_click":
			_burst(b, rng, 0.0, 0.004, 2500.0, 0.9)
			_tone(b, 0.0, j.call(520.0), 0.05, 0.3, 0.001, 0.04)
			_burst(b, rng, 0.07, 0.003, 3500.0, 0.5)
		"camp/steam_puff":
			var air := _band(n, rng, 1200.0, 5000.0)
			for i in n:
				var t := float(i) / RATE
				b[i] = air[i] * minf(1.0, t / 0.05) * exp(-t / j.call(0.35))
		"camp/far_chime":
			var f: float = midi_hz(81 + 2 * (variant % 3)) * (1.0 + rng.randf_range(-0.01, 0.01))
			_bell(b, 0.0, f, 1.3, 0.5, false)
			_bell(b, 0.18, f * 1.5, 1.0, 0.25, false)
		"flats/gull":
			var f0: float = j.call(1350.0, 0.12)
			_chirp(b, 0.0, f0, f0 * 1.45, 0.28, 0.5, true)
			_chirp(b, 0.34, f0 * 1.4, f0 * 0.85, 0.5, 0.5, true)
			if variant != 1:
				_chirp(b, 0.95, f0 * 1.3, f0 * 0.9, 0.3, 0.35, true)
		"flats/whistle":
			var g := _band(n, rng, 900.0, 1800.0)
			var f: float = j.call(1100.0)
			for i in n:
				var t := float(i) / RATE
				var env := sin(PI * t / secs)
				b[i] = g[i] * env * env * 0.6 + sin(TAU * f * (1.0 + 0.1 * t) * t) * env * env * 0.18
		"flats/reeds":
			for k in 7:
				_burst(b, rng, rng.randf_range(0.0, 0.7), 0.012, j.call(3800.0), rng.randf_range(0.3, 0.7))
		"spire/drip":
			_drip(b, 0.0, j.call(1500.0, 0.3), 0.07, 1.0, false)
			_drip(b, 0.28, j.call(1100.0, 0.3), 0.07, 0.35, false)
		"spire/splash":
			var sp := _band(n, rng, 400.0, 3500.0)
			for i in n:
				var t := float(i) / RATE
				b[i] = sp[i] * minf(1.0, t / 0.01) * exp(-t / j.call(0.18))
			_drip(b, 0.0, j.call(700.0), 0.08, 0.5, false)
		"spire/groan":
			var f: float = j.call(95.0, 0.2)
			var gr := _band(n, rng, 60.0, 400.0)
			for i in n:
				var t := float(i) / RATE
				var env := sin(PI * t / secs)
				b[i] = (sin(TAU * f * (1.0 - 0.18 * t / secs) * t) * 0.5 + gr[i] * 0.5) * env * env
		"fen/bubble":   # marsh gas: one fat bubble and the small ones behind it
			_drip(b, 0.0, j.call(260.0, 0.2), 0.11, 1.0, false)
			for k in 3 + variant:
				_drip(b, 0.16 + 0.11 * k + rng.randf_range(0.0, 0.05), j.call(420.0 + 70.0 * k, 0.15), 0.05, 0.5 - 0.08 * k, false)
		"fen/croak":   # one near frog, two or three calls
			var f: float = j.call(240.0, 0.18)
			for k in (3 if variant == 1 else 2):
				_croak(b, 0.02 + 0.34 * k, f * (1.0 - 0.03 * k), 8, j.call(33.0), 0.9 - 0.2 * k, false)
		"fen/bittern":   # the marsh bird that booms like breath over a bottle
			var f: float = j.call(152.0, 0.08)
			var air := _band(n, rng, 110.0, 420.0)
			for k in 3:
				var at := 0.1 + 0.85 * k
				var g: float = [0.55, 0.85, 1.0][k]
				for i in int(0.62 * RATE):
					var t := float(i) / RATE
					var env := pow(sin(PI * minf(1.0, t / 0.62)), 1.5)
					var idx := int(at * RATE) + i
					if idx < n:
						b[idx] += (sin(TAU * f * t * (1.0 + 0.04 * t)) + 0.2 * sin(TAU * 2.0 * f * t * (1.0 + 0.04 * t)) + air[idx] * 0.3) * env * g
		"fen/stilt":   # an old post leaning in the mud
			_creak(b, rng, 0.05, secs - 0.35, j.call(26.0, 0.2), j.call(52.0, 0.2), [j.call(340.0), j.call(815.0), j.call(1480.0)])
		"hollow/gulp":   # the vat swallows
			_drip(b, 0.0, j.call(105.0, 0.15), 0.17, 1.0, false)
			_drip(b, 0.3, j.call(170.0, 0.2), 0.1, 0.6, false)
			_drip(b, 0.52, j.call(240.0, 0.2), 0.07, 0.35, false)
		"hollow/root_creak":
			_creak(b, rng, 0.05, secs - 0.4, j.call(38.0, 0.2), j.call(15.0, 0.2), [j.call(150.0), j.call(390.0), j.call(860.0)])
		"hollow/sigh":   # air moving through a hollow trunk
			var lo := _band(n, rng, 160.0, 480.0)
			var hi := _band(n, rng, 700.0, 1900.0)
			var f: float = j.call(118.0, 0.1)
			for i in n:
				var t := float(i) / RATE
				var env := pow(sin(PI * t / secs), 2.0)
				b[i] = (lo[i] * 0.7 + hi[i] * 0.22 * env + sin(TAU * f * t * (1.0 - 0.03 * t)) * 0.16) * env
		"grounds/sheet_metal":   # a loose panel working in the wind
			_creak(b, rng, 0.05, secs - 0.5, j.call(17.0, 0.2), j.call(31.0, 0.2), [j.call(420.0), j.call(1130.0), j.call(2210.0)])
		"grounds/servo":   # something turns its head, falls short, and stops: the pitch only ever falls
			var f: float = j.call(330.0, 0.15)
			var ph := 0.0
			for i in int(0.95 * RATE):
				var t := float(i) / RATE
				ph += TAU * f * (1.0 - 0.35 * t) / RATE
				b[i] = (sin(ph) + 0.4 * sin(3.0 * ph) + 0.2 * sin(5.0 * ph)) * minf(1.0, t / 0.06) * clampf((0.95 - t) / 0.2, 0.0, 1.0) * 0.5
			_thump(b, 0.93, 190.0, 90.0, 0.8, 0.25)
		"grounds/static":   # a dead speaker clears its throat
			var hiss := _band(n, rng, 900.0, 3800.0)
			for i in n:
				var t := float(i) / RATE
				var gate := 1.0 if sin(TAU * j.call(9.0, 0.0) * t + variant) > -0.2 else 0.25
				b[i] = hiss[i] * gate * sin(PI * t / secs)
		"crucible/clank":   # a door or a crane, three halls away
			for m in 3:
				_bell(b, 0.0, j.call([148.0, 263.0, 417.0][m]), [0.6, 0.4, 0.25][m], [0.9, 0.5, 0.35][m], false)
			_thump(b, 0.0, 130.0, 55.0, 0.7, 0.4)
			_bell(b, 0.42, j.call(205.0), 0.4, 0.3, false)
		"crucible/tank":
			_drip(b, 0.0, j.call(150.0, 0.2), 0.14, 1.0, false)
			for k in 5:
				_drip(b, 0.22 + 0.09 * k, j.call(330.0 + 55.0 * k), 0.05, 0.5 - 0.06 * k, false)
		"crucible/pipe":   # hot pipework settling
			var at := 0.0
			while at < 1.3:
				_bell(b, at, j.call(510.0, 0.06), 0.09, rng.randf_range(0.4, 1.0), false)
				at += rng.randf_range(0.12, 0.38)
		"isles/glass_tree":
			for k in 4:
				_bell(b, 0.02 + 0.17 * k + rng.randf_range(0.0, 0.06), midi_hz([74, 81, 77, 86][(k + variant) % 4]), 0.9, 0.5 - 0.08 * k, false)
		"isles/gust":
			var g := _band(n, rng, 300.0, 1500.0)
			for i in n:
				b[i] = g[i] * pow(sin(PI * i / n), 2.0)
		"isles/sky_call":   # a very large, very distant bird
			var f0: float = j.call(620.0, 0.1)
			_chirp(b, 0.0, f0, f0 * 1.25, 0.5, 0.6, true)
			_chirp(b, 0.55, f0 * 1.22, f0 * 0.7, 1.2, 0.5, true)
		"sanctum/far_bell":
			_bell(b, 0.0, midi_hz([50, 57, 45][variant % 3]), 1.3, 0.8, false)
		"sanctum/stone":
			_creak(b, rng, 0.05, secs - 0.5, j.call(34.0, 0.2), j.call(20.0, 0.2), [j.call(120.0), j.call(270.0), j.call(560.0)])
		"sanctum/breath":
			var lo := _band(n, rng, 200.0, 700.0)
			for i in n:
				var t := float(i) / RATE
				var env := pow(sin(PI * t / secs), 2.0)
				b[i] = (lo[i] * 0.6 + sin(TAU * 146.8 * t) * 0.2 + sin(TAU * 220.2 * t) * 0.14) * env
		"citadel/great_bell":
			_bell(b, 0.0, midi_hz([38, 45, 41][variant % 3]), 1.5, 0.8, false)
			_bell(b, 0.0, midi_hz([50, 57, 53][variant % 3]) * 1.004, 1.0, 0.4, false)
		"citadel/gear":   # a big tooth drops home
			_creak(b, rng, 0.0, 0.7, j.call(24.0), j.call(48.0), [j.call(260.0), j.call(690.0), j.call(1350.0)])
			_thump(b, 0.78, 150.0, 60.0, 1.6, 0.4)
			_bell(b, 0.78, j.call(310.0), 0.2, 0.7, false)
		"citadel/chain":
			for k in 9:
				_bell(b, 0.09 * k + rng.randf_range(0.0, 0.04), j.call(980.0, 0.12), 0.05, rng.randf_range(0.4, 1.0), false)
	_normalize(b, 0.8)
	_fade_out(b, 0.03)
	return b


# --- Stingers --------------------------------------------------------------------------------

static func stinger(name: StringName) -> PackedFloat32Array:
	var secs: float = STINGERS[name]
	var n := int(secs * RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(name))
	var b := PackedFloat32Array()
	b.resize(n)
	match name:
		&"ambush":   # the gates slam: a low hit, a minor second drone, a falling pair
			_thump(b, 0.0, 110.0, 38.0, 0.45, 1.0)
			_tone(b, 0.0, midi_hz(38), 1.8, 0.35, 0.02, 1.6)
			_tone(b, 0.0, midi_hz(39), 1.6, 0.25, 0.02, 1.4)
			_bell(b, 0.12, midi_hz(69), 0.8, 0.28, false)
			_bell(b, 0.42, midi_hz(64), 1.0, 0.28, false)
		&"cleared":   # the rising bell triad
			_tone(b, 0.0, midi_hz(50), 1.8, 0.2, 0.08, 1.6)
			_tone(b, 0.0, midi_hz(57), 1.8, 0.12, 0.08, 1.6)
			_bell(b, 0.0, midi_hz(74), 1.4, 0.35, false)
			_bell(b, 0.14, midi_hz(77), 1.4, 0.35, false)
			_bell(b, 0.28, midi_hz(81), 1.8, 0.42, false)
		&"boss_phase":   # a hit, then a swell up a tritone
			_thump(b, 0.0, 90.0, 30.0, 0.6, 1.0)
			_burst(b, rng, 0.0, 0.12, 700.0, 0.5)
			var length := int(1.6 * RATE)
			for i in length:
				var t := float(i) / RATE
				var env := pow(t / 1.6, 1.6) * (1.0 - pow(t / 1.6, 12.0))
				var sw := 1.0 + 0.12 * t
				b[int(0.15 * RATE) + i] += (sin(TAU * midi_hz(50) * sw * t) + sin(TAU * midi_hz(56) * sw * t) * 0.9) * env * 0.3
			_tone(b, 1.5, midi_hz(38), 1.0, 0.3, 0.01, 0.8)
		&"level_up":   # a quick bright arpeggio
			var notes := [62, 66, 69, 73, 74]
			for k in notes.size():
				_bell(b, 0.09 * k, midi_hz(notes[k]), 0.9, 0.3, false)
			_bell(b, 0.45, midi_hz(86), 1.3, 0.2, false)
			_tone(b, 0.4, midi_hz(62), 1.4, 0.12, 0.05, 1.2)
			_tone(b, 0.4, midi_hz(69), 1.4, 0.1, 0.05, 1.2)
		&"evolution":   # three chords lifting into a crown bell
			var chords := [[50, 53, 57], [46, 53, 58], [53, 57, 60], [50, 54, 57, 62]]
			for c in chords.size():
				for note in chords[c]:
					_tone(b, 0.8 * c, midi_hz(note), 1.6 if c < 3 else 1.1, 0.13, 0.25, 1.4 if c < 3 else 0.5)
				_bell(b, 0.8 * c + 0.3, midi_hz(chords[c][2] + 24), 1.2, 0.2, false)
			_bell(b, 3.0, midi_hz(86), 0.45, 0.4, false)
			_bell(b, 3.15, midi_hz(90), 0.4, 0.25, false)
		&"chest":   # two sparkling notes a fifth apart
			_bell(b, 0.0, midi_hz(81), 0.8, 0.4, false)
			_bell(b, 0.11, midi_hz(88), 1.0, 0.4, false)
			for k in 10:
				_burst(b, rng, 0.05 + 0.04 * k, 0.003, rng.randf_range(5000.0, 7500.0), 0.12)
	_normalize(b, 0.9)
	_fade_out(b, 0.15)
	return b


# --- Building blocks -------------------------------------------------------------------------

## A frequency moved to the nearest whole number of cycles in `secs`, so a tone loops cleanly.
static func _snap(f: float, secs: float) -> float:
	return maxf(1.0, roundf(f * secs)) / secs


static func _coef(fc: float) -> float:
	return 1.0 - exp(-TAU * fc / RATE)


## Smooth swells: two slow sines (whole cycles per loop) mapped to 0..1.
static func _gust(i: int, n: int, k1: float, k2: float, phase: float) -> float:
	var g := 0.5 + 0.28 * sin(TAU * k1 * i / n + phase) + 0.22 * sin(TAU * k2 * i / n + phase * 2.3)
	return clampf(g, 0.0, 1.0)


## Band-limited noise (lo = 0 for a low-pass), filtered twice round the same buffer so its
## ends meet. Peak about 1.
static func _band(n: int, rng: RandomNumberGenerator, lo: float, hi: float) -> PackedFloat32Array:
	var src := PackedFloat32Array()
	src.resize(n)
	for i in n:
		src[i] = rng.randf_range(-1.0, 1.0)
	var out := PackedFloat32Array()
	out.resize(n)
	var ah := _coef(hi)
	var al := _coef(maxf(lo, 1.0))
	var h1 := 0.0
	var h2 := 0.0
	var l1 := 0.0
	var l2 := 0.0
	for pass_ in 2:
		for i in n:
			h1 += ah * (src[i] - h1)
			h2 += ah * (h1 - h2)
			if lo > 0.0:
				l1 += al * (src[i] - l1)
				l2 += al * (l1 - l2)
				out[i] = h2 - l2
			else:
				out[i] = h2
	var m := 0.0
	for x in out:
		m = maxf(m, absf(x))
	if m > 0.0:
		for i in n:
			out[i] /= m
	return out


## A sine with a soft attack and a decay (exponential), plus a little second harmonic.
static func _tone(b: PackedFloat32Array, at: float, f: float, dur: float, gain: float, atk: float, decay: float) -> void:
	var start := int(at * RATE)
	var length := mini(int(dur * RATE), b.size() - start)
	var w := TAU * f / RATE
	for i in length:
		var t := float(i) / RATE
		var env := minf(1.0, t / maxf(atk, 0.001)) * exp(-t / maxf(decay, 0.01)) * minf(1.0, (dur - t) / 0.05)
		b[start + i] += (sin(w * i) + 0.28 * sin(2.0 * w * i)) * env * gain


## A struck glass bell (inharmonic partials; the high ones die first). `wrap`: tail wraps round.
static func _bell(b: PackedFloat32Array, at: float, f: float, decay: float, gain: float, p_wrap: bool) -> void:
	var parts := [[1.0, 1.0, 1.0], [2.0, 0.35, 0.5], [2.76, 0.22, 0.3], [5.4, 0.08, 0.12]]
	var start := int(at * RATE)
	var n := b.size()
	var length := int(decay * 3.0 * RATE)
	for p in parts:
		var w: float = TAU * f * p[0] / RATE
		if f * p[0] > RATE * 0.45:
			continue
		for i in length:
			var t := float(i) / RATE
			var env := exp(-t / (decay * p[2])) * minf(1.0, t * RATE / 40.0)
			if env < 0.001 and t > 0.05:
				break
			var idx := start + i
			if idx >= n:
				if not p_wrap:
					break
				idx %= n
			b[idx] += sin(w * i) * env * gain * p[1]


## A dropping sine thump with a noisy edge.
static func _thump(b: PackedFloat32Array, at: float, f0: float, f1: float, gain: float, decay: float) -> void:
	var start := int(at * RATE)
	var length := mini(int(decay * RATE), b.size() - start)
	var ph := 0.0
	for i in length:
		var t := float(i) / RATE
		var f := f1 + (f0 - f1) * exp(-t / 0.06)
		ph += TAU * f / RATE
		b[start + i] += sin(ph) * exp(-t / (decay * 0.35)) * gain


## A short bright noise burst (a click, a rustle).
static func _burst(b: PackedFloat32Array, rng: RandomNumberGenerator, at: float, dur: float, fc: float, gain: float) -> void:
	var start := int(at * RATE)
	var length := mini(int(dur * RATE), b.size() - start)
	var lp := 0.0
	var a := _coef(minf(fc, RATE * 0.45))
	for i in length:
		var x := rng.randf_range(-1.0, 1.0)
		lp += a * (x - lp)
		b[start + i] += (x - lp) * exp(-float(i) / maxf(length * 0.3, 1.0)) * gain


## A water drop: a short falling-then-rising blip and a ringing tail. `wrap` lets it run round
## the loop's end.
static func _drip(b: PackedFloat32Array, at: float, f: float, decay: float, gain: float, p_wrap: bool) -> void:
	var n := b.size()
	var start := int(at * RATE)
	var length := int(decay * 6.0 * RATE)
	var ph := 0.0
	for i in length:
		var t := float(i) / RATE
		ph += TAU * f * (1.0 + 2.5 * t) / RATE   # the pitch climbs as the bubble closes
		var env := exp(-t / decay) * minf(1.0, t * RATE / 12.0)
		var idx := start + i
		if idx >= n:
			if not p_wrap:
				break
			idx %= n
		b[idx] += (sin(ph) * 0.6 + sin(ph * 2.4) * 0.12) * env * gain * 0.5


## A frog: `pulses` puffs of throat at `rate` a second through two bands, one at `f` and one about four times higher
## (docs/audio/README.md, Gloamfen's toads). It swells into the call and stops short.
static func _croak(b: PackedFloat32Array, at: float, f: float, pulses: int, rate: float, gain: float, p_wrap: bool) -> void:
	var n := b.size()
	for k in pulses:
		var u := float(k) / maxf(pulses - 1, 1)
		var g := gain * (0.35 + 0.65 * sin(PI * minf(1.0, 0.15 + u * 0.75)))
		var start := int((at + k / rate) * RATE)
		var w := TAU * f * (1.0 + 0.06 * u) / RATE
		for i in int(0.05 * RATE):
			var idx := start + i
			if idx >= n:
				if not p_wrap:
					break
				idx %= n
			var t := float(i) / RATE
			b[idx] += (sin(w * i) * exp(-t / 0.013) + 0.4 * sin(w * 4.1 * i) * exp(-t / 0.006)) * minf(1.0, t / 0.0015) * g


## A small tree frog's peep: a short pure note that bends up. Wraps round the loop.
static func _peep(b: PackedFloat32Array, at: float, f: float, gain: float) -> void:
	var n := b.size()
	var length := int(0.13 * RATE)
	var ph := 0.0
	for i in length:
		var u := float(i) / length
		ph += TAU * f * (1.0 + 0.07 * u) / RATE
		b[(int(at * RATE) + i) % n] += sin(ph) * pow(sin(PI * u), 1.5) * gain


## Wood under strain: it sticks and slips, `r0` to `r1` times a second, and each slip knocks the wood's own `tones`.
static func _creak(b: PackedFloat32Array, rng: RandomNumberGenerator, at: float, dur: float, r0: float, r1: float, tones: Array) -> void:
	var n := b.size()
	var t0 := 0.0
	while t0 < dur:
		var u := t0 / dur
		var g := pow(sin(PI * clampf(u, 0.02, 0.98)), 0.7) * rng.randf_range(0.55, 1.0)
		var start := int((at + t0) * RATE)
		for m in tones.size():
			var w: float = TAU * float(tones[m]) * (1.0 + 0.05 * u) / RATE
			var dk: float = 0.022 / (1.0 + 0.7 * m)
			for i in int(dk * 6.0 * RATE):
				if start + i >= n:
					break
				b[start + i] += sin(w * i) * exp(-float(i) / RATE / dk) * minf(1.0, i / 12.0) * g / (1.0 + 0.6 * m)
		t0 += rng.randf_range(0.8, 1.25) / lerpf(r0, r1, u)


## A gull-ish glide: a pitch sweep with a nasal second partial.
static func _chirp(b: PackedFloat32Array, at: float, f0: float, f1: float, dur: float, gain: float, _nasal: bool) -> void:
	var start := int(at * RATE)
	var length := mini(int(dur * RATE), b.size() - start)
	var ph := 0.0
	for i in length:
		var u := float(i) / length
		var f := f0 + (f1 - f0) * u + 40.0 * sin(TAU * 11.0 * u)
		ph += TAU * f / RATE
		var env := sin(PI * u)
		b[start + i] += (sin(ph) + 0.5 * sin(2.0 * ph + 0.6) + 0.25 * sin(3.0 * ph)) * env * gain * 0.55


static func _normalize(b: PackedFloat32Array, peak: float) -> void:
	var m := 0.0
	for x in b:
		m = maxf(m, absf(x))
	if m < 0.0001:
		return
	var k := peak / m
	for i in b.size():
		b[i] *= k


static func _fade_out(b: PackedFloat32Array, seconds: float) -> void:
	var n := mini(int(seconds * RATE), b.size())
	for i in n:
		b[b.size() - 1 - i] *= float(i) / n
