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
## Step 560, region 3: the Grounds (`grounds`) tick over in 3 + 3 + 2 at 96 BPM under a station chime; the Crucible (`crucible`)
## runs in seven at 84. Region 4: the Isles (`isles`) are bowed glass and harp at 76, the sanctums (`sanctum`) far voices over open
## fifths at 66, the Orrery Citadel (`citadel`) clockwork in six at 104.
## Step 592, the places outside the regions: the Lantern Deep (`deep`) breathes in nine slow beats at 58, one small lamp and its echoes;
## an Aether Fault (`fault`) runs in ten quick pulses (3 + 3 + 2 + 2) at 126; the Long Wager (`wager`) swings in four at 100 over a
## walking bass whose chords climb a step at a time.
##
## An area may also set (the defaults are region 1's): `bass` [beat in the chord, semitones over the root, beats long, gain],
## `pad_gain`, `heavy_beats` (the boss's big toms in a bar), `motif_voice` (bell, reed, sag, signal, glass, choir, lamp, swell, vibe),
## `arp_voice` (pluck, wood, blip, tick, stone, mute, pizz), `lead_voice` (a TONES key), `swing` (how much of a beat the off-beat eighths of
## the arp, drive and shaker come late), `roll` (hits in the heavy stem's fill, 4), `walk` (a bass line written out per chord as [beat, note, beats long, gain], instead of `bass`) and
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
	# Step 560, region 3: the Aetherworks Grounds and the Crucible.
	&"grounds": {
		"bpm": 96.0, "beats_per_bar": 4, "bars_per_chord": 2, "seed": 20261229,
		"chords": [
			[38, 52, 57, 62, 67],   # Dsus: no third, nobody home
			[34, 50, 57, 60, 65],   # Bbmaj9
			[36, 50, 55, 62, 64],   # Cadd9
			[31, 50, 57, 58, 65],   # Gm9
			[38, 53, 57, 60, 64],   # Dm9
			[33, 50, 55, 62, 64],   # A7sus4
		],
		"motif": [
			[[0.0, 74, 1.0], [1.0, 81, 1.0], [2.0, 79, 2.0]],
			[[4.0, 77, 1.0], [5.0, 74, 2.0]],
			[[0.0, 76, 1.0], [1.0, 79, 1.0], [2.0, 74, 2.0]],
			[[4.0, 74, 1.0], [5.0, 70, 2.0]],
			[[0.0, 74, 1.0], [1.0, 81, 1.0], [2.0, 76, 2.0], [6.0, 72, 1.0]],
			[[2.0, 74, 1.0], [3.0, 69, 3.0]],
		],
		"lead": [
			[[0.0, 74, 3.0], [3.0, 76, 1.0], [4.0, 81, 4.0]],
			[[0.0, 77, 3.0], [3.0, 76, 1.0], [4.0, 74, 4.0]],
			[[0.0, 79, 3.0], [3.0, 76, 1.0], [4.0, 72, 4.0]],
			[[0.0, 74, 4.0], [4.0, 77, 2.0], [6.0, 82, 2.0]],
			[[0.0, 81, 4.0], [4.0, 84, 4.0]],
			[[0.0, 79, 2.0], [2.0, 76, 2.0], [4.0, 74, 2.0], [6.0, 73, 2.0]],
		],
		"bell": "round", "motif_voice": "signal", "arp_voice": "blip", "arp_shift": 0, "arp_hollow": false,
		"arp": [1, 3, 2, 1, 4, 2, 1, 3], "arp_gain": [1.0, 0.45, 0.45, 0.9, 0.5, 0.45, 0.85, 0.5],   # 3 + 3 + 2, a machine left on
		"bass": [[0.0, 0.0, 1.4, 0.28], [1.5, 0.0, 1.2, 0.17], [4.0, 0.0, 1.4, 0.26], [5.5, 0.0, 1.0, 0.15], [7.0, 7.0, 0.8, 0.10]],
		"kick": [0.0, 1.5, 3.0], "kick_hz": 88.0, "toms": [[1.0, 170.0], [3.0, 128.0]], "shaker": 0.05,
		"drive": [1.0, 0.5, 0.0, 0.9, 0.5, 0.0, 0.9, 0.6], "drive_octave": [3, 7],
		"pad_gain": 0.092, "heavy_hz": 66.0,
		"echo": {"motif": [0.75, 0.45, 0.4]},
	},
	&"crucible": {
		"bpm": 84.0, "beats_per_bar": 7, "bars_per_chord": 1, "seed": 20261230,
		"chords": [
			[38, 50, 57, 61, 65],   # Dm with a major seventh: something wrong in the tank
			[34, 50, 56, 62, 65],   # Bb7
			[40, 50, 55, 58, 64],   # Em7 flat five
			[33, 49, 55, 58, 64],   # A7 flat nine
			[38, 50, 57, 60, 65],   # Dm7
			[39, 50, 55, 58, 65],   # Ebmaj9
		],
		"motif": [
			[[0.0, 73, 1.0], [1.0, 77, 3.0]],
			[[3.0, 74, 1.0], [4.0, 68, 2.0]],
			[[0.0, 70, 1.0], [1.0, 76, 3.0]],
			[[3.0, 73, 1.0], [4.0, 67, 2.0]],
			[[0.0, 72, 1.0], [1.0, 77, 3.0]],
			[[3.0, 75, 1.0], [4.0, 70, 2.0]],
		],
		"lead": [
			[[0.0, 74, 4.0], [4.0, 73, 3.0]],
			[[0.0, 77, 4.0], [4.0, 80, 3.0]],
			[[0.0, 79, 4.0], [4.0, 76, 3.0]],
			[[0.0, 73, 4.0], [4.0, 70, 3.0]],
			[[0.0, 74, 2.0], [2.0, 77, 2.0], [4.0, 81, 3.0]],
			[[0.0, 82, 4.0], [4.0, 75, 3.0]],
		],
		"bell": "dark", "motif_voice": "signal", "arp_voice": "blip", "arp_shift": 0, "arp_hollow": true,
		"arp": [1, 0, 2, 0, 1, 0, 3, 0, 1, 0, 4, 1, 0, 2],
		"arp_gain": [1.0, 0.0, 0.5, 0.0, 0.9, 0.0, 0.5, 0.0, 0.9, 0.0, 0.5, 0.8, 0.0, 0.5],
		"bass": [[0.0, 0.0, 1.8, 0.30], [2.0, 0.0, 1.6, 0.18], [4.0, 0.0, 1.2, 0.26], [5.5, 0.0, 1.2, 0.20]],
		"kick": [0.0, 2.0, 4.0, 5.5], "kick_hz": 64.0, "toms": [[3.0, 104.0], [6.0, 84.0], [6.5, 74.0]], "shaker": 0.035,
		"drive": [1.0, 0.0, 0.7, 0.0, 1.0, 0.0, 0.7, 0.0, 1.0, 0.0, 0.7, 0.9, 0.0, 0.7], "drive_octave": [6, 13],
		"pad_gain": 0.092, "heavy_hz": 50.0, "heavy_beats": [0.0, 4.0],
		"echo": {"motif": [1.0, 0.5, 0.45], "arp": [0.75, 0.3, 0.25]},
	},
	# Region 4: the Skyreach Isles, the three Royal sanctums and the Orrery Citadel.
	&"isles": {
		"bpm": 76.0, "beats_per_bar": 4, "bars_per_chord": 2, "seed": 20261231,
		"chords": [
			[34, 53, 57, 62, 64],   # Bbmaj7 sharp eleven: height
			[36, 52, 55, 62, 69],   # C6/9
			[38, 53, 60, 64, 69],   # Dm9
			[41, 55, 57, 60, 64],   # Fmaj9
			[31, 53, 58, 60, 62],   # Gm11
		],
		"motif": [
			[[0.0, 77, 3.0], [3.0, 76, 1.0], [4.0, 81, 4.0]],
			[[2.0, 79, 2.0], [4.0, 74, 3.0]],
			[[0.0, 76, 3.0], [3.0, 77, 1.0], [4.0, 84, 3.5]],
			[[2.0, 81, 2.0], [4.0, 79, 3.0]],
			[[0.0, 77, 3.0], [3.0, 74, 1.0], [4.0, 72, 3.5]],
		],
		"lead": [
			[[0.0, 77, 4.0], [4.0, 81, 4.0]],
			[[0.0, 79, 3.0], [3.0, 76, 1.0], [4.0, 74, 4.0]],
			[[0.0, 81, 4.0], [4.0, 84, 4.0]],
			[[0.0, 81, 3.0], [3.0, 79, 1.0], [4.0, 76, 4.0]],
			[[0.0, 77, 4.0], [4.0, 74, 2.0], [6.0, 70, 2.0]],
		],
		"bell": "round", "motif_voice": "glass", "arp_shift": 12, "arp_hollow": false,
		"arp": [1, 2, 3, 4, 3, 2, 3, 0, 1, 2, 4, 0, 3, 0, 2, 0],   # a harp run that thins out
		"arp_gain": [1.1, 0.8, 0.85, 1.0, 0.7, 0.6, 0.55, 0.0, 0.9, 0.65, 0.8, 0.0, 0.6, 0.0, 0.5, 0.0],
		"bass": [[0.0, 0.0, 4.2, 0.26], [4.0, 7.0, 3.2, 0.12]],
		"kick": [0.0, 2.5], "kick_hz": 78.0, "toms": [[1.5, 132.0], [3.0, 110.0], [3.5, 98.0]], "shaker": 0.04,
		"drive": [1.0, 0.0, 0.6, 0.7, 0.0, 0.7, 0.9, 0.0], "drive_octave": [5],
		"pad_gain": 0.082, "heavy_hz": 60.0,
		"echo": {"motif": [1.5, 0.5, 0.4], "arp": [0.75, 0.45, 0.4]},
	},
	&"sanctum": {
		"bpm": 66.0, "beats_per_bar": 4, "bars_per_chord": 2, "seed": 20270101,
		"chords": [
			[38, 50, 57, 62, 69],   # D, open fifths: a temple with no one left to say if it is glad or sorry
			[41, 53, 60, 65, 67],   # F with a second
			[39, 51, 58, 63, 67],   # Eb: the flat second, as in every deep place
			[33, 52, 57, 62, 64],   # Asus4
		],
		"motif": [
			[[0.0, 69, 4.0], [4.0, 74, 3.0]],
			[[0.0, 72, 3.0], [3.0, 69, 1.0], [4.0, 67, 3.0]],
			[[0.0, 70, 4.0], [4.0, 75, 3.0]],
			[[0.0, 74, 3.0], [3.0, 72, 1.0], [4.0, 69, 3.0]],
		],
		"lead": [
			[[0.0, 74, 4.0], [4.0, 81, 4.0]],
			[[0.0, 79, 2.0], [2.0, 77, 2.0], [4.0, 72, 4.0]],
			[[0.0, 75, 4.0], [4.0, 82, 4.0]],
			[[0.0, 81, 2.0], [2.0, 79, 2.0], [4.0, 76, 4.0]],
		],
		"bell": "dark", "motif_voice": "choir", "arp_shift": 0, "arp_hollow": true,
		"arp": [1, 0, 0, 2, 0, 0, 3, 0, 4, 0, 0, 3, 0, 0, 2, 0], "arp_gain": [1.4, 0.0, 0.0, 1.0, 0.0, 0.0, 1.0, 0.0, 1.3, 0.0, 0.0, 0.9, 0.0, 0.0, 0.8, 0.0],
		"bass": [[0.0, 0.0, 4.0, 0.28], [4.0, 0.0, 3.0, 0.20]],
		"kick": [0.0, 2.0, 2.5], "kick_hz": 62.0, "toms": [[1.0, 92.0], [3.0, 80.0], [3.5, 70.0]], "shaker": 0.02,
		"drive": [1.0, 0.0, 0.5, 0.5, 1.0, 0.5, 0.5, 0.0], "drive_octave": [6],
		"pad_gain": 0.082, "heavy_hz": 50.0,
		"echo": {"motif": [1.0, 0.5, 0.4], "arp": [1.5, 0.5, 0.5]},
	},
	&"citadel": {
		"bpm": 104.0, "beats_per_bar": 6, "bars_per_chord": 2, "seed": 20270102,
		"chords": [
			[38, 50, 57, 62, 65],   # Dm
			[34, 50, 58, 62, 69],   # Bbmaj7
			[31, 50, 55, 62, 70],   # Gm
			[39, 51, 58, 62, 67],   # Ebmaj7
			[33, 49, 57, 64, 67],   # A7: here the pull home is made at last
		],
		"motif": [
			[[0.0, 81, 3.0], [3.0, 77, 3.0], [6.0, 74, 4.0]],
			[[0.0, 82, 3.0], [3.0, 77, 3.0], [6.0, 74, 4.0]],
			[[0.0, 82, 3.0], [3.0, 79, 3.0], [6.0, 74, 4.0]],
			[[0.0, 82, 3.0], [3.0, 79, 3.0], [6.0, 75, 4.0]],
			[[0.0, 81, 3.0], [3.0, 76, 3.0], [6.0, 73, 4.0]],
		],
		"lead": [
			[[0.0, 74, 6.0], [6.0, 77, 3.0], [9.0, 81, 3.0]],
			[[0.0, 82, 6.0], [6.0, 81, 3.0], [9.0, 77, 3.0]],
			[[0.0, 79, 6.0], [6.0, 82, 3.0], [9.0, 86, 3.0]],
			[[0.0, 87, 6.0], [6.0, 82, 3.0], [9.0, 79, 3.0]],
			[[0.0, 81, 4.0], [4.0, 79, 2.0], [6.0, 76, 3.0], [9.0, 73, 3.0]],
		],
		"bell": "dark", "arp_voice": "tick", "arp_shift": 12, "arp_hollow": true,
		"arp": [1, 2, 3, 2, 4, 2, 1, 2, 3, 4, 3, 2], "arp_gain": [1.0, 0.4, 0.6, 0.4, 0.75, 0.4, 0.9, 0.4, 0.6, 0.7, 0.5, 0.4],   # clockwork
		"bass": [[0.0, 0.0, 4.0, 0.28], [6.0, 0.0, 2.6, 0.22], [9.0, 7.0, 2.0, 0.12]],
		"kick": [0.0, 3.0, 4.5], "kick_hz": 66.0, "toms": [[1.5, 120.0], [2.5, 104.0], [5.0, 90.0], [5.5, 78.0]], "shaker": 0.03,
		"drive": [1.0, 0.5, 0.5, 0.8, 0.5, 0.5, 1.0, 0.5, 0.5, 0.8, 0.6, 0.7], "drive_octave": [3, 9],
		"pad_gain": 0.078, "heavy_hz": 54.0, "heavy_beats": [0.0, 3.0],
		"echo": {"motif": [1.5, 0.45, 0.35]},
	},
	# Step 592, the places outside the regions. The Deep holds no double thump in any stem: the Hush warns with a heartbeat (`hush_heart`), so its big toms have no roll.
	&"deep": {
		"bpm": 58.0, "beats_per_bar": 9, "bars_per_chord": 1, "seed": 20270103,
		"chords": [
			[38, 45, 57, 62, 64],   # D with a second, wide open: the size of the dark
			[34, 50, 57, 62, 65],   # Bbmaj7
			[33, 48, 57, 60, 64],   # Am
			[31, 50, 55, 62, 65],   # Gm7
			[33, 45, 57, 62, 64],   # Asus4
		],
		"motif": [
			[[0.0, 69, 3.0], [3.0, 64, 4.0]],                    # A4 E4
			[[2.0, 65, 4.0], [6.0, 62, 2.0]],                    # F4 D4
			[[0.0, 67, 2.0], [2.0, 64, 2.0], [4.0, 60, 4.0]],    # G4 E4 C4
			[[2.0, 70, 2.0], [4.0, 69, 4.0]],                    # Bb4 A4
			[[0.0, 64, 3.0], [5.0, 69, 3.0]],                    # E4 A4
		],
		"lead": [
			[[0.0, 57, 4.0], [4.0, 62, 5.0]],
			[[0.0, 65, 4.0], [4.0, 62, 5.0]],
			[[0.0, 64, 3.0], [3.0, 60, 6.0]],
			[[0.0, 58, 4.0], [4.0, 62, 5.0]],
			[[0.0, 64, 5.0], [5.0, 57, 4.0]],
		],
		"bell": "dark", "motif_voice": "lamp", "arp_voice": "stone", "lead_voice": "bowed", "arp_shift": 0, "arp_hollow": true,
		"arp": [1, 0, 0, 0, 2, 0, 3, 0, 0, 0, 2, 0, 4, 0, 0, 0, 3, 0],   # long, short: a slow lilt
		"arp_gain": [1.0, 0.0, 0.0, 0.0, 0.6, 0.0, 0.85, 0.0, 0.0, 0.0, 0.55, 0.0, 0.85, 0.0, 0.0, 0.0, 0.5, 0.0],
		"bass": [[0.0, 0.0, 4.5, 0.28], [6.0, 7.0, 2.6, 0.12]],
		"kick": [0.0, 3.0, 6.0], "kick_hz": 58.0, "toms": [[2.0, 84.0], [5.0, 74.0], [8.0, 94.0]], "shaker": 0.018,
		"drive": [1.0, 0.0, 0.6, 0.0, 0.8, 0.5], "drive_octave": [2, 5],
		"pad_gain": 0.075, "heavy_hz": 46.0, "heavy_beats": [0.0, 3.0, 6.0], "roll": 0,
		"echo": {"motif": [2.0, 0.55, 0.5], "arp": [1.5, 0.45, 0.4]},
	},
	&"fault": {
		"bpm": 126.0, "beats_per_bar": 5, "bars_per_chord": 2, "seed": 20270104,
		"chords": [
			[38, 53, 57, 62, 64],   # Dm9
			[34, 53, 58, 62, 65],   # Bb
			[41, 53, 57, 60, 67],   # Fadd9
			[36, 52, 55, 62, 67],   # Cadd9
			[38, 53, 57, 60, 65],   # Dm7
			[31, 53, 58, 62, 69],   # Gm9
			[34, 53, 57, 62, 65],   # Bbmaj7
			[36, 52, 55, 60, 67],   # C: the step up to D, so every lap leans into the next
		],
		"motif": [
			[[0.0, 69, 3.0], [3.0, 72, 2.0], [5.0, 74, 4.0]],
			[[5.0, 77, 3.0], [8.0, 74, 2.0]],
			[[0.0, 72, 3.0], [3.0, 69, 2.0], [5.0, 67, 4.0]],
			[[5.0, 76, 3.0], [8.0, 74, 2.0]],
			[[0.0, 77, 3.0], [3.0, 76, 2.0], [5.0, 72, 4.0]],
			[[5.0, 74, 3.0], [8.0, 70, 2.0]],
			[[0.0, 77, 3.0], [3.0, 74, 2.0], [5.0, 69, 4.0]],
			[[5.0, 76, 3.0], [8.0, 72, 2.0]],
		],
		"lead": [
			[[0.0, 74, 3.0], [3.0, 77, 2.0], [5.0, 81, 5.0]],
			[[0.0, 82, 3.0], [3.0, 81, 2.0], [5.0, 77, 5.0]],
			[[0.0, 79, 3.0], [3.0, 77, 2.0], [5.0, 72, 5.0]],
			[[0.0, 76, 3.0], [3.0, 79, 2.0], [5.0, 74, 5.0]],
			[[0.0, 81, 3.0], [3.0, 84, 2.0], [5.0, 81, 5.0]],
			[[0.0, 82, 3.0], [3.0, 79, 2.0], [5.0, 74, 5.0]],
			[[0.0, 77, 3.0], [3.0, 81, 2.0], [5.0, 82, 5.0]],
			[[0.0, 79, 5.0], [5.0, 76, 3.0], [8.0, 72, 2.0]],
		],
		"bell": "round", "motif_voice": "swell", "arp_voice": "mute", "lead_voice": "fiddle", "arp_shift": 0, "arp_hollow": true,
		"arp": [1, 3, 2, 1, 4, 2, 3, 2, 4, 2, 1, 3, 0, 2, 4, 0, 3, 0, 4, 0],   # runs one bar, breathes the next: twelve minutes is long
		"arp_gain": [1.0, 0.4, 0.5, 0.9, 0.4, 0.5, 0.8, 0.4, 0.7, 0.4, 1.0, 0.4, 0.0, 0.85, 0.4, 0.0, 0.75, 0.0, 0.6, 0.0],
		"bass": [[0.0, 0.0, 1.3, 0.40], [1.5, 0.0, 1.2, 0.26], [3.0, 0.0, 0.9, 0.32], [4.0, 0.0, 0.9, 0.21],
			[5.0, 0.0, 1.3, 0.37], [6.5, 0.0, 1.2, 0.26], [8.0, 7.0, 0.9, 0.18], [9.0, 0.0, 0.9, 0.21]],
		"kick": [0.0, 1.5, 3.0, 4.0], "kick_hz": 84.0, "toms": [[2.5, 150.0], [4.5, 118.0]], "shaker": 0.04,
		"drive": [1.0, 0.4, 0.4, 1.0, 0.4, 0.4, 0.9, 0.4, 0.9, 0.5], "drive_octave": [2, 5],
		"pad_gain": 0.1, "heavy_hz": 64.0, "heavy_beats": [0.0, 3.0],
		"echo": {"motif": [1.5, 0.35, 0.3]},
	},
	&"wager": {
		"bpm": 100.0, "beats_per_bar": 4, "bars_per_chord": 2, "seed": 20270105, "swing": 0.1667,
		"chords": [   # the roots climb a step at a time, D E F G G# A: the stake going up
			[38, 53, 57, 59, 64],   # Dm6/9
			[40, 55, 58, 62, 64],   # Em7 flat five
			[41, 52, 57, 60, 64],   # Fmaj7
			[43, 53, 57, 59, 64],   # G13
			[44, 53, 59, 62, 65],   # G# diminished
			[45, 55, 61, 65, 69],   # A7 with a sharp fifth: will it pay?
		],
		"motif": [
			[[0.667, 69, 0.9], [1.667, 71, 0.9], [2.667, 69, 2.5]],
			[[4.667, 70, 0.9], [5.667, 67, 2.0]],
			[[0.667, 72, 0.9], [1.667, 76, 0.9], [2.667, 72, 2.5]],
			[[4.667, 77, 0.9], [5.667, 71, 2.0]],
			[[0.667, 74, 0.9], [1.667, 71, 0.9], [2.667, 68, 2.5]],
			[[2.0, 73, 0.9], [3.0, 69, 0.9], [4.667, 65, 2.5]],
		],
		"lead": [
			[[0.0, 74, 2.667], [2.667, 77, 1.333], [4.0, 76, 3.5]],
			[[0.0, 74, 2.667], [2.667, 70, 1.333], [4.0, 67, 3.5]],
			[[0.0, 76, 2.667], [2.667, 79, 1.333], [4.0, 81, 3.5]],
			[[0.0, 79, 2.667], [2.667, 77, 1.333], [4.0, 71, 3.5]],
			[[0.0, 80, 2.667], [2.667, 77, 1.333], [4.0, 83, 3.5]],
			[[0.0, 85, 3.0], [3.0, 81, 1.0], [4.0, 77, 2.0], [6.0, 73, 1.8]],
		],
		"bell": "round", "motif_voice": "vibe", "arp_voice": "pizz", "lead_voice": "muted_horn", "arp_shift": 12, "arp_hollow": true,
		"arp": [1, 0, 0, 3, 0, 2, 4, 0, 0, 3, 0, 0, 2, 0, 4, 0], "arp_gain": [1.0, 0.0, 0.0, 0.8, 0.0, 0.7, 0.8, 0.0, 0.0, 0.8, 0.0, 0.0, 0.8, 0.0, 0.6, 0.0],
		"walk": [
			[[0.0, 38, 1.3, 0.42], [2.0, 45, 0.7, 0.30], [3.0, 47, 0.7, 0.30], [4.0, 50, 1.3, 0.33], [6.0, 41, 0.7, 0.33], [7.0, 39, 0.7, 0.30]],
			[[0.0, 40, 1.3, 0.42], [2.0, 46, 0.7, 0.30], [3.0, 43, 0.7, 0.30], [4.0, 52, 1.3, 0.33], [6.0, 43, 0.7, 0.33], [7.0, 42, 0.7, 0.30]],
			[[0.0, 41, 1.3, 0.42], [2.0, 48, 0.7, 0.30], [3.0, 45, 0.7, 0.30], [4.0, 53, 1.3, 0.33], [6.0, 45, 0.7, 0.33], [7.0, 42, 0.7, 0.30]],
			[[0.0, 43, 1.3, 0.42], [2.0, 50, 0.7, 0.30], [3.0, 47, 0.7, 0.30], [4.0, 55, 1.3, 0.33], [6.0, 47, 0.7, 0.33], [7.0, 45, 0.7, 0.30]],
			[[0.0, 44, 1.3, 0.42], [2.0, 50, 0.7, 0.30], [3.0, 47, 0.7, 0.30], [4.0, 53, 1.3, 0.33], [6.0, 47, 0.7, 0.33], [7.0, 46, 0.7, 0.30]],
			[[0.0, 45, 1.3, 0.42], [2.0, 49, 0.7, 0.30], [3.0, 52, 0.7, 0.30], [4.0, 57, 1.3, 0.33], [6.0, 45, 0.7, 0.33], [7.0, 37, 0.7, 0.30]],
		],
		"kick": [0.0, 2.667], "kick_hz": 78.0, "toms": [[1.0, 160.0], [3.0, 130.0], [3.667, 110.0]], "shaker": 0.05,
		"drive": [1.0, 0.0, 0.0, 0.6, 0.9, 0.0, 0.0, 0.7], "drive_octave": [3, 7],
		"pad_gain": 0.1, "heavy_hz": 60.0,
		"echo": {"motif": [0.667, 0.35, 0.25]},
	},
}
const BASS := [[0.0, 0.0, 3.6, 0.30], [4.0, 0.0, 3.6, 0.26], [2.0, 7.0, 1.8, 0.09]]

