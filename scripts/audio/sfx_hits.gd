class_name SfxHits
extends RefCounted
## Contact sounds (step 45): one voice per weapon family (`hit_<family>`), and a second, quieter layer
## for what was struck (`impact_<material>`), plus a sub-thump for charged blows and finishers.
## Same layering rules as SfxSynth (transient, body, tail) and the same helpers; SfxSynth calls
## `recipe` for any name it has no case for.

## weapon family → sound name.
const FAMILY := {
	"Longblade": "hit_longblade", "Twinblades": "hit_twinblades", "Greatblade": "hit_greatblade",
	"Spear": "hit_spear", "Rapier": "hit_rapier", "Lance": "hit_lance",
	"Warhammer": "hit_warhammer", "Mace": "hit_mace", "Flail": "hit_flail",
	"Gauntlets": "hit_gauntlets", "Talons": "hit_talons", "Breakers": "hit_breakers",
	"Handcannon": "hit_handcannon", "Rifle": "hit_rifle", "Scattergun": "hit_scattergun",
	"Launcher": "hit_launcher", "Lobber": "hit_lobber", "Burner": "hit_burner",
	"Staff": "hit_staff", "Wand": "hit_wand",
}

const LENGTHS := {
	"hit_longblade": 0.32, "hit_twinblades": 0.24, "hit_greatblade": 0.5,
	"hit_spear": 0.26, "hit_rapier": 0.24, "hit_lance": 0.4,
	"hit_warhammer": 0.55, "hit_mace": 0.42, "hit_flail": 0.45,
	"hit_gauntlets": 0.28, "hit_talons": 0.26, "hit_breakers": 0.5,
	"hit_handcannon": 0.22, "hit_rifle": 0.26, "hit_scattergun": 0.3,
	"hit_launcher": 0.5, "hit_lobber": 0.45, "hit_burner": 0.5,
	"hit_staff": 0.4, "hit_wand": 0.3,
	"impact_flesh": 0.22, "impact_shell": 0.26, "impact_spirit": 0.34, "impact_earth": 0.3,
	"impact_heavy": 0.4,
}

## What each enemy kind is made of (the layer under the weapon's own sound).
const MATERIAL := {
	"Rustcarapace": "shell", "Sluiceguard": "shell", "Thornwarden": "earth", "SpireLeviathan": "earth", "Spire Leviathan": "earth", "Gloam Matriarch": "earth",
	"Siltmaw": "earth", "Lode Warden": "earth", "Wickgulper": "earth", "Hexlantern": "spirit", "Rootstalker": "earth",
}


## Step 50 (round 2): each melee family swings with its own sound, each gun fires and bursts
## with its own (docs/audio/README.md §1c). Unknown families fall back to the shared ones.
static func swing_sound(family: String, heavy: bool) -> String:
	var n := "swing_" + family.to_lower()
	return n if SfxSynth.SOUNDS.has(n) else ("whoosh_heavy" if heavy else "whoosh")


static func fire_sound(family: String) -> String:
	var n := "fire_" + family.to_lower()
	return n if SfxSynth.SOUNDS.has(n) else ""


static func blast_sound(family: String) -> String:
	var n := "blast_" + family.to_lower()
	return n if SfxSynth.SOUNDS.has(n) else "blast"


## A gun's round arriving. It sits under the report and the blast, so it plays quieter than a blade
## or fist landing, which is the lead itself (step 412).
const SHOT_HIT_DB := {"hit_handcannon": -4.0, "hit_rifle": -4.0, "hit_scattergun": -4.0,
	"hit_launcher": -6.0, "hit_lobber": -6.0, "hit_burner": -5.0}


static func is_shot_hit(p_name: String) -> bool:
	return SHOT_HIT_DB.has(p_name)


static func hit_db(p_name: String) -> float:
	return SHOT_HIT_DB.get(p_name, -2.0)


## A spell landing sounds like its element; one without an element is the plain bolt (step 412).
static func spell_sound(element: Enums.Element) -> String:
	match element:
		Enums.Element.FIRE: return "hit_spell_fire"
		Enums.Element.WATER: return "hit_spell_water"
		Enums.Element.THUNDER: return "hit_spell_thunder"
		Enums.Element.DARK: return "hit_spell_dark"
		Enums.Element.GROUND: return "hit_spell_ground"
	return "hit_shot"


static func is_spell_hit(p_name: String) -> bool:
	return p_name == "hit_shot" or p_name.begins_with("hit_spell_")


## The material layer's volume: up front for melee (what you hit should tell), under a round or a spell.
static func material_db(p_name: String) -> float:
	return -7.0 if is_shot_hit(p_name) or is_spell_hit(p_name) else -5.0


