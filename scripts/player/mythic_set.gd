class_name MythicSet
extends RefCounted
## Step 742 (docs/PLAN-boss-mythics.md, row BM4): what one boss's Mythics do in a fight, one script a boss. MythicPlay tells each set what
## happens to its player; a set asks it for the shared parts (spots on the ground, marks on enemies, blows that set nothing off). The
## Spire Leviathan's six are in MythicPlay itself.

const NONE := {"cut": 1.0}

var pc: PlayerController


func _init(p: PlayerController) -> void:
	pc = p


func num(id: StringName, key: String = "v") -> float:
	return BossMythics.value(id, key)


## Worn, or in hand.
func on(id: StringName) -> bool:
	return pc.myth.holds(id) if BossMythics.ROWS[id].weapon else pc.myth.wears(id)


# What MythicPlay tells it. `dmg` is the whole shot's for a gun; `clean` = not blocked.

func reset() -> void:
	pass


func tick(_delta: float) -> void:
	pass


func struck(_enemy: Combatant, _dmg: float, _clean: bool, _pull: Dictionary) -> void:
	pass


func charge_swung() -> void:
	pass


## A gun's trigger was pulled.
func fired(_pull: Dictionary) -> void:
	pass


## A status of yours landed on `enemy`, or set off a reaction there.
func inflicted(_enemy: Combatant, _kind: Enums.Status) -> void:
	pass


func reacted(_enemy: Combatant) -> void:
	pass


## A blow got to you, or your guard held it.
func taken(_guarded: bool) -> void:
	pass


func guard_raised() -> void:
	pass


## The share a blow of yours gains on `enemy`, and a spell (`enemy` null).
func bonus(_enemy: Combatant) -> float:
	return 0.0


## What an enemy's blow of `damage` is multiplied by before it reaches you.
func soften(_damage: float) -> float:
	return 1.0


func reaction_bonus() -> float:
	return 0.0


func dot_safe() -> bool:
	return false


func haste() -> float:
	return 0.0


func meters() -> Array:
	return []