## The sustained voices `_tone` plays: `full` and `soft` are how strong each harmonic is while the note speaks and once it has
## settled (`settle` seconds), then the attack and release in seconds and the vibrato's depth and speed.
const TONES := {
	"bowed": {"full": [1.0, 0.7, 0.5, 0.35, 0.2, 0.12], "soft": [1.0, 0.5, 0.3, 0.15, 0.08], "settle": 1.2, "attack": 0.25, "release": 0.8, "vibrato": [0.004, 4.4]},
	"fiddle": {"full": [1.0, 0.6, 0.45, 0.3, 0.2], "soft": [1.0, 0.4, 0.2, 0.08], "settle": 0.5, "attack": 0.07, "release": 0.25, "vibrato": [0.006, 5.6]},
	"muted_horn": {"full": [0.8, 0.8, 0.7, 0.4, 0.2], "soft": [1.0, 0.55, 0.25, 0.06], "settle": 0.35, "attack": 0.05, "release": 0.2, "vibrato": [0.007, 5.0]},
	"swell": {"full": [1.0, 0.45, 0.3, 0.12], "soft": [1.0, 0.2], "settle": 0.8, "attack": 0.3, "release": 0.6, "vibrato": [0.002, 4.0]},
}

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
				"signal":
					_signal(out["motif"], at, midi_hz(float(nt[1])), float(nt[2]) * beat * 0.7, 0.18)
				"glass":
					_glass(out["motif"], at, int(float(nt[2]) * beat * RATE), midi_hz(float(nt[1])), 0.115)
				"choir":
					_choir(out["motif"], at, int(float(nt[2]) * beat * RATE), midi_hz(float(nt[1])), 0.30)
				"lamp":
					_lamp(out["motif"], at, midi_hz(float(nt[1])), float(nt[2]) * beat * 0.6, 0.2)
				"swell":
					_tone(out["motif"], at, int(float(nt[2]) * beat * RATE), midi_hz(float(nt[1])), 0.2, TONES["swell"])
				"vibe":
					_vibe(out["motif"], at, midi_hz(float(nt[1])), 0.35 + float(nt[2]) * beat * 0.5, 0.22)
				"sag":
					_sag(out["motif"], at, midi_hz(float(nt[1])), float(nt[2]) * beat * 0.9, 0.15)
				_:
					_bell(out["motif"], at, midi_hz(float(nt[1])), float(nt[2]) * beat * (1.4 if dark else 1.1), 0.15 if not dark else 0.17, dark)
	var swing: float = float(d.get("swing", 0.0))   # off-beat eighths come this much of a beat late
	# arp: the calm rhythm, eighth notes on the chord's tones
	var pat: Array = d["arp"]
	var accent: Array = d["arp_gain"]
	for c in chords.size():
		for step in int(chord_beats * 2.0):
			var idx: int = int(pat[step % pat.size()])
			if idx == 0:
				continue
			var note: float = float(chords[c][idx]) + float(d["arp_shift"])
			var at2: int = int((float(c) * chord_beats + float(step) * 0.5 + (swing if step % 2 == 1 else 0.0)) * beat * RATE)
			match String(d.get("arp_voice", "pluck")):
				"wood":
					_wood(out["arp"], at2, midi_hz(note), 0.27 * float(accent[step % accent.size()]))
				"blip":
					_blip(out["arp"], at2, midi_hz(note), 0.26 * float(accent[step % accent.size()]))
				"stone":
					_stone(out["arp"], at2, midi_hz(note), 0.24 * float(accent[step % accent.size()]))
				"mute":
					_mute(out["arp"], at2, midi_hz(note), 0.2 * float(accent[step % accent.size()]))
				"pizz":
					_pizz(out["arp"], at2, midi_hz(note), 0.28 * float(accent[step % accent.size()]))
				"tick":
					_tick(out["arp"], at2, midi_hz(note), 0.22 * float(accent[step % accent.size()]), rng)
				_:
					_pluck(out["arp"], at2, midi_hz(note), beat * (1.1 if bool(d["arp_hollow"]) else 0.7), 0.13 * float(accent[step % accent.size()]), bool(d["arp_hollow"]))
	# bass: a soft root on beat 1, the fifth on beat 3, unless the area has its own
	for c in chords.size():
		var root: float = float(chords[c][0])
		var cb: float = float(c) * chord_beats
		if d.has("walk"):
			for wk in d["walk"][c]:
				_bass(out["bass"], int((cb + float(wk[0])) * beat * RATE), midi_hz(float(wk[1])), beat * float(wk[2]), float(wk[3]), 0.012)
			continue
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
				_hiss(out["drums"], int((bb + float(s) * 0.5 + (swing if s % 2 == 1 else 0.0)) * beat * RATE), 0.07, g, rng)
	# drive (combat): eighth-note root pulses, an octave up on the accented steps
	var drv: Array = d["drive"]
	for c in chords.size():
		var root2: float = float(chords[c][0])
		for step in int(chord_beats * 2.0):
			var gain: float = float(drv[step % drv.size()])
			if gain <= 0.0:
				continue
			var up: float = 12.0 if (step % drv.size()) in (d["drive_octave"] as Array) else 0.0
			_bass(out["drive"], int((float(c) * chord_beats + float(step) * 0.5 + (swing if step % 2 == 1 else 0.0)) * beat * RATE), midi_hz(root2 + up), beat * 0.45, 0.16 * gain, 0.01)
	# lead (boss): a slow melody on a bright voice with a little vibrato
	for c in (d["lead"] as Array).size():
		for nt in d["lead"][c]:
			var at3: int = int((float(c) * chord_beats + float(nt[0])) * beat * RATE)
			if d.has("lead_voice"):
				_tone(out["lead"], at3, int(float(nt[2]) * beat * RATE), midi_hz(float(nt[1])), 0.24, TONES[d["lead_voice"]])
			else:
				_lead(out["lead"], at3, int(float(nt[2]) * beat * RATE), midi_hz(float(nt[1])), 0.17)
	# heavy (boss): big toms on beats 1 and 3, a roll at the end of every fourth bar, a crash on each chord, a riser into the loop
	for b in bars:
		var bb2: float = float(b) * bar_beats
		for hb in d.get("heavy_beats", [0.0, 2.0]):
			_tom(out["heavy"], int((bb2 + float(hb)) * beat * RATE), float(d["heavy_hz"]), 0.55, 0.5, rng)
		if b % 4 == 3:
			for r in int(d.get("roll", 4)):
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