## How a combo builds (fighting games: a combo should climb, not repeat). Round 3: a musical
## ladder, a semitone a step, and the finisher a whole tone below where it started.
static func combo_pitch(step: int, finisher: bool) -> float:
	return pow(2.0, (-2.0 if finisher else float(step)) / 12.0)


## The sound a weapon family's hit makes (the old per-type names are the fallback).
static func family_sound(family: String, fallback: String) -> String:
	return FAMILY.get(family, fallback)


## The material layer for an enemy kind.
static func material_sound(kind: String) -> String:
	return "impact_" + MATERIAL.get(kind, "flesh")


static func _j(rng: RandomNumberGenerator, x: float, a: float = 0.08) -> float:
	return x * (1.0 + rng.randf_range(-a, a))


## Fills `buf` for `name`; false if this isn't one of ours.
static func recipe(name: String, buf: PackedFloat32Array, rng: RandomNumberGenerator) -> bool:
	var S := SfxSynth
	match name:
		# --- Slashing: bright edges ---
		"hit_longblade":
			# A clean cut: a sharp snap, a bright hiss of steel through flesh, a short bell of the blade.
			S._transient(buf, rng, _j(rng, 0.003), 3800.0, 0.9)
			S._noise_band(buf, rng, 0.0, _j(rng, 0.08), 1400.0, 5200.0, 0.6)
			S._modal(buf, _j(rng, 2300.0, 0.05), [1.0, 2.7], [0.07, 0.04], [0.14, 0.07])
			S._thump(buf, _j(rng, 170.0), 80.0, _j(rng, 0.07), 0.5)
			S._noise_band(buf, rng, 0.0, _j(rng, 0.14), 0.0, 450.0, 0.2)
		"hit_twinblades":
			# Two quick light slices a breath apart.
			S._transient(buf, rng, 0.003, 4200.0, 0.8)
			S._noise_band(buf, rng, 0.0, _j(rng, 0.045), 2000.0, 6000.0, 0.5)
			S._thump(buf, _j(rng, 220.0), 110.0, 0.04, 0.35)
			var d := _j(rng, 0.055)
			S._noise_band(buf, rng, d, _j(rng, 0.05), 2400.0, 6500.0, 0.42)
			S._thump_at(buf, d, _j(rng, 260.0), 120.0, 0.04, 0.3)
			S._modal(buf, _j(rng, 3100.0, 0.05), [1.0, 2.4], [0.05, 0.03], [0.09, 0.05])
		"hit_greatblade":
			# A heavy cleave: a thick crack, a low chop, a wide rush of metal and a long low tail.
			S._transient(buf, rng, _j(rng, 0.005), 2400.0, 0.95)
			S._noise_band(buf, rng, 0.0, _j(rng, 0.14), 500.0, 3000.0, 0.65)
			S._thump(buf, _j(rng, 105.0), 45.0, _j(rng, 0.17), 1.0)
			S._modal(buf, _j(rng, 760.0, 0.05), [1.0, 2.31, 3.9], [0.22, 0.14, 0.08], [0.14, 0.08, 0.05])
			S._noise_band(buf, rng, 0.02, _j(rng, 0.26), 0.0, 320.0, 0.35)
		# --- Piercing: thin, fast, little weight ---
		"hit_spear":
			S._transient(buf, rng, _j(rng, 0.003), 4200.0, 1.0)
			S._thump(buf, _j(rng, 230.0), 100.0, _j(rng, 0.06), 0.7)
			S._noise_band(buf, rng, 0.0, _j(rng, 0.05), 1200.0, 3600.0, 0.4)
			S._noise_band(buf, rng, 0.0, _j(rng, 0.11), 0.0, 380.0, 0.22)
		"hit_rapier":
			# A needle: a tick and a tiny high ring.
			S._transient(buf, rng, _j(rng, 0.002), 5200.0, 1.0)
			S._noise_band(buf, rng, 0.0, _j(rng, 0.03), 3000.0, 7500.0, 0.4)
			S._modal(buf, _j(rng, 3400.0, 0.05), [1.0, 2.9, 5.1], [0.12, 0.07, 0.04], [0.18, 0.09, 0.05])
			S._thump(buf, _j(rng, 280.0), 150.0, 0.03, 0.25)
		"hit_lance":
			# A mounted charge landing: a splintering crack and a deep drive.
			S._transient(buf, rng, _j(rng, 0.005), 2000.0, 1.0)
			S._thump(buf, _j(rng, 115.0), 48.0, _j(rng, 0.15), 1.0)
			S._noise_band(buf, rng, 0.0, _j(rng, 0.09), 600.0, 2600.0, 0.5)
			S._modal(buf, _j(rng, 520.0, 0.06), [1.0, 1.9, 3.1], [0.16, 0.1, 0.06], [0.16, 0.1, 0.06])
			S._noise_band(buf, rng, 0.0, _j(rng, 0.22), 0.0, 280.0, 0.3)
		# --- Blunt: weight and body ---
		"hit_warhammer":
			# A giant's blow: a dull crack, a very deep thump, an iron ring and rumbling grit.
			S._transient(buf, rng, _j(rng, 0.006), 1300.0, 0.9)
			S._thump(buf, _j(rng, 88.0), 28.0, _j(rng, 0.24), 1.0)
			S._modal(buf, _j(rng, 410.0, 0.05), [1.0, 2.4, 4.1], [0.3, 0.18, 0.09], [0.18, 0.1, 0.05])
			S._noise_band(buf, rng, 0.0, _j(rng, 0.16), 0.0, 700.0, 0.6)
			S._grains(buf, rng, 0.03, _j(rng, 0.3), 16, 1500.0, 0.2)
		"hit_mace":
			# A flanged head: a solid clunk with a short metallic bong.
			S._transient(buf, rng, _j(rng, 0.004), 2200.0, 0.85)
			S._thump(buf, _j(rng, 135.0), 55.0, _j(rng, 0.12), 0.95)
			S._modal(buf, _j(rng, 950.0, 0.05), [1.0, 2.2, 3.6], [0.16, 0.1, 0.06], [0.2, 0.12, 0.07])
			S._noise_band(buf, rng, 0.0, _j(rng, 0.09), 0.0, 1000.0, 0.45)
		"hit_flail":
			# A spiked ball on a chain: a heavy thud, then the chain jingles and settles.
			S._transient(buf, rng, _j(rng, 0.004), 2600.0, 0.8)
			S._thump(buf, _j(rng, 125.0), 50.0, _j(rng, 0.13), 0.9)
			S._noise_band(buf, rng, 0.0, _j(rng, 0.08), 0.0, 1100.0, 0.5)
			S._grains(buf, rng, _j(rng, 0.05), _j(rng, 0.28), 14, 3600.0, 0.3)
			S._modal(buf, _j(rng, 2700.0, 0.06), [1.0, 1.7], [0.12, 0.08], [0.1, 0.07])
		# --- Fists and claws ---
		"hit_gauntlets":
			# A knuckle blow: a flat smack, a chesty thump, a ring of the plated glove.
			S._transient(buf, rng, _j(rng, 0.003), 2400.0, 0.95)
			S._thump(buf, _j(rng, 150.0), 68.0, _j(rng, 0.075), 0.9)
			S._noise_band(buf, rng, 0.0, _j(rng, 0.045), 500.0, 2000.0, 0.45)
			S._modal(buf, _j(rng, 1250.0, 0.05), [1.0, 2.5], [0.06, 0.04], [0.1, 0.06])
		"hit_talons":
			# Two raking tears with a wet low rip under them.
			S._transient(buf, rng, 0.002, 4600.0, 0.7)
			S._sweep_noise(buf, rng, 2000.0, 6500.0, 0.35)
			S._noise_band(buf, rng, 0.0, _j(rng, 0.09), 1800.0, 6000.0, 0.45)
			S._noise_band(buf, rng, 0.05, _j(rng, 0.08), 2200.0, 6800.0, 0.38)
			S._thump(buf, _j(rng, 190.0), 90.0, 0.06, 0.4)
		"hit_breakers":
			# Siege fists: a huge crack, a floor-shaking drop, falling rubble.
			S._transient(buf, rng, _j(rng, 0.007), 1100.0, 1.0)
			S._thump(buf, _j(rng, 80.0), 26.0, _j(rng, 0.25), 1.0)
			S._noise_band(buf, rng, 0.0, _j(rng, 0.2), 0.0, 900.0, 0.7)
			S._grains(buf, rng, 0.05, _j(rng, 0.35), 24, 1700.0, 0.3)
			S._noise_band(buf, rng, 0.02, _j(rng, 0.3), 0.0, 240.0, 0.4)
		# --- Shot and blast: a crack, then what it carried ---
		"hit_handcannon":
			S._transient(buf, rng, _j(rng, 0.003), 3000.0, 0.9)
			S._thump(buf, _j(rng, 300.0), 110.0, _j(rng, 0.06), 0.8)
			S._noise_band(buf, rng, 0.0, _j(rng, 0.06), 700.0, 2800.0, 0.45)
		"hit_rifle":
			# A sharp, high crack and a ricochet whine.
			S._transient(buf, rng, _j(rng, 0.002), 4600.0, 1.0)
			S._thump(buf, _j(rng, 360.0), 140.0, 0.05, 0.55)
			S._noise_band(buf, rng, 0.0, _j(rng, 0.05), 1500.0, 5000.0, 0.45)
			S._chirp(buf, 0.01, _j(rng, 3600.0), 1800.0, 0.14, 0.1)
		"hit_scattergun":
			# A spray of pellets: several small pops and a heavy middle.
			S._transient(buf, rng, _j(rng, 0.004), 2400.0, 0.8)
			S._thump(buf, _j(rng, 210.0), 80.0, _j(rng, 0.09), 0.85)
			S._grains(buf, rng, 0.0, _j(rng, 0.12), 12, 2400.0, 0.5)
			S._noise_band(buf, rng, 0.0, _j(rng, 0.1), 0.0, 1600.0, 0.4)
		"hit_launcher":
			# A rocket's burst on target.
			S._transient(buf, rng, _j(rng, 0.006), 1400.0, 1.0)
			S._thump(buf, _j(rng, 78.0), 26.0, _j(rng, 0.28), 1.0)
			S._noise_band(buf, rng, 0.0, _j(rng, 0.18), 0.0, 1800.0, 0.7)
			S._noise_band(buf, rng, 0.04, _j(rng, 0.3), 0.0, 300.0, 0.4)
		"hit_lobber":
			# A lobbed shell: a dull thud, then a wet burst.
			S._transient(buf, rng, _j(rng, 0.005), 1600.0, 0.8)
			S._thump(buf, _j(rng, 100.0), 38.0, _j(rng, 0.2), 1.0)
			S._noise_band(buf, rng, 0.02, _j(rng, 0.2), 300.0, 2200.0, 0.55)
			S._grains(buf, rng, 0.04, _j(rng, 0.25), 14, 2000.0, 0.25)
		"hit_burner":
			# A gout of flame: a soft whump and a crackling tail.
			S._thump(buf, _j(rng, 110.0), 45.0, _j(rng, 0.16), 0.8)
			S._noise_band(buf, rng, 0.0, _j(rng, 0.22), 400.0, 3000.0, 0.6)
			S._grains(buf, rng, 0.03, _j(rng, 0.38), 30, 3200.0, 0.3)
			S._noise_band(buf, rng, 0.03, _j(rng, 0.3), 0.0, 260.0, 0.3)
		# --- What was struck ---
		"impact_flesh":
			S._thump(buf, _j(rng, 140.0), 60.0, _j(rng, 0.08), 0.9)
			S._noise_band(buf, rng, 0.0, _j(rng, 0.07), 200.0, 1200.0, 0.5)
			S._noise_band(buf, rng, 0.01, _j(rng, 0.14), 0.0, 380.0, 0.3)
		"impact_shell":
			# Chitin and plate: hard clacks, a hollow knock.
			S._transient(buf, rng, 0.002, 3000.0, 0.7)
			S._modal(buf, _j(rng, 1350.0, 0.08), [1.0, 1.63, 2.9], [0.07, 0.05, 0.03], [0.3, 0.2, 0.1])
			S._thump(buf, _j(rng, 180.0), 90.0, 0.06, 0.5)
		"impact_spirit":
			# Aether: a glassy ring that breathes out.
			S._modal(buf, _j(rng, 1700.0, 0.06), [1.0, 1.5, 2.01, 3.2], [0.2, 0.16, 0.12, 0.08], [0.2, 0.14, 0.1, 0.06])
			S._noise_band(buf, rng, 0.0, _j(rng, 0.2), 3000.0, 8000.0, 0.15)
			S._thump(buf, _j(rng, 120.0), 70.0, 0.1, 0.4)
		"impact_earth":
			# Rock and soil: a dry crunch and a crumble.
			S._thump(buf, _j(rng, 100.0), 40.0, _j(rng, 0.12), 0.9)
			S._grains(buf, rng, 0.0, _j(rng, 0.22), 14, 1400.0, 0.4)
			S._noise_band(buf, rng, 0.0, _j(rng, 0.12), 0.0, 700.0, 0.4)
		"impact_heavy":
			# Charged blows and finishers: a sub drop under everything.
			S._thump(buf, _j(rng, 70.0), 28.0, _j(rng, 0.22), 1.0)
			S._noise_band(buf, rng, 0.0, _j(rng, 0.2), 0.0, 260.0, 0.5)
			S._transient(buf, rng, 0.004, 900.0, 0.4)
		_:
			return false
	return true
