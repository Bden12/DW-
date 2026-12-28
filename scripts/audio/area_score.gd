class_name AreaScore
extends RefCounted
## The adaptive score (GDD 21 §4 M2), synthesised like TitleTheme: no sample files.
## One area = one key and tempo = a set of STEMS that have the same length and loop point, so
## they can be mixed up and down together without ever drifting (vertical layering). Three
## states pick the mix (STATES): explore, combat, boss. The camp has no synth score: it plays the
## owner's own track (MusicPlayer.CAMP, docs/audio/README.md "Music tracks").
##
## Stems, by the layer that brings them in:
##   explore  pad (soft chords) · motif (bells) · arp (a plucked ostinato: the calm rhythm) · bass
##   combat   drums (kick, toms, shaker) · drive (eighth-note bass)
##   boss     lead (a slow melody) · heavy (big toms, rolls, a crash on every chord, a riser)
## Both areas keep the title theme's tonic D. Saltmere Flats: D Dorian, 84 BPM, bright and calm.
## Drowned Spire: D minor with the flat second, 68 BPM, an octave lower, sparser and darker.
## Step 557, region 2, still on D: Gloamfen (`fen`) sways in three at 92 BPM, a lonely reed over wooden plucks;
## Blightroot Hollow (`hollow`) limps in five at 72 BPM over a heartbeat, on half-diminished chords, its glass going flat.
##
## An area may also set (the defaults are region 1's): `bass` [beat in the chord, semitones over the root, beats long, gain],
## `pad_gain`, `heavy_beats` (the boss's big toms in a bar), `motif_voice` (bell, reed, sag), `arp_voice` (pluck, wood) and
## `echo` {stem: [delay in beats, feedback, level]}.

const RATE := 16000
const TABLE := 2048
const STEMS := ["pad", "motif", "arp", "bass", "drums", "drive", "lead", "heavy"]
## How loud each stem is in each state (0 = playing but muted, so every stem stays in sync).
const STATES := {
	&"explore": {"pad": 1.0, "motif": 1.0, "arp": 1.0, "bass": 1.0, "drums": 0.0, "drive": 0.0, "lead": 0.0, "heavy": 0.0},
	&"combat": {"pad": 0.8, "motif": 0.45, "arp": 1.0, "bass": 0.6, "drums": 1.0, "drive": 1.0, "lead": 0.0, "heavy": 0.0},
	&"boss": {"pad": 0.7, "motif": 0.3, "arp": 0.8, "bass": 0.5, "drums": 1.0, "drive": 1.0, "lead": 1.0, "heavy": 1.0},
}

