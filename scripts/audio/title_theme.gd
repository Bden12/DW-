class_name TitleTheme
extends RefCounted
## The title screen's music, synthesised like every other sound (docs/audio/README.md): no
## sample files. A slow, wistful pad in D minor (i – VI – III – VII: Dm9, Bbmaj7, Fadd9, Csus2),
## a warm bass under it, sparse crystal bells falling through a D-minor pentatonic (the shards)
## and a breath of moorland wind. Every layer wraps around the loop point, so it loops seamlessly.
## Rendering takes a second or two: TitleScreen builds it on a worker thread and fades it in.

const RATE := 16000
## The chords as MIDI notes (bass first) and how long each one holds.
const CHORDS := [
	[38, 57, 60, 64, 65],   # Dm9:     D2  A3 C4 E4 F4
	[34, 53, 57, 62, 65],   # Bbmaj7:  Bb1 F3 A3 D4 F4
	[41, 57, 60, 67, 69],   # Fadd9:   F2  A3 C4 G4 A4
	[36, 55, 62, 64, 67],   # Csus2:   C2  G3 D4 E4 G4
]
const CHORD_SECONDS := 6.0
## How long neighbouring chords blend into each other.
const BLEND := 2.2
const BELL_NOTES := [74, 77, 79, 81, 84, 86]   # D5 F5 G5 A5 C6 D6
const TABLE := 2048


static func midi_hz(n: float) -> float:
	return 440.0 * pow(2.0, (n - 69.0) / 12.0)


## The looping stream (chord_seconds can be shortened for tests).
static func stream(chord_seconds: float = CHORD_SECONDS) -> AudioStreamWAV:
	var buf := render(chord_seconds)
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


static func render(chord_seconds: float = CHORD_SECONDS) -> PackedFloat32Array:
	var n := int(chord_seconds * CHORDS.size() * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261209
	# A soft, warm voice: the fundamental and a few quiet harmonics, read from a table.
	var table := PackedFloat32Array()
	table.resize(TABLE)
	for i in TABLE:
		var x := TAU * i / TABLE
		table[i] = sin(x) + 0.32 * sin(2.0 * x) + 0.12 * sin(3.0 * x) + 0.05 * sin(5.0 * x)
	var seg := int(chord_seconds * RATE)
	var blend := int(minf(BLEND, chord_seconds * 0.45) * RATE)
	for c in CHORDS.size():
		@warning_ignore("integer_division")
		var start := c * seg - blend / 2
		var length := seg + blend
		for k in CHORDS[c].size():
			var note: int = CHORDS[c][k]
			var bass: bool = k == 0
			var gain := 0.34 if bass else 0.16
			# Two slightly detuned voices per note: a slow chorus shimmer.
			for d in [-0.0022, 0.0022]:
				var step: float = midi_hz(note) * (1.0 + d) * TABLE / RATE
				var ph := rng.randf() * TABLE
				for i in length:
					var w := 1.0
					if i < blend:
						w = sin(PI * 0.5 * float(i) / blend)
					elif i > length - blend:
						w = sin(PI * 0.5 * float(length - i) / blend)
					var idx := posmod(start + i, n)
					buf[idx] += table[int(ph) % TABLE] * w * w * gain
					ph += step
	# Bells: shards of light falling, a few per chord, never in a hurry.
	var t := 0.6 * chord_seconds / CHORD_SECONDS
	var total := float(n) / RATE
	var last := -1
	while t < total - 0.2:
		var pick := rng.randi() % BELL_NOTES.size()
		if pick == last:
			pick = (pick + 2) % BELL_NOTES.size()
		last = pick
		_bell(buf, int(t * RATE), midi_hz(BELL_NOTES[pick]), rng.randf_range(1.4, 2.4), rng.randf_range(0.07, 0.12))
		if rng.randf() < 0.35:   # sometimes an echo a fifth down
			_bell(buf, int((t + 0.32) * RATE), midi_hz(BELL_NOTES[pick] - 7), 1.6, 0.05)
		t += rng.randf_range(1.1, 2.6) * chord_seconds / CHORD_SECONDS
	# Wind: low-passed noise that rises and falls twice a loop.
	var lp := 0.0
	var lp2 := 0.0
	for i in n * 2:   # twice round, so the filter has settled when the loop is written
		var x := rng.randf_range(-1.0, 1.0)
		lp += 0.035 * (x - lp)
		lp2 += 0.05 * (lp - lp2)
		if i >= n:
			var j := i - n
			var gust := 0.5 + 0.5 * sin(TAU * 2.0 * j / n - 1.2)
			buf[j] += lp2 * (0.25 + 0.75 * gust * gust) * 0.9
	# Level it.
	var peak := 0.0
	for x in buf:
		peak = maxf(peak, absf(x))
	if peak > 0.0001:
		for i in n:
			buf[i] *= 0.55 / peak
	return buf


## A struck glass bell: inharmonic partials, the high ones dying first. Its tail wraps around.
static func _bell(buf: PackedFloat32Array, at: int, f: float, decay: float, gain: float) -> void:
	var n := buf.size()
	var parts := [[1.0, 1.0, 1.0], [2.0, 0.35, 0.5], [2.76, 0.22, 0.3], [5.4, 0.08, 0.12]]
	var length := int(decay * 4.0 * RATE)
	for p in parts:
		var w: float = TAU * f * p[0] / RATE
		var g: float = gain * p[1]
		var dk: float = decay * p[2]
		for i in length:
			var tt := float(i) / RATE
			var env := exp(-tt / dk) * minf(1.0, tt * RATE / 60.0)
			if env < 0.0005 and tt > 0.05:
				break
			buf[(at + i) % n] += sin(w * i) * env * g
