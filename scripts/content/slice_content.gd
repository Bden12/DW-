class_name SliceContent
## Content for the vertical slice, defined in code for now. Numbers come from the GDD.
## (These will move to .tres files in data/ once the editor workflow is set up.)


## Step 399 (owner): an evolution specialises in the group of weapon families its tree helps most, not in one type.
## Every family is in exactly one of these. Hunter's: quick, precise or bleeding/burning weapons (the hunt tree: crits, Bleed, Burn,
## dodge, Haste). Titan's: heavy and stunning ones (the mountain tree: charged blows, guard, stuns).
const HUNTER_ARMS := ["Longblade", "Twinblades", "Thin Axe", "Honed Axe", "Spear", "Rapier", "Gauntlets", "Talons",
	"Handcannon", "Rifle", "Scattergun", "Burner"]
const TITAN_ARMS := ["Greatblade", "Double-Head Axe", "Lance", "Warhammer", "Mace", "Flail", "Breakers", "Launcher", "Lobber"]
## Step 529: the guns, all six. Flarelock shares them with the two above: a gun player may pick any of the three.
const GUNNER_ARMS := ["Handcannon", "Rifle", "Scattergun", "Launcher", "Lobber", "Burner"]


static func cindrel() -> CreatureFormDef:
	var f := CreatureFormDef.new()
	f.id = &"cindrel"
	f.display_name = "Cindrel"
	f.stage = Enums.Stage.BASE
	f.element = Enums.Element.FIRE
	f.arms.assign(["Longblade", "Twinblades", "Greatblade", "Thin Axe"])
	f.arms_name = "Blades"
	f.base_stats = StatBlock.make(150, 60, 70, 95, 55, 55, 75)
	f.base_stats.resistances = [0.0, 150.0, -50.0, 0.0, 0.0, 50.0]
	f.growth = StatBlock.make(14, 4, 3, 3, 2, 2, 2)
	f.spells = [&"ember_bolt", &"minor_mend"]
	f.color = Color(0.95, 0.45, 0.2)
	f.blurb = "A plucky little fox with an ember for a heart and a flame on its tail."
	f.archetype = "All-rounder"
	f.playstyle = "Even stats and no weak spot. Its tree teaches the plain rules the later forms build on: Burn from embers, crits from claws, and spells that refill MP."
	return f


## Advanced, the hunt: quick and sharp. Specialises in HUNTER_ARMS.
static func pyrefang() -> CreatureFormDef:
	var f := CreatureFormDef.new()
	f.id = &"pyrefang"
	f.display_name = "Pyrefang"
	f.stage = Enums.Stage.ADVANCED
	f.element = Enums.Element.FIRE
	f.arms.assign(HUNTER_ARMS)
	f.arms_name = "Hunter's arms"
	f.base_stats = StatBlock.make(200, 80, 95, 105, 65, 70, 105)
	f.base_stats.resistances = [0.0, 200.0, -50.0, 0.0, 0.0, 50.0]
	f.growth = StatBlock.make(17, 5, 4, 3, 2, 3, 3)
	f.spells = [&"ember_bolt", &"flare_burst"]
	f.color = Color(0.93, 0.91, 0.88)   # white coat like Cindrel's fox; black markings come from the fire accent
	f.body_radius = 0.5
	f.body_height = 1.9
	f.blurb = "A lean fire-wolf with blades of flame along its jaw. Fast and sharp: it masters quick, precise weapons."
	f.archetype = "Skirmisher"
	f.playstyle = "The fastest form, with sharp STR but less HP and DEF than Magmaul. It wins by never standing still: its tree stacks dodge chance, Haste and Bleed, with crits and Burn on top, and suits weapons that hit fast, bleed or crit: light blades, spears, claws and guns."
	return f


## Advanced, the mountain: slow and heavy. Specialises in TITAN_ARMS.
static func magmaul() -> CreatureFormDef:
	var f := CreatureFormDef.new()
	f.id = &"magmaul"
	f.display_name = "Magmaul"
	f.stage = Enums.Stage.ADVANCED
	f.element = Enums.Element.FIRE
	f.arms.assign(TITAN_ARMS)
	f.arms_name = "Titan's arms"
	f.base_stats = StatBlock.make(250, 65, 110, 135, 70, 50, 60)
	f.base_stats.resistances = [0.0, 150.0, -25.0, 0.0, 0.0, 100.0]
	f.growth = StatBlock.make(21, 4, 4, 4, 3, 2, 1)
	f.spells = [&"flare_burst", &"minor_mend"]
	f.color = Color(0.93, 0.91, 0.88)   # white coat like the rest of the fox line; black from the fire accent
	f.body_radius = 0.85   # broad shoulders and arms (tools/hitbox_audit.gd)
	f.body_height = 2.2
	f.blurb = "A hulking magma brute with fists like cooling rock. Slow and tough: it masters heavy weapons that stagger."
	f.archetype = "Bruiser"
	f.playstyle = "The most HP, STR and DEF, and the lowest SPD. It stands its ground: its tree rewards fully charged blows, blocking and parries, and stunning or Numbing what it hits. Best with weapons that hit hard and stagger: greatblades, great axes, hammers, lances and launchers."
	return f


## Advanced, the guns (docs/PLAN-new-forms.md section 3).
static func flarelock() -> CreatureFormDef:
	var f := CreatureFormDef.new()
	f.id = &"flarelock"
	f.display_name = "Flarelock"
	f.stage = Enums.Stage.ADVANCED
	f.element = Enums.Element.FIRE
	f.arms.assign(GUNNER_ARMS)
	f.arms_name = "Gunner's arms"
	f.base_stats = StatBlock.make(185, 85, 110, 100, 65, 90, 80)
	f.base_stats.resistances = [0.0, 200.0, -50.0, 0.0, 0.0, 0.0]
	f.growth = StatBlock.make(16, 5, 4, 3, 2, 4, 2)
	f.spells = [&"ember_bolt", &"flare_burst"]
	f.color = Color(0.93, 0.91, 0.88)
	f.body_radius = 0.55
	f.body_height = 1.85
	f.blurb = "A broad fox with chimneys of cooling slag on its shoulders. Steady and slow: it masters every kind of gun."
	f.archetype = "Marksman"
	f.playstyle = "High STR, the lowest HP of the three and little speed. It fights by where it stands: its tree rewards careful aim from afar, wide fiery blasts, or shots at arm's length. Every fifth shot that lands bursts in fire, whatever gun fired it."
	return f


## Step 539: the casting weapons, Ashveil's own.
const CASTER_ARMS := ["Staff", "Wand"]


## Advanced, the spells (docs/PLAN-new-forms.md section 4).
static func ashveil() -> CreatureFormDef:
	var f := CreatureFormDef.new()
	f.id = &"ashveil"
	f.display_name = "Ashveil"
	f.stage = Enums.Stage.ADVANCED
	f.element = Enums.Element.FIRE
	f.arms.assign(CASTER_ARMS)
	f.arms_name = "Caster's arms"
	f.base_stats = StatBlock.make(175, 120, 65, 90, 95, 115, 80)
	f.base_stats.resistances = [0.0, 150.0, -50.0, 0.0, 75.0, 0.0]
	f.growth = StatBlock.make(15, 8, 2, 3, 3, 4, 2)
	f.spells = [&"ember_bolt", &"inferno_pillar", &"flare_burst"]   # the first two are slotted when you evolve
	f.blurb = "A slight fox whose mane and tail stream back as smoke. It fights with fire spells, and masters the staff and the wand."
	f.archetype = "Caster"
	f.playstyle = "The most MP and WIS, the lowest HP, and slow. It fights in turns: weapon hits win back the MP its spells burn, and every fourth one restores more. Its tree rewards Burning enemies, reactions, or careful use of its MP."
	f.color = Color(0.93, 0.91, 0.88)
	f.body_radius = 0.5
	f.body_height = 1.75
	return f


const FORM_IDS := [&"cindrel", &"pyrefang", &"magmaul", &"flarelock", &"ashveil"]


static func form(id: StringName) -> CreatureFormDef:
	match id:
		&"pyrefang": return pyrefang()
		&"magmaul": return magmaul()
		&"flarelock": return flarelock()
		&"ashveil": return ashveil()
	return cindrel()


## The slice's evolution tree (GDD 02): Cindrel → Pyrefang, Magmaul, Flarelock (step 530) or Ashveil (step 542).
static func evolutions() -> Array:
	var py := EvolutionDef.new()
	py.from_form = &"cindrel"
	py.to_form = &"pyrefang"
	py.requirements = [
		EvolutionRequirement.make(EvolutionRequirement.Kind.LEVEL, 15),
		EvolutionRequirement.make(EvolutionRequirement.Kind.BEST_TECH, 300),
		_mode_req(&"drowned_spire", Enums.Mode.NORMAL),
	]
	var mm := EvolutionDef.new()
	mm.from_form = &"cindrel"
	mm.to_form = &"magmaul"
	var str_req := EvolutionRequirement.make(EvolutionRequirement.Kind.STAT, 120)
	str_req.stat = Enums.Stat.STR
	mm.requirements = [
		EvolutionRequirement.make(EvolutionRequirement.Kind.LEVEL, 15),
		EvolutionRequirement.make(EvolutionRequirement.Kind.BEST_TECH, 300),
		str_req,
		EvolutionRequirement.make(EvolutionRequirement.Kind.DUNGEON_TIME, 1200, &"drowned_spire"),
	]
	return [py, mm, flarelock_evolution(), ashveil_evolution()]


## Step 529: Flarelock's gate. Shot and Blast tech grow at half a blade's pace on Cindrel, so it asks for half (docs/PLAN-new-forms.md,
## "The gate, measured").
static func flarelock_evolution() -> EvolutionDef:
	var fl := EvolutionDef.new()
	fl.from_form = &"cindrel"
	fl.to_form = &"flarelock"
	var tech := EvolutionRequirement.make(EvolutionRequirement.Kind.TECH_ANY, 150)
	tech.weapon_types.assign([Enums.WeaponType.SHOT, Enums.WeaponType.BLAST])
	fl.requirements = [EvolutionRequirement.make(EvolutionRequirement.Kind.LEVEL, 15), tech, _mode_req(&"drowned_spire", Enums.Mode.NORMAL)]
	return fl


## Step 539: Ashveil's gate, half a blade's 300 like Flarelock's: a staff has about 150 Cast by then (the plan, "The gate, measured").
static func ashveil_evolution() -> EvolutionDef:
	var av := EvolutionDef.new()
	av.from_form = &"cindrel"
	av.to_form = &"ashveil"
	var tech := EvolutionRequirement.make(EvolutionRequirement.Kind.TECH, 150)
	tech.weapon_type = Enums.WeaponType.CAST
	av.requirements = [EvolutionRequirement.make(EvolutionRequirement.Kind.LEVEL, 15), tech, _mode_req(&"drowned_spire", Enums.Mode.NORMAL)]
	return av


static func _mode_req(dungeon: StringName, m: Enums.Mode) -> EvolutionRequirement:
	var r := EvolutionRequirement.make(EvolutionRequirement.Kind.DUNGEON_MODE, 0, dungeon)
	r.mode = m
	return r


static func prime_longblade() -> GearItem:
	return prime_of("Longblade")


static func prime_of(family: String) -> GearItem:
	var g := GearItem.of_weapon(weapon(family), Enums.Rarity.RARE, 1)
	g.prime = true
	return g


## The guaranteed Prime (GDD 13): the Leviathan's first clear gives one of the weapon family in your hands (step 706; a
## Longblade before), so its level and effects are for a weapon you use.
static func first_prime(p: PlayerProgress) -> GearItem:
	var w := p.equipment.weapon
	return prime_of(w.weapon.family if w != null and FAMILIES.has(w.weapon.family) else "Longblade")


