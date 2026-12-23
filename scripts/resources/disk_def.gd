class_name DiskDef
extends Resource
## A consumable disk (GDD 06), used from the quick slots. SEED and CAP (step 409) are thrown, and only in the Lantern Deep.

enum Kind { HP, MP, CURE, GATE, PURGE, SEED, CAP }

@export var id: StringName = &""
@export var display_name: String = ""
@export var kind: Kind = Kind.HP
@export var amount: float = 0.0
@export var price: int = 0
@export var description: String = ""


func is_thrown() -> bool:
	return kind == Kind.SEED or kind == Kind.CAP
