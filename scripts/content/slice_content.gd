class_name SliceContent
## Content for the vertical slice, defined in code for now. Numbers come from the GDD.
## (These will move to .tres files in data/ once the editor workflow is set up.)


static func cindrel() -> CreatureFormDef:
	var f := CreatureFormDef.new()
	f.id = &"cindrel"
	f.display_name = "Cindrel"
	f.stage = Enums.Stage.BASE
	f.element = Enums.Element.FIRE
	f.specialty = Enums.WeaponType.SLASH
	f.base_stats = StatBlock.make(150, 60, 70, 95, 55, 55, 75)
	f.base_stats.resistances = [0.0, 150.0, -50.0, 0.0, 0.0, 50.0]
	f.growth = StatBlock.make(14, 4, 3, 3, 2, 2, 2)
	f.spells = [&"ember_bolt", &"minor_mend"]
	f.color = Color(0.95, 0.45, 0.2)
	return f


## The 9 slice families. Grade is set per item.
static func weapon(family: String, grade: Enums.Grade = Enums.Grade.ALPHA) -> WeaponDef:
	var w := WeaponDef.new()
	w.family = family
	w.grade = grade
	match family:
		"Longblade":
			w.mythic_name = "Oathblade"
		"Twinblades":
			w.mythic_name = "Sister Fangs"
			w.atk_mod = 0.6
			w.reach = 1.9
			w.combo = [1.0, 1.0, 1.0, 1.0, 1.1, 1.4]
			w.swing_time = 0.18
			w.hitstop = 0.03
		"Greatblade":
			w.mythic_name = "Mountainsplitter"
			w.atk_mod = 1.6
			w.reach = 2.9
			w.arc_degrees = 200.0
			w.combo = [1.0, 1.15, 1.8]
			w.swing_time = 0.55
			w.hitstop = 0.08
		"Double-Head Axe":
			w.type = Enums.WeaponType.BLUNT
			w.mythic_name = "Twinmaw Cleaver"
			w.atk_mod = 1.3
			w.arc_degrees = 360.0
			w.combo = [1.0, 1.0, 1.5]
			w.swing_time = 0.45
			w.hitstop = 0.07
		"Honed Axe":
			w.type = Enums.WeaponType.BLUNT
			w.mythic_name = "Bloodmoon Edge"
			w.atk_mod = 1.2
			w.combo = [1.0, 1.1, 1.6]
			w.swing_time = 0.42
			w.hitstop = 0.07
		"Thin Axe":
			w.type = Enums.WeaponType.BLUNT
			w.mythic_name = "Reedreaper"
			w.atk_mod = 1.0
			w.reach = 2.8
			w.combo = [1.0, 1.0, 1.0, 1.4]
			w.swing_time = 0.34
			w.hitstop = 0.05
		"Handcannon", "Rifle", "Scattergun":
			w.type = Enums.WeaponType.SHOT
			w.mythic_name = {"Handcannon": "Thunderfist", "Rifle": "Farsight", "Scattergun": "Hailstorm"}[family]
			w.reach = 12.0
			w.arc_degrees = 20.0
			w.combo = [1.0]
			w.swing_time = 0.35
	return w


const ENEMIES := {
	"Gristlehop":   {"stats": [60, 0, 22, 40, 30, 10, 60], "growth": [9, 0, 2.2, 2.0, 1.5, 0.5, 1.0],
		"color": Color(0.55, 0.7, 0.35), "speed": 4.2, "radius": 0.45, "special": "slam"},
	"Rustcarapace": {"stats": [120, 0, 28, 70, 35, 10, 30], "growth": [16, 0, 2.6, 3.2, 1.8, 0.5, 0.6],
		"color": Color(0.6, 0.4, 0.25), "speed": 2.6, "radius": 0.7, "special": "slam"},
}