## Every weapon family (GDD 04): three per type. Grade is set per item.
static func weapon(family: String, grade: Enums.Grade = Enums.Grade.ALPHA) -> WeaponDef:
	var w := WeaponDef.new()
	w.family = family
	w.grade = grade
	match family:
		"Longblade":
			w.crit_chance = 0.08
			w.crit_mult = 1.6
			w.mythic_name = "Oathblade"
		"Twinblades":
			w.crit_chance = 0.12
			w.crit_mult = 1.4
			w.mythic_name = "Sister Fangs"
			w.atk_mod = 0.6
			w.reach = 1.9
			w.combo = [1.0, 1.0, 1.0, 1.0, 1.1, 1.4]
			w.swing_time = 0.18
			w.hitstop = 0.03
		"Greatblade":
			w.crit_chance = 0.05
			w.crit_mult = 2.0
			w.mythic_name = "Mountainsplitter"
			w.atk_mod = 1.6
			w.reach = 2.9
			w.arc_degrees = 200.0
			w.combo = [1.0, 1.2, 1.8]
			w.swing_time = Tuning.LANCE_SWING_TIME
			w.hitstop = 0.08
		"Double-Head Axe":
			w.crit_chance = 0.05
			w.crit_mult = 1.7
			w.stun_chance = 0.1
			w.stun_time = 0.7
			w.type = Enums.WeaponType.BLUNT
			w.mythic_name = "Twinmaw Cleaver"
			w.atk_mod = 1.3
			w.damage_scale = 1.15   # step 708: it only paid when surrounded. Not atk_mod: STR is added to ATK and is far bigger, so atk_mod barely moves a hit
			w.arc_degrees = 360.0
			w.combo = [1.0, 1.0, 1.5]
			w.swing_time = 0.45
			w.hitstop = 0.07
		"Honed Axe":
			w.crit_chance = 0.15
			w.crit_mult = 1.8
			w.type = Enums.WeaponType.BLUNT
			w.mythic_name = "Bloodmoon Edge"
			w.atk_mod = 1.2
			w.combo = [1.0, 1.1, 1.6]
			w.swing_time = 0.42
			w.hitstop = 0.07
		"Thin Axe":
			w.crit_chance = 0.07
			w.crit_mult = 1.6
			w.stun_chance = 0.05
			w.stun_time = 0.5
			w.type = Enums.WeaponType.SLASH
			w.mythic_name = "Reedreaper"
			w.atk_mod = 1.0
			w.reach = 2.8
			w.combo = [1.0, 1.0, 1.0, 1.4]
			w.swing_time = 0.34
			w.hitstop = 0.05
		"Handcannon":
			w.crit_chance = 0.07
			w.crit_mult = 1.6
			w.type = Enums.WeaponType.SHOT
			w.mythic_name = "Thunderfist"
			w.ranged = true
			w.atk_mod = 0.9
			w.reach = 14.0
			w.combo = [1.0]
			w.swing_time = 0.35
			w.projectile_speed = 32.0
			w.knockback = Tuning.HANDCANNON_KNOCKBACK
			w.hitstop = 0.02
			w.color = Color(1.0, 0.85, 0.4)
		"Rifle":
			w.crit_chance = Tuning.RIFLE_CRIT_CHANCE
			w.crit_mult = 2.0
			w.type = Enums.WeaponType.SHOT
			w.mythic_name = "Farsight"
			w.ranged = true
			w.atk_mod = 1.7
			w.reach = 22.0
			w.combo = [1.0]
			w.swing_time = 0.75
			w.projectile_speed = 55.0
			w.pierce = true
			w.hitstop = 0.03
			w.color = Color(0.6, 1.0, 0.9)
		"Scattergun":
			w.crit_chance = 0.05
			w.crit_mult = 1.6
			w.type = Enums.WeaponType.SHOT
			w.mythic_name = "Hailstorm"
			w.ranged = true
			w.atk_mod = 0.45
			w.damage_scale = 0.7   # step 708: each pellet carries the whole STR, so point blank it beat everything
			w.reach = 7.0
			w.combo = [1.0]
			w.swing_time = 0.6
			w.projectile_speed = 26.0
			w.pellets = 5
			w.spread_degrees = 40.0
			w.hitstop = 0.03
			w.color = Color(1.0, 0.6, 0.3)
		# --- Pierce: thrusts that hit a straight line, reaching further than any blade.
		"Spear":
			w.crit_chance = 0.1
			w.crit_mult = 1.6
			w.type = Enums.WeaponType.PIERCE
			w.mythic_name = "Heavenpin"
			w.reach = 3.4
			w.line_width = 1.2
			w.combo = [1.0, 1.0, 1.1, 1.6]
			w.swing_time = 0.32
			w.hitstop = 0.05
		"Rapier":
			w.crit_chance = 0.18
			w.crit_mult = 1.5
			w.type = Enums.WeaponType.PIERCE
			w.mythic_name = "Whisperthorn"
			w.atk_mod = 0.66
			w.damage_scale = 0.9   # step 708: top damage, long reach and the best dodge at once
			w.reach = Tuning.RAPIER_REACH
			w.dodge_base = Tuning.RAPIER_DODGE_BASE
			w.line_width = 0.9
			w.combo = [1.0, 1.0, 1.0, 1.1, 1.5]
			w.swing_time = 0.2
			w.hitstop = 0.03
		"Lance":
			w.crit_chance = 0.06
			w.crit_mult = 2.0
			w.stun_chance = Tuning.LANCE_STUN_CHANCE
			w.stun_time = 0.8
			w.type = Enums.WeaponType.PIERCE
			w.mythic_name = "Sunderlance"
			w.atk_mod = 1.5
			w.reach = 4.2
			w.line_width = 1.5
			w.combo = [1.0, 1.2, 1.8]
			w.swing_time = Tuning.LANCE_SWING_TIME
			w.hitstop = 0.08
		# --- Crush: slow blows whose head lands with an area impact.
		"Warhammer":
			w.crit_chance = 0.04
			w.crit_mult = 2.2
			w.stun_chance = 0.22
			w.stun_time = 1.2
			w.type = Enums.WeaponType.CRUSH
			w.mythic_name = "Worldanvil"
			w.atk_mod = 1.5
			w.reach = 2.5
			w.arc_degrees = 100.0
			w.impact_radius = 2.2
			w.combo = [1.2, 1.35, 2.0]   # step 708 (was 1.0, 1.15, 1.8): plain blows only, its charged blow was strong already
			w.swing_time = 0.6
			w.hitstop = 0.09
		"Mace":
			w.crit_chance = 0.06
			w.crit_mult = 1.8
			w.stun_chance = 0.16
			w.stun_time = 0.9
			w.type = Enums.WeaponType.CRUSH
			w.mythic_name = "Penitent Star"
			w.atk_mod = 1.15
			w.reach = 2.2
			w.arc_degrees = 120.0
			w.impact_radius = 1.5
			w.combo = [1.0, 1.0, 1.1, 1.6]
			w.swing_time = 0.4
			w.hitstop = 0.07
		"Flail":
			w.crit_chance = 0.06
			w.crit_mult = 1.7
			w.stun_chance = 0.1
			w.stun_time = 0.7
			w.type = Enums.WeaponType.CRUSH
			w.mythic_name = "Comet Chain"
			w.atk_mod = 1.1
			w.reach = 3.0
			w.arc_degrees = 220.0
			w.impact_radius = 1.2
			w.combo = [1.0, 1.0, 1.1, 1.6]
			w.swing_time = 0.45
			w.hitstop = 0.06
		# --- Blast: launchers whose rounds burst in an area.
		"Launcher":
			w.crit_chance = 0.04
			w.crit_mult = 1.8
			w.stun_chance = 0.08
			w.stun_time = 0.6
			w.type = Enums.WeaponType.BLAST
			w.mythic_name = "Dawnbreaker"
			w.ranged = true
			w.atk_mod = 1.8
			w.reach = 16.0
			w.combo = [1.0]
			w.swing_time = 0.85
			w.projectile_speed = 22.0
			w.blast_radius = 3.4
			w.hitstop = 0.04
			w.color = Color(1.0, 0.55, 0.25)
		"Lobber":
			w.crit_chance = 0.04
			w.crit_mult = 1.8
			w.stun_chance = 0.08
			w.stun_time = 0.6
			w.type = Enums.WeaponType.BLAST
			w.mythic_name = "Hailmother"
			w.ranged = true
			w.atk_mod = 1.35
			w.reach = 12.0
			w.combo = [1.0]
			w.swing_time = 0.9
			w.projectile_speed = 14.0
			w.blast_radius = 3.0
			w.lob = true
			w.hitstop = 0.04
			w.color = Color(0.85, 1.0, 0.45)
		"Burner":
			w.crit_chance = 0.04
			w.crit_mult = 1.75
			w.type = Enums.WeaponType.BLAST
			w.mythic_name = "Pyre Breath"
			w.ranged = true
			w.atk_mod = 0.35
			w.damage_scale = 0.62  # step 708 (0.765 since step 89): each of its three bursts carries the whole STR
			w.reach = 5.5
			w.combo = [1.0]
			w.swing_time = 0.375    # W1: -20% attack speed (was 0.3)
			w.projectile_speed = 16.0
			w.pellets = 3
			w.spread_degrees = 30.0
			w.blast_radius = 1.1
			w.element = Enums.Element.FIRE
			w.hitstop = 0.0
			w.color = Color(1.0, 0.45, 0.15)
		# --- Force: fists in both hands, quick close combos.
		"Gauntlets":
			w.crit_chance = 0.09
			w.crit_mult = 1.5
			w.stun_chance = 0.06
			w.stun_time = 0.5
			w.type = Enums.WeaponType.FORCE
			w.mythic_name = "Titangrip"
			w.atk_mod = 0.75
			w.reach = 1.9
			w.arc_degrees = 100.0
			w.combo = [1.0, 1.0, 1.0, 1.1, 1.6]
			w.swing_time = 0.22
			w.hitstop = 0.04
		"Talons":
			w.crit_chance = 0.14
			w.crit_mult = 1.4
			w.type = Enums.WeaponType.FORCE
			w.mythic_name = "Nightrake"
			w.atk_mod = 0.5
			w.reach = 1.8
			w.arc_degrees = 120.0
			w.combo = [1.0, 1.0, 1.0, 1.0, 1.0, 1.1, 1.5]
			w.swing_time = 0.16
			w.hitstop = 0.03
		"Breakers":
			w.crit_chance = 0.05
			w.crit_mult = 1.9
			w.stun_chance = 0.18
			w.stun_time = 1.0
			w.type = Enums.WeaponType.FORCE
			w.mythic_name = "Mountainfist"
			w.atk_mod = 1.25
			w.reach = 2.1
			w.arc_degrees = 110.0
			w.impact_radius = 1.4
			w.combo = [1.0, 1.15, 1.8]
			w.swing_time = 0.5
			w.hitstop = 0.08
		# --- Cast: a blow swung with WIS against SPI; it feeds your spells (Tuning.SPELL_ATK_SHARE_CAST).
		"Staff":
			w.crit_chance = 0.05
			w.crit_mult = 1.6
			w.type = Enums.WeaponType.CAST
			w.mythic_name = "Hollow Moon"
			w.color = Color(0.1, 0.48, 1.0)
			w.charges_spells = true
			w.atk_mod = 0.8   # 1.0 until step 536: its relics, perks and Prime effects took its place
			w.reach = 3.2
			w.arc_degrees = 160.0
			w.combo = [1.0, 1.1, 1.6]
			w.swing_time = 0.5
			w.hitstop = 0.06
		"Wand":   # step 535: throws a bolt with each flick; `ranged`, but never a gun (PlayerController._throw_bolt)
			w.crit_chance = 0.08
			w.crit_mult = 1.5
			w.type = Enums.WeaponType.CAST
			w.mythic_name = "Wandering Star"
			w.color = Color(0.1, 0.48, 1.0)
			w.ranged = true
			w.atk_mod = 0.6
			w.damage_scale = 0.6   # with atk_mod: measured, steps 535 and 536 (docs/PLAN-new-forms.md section 10)
			w.reach = 8.0
			w.projectile_speed = 26.0
			w.combo = [0.8, 0.8, 0.8, 1.6]
			w.swing_time = 0.26
			w.hitstop = 0.03
	# Step 150 (GDD 22): every family's default status, one table in Tuning.
	if Tuning.FAMILY_STATUS.has(family):
		var fs: Array = Tuning.FAMILY_STATUS[family]
		w.status = fs[0]
		w.status_chance = fs[1]
		w.status_on_crit = fs[2]
	return w


## The weapon families. A save drops any weapon whose family isn't here.
const FAMILIES := ["Longblade", "Twinblades", "Greatblade", "Spear", "Rapier", "Lance",
	"Double-Head Axe", "Honed Axe", "Thin Axe", "Warhammer", "Mace", "Flail",
	"Handcannon", "Rifle", "Scattergun", "Launcher", "Lobber", "Burner",
	"Gauntlets", "Talons", "Breakers",
	"Staff", "Wand"]