## A station chime from a speaker nobody turned off: a soft two-operator tone whose edge dies first, a little unsteady.
static func _signal(buf: PackedFloat32Array, at: int, f: float, decay: float, gain: float) -> void:
	var n := buf.size()
	var w: float = TAU * f / RATE
	for i in int(decay * 5.0 * RATE):
		var tt: float = float(i) / RATE
		var env: float = exp(-tt / decay) * minf(1.0, tt / 0.006)
		if env < 0.0005 and tt > 0.05:
			break
		var drift: float = 0.35 * sin(TAU * 0.9 * tt)
		buf[(at + i) % n] += sin(w * i + drift + 1.5 * exp(-tt / (decay * 0.35)) * sin(2.0 * w * i)) * env * gain


## Bowed glass: a pure tone that swells in and thins out, its octave shimmering over it.
static func _glass(buf: PackedFloat32Array, at: int, length: int, f: float, gain: float) -> void:
	var n := buf.size()
	var w: float = TAU * f / RATE
	var att: float = minf(0.35 * RATE, length * 0.4)
	var rel: float = 1.1 * RATE
	for i in length + int(rel):
		var tt: float = float(i) / RATE
		var env: float = sin(PI * 0.5 * minf(1.0, i / att))
		if i > length:
			var r: float = 1.0 - float(i - length) / rel
			env *= r * r
		buf[(at + i) % n] += (sin(w * i) + 0.4 * sin(w * 1.003 * i) + 0.22 * sin(2.0 * w * i) * (0.6 + 0.4 * sin(TAU * 3.1 * tt)) + 0.05 * sin(3.0 * w * i)) * env * gain