## Chords are MIDI notes, bass first. Phrases are [beat in the chord, note, length in beats].
const AREAS := {
	&"flats": {
		"bpm": 84.0, "beats_per_bar": 4, "bars_per_chord": 2, "seed": 20261213,
		"chords": [
			[38, 57, 60, 64, 65],   # Dm9
			[43, 59, 62, 64, 67],   # G6
			[36, 55, 59, 62, 64],   # Cmaj7
			[45, 55, 60, 64, 67],   # Am7
		],
		"motif": [
			[[0.0, 81, 2.0], [3.0, 77, 1.0], [6.0, 76, 2.0]],   # A5 F5 E5
			[[0.0, 79, 2.0], [2.5, 74, 1.0], [5.0, 71, 2.0]],   # G5 D5 B4
			[[0.0, 79, 2.0], [3.0, 76, 1.5], [6.0, 74, 2.0]],   # G5 E5 D5
			[[0.0, 76, 2.0], [3.0, 72, 1.0], [5.0, 69, 3.0]],   # E5 C5 A4
		],
		"lead": [
			[[0.0, 81, 3.0], [3.0, 79, 1.0], [4.0, 77, 4.0]],
			[[0.0, 79, 3.0], [3.0, 77, 1.0], [4.0, 74, 4.0]],
			[[0.0, 76, 3.0], [3.0, 79, 1.0], [4.0, 83, 4.0]],
			[[0.0, 81, 3.0], [3.0, 76, 1.0], [4.0, 72, 4.0]],
		],
		"bell": "round", "bell_shift": 0, "arp_shift": 12, "arp_hollow": false,
		# chord-note index (1..4, 0 = rest) per eighth note, and its accent
		"arp": [1, 3, 2, 4, 3, 2, 4, 3], "arp_gain": [1.0, 0.5, 0.7, 0.5, 0.9, 0.5, 0.7, 0.5],
		"kick": [0.0, 2.5], "kick_hz": 95.0, "toms": [[1.0, 150.0], [3.5, 110.0]], "shaker": 0.05,
		"drive": [1.0, 0.0, 0.6, 0.8, 1.0, 0.0, 0.6, 0.8], "drive_octave": [3, 7],
		"heavy_hz": 72.0,
	},
	&"spire": {
		"bpm": 68.0, "beats_per_bar": 4, "bars_per_chord": 2, "seed": 20261214,
		"chords": [
			[38, 50, 57, 60, 65],   # Dm7, low
			[39, 51, 58, 62, 67],   # Ebmaj7 (the flat second)
			[31, 50, 55, 58, 65],   # Gm7
			[33, 52, 57, 61, 64],   # A (the leading tone, the pull back to D)
		],
		"motif": [
			[[0.0, 69, 3.0], [5.0, 65, 2.0]],   # A4 F4
			[[1.0, 70, 3.0], [6.0, 67, 2.0]],   # Bb4 G4
			[[0.0, 70, 3.0], [5.0, 67, 2.0]],   # Bb4 G4
			[[0.0, 73, 3.0], [5.0, 69, 2.0]],   # C#5 A4
		],
		"lead": [
			[[0.0, 74, 3.0], [3.0, 72, 1.0], [4.0, 69, 4.0]],
			[[0.0, 75, 3.0], [3.0, 74, 1.0], [4.0, 70, 4.0]],
			[[0.0, 70, 3.0], [3.0, 74, 1.0], [4.0, 67, 4.0]],
			[[0.0, 73, 3.0], [3.0, 69, 1.0], [4.0, 76, 4.0]],
		],
		"bell": "dark", "bell_shift": 0, "arp_shift": 0, "arp_hollow": true,
		"arp": [1, 0, 2, 0, 3, 0, 2, 0], "arp_gain": [1.0, 0.0, 0.7, 0.0, 0.9, 0.0, 0.6, 0.0],
		"kick": [0.0, 2.75], "kick_hz": 68.0, "toms": [[1.5, 96.0], [3.5, 74.0]], "shaker": 0.025,
		"drive": [1.0, 0.0, 0.0, 0.7, 1.0, 0.0, 0.0, 0.7], "drive_octave": [3, 7],
		"heavy_hz": 52.0,
	},
	&"fen": {
		"bpm": 92.0, "beats_per_bar": 3, "bars_per_chord": 2, "seed": 20261227,
		"chords": [
			[38, 53, 57, 60, 64],   # Dm9
			[34, 53, 57, 62, 64],   # Bbmaj7 with the sharp eleventh: pretty, and not quite right
			[31, 53, 58, 62, 69],   # Gm9
			[36, 52, 57, 62, 67],   # C6/9
			[41, 52, 57, 60, 67],   # Fmaj9
			[33, 52, 55, 60, 64],   # Am7
			[34, 53, 57, 62, 64],   # Bbmaj7 sharp eleventh again
			[33, 52, 55, 62, 64],   # A7sus4 (the pull back to D, never quite made)
		],
		"motif": [
			[[1.0, 69, 1.0], [2.0, 74, 3.0]],                    # A4 D5
			[[0.0, 72, 1.0], [1.0, 69, 3.0]],                    # C5 A4
			[[1.0, 70, 1.0], [2.0, 74, 1.0], [3.0, 77, 3.0]],    # Bb4 D5 F5
			[[0.0, 76, 2.0], [2.0, 74, 2.0]],                    # E5 D5
			[[1.0, 72, 1.0], [2.0, 76, 3.0]],                    # C5 E5
			[[0.0, 79, 1.0], [1.0, 76, 1.0], [2.0, 72, 3.0]],    # G5 E5 C5
			[[0.0, 74, 2.0], [2.0, 76, 3.0]],                    # D5 E5
			[[1.0, 74, 1.0], [2.0, 69, 3.0]],                    # D5 A4
		],
		"lead": [
			[[0.0, 74, 3.0], [3.0, 77, 3.0]],
			[[0.0, 81, 2.0], [2.0, 79, 1.0], [3.0, 77, 3.0]],
			[[0.0, 74, 3.0], [3.0, 70, 3.0]],
			[[0.0, 72, 2.0], [2.0, 76, 4.0]],
			[[0.0, 81, 3.0], [3.0, 84, 3.0]],
			[[0.0, 79, 2.0], [2.0, 76, 4.0]],
			[[0.0, 77, 3.0], [3.0, 76, 3.0]],
			[[0.0, 74, 2.0], [2.0, 69, 2.0], [4.0, 73, 2.0]],
		],
		"bell": "round", "motif_voice": "reed", "arp_voice": "wood", "arp_shift": 12, "arp_hollow": true,
		"arp": [1, 0, 3, 2, 0, 4, 1, 0, 3, 0, 2, 4], "arp_gain": [1.0, 0.0, 0.6, 0.75, 0.0, 0.5, 0.9, 0.0, 0.6, 0.0, 0.7, 0.45],
		"bass": [[0.0, 0.0, 2.6, 0.30], [3.0, 0.0, 2.2, 0.20], [5.0, 7.0, 0.9, 0.09]],
		"kick": [0.0, 1.5], "kick_hz": 82.0, "toms": [[1.0, 140.0], [2.0, 118.0], [2.5, 100.0]], "shaker": 0.035,
		"drive": [1.0, 0.0, 0.7, 0.0, 0.8, 0.5], "drive_octave": [5],
		"pad_gain": 0.078, "heavy_hz": 62.0, "heavy_beats": [0.0, 1.5],
		"echo": {"motif": [1.5, 0.4, 0.4], "arp": [1.0, 0.3, 0.28]},
	},
	&"hollow": {
		"bpm": 72.0, "beats_per_bar": 5, "bars_per_chord": 2, "seed": 20261228,
		"chords": [
			[38, 50, 56, 60, 65],   # Dm7 flat five: the sick chord
			[39, 50, 55, 58, 65],   # Ebmaj9 (the flat second, as in the Spire)
			[36, 51, 55, 58, 62],   # Cm9
			[33, 49, 55, 58, 64],   # A7 flat nine
		],
		"motif": [
			[[0.0, 77, 3.0], [5.5, 74, 3.0]],                    # F5 D5
			[[2.0, 75, 3.0], [7.0, 70, 2.0]],                    # Eb5 Bb4
			[[0.0, 74, 3.0], [6.0, 72, 3.0]],                    # D5 C5
			[[1.0, 70, 3.0], [5.0, 73, 3.0], [8.0, 69, 2.0]],    # Bb4 C#5 A4
		],
		"lead": [
			[[0.0, 74, 4.0], [4.0, 77, 2.0], [6.0, 80, 4.0]],
			[[0.0, 79, 5.0], [5.0, 75, 5.0]],
			[[0.0, 74, 3.0], [3.0, 75, 2.0], [5.0, 72, 5.0]],
			[[0.0, 73, 4.0], [4.0, 76, 2.0], [6.0, 70, 4.0]],
		],
		"bell": "dark", "motif_voice": "sag", "arp_voice": "wood", "arp_shift": 0, "arp_hollow": true,
		"arp": [1, 0, 0, 3, 0, 2, 0, 4, 0, 0], "arp_gain": [1.0, 0.0, 0.0, 0.7, 0.0, 0.85, 0.0, 0.6, 0.0, 0.0],
		"bass": [[0.0, 0.0, 1.0, 0.32], [0.5, 0.0, 1.8, 0.20], [5.0, 0.0, 1.0, 0.28], [5.5, 0.0, 1.8, 0.17]],   # a heartbeat
		"kick": [0.0, 1.5, 3.0], "kick_hz": 60.0, "toms": [[2.5, 88.0], [4.0, 70.0], [4.5, 62.0]], "shaker": 0.02,
		"drive": [1.0, 0.0, 0.0, 0.8, 0.0, 0.0, 1.0, 0.0, 0.7, 0.0], "drive_octave": [8],
		"pad_gain": 0.082, "heavy_hz": 48.0, "heavy_beats": [0.0, 3.0],
		"echo": {"motif": [1.5, 0.5, 0.5], "arp": [1.0, 0.4, 0.4]},
	},
}
const BASS := [[0.0, 0.0, 3.6, 0.30], [4.0, 0.0, 3.6, 0.26], [2.0, 7.0, 1.8, 0.09]]