static func relics() -> Array[RelicDef]:
	var out: Array[RelicDef] = []
	out.append(_relic(&"echo_edge", "Echo Edge", Enums.WeaponType.SLASH, RelicDef.Effect.ECHO_FINISHER,
		"Combo finishers repeat once at 50% damage", 0.5))
	out.append(_relic(&"wind_seam", "Wind Seam", Enums.WeaponType.SLASH, RelicDef.Effect.WIND_WAVE,
		"Charge attack sends a slash wave 11.7 m forward, 2.5 m wide, hitting every enemy for 120% damage and shoving them back", 1.2, 11.7))
	out.append(_relic(&"quake_brand", "Quake Brand", Enums.WeaponType.BLUNT, RelicDef.Effect.QUAKE_RING,
		"Charge attack releases a shockwave ring", 0.7, 4.5))
	out.append(_relic(&"split_chamber", "Split Chamber", Enums.WeaponType.SHOT, RelicDef.Effect.SPLIT_SHOT,
		"Every 4th shot splits into 3", 1.0))
	out[-1].every_n = 4   # step 183: 33% extra damage was twice its type's median (GDD 22 Build variety)
	out.append(_relic(&"gale_tip", "Gale Tip", Enums.WeaponType.PIERCE, RelicDef.Effect.WIND_WAVE,
		"Charge thrust sends a gust 14.3 m down the line, 2.5 m wide, hitting every enemy for 120% damage and shoving them back", 1.2, 14.3))
	out.append(_relic(&"fault_stone", "Fault Stone", Enums.WeaponType.CRUSH, RelicDef.Effect.QUAKE_RING,
		"Charge blow splits the ground in a ring", 0.7, 5.0))
	out.append(_relic(&"cluster_cap", "Cluster Cap", Enums.WeaponType.BLAST, RelicDef.Effect.SPLIT_SHOT,
		"Every 4th round splits into 3", 1.0))
	out[-1].every_n = 4
	out.append(_relic(&"twin_pulse", "Twin Pulse", Enums.WeaponType.FORCE, RelicDef.Effect.ECHO_FINISHER,
		"Combo finishers strike again at 50% damage", 0.5))
	# Rewards (M9): each is unlocked by the goal named last (Goals.all()).
	out.append(_reward(&"reapers_fang", "Reaper's Fang", Enums.WeaponType.SLASH, RelicDef.Effect.EXECUTE,
		"Hits on enemies under 25% HP deal +60% damage", 0.6, 4.0, 3, &"spire_hard"))
	out.append(_reward(&"stormneedle", "Stormneedle", Enums.WeaponType.PIERCE, RelicDef.Effect.CHAIN_ARC,
		"Charge thrust arcs on through up to 3 more enemies within 5 m, 70% damage each", 0.7, 5.0, 3, &"spire_fast"))
	out.append(_reward(&"bare_hands_brand", "Bare Hands Brand", Enums.WeaponType.PIERCE, RelicDef.Effect.EXECUTE,
		"Hits on enemies under 25% HP deal +90% damage", 0.9, 4.0, 3, &"no_disk"))
	out.append(_reward(&"undertow_maul", "Undertow Maul", Enums.WeaponType.BLUNT, RelicDef.Effect.VORTEX,
		"Charge attack drags enemies within 5 m in to the blow, striking for 50% damage (bosses resist the pull)", 0.5, 5.0, 3, &"parry_50"))
	out.append(_reward(&"sinkhole_seal", "Sinkhole Seal", Enums.WeaponType.CRUSH, RelicDef.Effect.VORTEX,
		"Charge blow drags enemies within 6 m into the crater, striking for 60% damage (bosses resist the pull)", 0.6, 6.0, 3, &"crown"))
	out.append(_reward(&"ricochet_rig", "Ricochet Rig", Enums.WeaponType.SHOT, RelicDef.Effect.RICOCHET,
		"Every shot jumps on to the nearest other enemy within 8 m, twice, for 60% damage", 0.6, 8.0, 2, &"chests_25"))
	out.append(_reward(&"bounce_core", "Bounce Core", Enums.WeaponType.BLAST, RelicDef.Effect.RICOCHET,
		"Every burst throws a bomblet to the nearest enemy outside it, for 60% damage", 0.6, 8.0, 1, &"spire_very_hard"))
	out.append(_reward(&"arc_lattice", "Arc Lattice", Enums.WeaponType.FORCE, RelicDef.Effect.CHAIN_ARC,
		"Charge blow arcs on through up to 4 more enemies within 5 m, 60% damage each", 0.6, 5.0, 4, &"spire_nightmare"))
	# New slot-1 relics where a type had fewer than three (trade-offs, not upgrades).
	out.append(_relic(&"drumroll", "Drumroll", Enums.WeaponType.BLUNT, RelicDef.Effect.ECHO_FINISHER,
		"Combo finishers hit again at 40% damage", 0.4))
	out[out.size() - 1].also_types.append(int(Enums.WeaponType.CRUSH))   # axes and hammers
	out.append(_relic(&"deadeye", "Deadeye", Enums.WeaponType.SHOT, RelicDef.Effect.EXECUTE,
		"Shots on enemies under 25% HP deal +40% damage", 0.4))
	out.append(_relic(&"gravestone", "Gravestone", Enums.WeaponType.CRUSH, RelicDef.Effect.EXECUTE,
		"Blows on enemies under 25% HP deal +45% damage", 0.45))
	out.append(_relic(&"short_fuse", "Short Fuse", Enums.WeaponType.BLAST, RelicDef.Effect.EXECUTE,
		"Bursts on enemies under 25% HP deal +40% damage", 0.4))
	out.append(_relic(&"static_charge", "Static Charge", Enums.WeaponType.FORCE, RelicDef.Effect.WIND_WAVE,
		"Charge blow sends a pulse 10 m forward, 2.5 m wide, hitting every enemy for 90% damage and shoving them back", 0.9, 10.0))
	# Step 536: Cast's, for the staff and the wand alike: each ties the blows to the spells, or leaves the spells alone.
	out.append(_relic(&"twin_chime", "Twin Chime", Enums.WeaponType.CAST, RelicDef.Effect.ECHO_FINISHER,
		"Combo finishers strike again at 50% damage", 0.5))
	out.append(_relic(&"kindled_rim", "Kindled Rim", Enums.WeaponType.CAST, RelicDef.Effect.SPELL_NEXT,
		"Every %dth weapon hit readies your next damaging spell: +%d%% damage" % [Tuning.RIM_EVERY_N, roundi(Tuning.RIM_SPELL_BONUS * 100)], Tuning.RIM_SPELL_BONUS))
	out[-1].every_n = Tuning.RIM_EVERY_N
	out.append(_reward(&"answering_star", "Answering Star", Enums.WeaponType.CAST, RelicDef.Effect.SPELL_ANSWER,
		"A damaging spell readies your next weapon hit: +%d%% damage" % roundi(Tuning.ANSWER_HIT_BONUS * 100), Tuning.ANSWER_HIT_BONUS, 4.0, 3, &"hollow_hard"))
	# Slot 2: universal trigger relics, plain BuildEvents rules (GDD 22). Opens after the first Leviathan clear.
	out.append(_trigger(&"parry_ember", "Parry Ember", "Parrying fires you up: +25% damage for 5 s",
		{"trigger": "parry", "effect": {"kind": "damage_buff", "v": 0.25, "secs": 5.0}}))
	out.append(_trigger(&"bloodtithe", "Bloodtithe", "Each kill heals 2% of your HP",
		{"trigger": "kill", "effect": {"kind": "heal", "v": 0.02}}))
	out.append(_trigger(&"warding_knot", "Warding Knot", "Taking a hit has a 20% chance to raise a ward of 6% of your HP",
		{"trigger": "taken", "chance": 0.2, "effect": {"kind": "barrier", "v": 0.06}}))
	out.append(_trigger(&"disk_surge", "Disk Surge", "Using a disk hastens you for 5 s",
		{"trigger": "disk", "effect": {"kind": "buff_self", "status": Enums.Status.HASTENED, "secs": 5.0}}))
	out.append(_trigger(&"charge_siphon", "Charge Siphon", "Charged blows restore 5% of your MP",
		{"trigger": "charged", "effect": {"kind": "mp", "v": 0.05}}))
	out.append(_reward_trigger(&"hex_echo", "Hex Echo", "Each spell hit rings once more at 60% damage", &"level_20",
		{"trigger": "spell_hit", "effect": {"kind": "extra_strike", "v": 0.6, "delay": 0.2}}))
	out.append(_reward_trigger(&"hunters_lens", "Hunter's Lens", "Hits on enemies under 25% HP deal +50% damage",
		&"secret_all", {"trigger": ["hit", "spell_hit"], "conds": [{"k": "enemy_hp_below", "v": 0.25}],
		"effect": {"kind": "extra_strike", "v": 0.5}}))
	# Step 206 (grind pass): boss uniques, slot 2, each a new trigger + effect pair (no tiers: none is a stronger copy).
	out.append(_unique(&"tidecaller_pearl", "Tidecaller Pearl", "Every 6th hit strikes again for 80% damage",
		&"spire_leviathan", "Spire Leviathan", {"trigger": "hit", "every": 6, "effect": {"kind": "extra_strike", "v": 0.8}}))
	out.append(_unique(&"drowned_crown", "Drowned Crown", "Under half HP, each kill wards you for 10% of your HP",
		&"spire_leviathan", "Spire Leviathan", {"trigger": "kill", "conds": [{"k": "hp_below", "v": 0.5}],
		"effect": {"kind": "barrier", "v": 0.10}}))
	out.append(_unique(&"mire_heart", "Mire Heart", "Hits on Poisoned enemies have a 25% chance to Weaken them",
		&"gloam_matriarch", "Gloam Matriarch", {"trigger": "hit", "chance": 0.25,
		"conds": [{"k": "enemy_has", "status": Enums.Status.POISON}], "effect": {"kind": "apply_status", "status": Enums.Status.WEAKEN}}))
	out.append(_unique(&"brood_fang", "Brood Fang", "Crits on Elites and bosses heal 3% of your HP",
		&"gloam_matriarch", "Gloam Matriarch", {"trigger": "crit", "conds": [{"k": "elite_or_boss"}], "effect": {"kind": "heal", "v": 0.03}}))
	out.append(_unique(&"tide_glass", "Tide Glass", "Hits on Chilled enemies have a 20% chance to heal you for 2% of your HP",
		&"lunarch", "Lunarch", {"trigger": "hit", "chance": 0.20,
		"conds": [{"k": "enemy_has", "status": Enums.Status.CHILL}], "effect": {"kind": "heal", "v": 0.02}}))
	out.append(_unique(&"moon_mantle", "Moon Mantle", "Crits ward you for 4% of your HP",
		&"lunarch", "Lunarch", {"trigger": "crit", "effect": {"kind": "barrier", "v": 0.04}}))
	out.append(_unique(&"sluice_cog", "Sluice Cog", "Charged blows hasten you for 4 s",
		&"sluiceguard", "Sluiceguard", {"trigger": "charged", "effect": {"kind": "buff_self", "status": Enums.Status.HASTENED, "secs": 4.0}}))
	out.append(_unique(&"thorn_ring", "Thorn Ring", "Guarding a blow wards you for 8% of your HP",
		&"thornwarden", "Thornwarden", {"trigger": "guard", "effect": {"kind": "barrier", "v": 0.08}}))
	# Step 223 (R3-18, region 3): the lab's slot-2 relics (plain triggers: Shock, Overload, robot kills), then the
	# boss uniques for Specimen Zero, Patient Nine and the Custodian (step 206's rule; the bosses arrive in R3-15..17).
	out.append(_trigger(&"arc_coil", "Arc Coil", "Applying Shock has a 25% chance to chain one stack to a nearby enemy",
		{"trigger": "status", "chance": 0.25, "conds": [{"k": "status_is", "status": Enums.Status.SHOCK}],
		"effect": {"kind": "chain_status", "status": Enums.Status.SHOCK, "radius": 6.0}}))
	out.append(_trigger(&"meltdown_cell", "Meltdown Cell", "Overload sets off a second blast at half strength",
		{"trigger": "reaction", "conds": [{"k": "reaction_is", "id": &"overload"}],
		"effect": {"kind": "reaction_blast", "v": 0.5, "radius": 3.0}}))
	out.append(_trigger(&"scrappers_hook", "Scrapper's Hook", "A robot you kill leaves no wreck to reboot, and drops a burst of shards",
		{"trigger": "kill", "conds": [{"k": "robot"}], "effect": {"kind": "scrap_wreck", "shards_per_level": 3}}))
	out.append(_unique(&"core_cell", "Core Cell", "Overload wards you for 10% of your HP",
		&"specimen_zero", "Specimen Zero", {"trigger": "reaction", "conds": [{"k": "reaction_is", "id": &"overload"}],
		"effect": {"kind": "barrier", "v": 0.10}}))
	out.append(_unique(&"breach_lens", "Breach Lens", "Hits on Burning enemies have a 20% chance to Expose them",
		&"specimen_zero", "Specimen Zero", {"trigger": "hit", "chance": 0.2,
		"conds": [{"k": "enemy_has", "status": Enums.Status.BURN}], "effect": {"kind": "apply_status", "status": Enums.Status.EXPOSED}}))
	out.append(_unique(&"comet_tail", "Comet Tail", "Shock applied to an enemy Exposes it",
		&"astrarch", "Astrarch", {"trigger": "status", "chance": 0.3, "conds": [{"k": "status_is", "status": Enums.Status.SHOCK}],
		"effect": {"kind": "apply_status", "status": Enums.Status.EXPOSED}}))
	out.append(_unique(&"star_chart", "Star Chart", "Crits have a 25% chance to apply Shock",
		&"astrarch", "Astrarch", {"trigger": "crit", "chance": 0.25,
		"effect": {"kind": "apply_status", "status": Enums.Status.SHOCK}}))
	out.append(_unique(&"graft_scalpel", "Graft Scalpel", "Crits on Elites and bosses apply Bleed",
		&"patient_nine", "Patient Nine", {"trigger": "crit", "conds": [{"k": "elite_or_boss"}],
		"effect": {"kind": "apply_status", "status": Enums.Status.BLEED}}))
	out.append(_unique(&"custodians_key", "Custodian's Key", "Robot kills hasten you for 3 s",
		&"custodian", "Custodian", {"trigger": "kill", "conds": [{"k": "robot"}],
		"effect": {"kind": "buff_self", "status": Enums.Status.HASTENED, "secs": 3.0}}))
	# Step 329 (R4-16): the Solarch's two uniques (step 206's rule), in the Fire/Burn language of BuildEvents.
	out.append(_unique(&"corona_shard", "Corona Shard", "Hits have a 12% chance to set the enemy Burning",
		&"solarch", "Solarch", {"trigger": "hit", "chance": 0.12,
		"effect": {"kind": "apply_status", "status": Enums.Status.BURN}}))
	out.append(_unique(&"sunward_mantle", "Sunward Mantle", "Crits on Burning enemies ward you for 4% of your HP",
		&"solarch", "Solarch", {"trigger": "crit", "conds": [{"k": "enemy_has", "status": Enums.Status.BURN}],
		"effect": {"kind": "barrier", "v": 0.04}}))
	# Step 427: Tolmarrow's two uniques: a parry's ring, and healing for a build that wears its foe down.
	out.append(_unique(&"drowned_clapper", "Drowned Clapper", "A parry rings out round you: 1.5x STR, and it Chills",
		&"tolmarrow", "Tolmarrow", {"trigger": "parry", "effect": {"kind": "nova", "at": "self", "radius": 5.0, "mult": 1.5,
		"status": Enums.Status.CHILL}}))
	out.append(_unique(&"hermits_vow", "Hermit's Vow", "A reaction heals you for 3% of your HP",
		&"tolmarrow", "Tolmarrow", {"trigger": "reaction", "effect": {"kind": "heal", "v": 0.03}}))
	# Step 435: the Lode Warden's two uniques: standing your ground, and crits that break armour open.
	out.append(_unique(&"keepers_wick", "Keeper's Wick", "A parry wards you for 7% of your HP",
		&"lode_warden", "Lode Warden", {"trigger": "parry", "effect": {"kind": "barrier", "v": 0.07}}))
	out.append(_unique(&"lodestone_tooth", "Lodestone Tooth", "Charged blows on Elites and bosses Expose them",
		&"lode_warden", "Lode Warden", {"trigger": "charged", "conds": [{"k": "elite_or_boss"}],
		"effect": {"kind": "apply_status", "status": Enums.Status.EXPOSED}}))
	# Step 482: the Wickgulper's: what it swallowed, still burning. With its Burn (75% of the burst more) it adds as much as Second Voice's 45%.
	out.append(_unique(&"swallowed_ember", "Swallowed Ember", "Charged blows burst: 25% of the blow round the enemy, and it Burns",
		&"wickgulper", "Wickgulper", {"trigger": "charged", "effect": {"kind": "nova", "at": "enemy", "radius": 4.0, "mult": 0.25,
		"status": Enums.Status.BURN}}))
	# Step 434: Bellwether's two uniques: poison that spreads by itself, and a ward for a build that poisons.
	out.append(_unique(&"shepherds_crook", "Shepherd's Crook", "Killing a Poisoned enemy bursts it: 1.4x STR round it, and it Poisons",
		&"bellwether", "Bellwether", {"trigger": "kill", "conds": [{"k": "enemy_has", "status": Enums.Status.POISON}],
		"effect": {"kind": "nova", "at": "enemy", "radius": 4.5, "mult": 1.4, "status": Enums.Status.POISON}}))
	out.append(_unique(&"grave_fleece", "Grave Fleece", "Crits on Poisoned enemies ward you for 4% of your HP",
		&"bellwether", "Bellwether", {"trigger": "crit", "conds": [{"k": "enemy_has", "status": Enums.Status.POISON}],
		"effect": {"kind": "barrier", "v": 0.04}}))
	# Step 438: Klaxon's two uniques: Shock that jumps on, and speed for a build that kills with it.
	out.append(_unique(&"strike_coil", "Strike Coil", "Hits on Shocked enemies have a 10% chance to arc: 1.2x STR round them, and it Shocks",
		&"klaxon", "Klaxon", {"trigger": "hit", "chance": 0.1, "conds": [{"k": "enemy_has", "status": Enums.Status.SHOCK}],
		"effect": {"kind": "nova", "at": "enemy", "radius": 4.5, "mult": 1.2, "status": Enums.Status.SHOCK}}))
	out.append(_unique(&"foremans_whistle", "Foreman's Whistle", "Killing a Shocked enemy hastens you for 3 s",
		&"klaxon", "Klaxon", {"trigger": "kill", "conds": [{"k": "enemy_has", "status": Enums.Status.SHOCK}],
		"effect": {"kind": "buff_self", "status": Enums.Status.HASTENED, "secs": 3.0}}))
	# Step 445: Vesper's two uniques, both an echo; and the relic for beating all four Knellborn (a goal's reward: no kill or shop can roll it).
	out.append(_unique(&"second_voice", "Second Voice", "Charged blows sound again a moment later at 45% damage",
		&"vesper", "Vesper", {"trigger": "charged", "effect": {"kind": "extra_strike", "v": 0.45, "delay": 0.4}}))
	out.append(_unique(&"night_mantle", "Night Mantle", "Hits you take have a 20% chance to fold a ward round you for 6% of your HP",
		&"vesper", "Vesper", {"trigger": "taken", "chance": 0.2, "effect": {"kind": "barrier", "v": 0.06}}))
	out.append(_reward_trigger(&"whole_bell", "The Whole Bell", "Every 12th attack that hits tolls: 1.8x STR to all within 6 m of the enemy, and it Exposes them",
		&"whole_bell", {"trigger": "hit", "every": 12,
		"effect": {"kind": "nova", "at": "enemy", "radius": 6.0, "mult": 1.8, "status": Enums.Status.EXPOSED}}))
	# Step 340 (R4-24): the Zenith Sovereign's two uniques (step 206's rule), in the shared status language.
	out.append(_unique(&"orrery_gear", "Orrery Gear", "Crits have a 15% chance to Expose the enemy",
		&"zenith_sovereign", "Zenith Sovereign", {"trigger": "crit", "chance": 0.15,
		"effect": {"kind": "apply_status", "status": Enums.Status.EXPOSED}}))
	out.append(_unique(&"zenith_crown", "Zenith Crown", "Any reaction wards you for 5% of your HP",
		&"zenith_sovereign", "Zenith Sovereign", {"trigger": "reaction", "conds": [],
		"effect": {"kind": "barrier", "v": 0.05}}))
	# Step 736 (GDD 23): the Long Wager's, each a burden turned on your enemies. What they do is WagerRelics' work.
	out.append(_wager_relic(&"second_shadow", "Second Shadow", "A charged blow or spell leaves your shadow where you stood. %s s later it strikes everything around it with %d%% of a charged blow. Once every %s s" % [
		_num(Tuning.RELIC_SHADOW_DELAY), roundi(Tuning.RELIC_SHADOW_POWER * 100), _num(Tuning.RELIC_SHADOW_CD)],
		&"your_shadow", {"trigger": "attack", "conds": [{"k": "charged"}], "effect": {"kind": "wager_relic", "id": &"second_shadow"}}))
	out.append(_wager_relic(&"bottled_storm", "Bottled Storm", "A finisher, a charged blow or a charged spell lets loose a small storm that comes back to you through your enemies. Two at most, for %s s; where they meet they burst" % [
		_num(Tuning.RELIC_STORM_LIFE)],
		&"storm_chaser", {"trigger": "attack", "conds": [{"k": "heavy"}], "effect": {"kind": "wager_relic", "id": &"bottled_storm"}}))
	out.append(_wager_relic(&"stolen_crown", "Stolen Crown", "Killing an Elite or a boss, toppling a boss or a counterburst crowns you: %d%% less damage taken for %s s. A hit you don't guard knocks it off" % [
		roundi(Tuning.RELIC_CROWN_CUT * 100), _num(Tuning.RELIC_CROWN_SECS)],
		&"crown", {"trigger": ["kill", "dot_kill"], "conds": [{"k": "elite_or_boss"}], "effect": {"kind": "wager_relic", "id": &"stolen_crown"}}))
	return out