## Far voices on an "ah": three singers a hair apart, their harmonics weighed by the vowel.
static func _choir(buf: PackedFloat32Array, at: int, length: int, f: float, gain: float) -> void:
	var n := buf.size()
	var amps: Array[float] = []
	var total := 0.0
	for h in range(1, 9):
		var hz: float = f * h
		var a: float = (exp(-pow((hz - 650.0) / 300.0, 2.0)) + 0.6 * exp(-pow((hz - 1080.0) / 260.0, 2.0)) + 0.1 * exp(-pow((hz - 2600.0) / 500.0, 2.0)) + 0.12) / sqrt(h)
		amps.append(a)
		total += a
	var att: float = minf(0.4 * RATE, length * 0.4)
	var rel: float = 0.8 * RATE
	for s in 3:
		var ph: float = 2.1 * s
		var det: float = [0.997, 1.0, 1.0035][s]
		var rate: float = [4.7, 5.2, 5.6][s]
		for i in length + int(rel):
			var tt: float = float(i) / RATE
			ph += TAU * f * det * (1.0 + 0.004 * sin(TAU * rate * tt + s) * minf(1.0, tt / 0.8)) / RATE
			var env: float = sin(PI * 0.5 * minf(1.0, i / att))
			if i > length:
				var r: float = 1.0 - float(i - length) / rel
				env *= r * r
			var v := 0.0
			for h in 6:
				v += sin(ph * (h + 1)) * amps[h]
			buf[(at + i) % n] += v / total * env * gain * 0.6


