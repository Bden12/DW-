class_name CreatureFormDef
extends Resource
## One form of a playable creature (GDD 02). Each evolution is a permanent switch to another form.

@export var id: StringName = &""
@export var display_name: String = ""
@export var stage: Enums.Stage = Enums.Stage.BASE
@export var element: Enums.Element = Enums.Element.NEUTRAL
@export var specialty: Enums.WeaponType = Enums.WeaponType.SLASH
@export var base_stats: StatBlock
@export var growth: StatBlock
@export var spells: Array[StringName] = []
@export var model_scene: PackedScene
@export var color: Color = Color.WHITE


func stats_at(level: int) -> StatBlock:
	return StatBlock.at_level(base_stats, growth, level)
