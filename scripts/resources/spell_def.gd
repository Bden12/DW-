class_name SpellDef
extends Resource
## An MP spell (GDD 05).

enum Shape { PROJECTILE, BURST, HEAL,
	## Step 155 (Builds B8): utility spells. BUFF raises a stat for `duration`; SNARE inflicts `status` on
	## everything in `radius` ahead of you for `duration` seconds; PURGE strips your debuffs; CONE hits
	## and inflicts `status` in a cone `range` long.
	BUFF, SNARE, PURGE, CONE,
	## Step 539: pillars rising one after another along a line `range` long, each `radius` wide; it stops at walls.
	LINE }

## The shapes that do damage (and that a staff can charge).
const HARMFUL := [Shape.PROJECTILE, Shape.BURST, Shape.CONE, Shape.LINE]

@export var id: StringName = &""
@export var display_name: String = ""
@export var element: Enums.Element = Enums.Element.NEUTRAL
@export var shape: Shape = Shape.PROJECTILE
## Damage spells: times (WIS + part of the weapon's ATK), Tuning.SPELL_MULT. 0 = no damage.
@export var mult: float = 0.0
## HEAL: the flat part of the heal.
@export var power: float = 0.0
## MP cost as a share of the form's MP at your level (Tuning.SPELL_MP). SpellCaster.cost turns it into points.
@export var mp_share: float = 0.1
@export var cast_time: float = 0.4
@export var cooldown: float = 0.6
@export var status: Enums.Status = Enums.Status.NONE
@export var status_chance: float = 0.0
@export var projectile_speed: float = 22.0
@warning_ignore("shadowed_global_identifier")
@export var range: float = 14.0
## BURST radius, and half a LINE's width.
@export var radius: float = 3.0
## Utility spells (step 155): which buff a BUFF spell gives (&"guard" DEF, &"quickstep" SPD), how much
## (a fraction), and for how many seconds (also the SNARE's status time).
@export var buff: StringName = &""
@export var amount: float = 0.0
@export var duration: float = 0.0
## Where it comes from, for the item page and picker ("" = the form's own).
@export var blurb: String = ""
@export var color: Color = Color(1, 0.5, 0.2)