## A soft square blip: old lab machinery counting.
static func _blip(buf: PackedFloat32Array, at: int, f: float, gain: float) -> void:
	var n := buf.size()
	var w: float = TAU * f / RATE
	for i in int(0.5 * RATE):
		var tt: float = float(i) / RATE
		var env: float = exp(-tt / 0.085) * minf(1.0, tt / 0.003)
		var bright: float = exp(-tt / 0.04)
		buf[(at + i) % n] += (sin(w * i) + 0.33 * sin(3.0 * w * i) * bright + 0.16 * sin(5.0 * w * i) * bright * bright) * env * gain


## A clockwork note: a small tuned tine with the escapement's click at its front.
static func _tick(buf: PackedFloat32Array, at: int, f: float, gain: float, rng: RandomNumberGenerator) -> void:
	var n := buf.size()
	var w: float = TAU * f / RATE
	var prev := 0.0
	for i in int(0.75 * RATE):
		var tt: float = float(i) / RATE
		var x: float = rng.randf_range(-1.0, 1.0) if tt < 0.02 else 0.0
		buf[(at + i) % n] += ((sin(w * i) * exp(-tt / 0.13) + 0.22 * sin(6.27 * w * i) * exp(-tt / 0.03)) * minf(1.0, tt / 0.002)
			+ (x - prev) * 0.14 * exp(-tt / 0.004)) * gain
		prev = x


