class_name CreatureFormDef
extends Resource
## One form of a playable creature (GDD 02). Each evolution is a permanent switch to another form.

@export var id: StringName = &""
@export var display_name: String = ""
@export var stage: Enums.Stage = Enums.Stage.BASE
@export var element: Enums.Element = Enums.Element.NEUTRAL
## Step 399: the weapon FAMILIES this form specialises in (tech from them grows Tuning.SPECIALTY_MULT as fast): the
## ones its tree helps most, across types. `arms_name` is what the group is called in menus.
@export var arms: Array[String] = []
@export var arms_name: String = ""
@export var base_stats: StatBlock
@export var growth: StatBlock
@export var spells: Array[StringName] = []
@export var model_scene: PackedScene
@export var color: Color = Color.WHITE
## Gray-box body: capsule radius and height in metres.
@export var body_radius: float = 0.5
@export var body_height: float = 1.6
## One line for the evolution screen.
@export var blurb: String = ""
## Step 350: the role in a word or two (the Evolution Shrine's header for this form), e.g. "Skirmisher".
@export var archetype: String = ""
## Step 350: two or three plain sentences on how the form plays and what its tree leans into.
@export var playstyle: String = ""


func is_specialist(family: String) -> bool:
	return arms.has(family)


## Casting `s` trains Cast at the fast rate: a spell of your own element, or any spell at all for a form whose arms are casting weapons (step 538).
func trains_spell(s: SpellDef) -> bool:
	return is_specialist("Staff") or (s.element == element and s.element != Enums.Element.NEUTRAL)


func arms_text() -> String:
	return ", ".join(arms)


func stats_at(level: int) -> StatBlock:
	return StatBlock.at_level(base_stats, growth, level)
