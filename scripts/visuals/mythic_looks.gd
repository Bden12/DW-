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