## A small lamp: a warm, near, glassy note whose light flickers as it fades.
static func _lamp(buf: PackedFloat32Array, at: int, f: float, decay: float, gain: float) -> void:
	var n := buf.size()
	var w: float = TAU * f / RATE
	for i in int(decay * 6.0 * RATE):
		var tt: float = float(i) / RATE
		var env: float = exp(-tt / decay) * minf(1.0, tt / 0.02)
		if env < 0.0005 and tt > 0.05:
			break
		var flicker: float = 1.0 + 0.1 * sin(TAU * 2.3 * tt) + 0.07 * sin(TAU * 3.7 * tt + 1.0)
		buf[(at + i) % n] += (sin(w * i) + 0.28 * sin(3.0 * w * i) * exp(-tt / 0.25) + 0.3 * sin(1.004 * w * i)) * env * flicker * gain


## Slabs of cave stone struck softly: a round note, two stony partials that die at once.
static func _stone(buf: PackedFloat32Array, at: int, f: float, gain: float) -> void:
	var n := buf.size()
	var w: float = TAU * f / RATE
	for i in int(2.6 * RATE):
		var tt: float = float(i) / RATE
		var env: float = exp(-tt / 0.4) * minf(1.0, tt / 0.006)
		buf[(at + i) % n] += (sin(w * i) + 0.35 * sin(2.71 * w * i) * exp(-tt / 0.09) + 0.14 * sin(5.15 * w * i) * exp(-tt / 0.03)) * env * gain


