class_name MythicLooks
extends RefCounted
## Step 740 (docs/PLAN-boss-mythics.md section 8): every boss Mythic has a model of its own, not its family's: art/weapons/mythic/<id>.glb and
## art/armor/mythic/<id>.glb, built by tools/blender/build_mythics.py and keyed by the piece (GearItem.perk). Grip, reach and moves stay the
## family's. Its colours are here; the `dark` slot keeps the family's grade trim, so the grade still reads. Presentation only.
## A piece without a model wears its family's.

## id -> slot colours (docs/art/README.md section 2: never red, and never Omega's aether blue).
const LOOKS := {
	&"bm_three_wells": {"metal": Color("#2F6A62"), "edge": Color("#CFE6CF"), "grip": Color("#1E2A2A"), "cloth": Color("#2E5A55"), "glow": Color("#4FDBA6")},
	&"bm_safe_tiles": {"metal": Color("#5B5F8C"), "edge": Color("#D9DCF5"), "grip": Color("#26223A"), "cloth": Color("#4B4570"), "glow": Color("#FFC02E")},
	&"bm_high_dry": {"metal": Color("#D8B9A6"), "edge": Color("#FFF1E0"), "grip": Color("#3A2A2A"), "cloth": Color("#7A6058"), "glow": Color("#7FDB6A")},
	&"bm_spout_brood": {"metal": Color("#4C5E3A"), "edge": Color("#D6D59A"), "grip": Color("#2A2A1C"), "cloth": Color("#4C5E3A"), "glow": Color("#FFA51F")},
	&"bm_ninth_wave": {"metal": Color("#6E4F38"), "edge": Color("#79B59E"), "grip": Color("#2A1F18"), "cloth": Color("#D2C8B0"), "glow": Color("#8FE8CB")},
	&"bm_breakwater": {"metal": Color("#3F8E8C"), "edge": Color("#D8F3E4"), "grip": Color("#14302F"), "cloth": Color("#2E5A55"), "glow": Color("#6FE6C2")},
	# The Gloam Matriarch: wet toad skin, frogspawn, bog flowers.
	&"bm_egg_clutch": {"metal": Color("#8FA06A"), "edge": Color("#EEF0CF"), "grip": Color("#241F2C"), "cloth": Color("#4A3D5A"), "glow": Color("#F2C14A")},
	&"bm_lash": {"metal": Color("#4F6B45"), "edge": Color("#C9CF8E"), "grip": Color("#241F2C"), "cloth": Color("#C77FA6"), "glow": Color("#F4D7E6")},
	&"bm_venom_weave": {"metal": Color("#7E8F4A"), "edge": Color("#E3D9A8"), "grip": Color("#2B2A1E"), "cloth": Color("#B98AB8"), "glow": Color("#B5EE4E")},
	&"bm_spreading_gloom": {"metal": Color("#5C4C7A"), "edge": Color("#E6DFF5"), "grip": Color("#211A2C"), "cloth": Color("#8A74AE"), "glow": Color("#C79BFF")},
	&"bm_borrowed_sac": {"metal": Color("#6E8C4E"), "edge": Color("#D9DB9C"), "grip": Color("#211A2C"), "cloth": Color("#4A3D5A"), "glow": Color("#D6F06A")},
	&"bm_lily_pads": {"metal": Color("#3E7A45"), "edge": Color("#A9CC6A"), "grip": Color("#1E2A1E"), "cloth": Color("#E7A9C8"), "glow": Color("#FFF0B0")},
	# Specimen Zero: lab enamel, hazard yellow, brass, bandage.
	&"bm_left_in": {"metal": Color("#C9CDBE"), "edge": Color("#F4F1DF"), "grip": Color("#2A2A26"), "cloth": Color("#8C6F4A"), "glow": Color("#B6F04A")},
	&"bm_prisms": {"metal": Color("#3C4046"), "edge": Color("#E8ECEF"), "grip": Color("#22211F"), "cloth": Color("#6B6E70"), "glow": Color("#F5E9FF")},
	&"bm_sweep": {"metal": Color("#B5852E"), "edge": Color("#F3DDA0"), "grip": Color("#2E2318"), "cloth": Color("#5A4A34"), "glow": Color("#FFF2C0")},
	&"bm_off_leash": {"metal": Color("#6C7263"), "edge": Color("#DDE0CC"), "grip": Color("#7A6A58"), "cloth": Color("#D8CBB0"), "glow": Color("#FFE03A")},
	&"bm_red_heat": {"metal": Color("#D9A62B"), "edge": Color("#F2EBD6"), "grip": Color("#26241F"), "cloth": Color("#5E5B52"), "glow": Color("#FF9A3D")},
	&"bm_locked_on": {"metal": Color("#AEB4A4"), "edge": Color("#F0EEDC"), "grip": Color("#26241F"), "cloth": Color("#3F4038"), "glow": Color("#FFC94A")},
}
## Shell, bone, wood and glass, not steel: less metal than a family's weapon.
const METALLIC := 0.25
const ROUGH := 0.38


## The model file a piece shows, as ModelLibrary and ArmorShapes name them ("mythic/<id>"), or "" for its family's own.
static func art(g: GearItem) -> String:
	if g == null or not BossMythics.is_on(g):
		return ""
	var file := "mythic/%s" % g.perk
	return file if ResourceLoader.exists((ModelLibrary.WEAPON_ART_DIR if g.is_weapon() else ArmorShapes.ART_DIR) + file + ".glb") else ""


## The slots a look recolours, over the family's materials (`dark`, the grade's trim, and `bone` stay).
static func recolour(mats: Dictionary, file: String) -> void:
	var look: Dictionary = LOOKS.get(StringName(file.get_file()), {})
	for slot: String in look:
		var c: Color = look[slot]
		match slot:
			"metal":
				mats[slot] = ModelLibrary._weapon_mat(c, METALLIC, ROUGH, 0.0)
			"edge":
				mats[slot] = ModelLibrary._weapon_mat(c, METALLIC, ROUGH, 0.0)
			"glow":
				mats[slot] = ModelLibrary._weapon_mat(c, 0.0, 0.35, 0.45)
			_:
				mats[slot] = ModelLibrary._weapon_mat(c, 0.0, 0.85, 0.0)
