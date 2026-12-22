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
