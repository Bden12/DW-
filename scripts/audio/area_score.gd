class_name AreaScore
extends RefCounted
## The adaptive score (GDD 21 §4 M2, M4), synthesised like TitleTheme: no sample files.
## One area = one key and tempo = a set of STEMS that all have the same length and loop point, so
## they can be mixed up and down together without ever drifting (vertical layering).
## Stems: pad, motif, bass (the camp, calm) · later also pulse, drums, lead per area.
## Camp (M4): D major-ish where the title theme is D minor, same tonic and the same falling
## pentatonic bells; 72 BPM, 8 bars, 4 chords of 2 bars. Calmer and warmer than the title.

const RATE := 16000
const TABLE := 2048
const CAMP := {
	"bpm": 72.0, "beats_per_bar": 4, "bars_per_chord": 2,
	# Dadd9, Bm7, Gmaj7, Asus4/A (bass first), D major with a lifted sixth feel.
	"chords": [
		[38, 57, 62, 66, 69],   # Dadd9:  D2  A3 D4 F#4 A4
		[35, 54, 57, 62, 66],   # Bm7:    B1  F#3 A3 D4 F#4
		[43, 50, 54, 59, 62],   # Gmaj7:  G2  D3 F#3 B3 D4
		[45, 52, 57, 59, 64],   # Asus4:  A2  E3 A3 B3 E4
	],
	# The title's falling bells (D F G A C D) bent warm: D pentatonic major, a phrase per chord as
	# [beat, midi, length in beats]; the phrase answers itself on the second chord pair.
	"motif": [
		[[0.0, 81, 2.0], [2.0, 78, 1.0], [3.0, 76, 1.5], [6.0, 74, 2.0]],   # A5 F#5 E5 D5
		[[0.0, 78, 2.0], [2.5, 74, 1.0], [4.0, 73, 2.0], [6.0, 71, 2.0]],   # F#5 D5 C#5 B4
		[[0.0, 79, 2.0], [2.0, 74, 1.5], [4.0, 71, 1.0], [5.0, 74, 3.0]],   # G5 D5 B4 D5
		[[0.0, 76, 1.5], [2.0, 81, 2.0], [4.5, 78, 1.0], [6.0, 76, 2.0]],   # E5 A5 F#5 E5
	],
}

static var _table := PackedFloat32Array()


static func midi_hz(n: float) -> float:
	return 440.0 * pow(2.0, (n - 69.0) / 12.0)


static func beat_seconds(def: Dictionary) -> float:
	return 60.0 / float(def["bpm"])


static func loop_seconds(def: Dictionary) -> float:
	return beat_seconds(def) * def["beats_per_bar"] * def["bars_per_chord"] * def["chords"].size()


## Every stem of the camp score, equal length, one shared gain (so the mix stays balanced).
## `scale` shortens the loop for tests (a fraction of the tempo's seconds).
static func camp(scale: float = 1.0) -> Dictionary:
	var def := CAMP.duplicate()
	def["bpm"] = float(CAMP["bpm"]) / scale
	var beat := beat_seconds(def)
	var chords: Array = def["chords"]
	var chord_beats: float = float(def["beats_per_bar"]) * float(def["bars_per_chord"])
	var n := int(loop_seconds(def) * RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261212
	_make_table()
	var stems := {
		"pad": _zeros(n), "motif": _zeros(n), "bass": _zeros(n),
	}
	var seg := int(chord_beats * beat * RATE)
	var blend := int(minf(2.4, chord_beats * beat * 0.4) * RATE)
	# Pad: soft detuned voices, long equal-power blends between chords.
	for c in range(chords.size()):
		var start: int = c * seg - blend / 2
		var length: int = seg + blend
		for k in range(1, chords[c].size()):   # bass has its own stem
			var f: float = midi_hz(chords[c][k])
			for d in [-0.002, 0.002]:
				_voice(stems["pad"], start, length, blend, f * (1.0 + d), 0.11, rng)
	# Motif: round bells, a phrase per chord, wrapping at the loop point.
	for c in range(def["motif"].size()):
		for nt in def["motif"][c]:
			var at: int = int((c * chord_beats + float(nt[0])) * beat * RATE)
			_bell(stems["motif"], at, midi_hz(nt[1]), nt[2] * beat * 1.1, 0.15)
			if nt[0] == 0.0:   # a quiet octave-down echo on each phrase's first note
				_bell(stems["motif"], at + int(beat * 1.5 * RATE), midi_hz(nt[1] - 12), 1.6, 0.05)
	# Bass: a soft round root on beat 1 and the fifth on beat 3, a long swell each time.
	for c in range(chords.size()):
		var root: int = chords[c][0]
		for b in [0.0, 4.0]:
			_bass(stems["bass"], int((c * chord_beats + b) * beat * RATE), midi_hz(root), beat * 3.6, 0.30)
		_bass(stems["bass"], int((c * chord_beats + 2.0) * beat * RATE), midi_hz(root + 7), beat * 1.8, 0.10)
	# One shared gain: the full mix peaks at 0.55.
	var mix := _zeros(n)
	for k in stems:
		for i in n:
			mix[i] += stems[k][i]
	var peak := 0.0001
	for x in mix:
		peak = maxf(peak, absf(x))
	var g := 0.55 / peak
	for k in stems:
		var s: PackedFloat32Array = stems[k]
		for i in n:
			s[i] *= g
		stems[k] = s
	return stems


static func mix(stems: Dictionary, levels: Dictionary) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for k in stems:
		var s: PackedFloat32Array = stems[k]
		if out.is_empty():
			out.resize(s.size())
		var lv: float = levels.get(k, 1.0)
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
	var step := f * TABLE / RATE
	var ph := rng.randf() * TABLE
	for i in length:
		var w := 1.0
		if i < blend:
			w = sin(PI * 0.5 * float(i) / blend)
		elif i > length - blend:
			w = sin(PI * 0.5 * float(length - i) / blend)
		buf[posmod(start + i, n)] += _table[int(ph) % TABLE] * w * w * gain
		ph += step


## A round, warm bell (less glassy than the title's): near-harmonic partials, a soft attack.
static func _bell(buf: PackedFloat32Array, at: int, f: float, decay: float, gain: float) -> void:
	var n := buf.size()
	var parts := [[1.0, 1.0, 1.0], [2.0, 0.30, 0.55], [3.01, 0.12, 0.3], [4.2, 0.04, 0.15]]
	var length := int(decay * 4.0 * RATE)
	for p in parts:
		var w: float = TAU * f * p[0] / RATE
		var g: float = gain * p[1]
		var dk: float = decay * p[2]
		for i in length:
			var tt := float(i) / RATE
			var env := exp(-tt / dk) * minf(1.0, tt / 0.012)
			if env < 0.0005 and tt > 0.05:
				break
			buf[(at + i) % n] += sin(w * i) * env * g


## A soft sine bass note: quick bloom, slow fall.
static func _bass(buf: PackedFloat32Array, at: int, f: float, decay: float, gain: float) -> void:
	var n := buf.size()
	var length := int(decay * 3.0 * RATE)
	var w := TAU * f / RATE
	for i in length:
		var tt := float(i) / RATE
		var env := exp(-tt / decay) * minf(1.0, tt / 0.05)
		if env < 0.001 and tt > 0.1:
			break
		buf[(at + i) % n] += (sin(w * i) + 0.25 * sin(2.0 * w * i)) * env * gain