## A palm-muted string: full at the pick, dull at once, gone before the next.
static func _mute(buf: PackedFloat32Array, at: int, f: float, gain: float) -> void:
	var n := buf.size()
	var w: float = TAU * f / RATE
	for i in int(0.8 * RATE):
		var tt: float = float(i) / RATE
		var b: float = exp(-tt / 0.05)
		var x: float = w * i
		buf[(at + i) % n] += (sin(x) + 0.55 * b * sin(2.0 * x) + 0.45 * b * sin(3.0 * x) + 0.3 * b * b * sin(4.0 * x) + 0.2 * b * b * sin(5.0 * x)) * exp(-tt / 0.11) * minf(1.0, tt / 0.003) * gain


## A string plucked with the finger: a rounder front than `_mute`, the pitch a hair sharp as it leaves the finger, a short wooden body.
static func _pizz(buf: PackedFloat32Array, at: int, f: float, gain: float) -> void:
	var n := buf.size()
	var ph := 0.0
	for i in int(1.0 * RATE):
		var tt: float = float(i) / RATE
		ph += TAU * f * (1.0 + 0.012 * exp(-tt / 0.02)) / RATE
		var b: float = exp(-tt / 0.07)
		buf[(at + i) % n] += (sin(ph) + 0.6 * b * sin(2.0 * ph) + 0.25 * b * sin(3.0 * ph) + 0.3 * sin(TAU * 190.0 * tt) * exp(-tt / 0.025)) * exp(-tt / 0.14) * minf(1.0, tt / 0.004) * gain