static func _num(v: float) -> String:
	return String.num(v, 1).trim_suffix(".0")


static func _wager_relic(id: StringName, n: String, desc: String, burden: StringName, rule: Dictionary) -> RelicDef:
	var r := _trigger(id, n, desc, rule)
	r.wager = burden
	return r


static func _unique(id: StringName, n: String, desc: String, boss: StringName, boss_name: String, rule: Dictionary) -> RelicDef:
	var r := _trigger(id, n, desc, rule)
	r.boss = boss
	r.boss_name = boss_name
	return r


static func _trigger(id: StringName, n: String, desc: String, rule: Dictionary) -> RelicDef:
	var r := _relic(id, n, Enums.WeaponType.SLASH, RelicDef.Effect.ECHO_FINISHER, desc, 0.0)
	r.slot = 2
	rule["source"] = &"relic2"
	if rule.effect.get("kind", "") == "extra_strike":
		r.power = float(rule.effect.v)
	r.rule = rule
	return r


static func _reward_trigger(id: StringName, n: String, desc: String, goal: StringName, rule: Dictionary) -> RelicDef:
	var r := _trigger(id, n, desc, rule)
	r.goal = goal
	return r


static func _reward(id: StringName, n: String, t: Enums.WeaponType, e: RelicDef.Effect, desc: String,
		power: float, radius: float, every_n: int, goal: StringName) -> RelicDef:
	var r := _relic(id, n, t, e, desc, power, radius)
	r.goal = goal
	r.every_n = every_n
	return r


static func _relic(id: StringName, n: String, t: Enums.WeaponType, e: RelicDef.Effect, desc: String,
		power: float, radius: float = 4.0) -> RelicDef:
	var r := RelicDef.new()
	r.id = id
	r.display_name = n
	r.weapon_type = t
	r.effect = e
	r.description = desc
	r.power = power
	r.radius = radius
	return r