static var _table := PackedFloat32Array()


static func midi_hz(n: float) -> float:
	return 440.0 * pow(2.0, (n - 69.0) / 12.0)


static func loop_seconds(area: StringName, scale: float = 1.0) -> float:
	var d: Dictionary = AREAS[area]
	var beats: float = float(d["beats_per_bar"]) * float(d["bars_per_chord"]) * float((d["chords"] as Array).size())
	return beats * 60.0 / float(d["bpm"]) * scale


## Every stem of an area, equal length, one shared gain (the boss mix peaks at 0.6, so explore is
## the quietest and the boss the fullest). `scale` shortens the loop for tests.
static func stems(area: StringName, scale: float = 1.0) -> Dictionary:
	var d: Dictionary = AREAS[area]
	_make_table()
	var beat: float = 60.0 / float(d["bpm"]) * scale
	var chords: Array = d["chords"]
	var chord_beats: float = float(d["beats_per_bar"]) * float(d["bars_per_chord"])
	var bar_beats: float = float(d["beats_per_bar"])
	var n: int = int(beat * chord_beats * chords.size() * RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(d["seed"])
	var out := {}
	for k in STEMS:
		out[k] = _zeros(n)
	var seg: int = int(chord_beats * beat * RATE)
	var blend: int = int(minf(2.4, chord_beats * beat * 0.4) * RATE)
	var dark: bool = d["bell"] == "dark"
	# pad: soft detuned voices, long equal-power blends between chords
	for c in chords.size():
		@warning_ignore("integer_division")
		var start: int = c * seg - blend / 2
		for k in range(1, (chords[c] as Array).size()):
			var f: float = midi_hz(float(chords[c][k]))
			for det in [-0.002, 0.002]:
				_voice(out["pad"], start, seg + blend, blend, f * (1.0 + float(det)), float(d.get("pad_gain", 0.10)), rng)
	# motif: bells
	for c in (d["motif"] as Array).size():
		for nt in d["motif"][c]:
			var at: int = int((float(c) * chord_beats + float(nt[0])) * beat * RATE)
			match String(d.get("motif_voice", "bell")):
				"reed":
					_reed(out["motif"], at, int(float(nt[2]) * beat * RATE), midi_hz(float(nt[1])), 0.13, rng)
				"sag":
					_sag(out["motif"], at, midi_hz(float(nt[1])), float(nt[2]) * beat * 0.9, 0.15)
				_:
					_bell(out["motif"], at, midi_hz(float(nt[1])), float(nt[2]) * beat * (1.4 if dark else 1.1), 0.15 if not dark else 0.17, dark)
	# arp: the calm rhythm, eighth notes on the chord's tones
	var pat: Array = d["arp"]
	var accent: Array = d["arp_gain"]
	for c in chords.size():
		for step in int(chord_beats * 2.0):
			var idx: int = int(pat[step % pat.size()])
			if idx == 0:
				continue
			var note: float = float(chords[c][idx]) + float(d["arp_shift"])
			var at2: int = int((float(c) * chord_beats + float(step) * 0.5) * beat * RATE)
			if d.get("arp_voice", "pluck") == "wood":
				_wood(out["arp"], at2, midi_hz(note), 0.27 * float(accent[step % accent.size()]))
			else:
				_pluck(out["arp"], at2, midi_hz(note), beat * (1.1 if bool(d["arp_hollow"]) else 0.7), 0.13 * float(accent[step % accent.size()]), bool(d["arp_hollow"]))
	# bass: a soft root on beat 1, the fifth on beat 3, unless the area has its own
	for c in chords.size():
		var root: float = float(chords[c][0])
		var cb: float = float(c) * chord_beats
		for bs in d.get("bass", BASS):
			_bass(out["bass"], int((cb + float(bs[0])) * beat * RATE), midi_hz(root + float(bs[1])), beat * float(bs[2]), float(bs[3]), 0.06)
	# drums (combat): kick, toms, a soft shaker
	var bars: int = int(chord_beats * chords.size() / bar_beats)
	for b in bars:
		var bb: float = float(b) * bar_beats
		for kb in d["kick"]:
			_kick(out["drums"], int((bb + float(kb)) * beat * RATE), float(d["kick_hz"]), 0.38)
		for tm in d["toms"]:
			_tom(out["drums"], int((bb + float(tm[0])) * beat * RATE), float(tm[1]), 0.2, 0.26, rng)
		if float(d["shaker"]) > 0.0:
			for s in int(bar_beats * 2.0):
				var g: float = float(d["shaker"]) * (1.0 if s % 2 == 1 else 0.55)
				_hiss(out["drums"], int((bb + float(s) * 0.5) * beat * RATE), 0.07, g, rng)
	# drive (combat): eighth-note root pulses, an octave up on the accented steps
	var drv: Array = d["drive"]
	for c in chords.size():
		var root2: float = float(chords[c][0])
		for step in int(chord_beats * 2.0):
			var gain: float = float(drv[step % drv.size()])
			if gain <= 0.0:
				continue
			var up: float = 12.0 if (step % drv.size()) in (d["drive_octave"] as Array) else 0.0
			_bass(out["drive"], int((float(c) * chord_beats + float(step) * 0.5) * beat * RATE), midi_hz(root2 + up), beat * 0.45, 0.16 * gain, 0.01)
	# lead (boss): a slow melody on a bright voice with a little vibrato
	for c in (d["lead"] as Array).size():
		for nt in d["lead"][c]:
			var at3: int = int((float(c) * chord_beats + float(nt[0])) * beat * RATE)
			_lead(out["lead"], at3, int(float(nt[2]) * beat * RATE), midi_hz(float(nt[1])), 0.17)
	# heavy (boss): big toms on beats 1 and 3, a roll at the end of every fourth bar, a crash on each chord, a riser into the loop
	for b in bars:
		var bb2: float = float(b) * bar_beats
		for hb in d.get("heavy_beats", [0.0, 2.0]):
			_tom(out["heavy"], int((bb2 + float(hb)) * beat * RATE), float(d["heavy_hz"]), 0.55, 0.5, rng)
		if b % 4 == 3:
			for r in 4:
				_tom(out["heavy"], int((bb2 + bar_beats - 1.0 + float(r) * 0.25) * beat * RATE), float(d["heavy_hz"]) * (1.0 + 0.18 * r), 0.3 + 0.05 * r, 0.22, rng)
	for c in chords.size():
		_hiss(out["heavy"], int(float(c) * chord_beats * beat * RATE), 1.6, 0.16, rng)
	_riser(out["heavy"], int((chord_beats * chords.size() - 4.0) * beat * RATE), int(4.0 * beat * RATE), 0.2, rng)
	for k in d.get("echo", {}):
		var e: Array = d["echo"][k]
		_echo(out[k], int(float(e[0]) * beat * RATE), float(e[1]), float(e[2]))
	# one shared gain: the boss mix peaks at 0.6
	var full := mix(out, STATES[&"boss"])
	var peak := 0.0001
	for x in full:
		peak = maxf(peak, absf(x))
	var g2: float = 0.6 / peak
	for k in STEMS:
		var s: PackedFloat32Array = out[k]
		for i in n:
			s[i] *= g2
		out[k] = s
	return out


## The stems summed at `levels` (a STATES entry, or any name → 0..1 map).
static func mix(st: Dictionary, levels: Dictionary) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for k in st:
		var s: PackedFloat32Array = st[k]
		if out.is_empty():
			out.resize(s.size())
		var lv: float = float(levels.get(k, 1.0))
		if lv <= 0.0:
			continue
		for i in s.size():
			out[i] += s[i] * lv
	return out


static func to_stream(buf: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(buf.size() * 2)
	for i in buf.size():
		bytes.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = buf.size()
	return w


# --- Voices -----------------------------------------------------------------------------------

static func _zeros(n: int) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(n)
	return b


static func _make_table() -> void:
	if not _table.is_empty():
		return
	_table.resize(TABLE)
	for i in TABLE:
		var x := TAU * i / TABLE
		_table[i] = sin(x) + 0.3 * sin(2.0 * x) + 0.1 * sin(3.0 * x) + 0.04 * sin(5.0 * x)


## One sustained pad voice that fades in and out over `blend` and wraps around the loop.
static func _voice(buf: PackedFloat32Array, start: int, length: int, blend: int, f: float, gain: float, rng: RandomNumberGenerator) -> void:
	var n := buf.size()
	var step: float = f * TABLE / RATE
	var ph: float = rng.randf() * TABLE
	for i in length:
		var w := 1.0
		if i < blend:
			w = sin(PI * 0.5 * float(i) / blend)
		elif i > length - blend:
			w = sin(PI * 0.5 * float(length - i) / blend)
		buf[posmod(start + i, n)] += _table[int(ph) % TABLE] * w * w * gain
		ph += step


## A struck bell. "round": near-harmonic partials, warm. "dark": inharmonic like the title's.
static func _bell(buf: PackedFloat32Array, at: int, f: float, decay: float, gain: float, dark: bool) -> void:
	var n := buf.size()
	var parts: Array = [[1.0, 1.0, 1.0], [2.0, 0.35, 0.5], [2.76, 0.22, 0.3], [5.4, 0.08, 0.12]] if dark \
		else [[1.0, 1.0, 1.0], [2.0, 0.30, 0.55], [3.01, 0.12, 0.3], [4.2, 0.04, 0.15]]
	var length: int = int(decay * 4.0 * RATE)
	for p in parts:
		var w: float = TAU * f * float(p[0]) / RATE
		var g: float = gain * float(p[1])
		var dk: float = decay * float(p[2])
		for i in length:
			var tt: float = float(i) / RATE
			var env: float = exp(-tt / dk) * minf(1.0, tt / 0.012)
			if env < 0.0005 and tt > 0.05:
				break
			buf[(at + i) % n] += sin(w * i) * env * g


## A plucked note: a sine and a quick octave, a soft attack and an exponential fall. "hollow"
## drops the octave for a third-ish partial (a stone-room wooden tone).
static func _pluck(buf: PackedFloat32Array, at: int, f: float, decay: float, gain: float, hollow: bool) -> void:
	var n := buf.size()
	var length: int = int(decay * 4.0 * RATE)
	var w: float = TAU * f / RATE
	var h2: float = 0.5 if not hollow else 0.15
	var h3: float = 0.08 if not hollow else 0.3
	for i in length:
		var tt: float = float(i) / RATE
		var env: float = exp(-tt / (decay * 0.5)) * minf(1.0, tt / 0.004)
		if env < 0.0008 and tt > 0.02:
			break
		var x: float = w * i
		buf[(at + i) % n] += (sin(x) + h2 * sin(2.0 * x) * exp(-tt / 0.12) + h3 * sin(3.0 * x) * exp(-tt / 0.08)) * env * gain


## A soft sine bass note (and its octave): a quick bloom `attack` seconds long, a slow fall.
static func _bass(buf: PackedFloat32Array, at: int, f: float, decay: float, gain: float, attack: float) -> void:
	var n := buf.size()
	var length: int = int(decay * 3.0 * RATE)
	var w: float = TAU * f / RATE
	for i in length:
		var tt: float = float(i) / RATE
		var env: float = exp(-tt / decay) * minf(1.0, tt / maxf(attack, 0.004))
		if env < 0.001 and tt > 0.1:
			break
		buf[(at + i) % n] += (sin(w * i) + 0.25 * sin(2.0 * w * i)) * env * gain


## A kick: a sine that drops from about 2.4× to `f` Hz, a click up front.
static func _kick(buf: PackedFloat32Array, at: int, f: float, gain: float) -> void:
	var n := buf.size()
	var length: int = int(0.38 * RATE)
	var ph := 0.0
	for i in length:
		var tt: float = float(i) / RATE
		var hz: float = f * (1.0 + 1.4 * exp(-tt / 0.03))
		ph += TAU * hz / RATE
		buf[(at + i) % n] += sin(ph) * exp(-tt / 0.11) * minf(1.0, tt / 0.002) * gain


## A tom: a pitched drop and a short skin-noise burst.
static func _tom(buf: PackedFloat32Array, at: int, f: float, gain: float, decay: float, rng: RandomNumberGenerator) -> void:
	var n := buf.size()
	var length: int = int(decay * 4.0 * RATE)
	var ph := 0.0
	var lp := 0.0
	for i in length:
		var tt: float = float(i) / RATE
		var hz: float = f * (1.0 + 0.5 * exp(-tt / 0.04))
		ph += TAU * hz / RATE
		lp += 0.3 * (rng.randf_range(-1.0, 1.0) - lp)
		var env: float = exp(-tt / decay) * minf(1.0, tt / 0.002)
		if env < 0.001 and tt > 0.05:
			break
		buf[(at + i) % n] += (sin(ph) + 0.5 * lp * exp(-tt / 0.02)) * env * gain


## A burst of high noise (shaker, crash): the noise is differenced, so only the highs remain.
static func _hiss(buf: PackedFloat32Array, at: int, length_s: float, gain: float, rng: RandomNumberGenerator) -> void:
	var n := buf.size()
	var length: int = int(length_s * RATE)
	var prev := 0.0
	for i in length:
		var x: float = rng.randf_range(-1.0, 1.0)
		var tt: float = float(i) / length
		var env: float = pow(1.0 - tt, 2.5) * minf(1.0, float(i) / 40.0)
		buf[(at + i) % n] += (x - prev) * 0.5 * env * gain
		prev = x


## A noise riser: low-passed noise whose level and brightness climb across `length` samples.
static func _riser(buf: PackedFloat32Array, at: int, length: int, gain: float, rng: RandomNumberGenerator) -> void:
	var n := buf.size()
	var lp := 0.0
	for i in length:
		var t: float = float(i) / length
		lp += (0.03 + 0.4 * t * t) * (rng.randf_range(-1.0, 1.0) - lp)
		var tail: float = minf(1.0, float(length - i) / (0.02 * RATE))   # no jump where the loop wraps
		buf[(at + i) % n] += lp * t * t * gain * tail


## A sustained lead: the table voice with a slow vibrato, a soft attack and a release.
static func _lead(buf: PackedFloat32Array, at: int, length: int, f: float, gain: float) -> void:
	var n := buf.size()
	var ph := 0.0
	var att: int = int(0.08 * RATE)
	var rel: int = int(0.35 * RATE)
	for i in length + rel:
		var tt: float = float(i) / RATE
		var hz: float = f * (1.0 + 0.004 * sin(TAU * 5.0 * tt) * minf(1.0, tt / 0.5))
		ph += hz * TABLE / RATE
		var env := 1.0
		if i < att:
			env = float(i) / att
		elif i > length:
			env = 1.0 - float(i - length) / rel
		buf[(at + i) % n] += _table[int(ph) % TABLE] * env * gain


## A low reed or ocarina across water: a soft, slow-spoken tone that scoops up into its note, with breath round it and a
## vibrato that comes late.
static func _reed(buf: PackedFloat32Array, at: int, length: int, f: float, gain: float, rng: RandomNumberGenerator) -> void:
	var n := buf.size()
	var ph := 0.0
	var lp := 0.0
	var lp2 := 0.0
	var att: float = 0.11 * RATE
	var rel: float = 0.45 * RATE
	for i in length + int(rel):
		var tt: float = float(i) / RATE
		var hz: float = f * (1.0 - 0.022 * exp(-tt / 0.06) + 0.005 * sin(TAU * 4.6 * tt) * clampf((tt - 0.35) / 0.6, 0.0, 1.0))
		ph += TAU * hz / RATE
		var env: float = minf(1.0, i / att)
		env *= env * (3.0 - 2.0 * env)
		if i > length:
			var r: float = 1.0 - float(i - length) / rel
			env *= r * r
		lp += 0.45 * (rng.randf_range(-1.0, 1.0) - lp)
		lp2 += 0.12 * (lp - lp2)
		buf[(at + i) % n] += (sin(ph) + 0.16 * sin(2.0 * ph) + 0.13 * sin(3.0 * ph) + 0.03 * sin(5.0 * ph) + (lp - lp2) * 0.16) * env * gain


## Struck glass going bad: a bell whose pitch sinks as it rings (about a third of a semitone), with a slow beat in it.
static func _sag(buf: PackedFloat32Array, at: int, f: float, decay: float, gain: float) -> void:
	var n := buf.size()
	for p in [[1.0, 1.0, 1.0], [1.006, 0.45, 0.9], [2.0, 0.22, 0.45], [2.76, 0.16, 0.25]]:
		var ph := 0.0
		var g: float = gain * float(p[1])
		var dk: float = decay * float(p[2])
		for i in int(decay * 5.0 * RATE):
			var tt: float = float(i) / RATE
			var env: float = exp(-tt / dk) * minf(1.0, tt / 0.015)
			if env < 0.0005 and tt > 0.05:
				break
			ph += TAU * f * float(p[0]) * (1.0 - 0.02 * (1.0 - exp(-tt / 1.6))) / RATE
			buf[(at + i) % n] += sin(ph) * env * g


## A hollow log struck with a soft mallet: a short round note, a wooden knock above it.
static func _wood(buf: PackedFloat32Array, at: int, f: float, gain: float) -> void:
	var n := buf.size()
	var w: float = TAU * f / RATE
	var decay: float = clampf(60.0 / f, 0.1, 0.34)
	for i in int(decay * 7.0 * RATE):
		var tt: float = float(i) / RATE
		var env: float = exp(-tt / decay) * minf(1.0, tt / 0.003)
		buf[(at + i) % n] += (sin(w * i) + 0.3 * sin(3.93 * w * i) * exp(-tt / 0.035) + 0.12 * sin(9.2 * w * i) * exp(-tt / 0.009)) * env * gain


## Echoes that come back duller each time, carried round the loop's end (the second pass finds the first one's tail).
static func _echo(buf: PackedFloat32Array, delay: int, feedback: float, level: float) -> void:
	var n := buf.size()
	var wet := _zeros(n)
	var lp := 0.0
	for pass_ in 2:
		for i in n:
			var k := posmod(i - delay, n)
			lp += 0.4 * (buf[k] + wet[k] * feedback - lp)
			wet[i] = lp
	for i in n:
		buf[i] += wet[i] * level