## A vibraphone: a soft mallet, a pure note and its double octave, the fans turning slowly.
static func _vibe(buf: PackedFloat32Array, at: int, f: float, decay: float, gain: float) -> void:
	var n := buf.size()
	var w: float = TAU * f / RATE
	for i in int(decay * 6.0 * RATE):
		var tt: float = float(i) / RATE
		var env: float = exp(-tt / decay) * minf(1.0, tt / 0.008)
		if env < 0.0005 and tt > 0.05:
			break
		buf[(at + i) % n] += (sin(w * i) + 0.2 * sin(4.0 * w * i) * exp(-tt / 0.3)) * env * (1.0 - 0.22 * (0.5 - 0.5 * cos(TAU * 4.8 * tt))) * gain


## A sustained voice from TONES: its harmonics move from `full` to `soft` as the note settles.
static func _tone(buf: PackedFloat32Array, at: int, length: int, f: float, gain: float, t: Dictionary) -> void:
	var n := buf.size()
	var full := _harmonics(t["full"], f)
	var soft := _harmonics(t["soft"], f)
	var settle: float = float(t["settle"])
	var att: float = minf(float(t["attack"]) * RATE, length * 0.5)
	var rel: float = float(t["release"]) * RATE
	var depth: float = float(t["vibrato"][0])
	var speed: float = float(t["vibrato"][1])
	var ph := 0.0
	for i in length + int(rel):
		var tt: float = float(i) / RATE
		ph += f * (1.0 + depth * sin(TAU * speed * tt) * clampf((tt - 0.2) / 0.5, 0.0, 1.0)) * TABLE / RATE
		var env: float = sin(PI * 0.5 * minf(1.0, i / att))
		if i > length:
			var r: float = 1.0 - float(i - length) / rel
			env *= r * r
		var k: int = int(ph) % TABLE
		buf[(at + i) % n] += lerpf(soft[k], full[k], exp(-tt / settle)) * env * gain


## One cycle with these harmonics, its loudness evened out; what would pass the top of the sample rate is left off.
static func _harmonics(amps: Array, f: float) -> PackedFloat32Array:
	var out := _zeros(TABLE)
	var power := 0.0
	for h in amps.size():
		if f * (h + 1) > RATE * 0.45:
			break
		var a: float = float(amps[h])
		power += a * a
		for i in TABLE:
			out[i] += sin(TAU * i * (h + 1) / TABLE) * a
	for i in TABLE:
		out[i] /= sqrt(power)
	return out