static func spell(id: StringName) -> SpellDef:
	var s := SpellDef.new()
	s.id = id
	s.mult = Tuning.SPELL_MULT.get(id, 0.0)
	s.mp_share = Tuning.SPELL_MP.get(id, 0.1)
	match id:
		&"ember_bolt":
			s.display_name = "Ember Bolt"
			s.element = Enums.Element.FIRE
			s.cast_time = 0.4
			s.status = Enums.Status.BURN
			s.status_chance = 0.2
			s.color = Color(1.0, 0.45, 0.15)
		&"flare_burst":
			s.display_name = "Flare Burst"
			s.element = Enums.Element.FIRE
			s.shape = SpellDef.Shape.BURST
			s.cast_time = 0.5
			s.cooldown = 1.2
			s.radius = 3.5
			s.range = 10.0
			s.status = Enums.Status.BURN
			s.status_chance = 0.3
			s.color = Color(1.0, 0.6, 0.1)
		&"inferno_pillar":   # step 539: a row of pillars rising one after another
			s.display_name = "Inferno Pillar"
			s.element = Enums.Element.FIRE
			s.shape = SpellDef.Shape.LINE
			s.cast_time = 0.65
			s.cooldown = 4.0
			s.range = 9.0
			s.radius = 1.3
			s.status = Enums.Status.BURN
			s.status_chance = 1.0
			s.color = Color(1.0, 0.5, 0.12)
			s.blurb = "A line of fire %d m long. It hits every enemy in it once, sets them Burning, and stops at walls. Power ×%.1f." % [roundi(s.range), s.mult]
		&"minor_mend":
			s.display_name = "Minor Mend"
			s.shape = SpellDef.Shape.HEAL
			s.power = Tuning.SPELL_MEND_POWER
			s.cast_time = 0.5
			s.cooldown = Tuning.SPELL_MEND_COOLDOWN
			s.color = Color(0.4, 1.0, 0.5)
		&"guard_up":
			s.display_name = "Guard Up"
			s.shape = SpellDef.Shape.BUFF
			s.buff = &"guard"
			s.amount = Tuning.SPELL_GUARD_UP
			s.duration = Tuning.SPELL_BUFF_SECS
			s.cast_time = 0.45
			s.cooldown = 8.0
			s.color = Color(0.45, 0.7, 1.0)
			s.blurb = "+%d%% DEF for %d s." % [roundi(s.amount * 100), roundi(s.duration)]
		&"quickstep":
			s.display_name = "Quickstep"
			s.shape = SpellDef.Shape.BUFF
			s.buff = &"quickstep"
			s.amount = Tuning.SPELL_QUICKSTEP
			s.duration = Tuning.SPELL_BUFF_SECS
			s.cast_time = 0.35
			s.cooldown = 8.0
			s.color = Color(0.7, 1.0, 0.85)
			s.blurb = "+%d%% SPD (run and swing) for %d s." % [roundi(s.amount * 100), roundi(s.duration)]
		&"root_snare":
			s.display_name = "Root Snare"
			s.shape = SpellDef.Shape.SNARE
			s.element = Enums.Element.GROUND
			s.status = Enums.Status.BIND
			s.duration = Tuning.SPELL_SNARE_SECS
			s.radius = Tuning.SPELL_SNARE_RADIUS
			s.range = 6.0
			s.cast_time = 0.5
			s.cooldown = 6.0
			s.color = Color(0.55, 0.8, 0.3)
			s.blurb = "Binds enemies in a small area for %d s (they can still fight, not walk)." % roundi(s.duration)
		&"purge":
			s.display_name = "Purge"
			s.shape = SpellDef.Shape.PURGE
			s.cast_time = 0.4
			s.cooldown = 5.0
			s.color = Color(0.9, 0.95, 1.0)
			s.blurb = "Removes every negative status from you."
		&"frost_breath":
			s.display_name = "Frost Breath"
			s.shape = SpellDef.Shape.CONE
			s.element = Enums.Element.WATER
			s.status = Enums.Status.CHILL
			s.status_chance = 1.0
			s.stacks = true   # step 549: it only ever renewed one stack
			s.status_secs = Tuning.FROST_CHILL_SECS
			s.range = 6.0
			s.radius = 70.0   # the cone's half-angle, degrees
			s.cast_time = 0.5
			s.cooldown = 4.0
			s.color = Color(0.6, 0.85, 1.0)
			s.blurb = "A cone of cold: light damage and a stack of Chill for %d s (three stacks Numb them)." % roundi(s.status_secs)
		&"maelstrom":   # step 548, the learned spells (LEARNED_SPELLS), to the end
			s.display_name = "Maelstrom"
			s.shape = SpellDef.Shape.BURST
			s.element = Enums.Element.WATER
			s.status = Enums.Status.CHILL
			s.status_chance = 1.0
			s.stacks = true
			s.pull = 4.0
			s.range = 10.0
			s.radius = 4.5
			s.cast_time = 0.5
			s.cooldown = 6.0
			s.color = Color(0.4, 0.75, 1.0)
			s.blurb = "A whirl of water on the enemy you face: drags everything within %.1f m to its middle, with a stack of Chill each. Bosses don't budge. Power ×%.1f." % [s.radius, s.mult]
		&"rot_cloud":
			s.display_name = "Rot Cloud"
			s.shape = SpellDef.Shape.CLOUD
			s.element = Enums.Element.DARK
			s.status = Enums.Status.POISON
			s.status_chance = 1.0
			s.stacks = true
			s.range = 10.0
			s.radius = 3.0
			s.duration = 6.0
			s.cast_time = 0.5
			s.cooldown = 8.0
			s.color = Color(0.5, 0.82, 0.42)
			s.blurb = "A cloud that lies on the ground for %d s. It hits each enemy once (power ×%.1f) and adds a stack of Poison every second they stay." % [roundi(s.duration), s.mult]
		&"chain_spark":
			s.display_name = "Chain Spark"
			s.shape = SpellDef.Shape.CHAIN
			s.element = Enums.Element.THUNDER
			s.status = Enums.Status.SHOCK
			s.status_chance = 1.0
			s.stacks = true
			s.range = 12.0
			s.radius = 5.0
			s.cast_time = 0.4
			s.cooldown = 1.5
			s.color = Color(1.0, 0.92, 0.35)
			s.blurb = "Lightning that jumps between up to %d enemies, %d%% weaker each time, with a stack of Shock each. Power ×%.1f." % [Tuning.CHAIN_TARGETS, roundi((1.0 - Tuning.CHAIN_FALLOFF) * 100), s.mult]
		&"falling_star":
			s.display_name = "Falling Star"
			s.shape = SpellDef.Shape.STAR
			s.element = Enums.Element.DARK
			s.range = 12.0
			s.radius = 2.4
			s.cast_time = 0.6
			s.cooldown = 8.0
			s.color = Color(0.7, 0.55, 1.0)
			s.blurb = "A star that lands %d s later where the enemy you face stood, for power ×%.1f. Best on something big, stunned or bound." % [roundi(Tuning.STAR_FALL_SECS), s.mult]
		&"stoneward":
			s.display_name = "Stoneward"
			s.shape = SpellDef.Shape.WARD
			s.element = Enums.Element.GROUND
			s.duration = 12.0
			s.cast_time = 0.45
			s.cooldown = 20.0
			s.color = Color(0.85, 0.72, 0.5)
			s.blurb = "A barrier that takes the next blows for you, for up to %d s. It grows with WIS, cast tech and max HP, and never adds to another barrier: the bigger one counts." % roundi(s.duration)
		&"war_chant":
			s.display_name = "War Chant"
			s.shape = SpellDef.Shape.BUFF
			s.buff = &"war"
			s.amount = Tuning.SPELL_WAR_CHANT
			s.duration = 12.0
			s.cast_time = 0.45
			s.cooldown = 20.0
			s.color = Color(1.0, 0.8, 0.4)
			s.blurb = "+%d%% weapon and spell damage for %d s." % [roundi(s.amount * 100), roundi(s.duration)]
		&"mending_ring":
			s.display_name = "Mending Ring"
			s.shape = SpellDef.Shape.MEND_ZONE
			s.radius = 3.0
			s.duration = 8.0
			s.power = Tuning.SPELL_MEND_POWER
			s.cast_time = 0.5
			s.cooldown = 12.0
			s.color = Color(0.5, 1.0, 0.68)
			s.blurb = "A ring at your feet that heals you every second you stand in it, for %d s: %d%% of a Minor Mend if you stay to the end." % [roundi(s.duration), roundi(Tuning.RING_OF_MEND * 100)]
		&"dread_howl":
			s.display_name = "Dread Howl"
			s.shape = SpellDef.Shape.HOWL
			s.element = Enums.Element.DARK
			s.status = Enums.Status.WEAKEN
			s.duration = 8.0
			s.radius = 6.0
			s.cast_time = 0.45
			s.cooldown = 10.0
			s.color = Color(0.72, 0.68, 0.85)
			s.blurb = "Weakens every enemy within %d m for %d s: they deal %d%% less damage." % [roundi(s.radius), roundi(s.duration), roundi((1.0 - float(Tuning.STATUSES[Enums.Status.WEAKEN].dealt)) * 100)]
	return s


## Every utility spell gear can grant (SpellGrants); a saved id that isn't here loads as none.
const UTILITY_SPELLS: Array[StringName] = [&"guard_up", &"quickstep", &"root_snare", &"purge", &"frost_breath"]
## Step 548: spells you learn for good, whatever your form (SpellGrants.LEARNED says where).
const LEARNED_SPELLS: Array[StringName] = [&"maelstrom", &"stoneward", &"rot_cloud", &"mending_ring", &"chain_spark", &"war_chant", &"falling_star", &"dread_howl"]


