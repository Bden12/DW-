class_name DiskDef
extends Resource
## A consumable disk (GDD 06), used from the quick slots.

enum Kind { HP, MP, CURE, GATE, PURGE }

@export var id: StringName = &""
@export var display_name: String = ""
@export var kind: Kind = Kind.HP
@export var amount: float = 0.0
@export var price: int = 0
@export var description: String = ""
