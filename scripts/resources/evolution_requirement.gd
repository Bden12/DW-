class_name EvolutionRequirement
extends Resource
## One condition on an evolution (GDD 02). Checked against a PlayerProgress context.

enum Kind { LEVEL, TECH, TECH_DOMINANT, STAT, QUEST, DUNGEON_TIME, DUNGEON_MODE, KILLS, ITEM, BEST_TECH, TECH_ANY }

@export var kind: Kind = Kind.LEVEL
## LEVEL / TECH / TECH_ANY / BEST_TECH / STAT / KILLS: minimum value. DUNGEON_TIME: max seconds.
@export var amount: float = 0.0
## TECH / TECH_DOMINANT: Enums.WeaponType.
@export var weapon_type: Enums.WeaponType = Enums.WeaponType.SLASH
## TECH_ANY (step 527): any one of these at `amount` is enough.
@export var weapon_types: Array[Enums.WeaponType] = []
## STAT: Enums.Stat.
@export var stat: Enums.Stat = Enums.Stat.STR
## DUNGEON_MODE: minimum Enums.Mode cleared.
@export var mode: Enums.Mode = Enums.Mode.NORMAL
## QUEST id, DUNGEON_* dungeon id, KILLS counter id, ITEM item id.
@export var id: StringName = &""
## Hidden until revealed at the Shardkeeper (shown as ???).
@export var hidden: bool = false


static func make(p_kind: Kind, p_amount: float = 0.0, p_id: StringName = &"") -> EvolutionRequirement:
	var r := EvolutionRequirement.new()
	r.kind = p_kind
	r.amount = p_amount
	r.id = p_id
	return r


func describe() -> String:
	match kind:
		Kind.LEVEL: return "Level %d" % amount
		Kind.TECH: return "%s tech %d%s" % [Enums.WEAPON_TYPE_NAMES[weapon_type], amount,
			" (fight with a staff or a wand)" if weapon_type == Enums.WeaponType.CAST else ""]   # spells alone barely train it
		Kind.TECH_ANY: return "%s tech %d" % [" or ".join(weapon_types.map(func(t): return Enums.WEAPON_TYPE_NAMES[t])), amount]
		Kind.BEST_TECH: return "Tech %d in any weapon type" % amount
		Kind.TECH_DOMINANT: return "%s is your highest tech" % Enums.WEAPON_TYPE_NAMES[weapon_type]
		Kind.STAT: return "%s %d" % [Enums.Stat.keys()[stat], amount]
		Kind.QUEST: return "Complete quest: %s" % id
		Kind.DUNGEON_TIME: return "Clear %s under %d:%02d" % [String(id).capitalize(), floori(amount / 60.0), int(amount) % 60]
		Kind.DUNGEON_MODE:
			if mode == Enums.Mode.NORMAL:
				return "Clear %s (any mode)" % String(id).capitalize()
			return "Clear %s on %s" % [String(id).capitalize(), Enums.MODE_NAMES[mode]]
		Kind.KILLS: return "Defeat %d (%s)" % [amount, id]
		Kind.ITEM: return "Hold: %s" % id
	return "?"
