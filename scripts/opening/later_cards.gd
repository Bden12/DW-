class_name LaterCards
extends CanvasLayer
## The cards that come after the opening (step 481, PLAN-first-ten T7): one short line the first time something new comes up,
## once per save (a flag in `quests_done`), never in a fight and never two at once. Options > Tips turns them off.
##   bloom   an aether bloom is near           done when one is harvested
##   better  a plain improvement in the bag    done when it is worn
##   swap    a pack beaten, one favourite      done when a second weapon is a favourite
##   evolve  one thing short of evolving       (nothing to do at once: it just goes)

const TEXT := {
	"bloom": "Glowing crystals are aether blooms. Harvest them for shards.",
	"better": "You found something better. Press [menu] and open Equipment.",
	"swap": "Mark a second favourite weapon in Equipment, then [weapon_swap] swaps.",
	"evolve": "One step from evolving. The Evolution Shrine in camp shows it.",
}
const EVERY := 0.5         # s between looks
const SHOW := 11.0
const CALM := 3.0          # s since you last struck or were struck
const GAP := 20.0          # s between two cards
const BLOOM_NEAR := 7.0
const NEW_UNTIL := 12      # past this level the first three have nothing to teach

var card: LessonCard
var now := ""
var evolutions: Array = []
var hushed := Callable()   ## -> bool: no cards now (the opening, the wager)
var _player: PlayerController
var _hud: Hud
var _t := 0.0
var _scan := 0.0
var _calm := 0.0
var _gap := 4.0
var _piece: GearItem


func setup(player: PlayerController, hud: Hud) -> void:
	layer = hud.layer
	_player = player
	_hud = hud
	card = LessonCard.new()
	add_child(card)
	hud.visibility_changed.connect(func(): card.visible = hud.visible)   # a menu stops this node: hide it here
	player.weapon_hit.connect(func(_a, _b, _c): _calm = 0.0)
	player.damaged.connect(func(_a, _b): _calm = 0.0)


static func flag(id: String) -> StringName:
	return StringName("tip_" + id)


func _process(delta: float) -> void:
	if not is_instance_valid(_player) or _player.progress == null:
		return
	card.visible = _hud.visible
	_calm += delta
	_gap -= delta
	_scan -= delta
	if now != "":
		_t += delta
		if done(now):
			card.tick()
			_end()
		elif _t > SHOW or _player.is_dead() or not GameSettings.get_value("tips"):
			card.teach("")
			_end()
		return
	if _scan > 0.0 or _gap > 0.0:
		return
	_scan = EVERY
	if not GameSettings.get_value("tips") or _calm < CALM or not _hud.visible or _player.is_dead() or (hushed.is_valid() and hushed.call()):
		return
	for id in TEXT:
		if not _player.progress.quests_done.has(flag(id)) and due(id):
			show_card(id)
			return


func show_card(id: String) -> void:
	now = id
	_t = 0.0
	_player.progress.quests_done[flag(id)] = true
	card.teach(TEXT[id])


func _end() -> void:
	now = ""
	_piece = null
	_gap = GAP


## Is this the moment for a card?
func due(id: String) -> bool:
	var p := _player.progress
	if id != "evolve" and p.level > NEW_UNTIL:
		return false
	match id:
		"bloom":
			return _bloom() != null
		"better":
			for g in p.inventory.gear:
				if g.is_new and better(g, p):
					_piece = g
					return true
		"swap":
			return p.quests_done.has(Goals.FIRST_PACK) and WeaponFavourites.next(p, p.equipment.weapon) == null \
				and p.inventory.weapons().any(func(g): return g != p.equipment.weapon and Equipment.blocker(g, p) == "")
		"evolve":
			return nearly(evolutions, p, _player.stats)
	return false


func done(id: String) -> bool:
	var p := _player.progress
	match id:
		"bloom": return _bloom() == null and _harvested()
		"better": return _piece != null and p.equipment.is_equipped(_piece)
		"swap": return WeaponFavourites.next(p, p.equipment.weapon) != null
	return false


func _blooms() -> Array:
	return get_tree().get_nodes_in_group("interactables").filter(func(n): return n is AetherBloom \
		and n.global_position.distance_to(_player.global_position) < BLOOM_NEAR) if is_inside_tree() else []


func _bloom() -> AetherBloom:
	for b in _blooms():
		if not b.harvested_already:
			return b
	return null


func _harvested() -> bool:
	return _blooms().any(func(b): return b.harvested_already)


## Better with nothing lost: it can be worn now, no stat is lower than what you wear and one is higher. A weapon only
## counts against its own type, since another type starts its tech over.
static func better(g: GearItem, p: PlayerProgress) -> bool:
	var eq := p.equipment
	if eq.is_equipped(g) or Equipment.blocker(g, p) != "":
		return false
	var worn: GearItem = eq.weapon
	if g.is_weapon():
		if worn != null and worn.weapon.type != g.weapon.type:
			return false
	else:
		worn = eq.core if g.armor.slot == ArmorDef.Slot.CORE else eq.board
	var d: Array = GameMenus.gear_delta(g, worn).values()
	return d.min() >= -0.5 and d.max() >= 0.5


## All but one of a branch's needs are met, and no branch is open yet (that has its own message).
static func nearly(all: Array, p: PlayerProgress, stats: StatBlock) -> bool:
	var near := false
	for evo in EvolutionService.options(all, p):
		if EvolutionService.can_evolve(evo, p, stats):
			return false
		var got: Array = EvolutionService.progress(evo, p, stats)
		near = near or got[0] == got[1] - 1
	return near