## Enemy roster (GDD 08). role: melee / caster / ranged / support. radius: the collision capsule;
## hit (optional): how far from its centre it can be hit, where the model is wider than the capsule
## (a shell, wings); both grow with the variant's size. height (optional): its body's height where
## it's taller than 1.2 + radius (the commander). Checked by tools/hitbox_audit.gd.
const ENEMIES := {
	"Gristlehop":   {"role": "melee", "element": Enums.Element.NEUTRAL,
		"stats": [60, 0, 22, 40, 30, 10, 60], "growth": [9, 0, 2.2, 2.0, 1.5, 0.5, 1.0],
		"color": Color(0.55, 0.53, 0.33), "speed": 4.2, "radius": 0.45},
	"Rustcarapace": {"role": "melee", "element": Enums.Element.GROUND,
		"stats": [120, 0, 28, 70, 35, 10, 30], "growth": [16, 0, 2.6, 3.2, 1.8, 0.5, 0.6],
		"color": Color(0.6, 0.4, 0.22), "speed": 2.6, "radius": 0.7, "hit": 0.8},
	"Mirebulb":     {"role": "caster", "element": Enums.Element.WATER,
		"stats": [70, 40, 18, 35, 50, 30, 45], "growth": [10, 3, 1.8, 1.8, 2.2, 2.0, 0.8],
		"color": Color(0.24, 0.52, 0.44), "speed": 2.4, "radius": 0.5},
	"Stormwing":    {"role": "ranged", "element": Enums.Element.THUNDER,
		"stats": [55, 0, 24, 30, 30, 10, 80], "growth": [8, 0, 2.2, 1.5, 1.5, 0.5, 1.4],
		"color": Color(0.53, 0.55, 0.6), "speed": 4.6, "radius": 0.4, "hit": 0.7},
	"Hexlantern":   {"role": "support", "element": Enums.Element.DARK,
		"stats": [65, 60, 14, 35, 55, 35, 50], "growth": [9, 4, 1.4, 1.8, 2.4, 2.2, 0.9],
		"color": Color(0.38, 0.3, 0.48), "speed": 3.0, "radius": 0.45},
	# The first commander (GDD 17 C): leads a squad, gives orders, plants banners, throws sigils.
	"Warcaller":    {"role": "commander", "element": Enums.Element.GROUND,
		"stats": [150, 40, 26, 55, 45, 30, 40], "growth": [18, 2, 2.4, 2.6, 2.0, 1.5, 0.7],
		"color": Color(0.44, 0.38, 0.29), "speed": 3.3, "radius": 0.42, "height": 2.3, "reward": 2.0},
	# Step 67 (GDD 17 C): the commander's underlings. Low HP and damage; each comes with a commander.
	"Warden":       {"role": "support", "element": Enums.Element.NEUTRAL,
		"stats": [45, 30, 10, 28, 30, 30, 55], "growth": [6, 3, 1.0, 1.5, 1.5, 1.5, 0.8],
		"color": Color(0.94, 0.73, 0.36), "speed": 3.2, "radius": 0.32, "height": 1.7, "reward": 1.2},
	"Mender":       {"role": "support", "element": Enums.Element.GROUND,
		"stats": [50, 40, 8, 28, 40, 40, 45], "growth": [7, 3, 0.8, 1.5, 2.0, 2.0, 0.8],
		"color": Color(0.45, 0.7, 0.4), "speed": 3.0, "radius": 0.5, "height": 1.6, "reward": 1.2},
	# Step 38 (GDD 17 F): the emerger travels under the ground as a ripple (it can't be hit
	# there), bursts up under you, bites and sinks again; speed is its pace under the ground.
	"Siltmaw":      {"role": "melee", "element": Enums.Element.GROUND,
		"stats": [85, 0, 26, 45, 30, 10, 45], "growth": [12, 0, 2.4, 2.2, 1.5, 0.5, 0.8],
		"color": Color(0.7, 0.58, 0.4), "speed": 5.0, "radius": 0.55, "hit": 0.65, "height": 1.7},
	# A rooted reed clump: it never moves, lashes a cone in front and throws thorn fans.
	"Reedlash":     {"role": "ranged", "element": Enums.Element.WATER,
		"stats": [75, 20, 22, 40, 35, 15, 30], "growth": [11, 1, 2.2, 2.0, 1.6, 1.0, 0.6],
		"color": Color(0.45, 0.55, 0.28), "speed": 0.0, "radius": 0.5, "height": 1.9},
	# Step 39 (GDD 17 F): the guard brute. Its big front claw blocks blows from the front (like a
	# raised shield); its slam can be parried and leaves the claw stuck, its front open.
	"Brinecrab Sentinel": {"role": "melee", "element": Enums.Element.WATER,
		"stats": [140, 0, 30, 75, 40, 10, 25], "growth": [18, 0, 2.7, 3.4, 2.0, 0.5, 0.5],
		"color": Color(0.36, 0.48, 0.5), "speed": 2.2, "radius": 0.9, "hit": 1.05, "height": 1.9, "reward": 1.3},
	# The swarm flyer: weak gull-raptors in flocks of 5-7 that rake down one at a time.
	"Gullrake":     {"role": "ranged", "element": Enums.Element.NEUTRAL,
		"stats": [32, 0, 16, 18, 18, 5, 85], "growth": [5, 0, 1.5, 1.0, 1.0, 0.3, 1.4],
		"color": Color(0.82, 0.82, 0.78), "speed": 4.8, "radius": 0.42, "hit": 0.55, "reward": 0.45},
	# Step 40 (GDD 17 F): the mimic. A hermit in a barnacled urn, waiting among real urns in
	# branches and treasure rooms; it sprays a water jet down a line and clams up when pressed.
	# It drops what a chest would (the scene rolls it), on top of its own rewards.
	"Tidepot":      {"role": "ranged", "element": Enums.Element.WATER,
		"stats": [90, 20, 24, 50, 40, 12, 35], "growth": [12, 1, 2.3, 2.6, 1.8, 0.8, 0.6],
		"color": Color(0.58, 0.44, 0.31), "speed": 2.6, "radius": 0.45, "hit": 0.48, "height": 1.4, "reward": 1.5},
	# Step 127 (PLAN-region2): new kinds, region 2's. The Gloomtoad is its brute (a swamp toad that
	# leaps onto a marked shadow, leaves toxic pools and drags you in with its tongue); the
	# Leechling its swarm (a small leech that hatches from egg clusters and latches on).
	"Gloomtoad":    {"role": "melee", "element": Enums.Element.DARK,
		"stats": [175, 0, 32, 66, 40, 12, 26], "growth": [20, 0, 2.9, 3.6, 2.1, 0.6, 0.5],
		"color": Color(0.32, 0.38, 0.2), "speed": 2.4, "radius": 0.85, "hit": 1.0, "height": 1.7, "reward": 1.5},
	# The Matriarch's brood (step 289): a small toad that hops in, bites a little and slows you.
	"Brood Frog":   {"role": "melee", "element": Enums.Element.DARK,
		"stats": [26, 0, 12, 12, 12, 4, 70], "growth": [3.5, 0, 1.2, 0.7, 0.7, 0.2, 1.0],
		"color": Color(0.34, 0.42, 0.2), "speed": 4.4, "radius": 0.42, "height": 0.8, "reward": 0.0},
	"Leechling":    {"role": "melee", "element": Enums.Element.DARK,
		"stats": [28, 0, 14, 14, 14, 4, 78], "growth": [4, 0, 1.4, 0.8, 0.8, 0.2, 1.2],
		"color": Color(0.42, 0.27, 0.35), "speed": 4.2, "radius": 0.45, "height": 0.95, "reward": 0.35},
	# Step 128 (PLAN-region2): the Rootstalker, region 2's emerger: a stalking tangle of roots that
	# runs under the ground as a ridge and snares your feet (Bind) so its pack can pile in.
	"Rootstalker":  {"role": "melee", "element": Enums.Element.GROUND,
		"stats": [95, 0, 27, 48, 32, 10, 48], "growth": [13, 0, 2.5, 2.3, 1.6, 0.5, 0.8],
		"color": Color(0.36, 0.27, 0.17), "speed": 5.5, "radius": 0.55, "height": 1.5, "reward": 1.1},
	# Step 305 (PLAN-region4 R4-09): the three Royal guards. Sun, Moon and Star, one per sanctum.
	# The Dawn Lion pounces and its glare heats you; the Tidemoth pulses gravity rings; the Starstag
	# links star nodes with constellation lines.
	"Dawn Lion":    {"role": "melee", "element": Enums.Element.FIRE,
		"stats": [210, 0, 36, 64, 44, 14, 40], "growth": [24, 0, 3.2, 3.4, 2.2, 0.7, 0.6],
		"color": Color(0.86, 0.62, 0.26), "speed": 3.6, "radius": 0.8, "hit": 0.95, "height": 1.6, "reward": 1.8},
	"Tidemoth":     {"role": "ranged", "element": Enums.Element.WATER,
		"stats": [120, 30, 26, 46, 52, 14, 46], "growth": [14, 1.5, 2.4, 2.2, 2.6, 0.8, 0.7],
		"color": Color(0.62, 0.58, 0.82), "speed": 3.2, "radius": 0.5, "hit": 0.9, "height": 1.9, "reward": 1.6},
	"Starstag":     {"role": "ranged", "element": Enums.Element.THUNDER,
		"stats": [190, 20, 32, 60, 50, 14, 38], "growth": [22, 1, 3.0, 3.2, 2.6, 0.8, 0.6],
		"color": Color(0.74, 0.8, 0.9), "speed": 2.8, "radius": 0.55, "hit": 0.62, "height": 2.9, "reward": 1.8},
	# Step 221 (PLAN-region3 R3-05): region 3's first two robots. The Sentry is a rooted security
	# turret (a laser sight line that locks and fires a heavy shot, plated in front, soft behind);
	# the Bulwark a loader mech with a front shield, four plates, a ground-pound and a charge.
	"Sentry":       {"role": "ranged", "element": Enums.Element.THUNDER,
		"stats": [110, 0, 34, 70, 36, 10, 30], "growth": [14, 0, 2.7, 2.6, 1.8, 0.6, 0.5],
		"color": Color(0.46, 0.55, 0.5), "speed": 0.0, "radius": 0.58, "height": 1.9, "reward": 1.5},
	"Bulwark":      {"role": "melee", "element": Enums.Element.NEUTRAL,
		"stats": [210, 0, 36, 92, 40, 8, 22], "growth": [24, 0, 3.0, 3.8, 2.1, 0.5, 0.5],
		"color": Color(0.44, 0.52, 0.46), "speed": 2.3, "radius": 0.95, "hit": 1.1, "height": 2.3, "reward": 2.0},
	# Step 225 (PLAN-region3 R3-06): the Overseer, region 3's commander (a hovering command drone), and
	# the two drones it brings in place of a Warden or Mender: the Guard Drone shields it, the Repair
	# Drone heals its squad. All robots (plates, wrecks); only the Overseer reboots wrecks.
	"Overseer":     {"role": "commander", "element": Enums.Element.THUNDER,
		"stats": [175, 30, 32, 70, 52, 30, 52], "growth": [21, 2, 2.8, 3.1, 2.3, 1.5, 0.8],
		"color": Color(0.5, 0.56, 0.52), "speed": 3.4, "radius": 0.45, "height": 1.7, "reward": 2.6},
	"Guard Drone":  {"role": "support", "element": Enums.Element.THUNDER,
		"stats": [55, 30, 12, 32, 32, 30, 60], "growth": [7, 3, 1.2, 1.7, 1.6, 1.5, 0.9],
		"color": Color(0.58, 0.5, 0.3), "speed": 3.4, "radius": 0.6, "height": 1.2, "reward": 1.2},
	"Repair Drone": {"role": "support", "element": Enums.Element.THUNDER,
		"stats": [58, 40, 9, 32, 42, 42, 50], "growth": [7.5, 3, 0.9, 1.7, 2.1, 2.1, 0.9],
		"color": Color(0.4, 0.58, 0.5), "speed": 3.2, "radius": 0.4, "height": 1.2, "reward": 1.2},
	# Step 125 (PLAN-region2): evolved kinds (EnemyProfiles `base`), region 2's. Each sits above
	# its parent: about +20% stats and growth, its own element, colour and model.
	# Sporewing (evolved Stormwing): a fungal flyer whose dive sows spore bombs.
	"Sporewing":    {"role": "ranged", "element": Enums.Element.DARK,
		"stats": [66, 0, 28, 34, 34, 12, 82], "growth": [9.5, 0, 2.6, 1.8, 1.8, 0.6, 1.4],
		"color": Color(0.52, 0.46, 0.54), "speed": 4.6, "radius": 0.4, "hit": 0.7, "reward": 1.2},
	# Hollowstump (evolved Tidepot): a grub in a rotten stump among real stumps; spits poison and
	# binds you with roots.
	"Hollowstump":  {"role": "ranged", "element": Enums.Element.DARK,
		"stats": [108, 20, 28, 58, 44, 14, 35], "growth": [14.5, 1, 2.7, 3.0, 2.1, 0.9, 0.6],
		"color": Color(0.45, 0.34, 0.24), "speed": 2.6, "radius": 0.45, "hit": 0.5, "height": 1.4, "reward": 1.7},
	# Bogmarshal (evolved Warcaller): a mud-caked commander that sinks its squad and sows spores.
	"Bogmarshal":   {"role": "commander", "element": Enums.Element.DARK,
		"stats": [180, 40, 31, 66, 54, 36, 42], "growth": [21.5, 2, 2.9, 3.1, 2.4, 1.8, 0.7],
		"color": Color(0.36, 0.38, 0.26), "speed": 3.3, "radius": 0.40, "height": 2.4, "reward": 2.6},
	# Step 222 (PLAN-region3 R3-07): the evolved experiments, region 3's. Each sits about +20% above its
	# region 2 parent (the Gloomtoad, Leechling and Rootstalker), Thunder in place of Dark/Ground.
	# Voltoad: a charged toad whose flop leaves a shock puddle. Splicerling: a spliced leech that drains MP.
	# Cablestalker: a stalker that runs the floor conduits and snares with a cable.
	"Voltoad":      {"role": "melee", "element": Enums.Element.THUNDER,
		"stats": [210, 0, 38, 79, 48, 14, 26], "growth": [24, 0, 3.5, 4.3, 2.5, 0.7, 0.5],
		"color": Color(0.22, 0.46, 0.5), "speed": 2.4, "radius": 0.85, "hit": 1.0, "height": 1.7, "reward": 1.8},
	"Splicerling":  {"role": "melee", "element": Enums.Element.THUNDER,
		"stats": [34, 0, 17, 17, 17, 5, 78], "growth": [4.8, 0, 1.7, 1.0, 1.0, 0.25, 1.2],
		"color": Color(0.3, 0.55, 0.6), "speed": 4.2, "radius": 0.45, "height": 0.95, "reward": 0.42},
	"Cablestalker": {"role": "melee", "element": Enums.Element.THUNDER,
		"stats": [114, 0, 32, 58, 38, 12, 48], "growth": [15.6, 0, 3.0, 2.8, 1.9, 0.6, 0.8],
		"color": Color(0.3, 0.34, 0.42), "speed": 5.5, "radius": 0.55, "height": 1.5, "reward": 1.3},
	# Step 304 (PLAN-region4 R4-07): Ascended batch 2, region 4's. Each sits about +20% above its parent
	# (Sporewing, Bogmarshal, Splicerling), with its own element and model under gold-white star seams.
	# Aurorawing: draws aurora curtains. Zenith Marshal: plants an aspect banner. Starmote: flares when a mote dies.
	"Aurorawing":   {"role": "ranged", "element": Enums.Element.WATER,
		"stats": [79, 0, 34, 41, 41, 14, 86], "growth": [11.4, 0, 3.1, 2.2, 2.2, 0.7, 1.5],
		"color": Color(0.62, 0.78, 0.86), "speed": 4.8, "radius": 0.4, "hit": 0.7, "reward": 1.45},
	"Zenith Marshal": {"role": "commander", "element": Enums.Element.FIRE,
		"stats": [216, 48, 37, 79, 65, 43, 44], "growth": [25.8, 2.4, 3.5, 3.7, 2.9, 2.2, 0.7],
		"color": Color(0.8, 0.72, 0.5), "speed": 3.4, "radius": 0.40, "height": 2.4, "reward": 3.1},
	"Starmote":     {"role": "melee", "element": Enums.Element.NEUTRAL,
		"stats": [41, 0, 20, 20, 20, 6, 80], "growth": [5.8, 0, 2.0, 1.2, 1.2, 0.3, 1.2],
		"color": Color(0.82, 0.8, 0.9), "speed": 4.3, "radius": 0.45, "height": 0.95, "reward": 0.5},
	# Step 312 (PLAN-region4 R4-08): Ascended batch 3, about +20% over Voltoad, Cablestalker and Sentry.
	# Comet Toad: drops as a comet and leaves a crater anchor. Voidstalker: drags you toward an edge, never off it.
	# Prism Sentry: a beam that bounces off mirrors.
	"Comet Toad":   {"role": "melee", "element": Enums.Element.FIRE,
		"stats": [252, 0, 45, 95, 58, 17, 30], "growth": [28.8, 0, 4.2, 5.2, 3.0, 0.8, 0.6],
		"color": Color(0.5, 0.42, 0.62), "speed": 2.6, "radius": 0.85, "hit": 1.0, "height": 1.7, "reward": 2.3},
	"Voidstalker":  {"role": "melee", "element": Enums.Element.DARK,
		"stats": [137, 0, 38, 70, 46, 14, 52], "growth": [18.7, 0, 3.6, 3.4, 2.3, 0.7, 0.9],
		"color": Color(0.36, 0.34, 0.52), "speed": 5.8, "radius": 0.55, "height": 1.5, "reward": 1.7},
	"Prism Sentry": {"role": "ranged", "element": Enums.Element.NEUTRAL,
		"stats": [132, 0, 41, 84, 43, 12, 30], "growth": [16.8, 0, 3.2, 3.1, 2.2, 0.7, 0.5],
		"color": Color(0.72, 0.78, 0.86), "speed": 0.0, "radius": 0.58, "height": 1.9, "reward": 1.9},
	# Step 311 (PLAN-region4 R4-06): Ascended batch 1, region 4's, about +20% above their parents (Siltmaw,
	# Brinecrab Sentinel, Gullrake), each with its own element and model under gold-white star seams.
	# Cloudmaw: breaches through an isle's edge. Starshell Sentinel: a shell that reflects shots. Skyrake: crossing dives.
	"Cloudmaw":     {"role": "melee", "element": Enums.Element.WATER,
		"stats": [102, 0, 31, 54, 36, 12, 54], "growth": [14.4, 0, 2.9, 2.6, 1.8, 0.6, 1.0],
		"color": Color(0.8, 0.84, 0.9), "speed": 5.0, "radius": 0.55, "hit": 0.65, "height": 1.7, "reward": 1.35},
	"Starshell Sentinel": {"role": "melee", "element": Enums.Element.THUNDER,
		"stats": [168, 0, 36, 90, 48, 12, 30], "growth": [21.6, 0, 3.2, 4.1, 2.4, 0.6, 0.6],
		"color": Color(0.62, 0.68, 0.8), "speed": 2.2, "radius": 0.9, "hit": 1.05, "height": 1.9, "reward": 1.6},
	"Skyrake":      {"role": "ranged", "element": Enums.Element.THUNDER,
		"stats": [38, 0, 19, 22, 22, 6, 100], "growth": [6.0, 0, 1.8, 1.2, 1.2, 0.4, 1.7],
		"color": Color(0.86, 0.9, 0.96), "speed": 4.8, "radius": 0.42, "hit": 0.55, "reward": 0.55},
	# The Leviathan's brood (GDD 18): a pup rises from an empty well at every 20% of its health.
	"Spout Pup":    {"role": "ranged", "element": Enums.Element.WATER,
		"stats": [70, 0, 26, 40, 30, 8, 30], "growth": [9, 0, 2.2, 2.0, 1.5, 0.5, 0.5],
		"color": Color(0.16, 0.42, 0.42), "speed": 0.0, "radius": 1.15, "hit": 1.15, "height": 2.4, "reward": 0.4},
}

