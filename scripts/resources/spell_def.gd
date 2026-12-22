class_name SpellDef
extends Resource
## An MP spell (GDD 05).

enum Shape { PROJECTILE, BURST, HEAL,
	## Step 155 (Builds B8): utility spells. BUFF raises a stat for `duration`; SNARE inflicts `status` on
	## everything in `radius` ahead of you for `duration` seconds; PURGE strips your debuffs; CONE hits
	## and inflicts `status` in a cone `range` long.
	BUFF, SNARE, PURGE, CONE }

@export var id: StringName = &""
@export var display_name: String = ""
@export var element: Enums.Element = Enums.Element.NEUTRAL
@export var shape: Shape = Shape.PROJECTILE
@export var power: float = 40.0
@export var mp_cost: float = 12.0
@export var cast_time: float = 0.4
@export var cooldown: float = 0.6
@export var status: Enums.Status = Enums.Status.NONE
@export var status_chance: float = 0.0
@export var projectile_speed: float = 22.0
@warning_ignore("shadowed_global_identifier")
@export var range: float = 14.0
## BURST radius.
@export var radius: float = 3.0
## Utility spells (step 155): which buff a BUFF spell gives (&"guard" DEF, &"quickstep" SPD), how much
## (a fraction), and for how many seconds (also the SNARE's status time).
@export var buff: StringName = &""
@export var amount: float = 0.0
@export var duration: float = 0.0
## Where it comes from, for the item page and picker ("" = the form's own).
@export var blurb: String = ""
@export var color: Color = Color(1, 0.5, 0.2)