## Mini-bosses and bosses (GDD 08/09): the Drowned Spire's, then Blightroot Hollow's Thornwarden
## (step 149). "reward" stacks on the variant reward.
const BOSSES := {
	"Thornwarden":     {"role": "melee", "element": Enums.Element.GROUND, "boss": "mini_boss",
		"stats": [1300, 0, 30, 90, 55, 20, 35], "growth": [110, 0, 2.8, 3.6, 2.4, 1.0, 0.7],
		"color": Color(0.36, 0.28, 0.18), "speed": 2.4, "radius": 1.0, "hit": 1.05, "height": 3.0, "reward": 10.0},
	"Sluiceguard":     {"role": "melee", "element": Enums.Element.WATER, "boss": "mini_boss",
		"stats": [1300, 0, 30, 85, 60, 20, 40], "growth": [110, 0, 2.8, 3.5, 2.5, 1.0, 0.8],
		"color": Color(0.33, 0.45, 0.5), "speed": 2.8, "radius": 1.26, "hit": 1.33, "height": 2.94, "reward": 10.0},
	# Step 246 (R3-15): the Crucible's first mini-boss, a grafted Gristlehop out of a tank: soft and fast
	# (an experiment: Burn x1.5); PatientNine drives its pipe run, pounce chain and graft surge. Step 651: Strength x1.6 (was 32, +3.0).
	"Patient Nine":    {"role": "melee", "element": Enums.Element.THUNDER, "boss": "mini_boss",
		"stats": [1150, 0, 51, 72, 44, 18, 60], "growth": [100, 0, 4.8, 2.9, 1.8, 0.9, 1.0],
		"color": Color("f8dccd"), "speed": 4.6, "radius": 0.9, "hit": 1.2, "height": 3.3, "reward": 10.0},
	# Step 249 (R3-15b): the Crucible's second mini-boss, a security mech twice a Bulwark's size (robot family:
	# plates, Shock short-circuits it); Custodian drives its Lockdown, sweep and vent. Step 651: Strength x1.6 (was 34, +2.9).
	"Custodian":       {"role": "melee", "element": Enums.Element.THUNDER, "boss": "mini_boss",
		"stats": [1350, 0, 54, 100, 50, 14, 24], "growth": [115, 0, 4.6, 3.8, 2.2, 0.7, 0.6],
		"color": Color(0.4, 0.46, 0.43), "speed": 2.4, "radius": 1.85, "hit": 1.95, "height": 4.6, "reward": 10.0},
	"Spire Leviathan": {"role": "boss", "element": Enums.Element.WATER, "boss": "boss",
		"stats": [3400, 100, 34, 80, 70, 40, 30], "growth": [240, 5, 3.2, 3.0, 3.0, 2.0, 0.5],
		"color": Color(0.14, 0.33, 0.34), "speed": 0.0, "radius": 1.3, "reward": 30.0},
	# Step 156 (plan row 137): Blightroot Hollow's boss, a colossal toad queen with a venom sac on
	# her back (GloamMatriarch drives herself; GDD 18). Never walks: she leaps.
	"Gloam Matriarch": {"role": "boss", "element": Enums.Element.DARK, "boss": "boss",
		"stats": [3900, 100, 36, 84, 72, 42, 30], "growth": [250, 5, 3.3, 3.1, 3.0, 2.0, 0.5],
		"color": Color(0.3, 0.36, 0.18), "speed": 0.0, "radius": 2.7, "hit": 3.1, "height": 5.0, "reward": 30.0},
	# Step 247 (R3-16): the Crucible's boss, a grafted creature in a containment harness mech; SpecimenZero drives
	# its sweep, vents, lunge, array and the Breach's prisms. A step up from the Matriarch in what it asks, not in stats
	# (D12): her row, unchanged.
	"Specimen Zero":   {"role": "boss", "element": Enums.Element.THUNDER, "boss": "boss",
		"stats": [3900, 100, 36, 84, 72, 42, 30], "growth": [250, 5, 3.3, 3.1, 3.0, 2.0, 0.5],
		"color": Color(0.46, 0.33, 0.38), "speed": 0.0, "radius": 1.6, "hit": 1.9, "height": 5.4, "reward": 30.0},
	# Step 329 (R4-16): the Dawn Sanctum's Royal, a great winged lion with a corona mane; Solarch drives its Corona Beam,
	# Sunfall Pounce and Glare. Specimen Zero's row, harder through Tuning.SOL_* (HP and damage: at least 1.3x).
	"Solarch":         {"role": "boss", "element": Enums.Element.FIRE, "boss": "boss",
		"stats": [3900, 100, 36, 84, 72, 42, 30], "growth": [250, 5, 3.3, 3.1, 3.0, 2.0, 0.5],
		"color": Color("ac7c30"), "speed": 0.0, "radius": 2.7, "hit": 3.1, "height": 4.2, "reward": 30.0},
	# Step 427 (PLAN-knellborn): the Knellborn under the Drowned Spire, a colossal hermit crab in a piece of the great bell; Tolmarrow
	# drives it. Specimen Zero's row, scaled by Tuning.KB_*.
	"Tolmarrow":       {"role": "boss", "element": Enums.Element.WATER, "boss": "boss",
		"stats": [3900, 100, 36, 84, 72, 42, 30], "growth": [250, 5, 3.3, 3.1, 3.0, 2.0, 0.5],
		"color": Color(0.3, 0.42, 0.42), "speed": 0.0, "radius": 2.6, "hit": 3.0, "height": 5.6, "reward": 36.0},
	# Step 435 (GDD 20): the Drowned Gate's boss, a blind burrower with the miners' great lamps on its back; LodeWarden drives it.
	# Specimen Zero's row, scaled by Tuning.LW_*.
	"Lode Warden":     {"role": "boss", "element": Enums.Element.GROUND, "boss": "boss",
		"stats": [3900, 100, 36, 84, 72, 42, 30], "growth": [250, 5, 3.3, 3.1, 3.0, 2.0, 0.5],
		"color": Color("b8b4a4"), "speed": 0.0, "radius": 2.8, "hit": 3.5, "height": 4.0, "reward": 30.0},
	# Step 474 (GDD 20): the endless Deep's colossus, a cave angler that eats light; Wickgulper drives it. The Custodian's row, scaled by Tuning.WG_*.
	"Wickgulper":      {"role": "melee", "element": Enums.Element.DARK, "boss": "mini_boss",
		"stats": [1350, 0, 34, 76, 50, 26, 30], "growth": [115, 0, 3.1, 3.0, 2.2, 1.2, 0.5],
		"color": Color("c4b9ac"), "speed": 0.0, "radius": 2.0, "hit": 2.9, "height": 4.0, "reward": 12.0},
	# Step 434 (PLAN-knellborn row K2): the Knellborn under Blightroot Hollow, a colossal rotting ram with its piece of the bell yoked on its shoulders;
	# Bellwether drives it. Tolmarrow's row.
	"Bellwether":      {"role": "boss", "element": Enums.Element.DARK, "boss": "boss",
		"stats": [3900, 100, 36, 84, 72, 42, 30], "growth": [250, 5, 3.3, 3.1, 3.0, 2.0, 0.5],
		"color": Color("494341"), "speed": 0.0, "radius": 2.8, "hit": 3.1, "height": 5.6, "reward": 36.0},
	# Step 438 (PLAN-knellborn row K3): the Knellborn under the Crucible, a scorpion of iron with its piece of the bell in its back and a hammer
	# for a tail; Klaxon drives it. Tolmarrow's row.
	"Klaxon":          {"role": "boss", "element": Enums.Element.THUNDER, "boss": "boss",
		"stats": [3900, 100, 36, 84, 72, 42, 30], "growth": [250, 5, 3.3, 3.1, 3.0, 2.0, 0.5],
		"color": Color(0.5, 0.48, 0.48), "speed": 0.0, "radius": 2.5, "hit": 2.9, "height": 5.6, "reward": 36.0},
	# Step 445 (PLAN-knellborn row K4): the Knellborn under the Orrery Citadel, a night bat that is a bell with its wings shut; Vesper drives it.
	# Tolmarrow's row.
	"Vesper":          {"role": "boss", "element": Enums.Element.NEUTRAL, "boss": "boss",
		"stats": [3900, 100, 36, 84, 72, 42, 30], "growth": [250, 5, 3.3, 3.1, 3.0, 2.0, 0.5],
		"color": Color(0.36, 0.38, 0.56), "speed": 0.0, "radius": 2.2, "hit": 3.9, "height": 5.6, "reward": 36.0},
	# Step 331 (R4-20): the Starfall Sanctum's Royal, a stag whose body is a constellation; Astrarch drives its Royal kit
	# moves. Specimen Zero's row (its HP and blows are scaled by Tuning.AS_*, at least 1.3x Zero's).
	"Astrarch":        {"role": "boss", "element": Enums.Element.THUNDER, "boss": "boss",
		"stats": [3900, 100, 36, 84, 72, 42, 30], "growth": [250, 5, 3.3, 3.1, 3.0, 2.0, 0.5],
		"color": Color(0.42, 0.5, 0.72), "speed": 0.0, "radius": 2.4, "hit": 2.6, "height": 7.0, "reward": 30.0},
	# Step 330 (R4-18): the Moon Royal over the Moonwell Sanctum; Lunarch drives its wells, rings and Mirror Phase. A
	# Royal is 1.3x Specimen Zero (Tuning.LUNARCH_HP_MULT on the same HP row; strength x1.3), Water.
	# Step 334 (R4-22): the master of the Orrery Citadel; ZenithSovereign borrows the Royals' kit moves. Specimen Zero's row, scaled
	# by Tuning.ZS_* (HP x7.5 = 3x Zero's, blows x1.6).
	"Zenith Sovereign": {"role": "boss", "element": Enums.Element.NEUTRAL, "boss": "boss",
		"stats": [3900, 100, 40, 84, 72, 42, 30], "growth": [250, 5, 3.6, 3.1, 3.0, 2.0, 0.5],
		"color": Color(0.95, 0.88, 0.62), "speed": 0.0, "radius": 1.65, "hit": 2.0, "height": 11.0, "reward": 60.0},
	"Lunarch":         {"role": "boss", "element": Enums.Element.WATER, "boss": "boss",
		"stats": [3900, 100, 47, 84, 72, 42, 30], "growth": [250, 5, 4.3, 3.1, 3.0, 2.0, 0.5],
		"color": Color(0.5, 0.52, 0.78), "speed": 0.0, "radius": 2.4, "hit": 3.4, "height": 5.6, "reward": 40.0},
}


static func enemy_data(kind: String) -> Dictionary:
	return ENEMIES[kind] if ENEMIES.has(kind) else BOSSES[kind]


## The right node for an enemy kind (bosses have their own brains).
static func make_enemy(kind: String) -> Enemy:
	match kind:
		"Sluiceguard": return Sluiceguard.new()
		"Thornwarden": return Thornwarden.new()
		"Patient Nine": return PatientNine.new()
		"Custodian": return Custodian.new()
		"Spire Leviathan": return SpireLeviathan.new()
		"Gloam Matriarch": return GloamMatriarch.new()
		"Specimen Zero": return SpecimenZero.new()
		"Solarch": return Solarch.new()
		"Astrarch": return Astrarch.new()
		"Tolmarrow": return Tolmarrow.new()
		"Lode Warden": return LodeWarden.new()
		"Wickgulper": return Wickgulper.new()
		"Bellwether": return Bellwether.new()
		"Klaxon": return Klaxon.new()
		"Vesper": return Vesper.new()
		"Lunarch": return Lunarch.new()
		"Zenith Sovereign": return ZenithSovereign.new()
		"Spout Pup": return SpoutPup.new()
	return Enemy.new()


# --- Armor (GDD 06): cores and boards, stats at Alpha ------------------------------

const ARMOR_FAMILIES := [
	"Bark Plate", "Tide Mail", "Cinder Coat", "Scout Board", "Sage Board", "Bulwark Board",
	"Storm Harness",
	"Gloam Shroud",
	"Bloodrust Cage",
	"Catalyst Board",
	"Siege Board",
	"Longsight Board",
]
## Step 128: each family's lean (the stats its bonus affixes favour, Tuning.AFFIX_FAMILY_LEAN).
const ARMOR_LEAN := {
	"Bark Plate": [Enums.Stat.HP, Enums.Stat.DEF], "Tide Mail": [Enums.Stat.MP, Enums.Stat.SPI],
	"Cinder Coat": [Enums.Stat.STR], "Scout Board": [Enums.Stat.SPD],
	"Sage Board": [Enums.Stat.MP, Enums.Stat.WIS], "Bulwark Board": [Enums.Stat.HP, Enums.Stat.DEF],
	"Storm Harness": [Enums.Stat.STR, Enums.Stat.SPD],
	"Gloam Shroud": [Enums.Stat.HP, Enums.Stat.SPI],
	"Bloodrust Cage": [Enums.Stat.HP, Enums.Stat.STR],   # step 724: HP feeds its signature
	"Catalyst Board": [Enums.Stat.SPI, Enums.Stat.WIS],
	"Siege Board": [Enums.Stat.STR, Enums.Stat.DEF],
	"Longsight Board": [Enums.Stat.STR, Enums.Stat.SPD],
}


## Step 718: the one big number on a piece's card: what its family is for (GearItem.figure reads the key).
const ARMOR_HEADLINE := {
	"Bark Plate": "DEF", "Tide Mail": "SPI", "Cinder Coat": "STR", "Storm Harness": "CRIT", "Gloam Shroud": "HP", "Bloodrust Cage": "STR",
	"Scout Board": "HASTE", "Sage Board": "WIS", "Bulwark Board": "HP", "Catalyst Board": "SPI", "Siege Board": "CHARGE SPEED",
	"Longsight Board": "SPD",
}


## Step 128: the cores lean hard and trade off (GDD 06): Bark is the wall (DEF, almost no SPI), Tide
## the ward (SPI, little DEF), Cinder the striker (STR, middling guard).
static func armor(family: String, grade: Enums.Grade = Enums.Grade.ALPHA) -> ArmorDef:
	var a := ArmorDef.new()
	a.family = family
	a.grade = grade
	match family:
		"Bark Plate":
			a.base = StatBlock.make(30, 0, 0, 22, 2, 0, 0)   # step 724: DEF 26 before its signature
			a.base.resistances[Enums.Element.GROUND] = 50.0
		"Tide Mail":
			a.base = StatBlock.make(0, 0, 0, 6, 18, 8, 0)   # step 732: MP 15, SPI 24, WIS 0 before its signature
			a.base.resistances[Enums.Element.WATER] = 60.0
		"Cinder Coat":
			a.base = StatBlock.make(0, 0, 5, 10, 6, 0, 0)   # step 732: STR 10 before its signature
			a.base.resistances[Enums.Element.FIRE] = 60.0
		"Scout Board":
			a.slot = ArmorDef.Slot.BOARD
			a.base = StatBlock.make(0, 0, 0, 0, 0, 0, 8)
			a.haste = true
		"Sage Board":
			a.slot = ArmorDef.Slot.BOARD
			a.base = StatBlock.make(0, 15, 0, 0, 0, 8, 0)
		"Bulwark Board":
			a.slot = ArmorDef.Slot.BOARD
			a.base = StatBlock.make(32, 0, 0, 5, 0, 0, 0)   # step 724: HP 40 before its link
		"Storm Harness":   # step 510: crits
			a.base = StatBlock.make(0, 0, 4, 6, 10, 0, 4)
			a.base.resistances[Enums.Element.THUNDER] = 60.0
			a.bonus = &"crit"
		"Gloam Shroud":   # step 510: damage over time
			a.base = StatBlock.make(25, 0, 0, 6, 12, 0, 0)
			a.base.resistances[Enums.Element.DARK] = 60.0
		"Bloodrust Cage":   # step 511: low HP and charged blows; no resistance at all
			a.base = StatBlock.make(0, 0, 6, 4, 0, 0, 0)   # step 724: STR 16 before its signature
		"Catalyst Board":   # step 510: reactions
			a.slot = ArmorDef.Slot.BOARD
			a.base = StatBlock.make(0, 0, 0, 0, 6, 4, 0)   # step 733: statuses no longer last 10-16% longer; its link instead
		"Siege Board":   # step 510: charged blows
			a.slot = ArmorDef.Slot.BOARD
			a.base = StatBlock.make(0, 0, 2, 3, 0, 0, 0)   # step 724: STR 6 before its link
			a.bonus = &"charge"
		"Longsight Board":   # step 511: guns
			a.slot = ArmorDef.Slot.BOARD
			a.base = StatBlock.make(0, 0, 2, 0, 0, 0, 3)   # step 733: STR 5 before its link
			a.bonus = &"aim_speed"
	return a


# --- Disks (GDD 06) ------------------------------------------------------------------

const DISK_IDS := [&"hp_disk_a", &"mp_disk_a", &"purge_disk_a", &"cure_disk", &"gate_disk"]


static func disk(id: StringName) -> DiskDef:
	var d := DiskDef.new()
	d.id = id
	match id:
		&"hp_disk_a":
			d.display_name = "HP Disk Alpha"
			d.kind = DiskDef.Kind.HP
			d.amount = 450.0
			d.price = 500
			d.description = "Restores 450 HP"
		&"mp_disk_a":
			d.display_name = "MP Disk Alpha"
			d.kind = DiskDef.Kind.MP
			d.amount = 400.0
			d.price = 500
			d.description = "Restores 400 MP"
		&"purge_disk_a":
			d.display_name = "Purge Disk Alpha"
			d.kind = DiskDef.Kind.PURGE
			d.price = 500
			d.description = "Takes one stack off each debuff (Poison, Chill, Shock, Numb, Weaken, Exposed, Bind, Burn)"
		&"cure_disk":
			d.display_name = "Cure Disk"
			d.kind = DiskDef.Kind.CURE
			d.price = 500
			d.description = "Removes burn, bleed, poison and other statuses"
		&"glowseed":
			d.display_name = "Glowseed"
			d.kind = DiskDef.Kind.SEED
			d.description = "Throw it: lights a %d m safe circle in the Lantern Deep, then burns down" % roundi(Tuning.DEEP_SEED.radius)
		&"blast_cap":
			d.display_name = "Blast Cap"
			d.kind = DiskDef.Kind.CAP
			d.description = "Throw it in the Lantern Deep: a short fuse, then a blast that breaks cracked seams and hurts enemies, never you"
		&"gate_disk":
			d.display_name = "Gate Disk"
			d.kind = DiskDef.Kind.GATE
			d.price = 2000
			d.description = "Opens a portal to camp. Step back through it to return to this spot with your run intact (not in an ambush or a boss fight; 60 s before any disk again)"
	return d


## Chips the Chip Shop sells (Alpha only). Element and Leech chips are drop-only.
static func shop_chips() -> Array[ChipDef]:
	var out: Array[ChipDef] = []
	for f in [ChipDef.Family.POWER, ChipDef.Family.WARD, ChipDef.Family.FOCUS, ChipDef.Family.HASTE,
			ChipDef.Family.KEEN]:
		out.append(ChipDef.make(f))
	out.append(ChipDef.make(ChipDef.Family.RESIST, 0, Enums.Element.FIRE))
	out.append(ChipDef.make(ChipDef.Family.RESIST, 0, Enums.Element.WATER))
	return out


## Step 223 (R3-18): what the Chip Shop adds once the lab's machines have been met (PlayerProgress.lab_open):
## Thunder resistance, Grounding and Plate Breaker, all Alpha.
static func lab_chips() -> Array[ChipDef]:
	var out: Array[ChipDef] = []
	out.append(ChipDef.make(ChipDef.Family.RESIST, 0, Enums.Element.THUNDER))
	out.append(ChipDef.make(ChipDef.Family.TRIGGER, 0, Enums.Element.NEUTRAL, &"grounding"))
	out.append(ChipDef.make(ChipDef.Family.TRIGGER, 0, Enums.Element.NEUTRAL, &"plate_breaker"))
	return out


## The starting kit: one of each slice weapon type at Alpha, plus disks and gold.
static func starter_kit(progress: PlayerProgress) -> void:
	var inv := progress.inventory
	for fam in ["Longblade", "Double-Head Axe", "Handcannon"]:
		inv.add_gear(GearItem.of_weapon(weapon(fam), Enums.Rarity.COMMON, 1))
	inv.add_disk(disk(&"hp_disk_a"), 3)
	inv.add_disk(disk(&"gate_disk"), 1)
	progress.equipment.equip(inv.gear[0], progress)
	progress.equipment.relic = relics()[0]
	progress.gold = Tuning.START_GOLD
