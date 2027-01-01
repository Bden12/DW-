class_name LaterCards
extends CanvasLayer
## The cards that come after the opening (step 481, PLAN-first-ten T7): one short line the first time something new comes up,
## once per save (a flag in `quests_done`), never in a fight and never two at once. Options > Tips turns them off.
##   react   you set off a reaction            (names the pair; it just goes; step 561)
##   pair    the first pack's Twinblades are   done when Twinblades are held
##           in the bag (FirstPair)
##   bloom   an aether bloom is near           done when one is harvested
##   better  a plain improvement in the bag    done when it is worn
##   swap    a pack beaten, one favourite      done when a second weapon is a favourite
##   parry   a pack beaten (step 563)          (nothing to do at once: it just goes)
##   caught  an enemy was caught out at its    (nothing to do at once: it just goes)
##           waiting job (step 580)
##   offer   the Wardheart's first offer      done when it is taken or gone (step 649; never waits for calm)
##   ordeal  an Ordeal's landmark is near      (nothing to do at once: it just goes)
##           and not won (step 571)
##   chips   a loose chip fits a worn piece,   done when a worn piece holds a chip
##           and none holds one yet
##   tree    in camp, no tree node yet and     done when a node is bought
##           the shards for one
##   evolve  one thing short of evolving       (nothing to do at once: it just goes)

const TEXT := {
	"react": "%s = %s! Every pair is in the Compendium.",
	"offer": "The Wardheart offers a boon with a catch. Use the stone, or pass.",
	"pair": "Twinblades Poison, you Burn: hold them for a Blight Flare. [menu]",
	"bloom": "Glowing crystals are aether blooms. Harvest them for shards.",
	"better": "You found something better. Press [menu] and open Equipment.",
	"swap": "Mark a second favourite weapon in Equipment, then [weapon_swap] swaps.",
	"parry": "[block] just as a blow lands parries it. Three in a row stagger them.",
	"caught": "Caught out! An enemy busy waiting is open: spoil what it does.",
	"ordeal": "An Ordeal. Win one and your passive trees' keystones open. Trying is free.",
	"chips": "A chip fits your gear. Press [menu] and open Equipment, Socket chips.",
	"tree": "You have shards to spend. The Shardkeeper sells passive tree nodes.",
	"evolve": "One step from evolving. The Evolution Shrine in camp shows it.",
}
const EVERY := 0.5         # s between looks
const SHOW := 11.0
const CALM := 3.0          # s since you last struck or were struck
const GAP := 20.0          # s between two cards
const BLOOM_NEAR := 7.0
const ORDEAL_NEAR := 16.0
const NEW_UNTIL := 12      # past this level the NEW_ONLY cards have nothing to teach
const NEW_ONLY := ["pair", "bloom", "better", "swap"]

var card: LessonCard
var now := ""
var evolutions: Array = []
var hushed := Callable()   ## -> bool: no cards now (the opening, the wager)
var in_camp := Callable()  ## -> bool: standing in camp, where the Shardkeeper is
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
	if due("offer") and not _player.progress.quests_done.has(flag("offer")) and _can_show():
		show_card("offer")   # it closes in two waves, and a siege is never calm
		return
	if _scan > 0.0 or _gap > 0.0:
		return
	_scan = EVERY
	if _calm < CALM or not _can_show():
		return
	for id in TEXT:
		if not _player.progress.quests_done.has(flag(id)) and due(id):
			show_card(id)
			return


func _can_show() -> bool:
	return GameSettings.get_value("tips") and _hud.visible and not _player.is_dead() and not (hushed.is_valid() and hushed.call())


func _offer_open() -> bool:
	return is_instance_valid(_hud) and is_instance_valid(_hud.siege) and _hud.siege.active() and _hud.siege.offers.is_open()


func show_card(id: String) -> void:
	now = id
	_t = 0.0
	_player.progress.quests_done[flag(id)] = true
	card.teach(words(id))


func words(id: String) -> String:
	return TEXT[id] % [Reactions.pair_text(_player.last_reaction), Reactions.title(_player.last_reaction)] if id == "react" else TEXT[id]


func _end() -> void:
	now = ""
	_piece = null
	_gap = GAP


## Is this the moment for a card?
func due(id: String) -> bool:
	var p := _player.progress
	if id in NEW_ONLY and p.level > NEW_UNTIL:
		return false
	match id:
		"offer":
			return _offer_open()
		"react":
			return _player.last_reaction != &""
		"pair":
			return p.form_id == &"cindrel" and int(p.kills.get(&"reaction", 0)) == 0 and not _holds_pair(p) \
				and p.inventory.weapons().any(func(g): return g.weapon.family == FirstPair.FAMILY and Equipment.blocker(g, p) == "")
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
		"parry":
			return p.quests_done.has(Goals.FIRST_PACK)
		"caught":
			return int(GroupTactics.job_count.spoiled) > 0
		"ordeal":
			return not Ordeals.any_won(p) and is_inside_tree() and get_tree().get_nodes_in_group("ordeals").any(func(o):
				return not o.running() and o.global_position.distance_to(_player.global_position) < ORDEAL_NEAR)
		"chips":
			return chip_waits(p)
		"tree":
			return in_camp.is_valid() and in_camp.call() and node_waits(p)
		"evolve":
			return nearly(evolutions, p, _player.stats)
	return false


func done(id: String) -> bool:
	var p := _player.progress
	match id:
		"offer": return not _offer_open()
		"pair": return _holds_pair(p)
		"bloom": return _bloom() == null and _harvested()
		"better": return _piece != null and p.equipment.is_equipped(_piece)
		"swap": return WeaponFavourites.next(p, p.equipment.weapon) != null
		"chips": return chips_worn(p)
		"tree": return has_node_bought(p)
	return false


static func _holds_pair(p: PlayerProgress) -> bool:
	return p.equipment.weapon != null and p.equipment.weapon.weapon.family == FirstPair.FAMILY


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
	var d: Array = ShopCompare.piece_delta(g, worn).values()
	return d.min() >= -0.5 and d.max() >= 0.5


## Is any chip in what you wear?
static func chips_worn(p: PlayerProgress) -> bool:
	return p.equipment.pieces().any(func(g): return g.chip_count() > 0)


## Nothing you wear holds a chip, and one in the bag fits a slot of it.
static func chip_waits(p: PlayerProgress) -> bool:
	if chips_worn(p):
		return false
	for id in p.inventory.chip_ids():
		for g in p.equipment.pieces():
			for i in g.chip_slots:
				if g.can_socket(p.inventory.chip_defs[id], i):
					return true
	return false


## Do you own a node in any form's tree?
static func has_node_bought(p: PlayerProgress) -> bool:
	return p.tree_nodes.values().any(func(owned): return not owned.is_empty())


## No node yet, and the shards (carried and banked) for one in your form's tree.
static func node_waits(p: PlayerProgress) -> bool:
	if has_node_bought(p):
		return false
	var tree := PassiveTrees.for_form(p.form_id)
	return tree != null and tree.nodes.keys().any(func(id): return tree.buy_blocker(p, id) == "")


## All but one of a branch's needs are met, and no branch is open yet (that has its own message).
static func nearly(all: Array, p: PlayerProgress, stats: StatBlock) -> bool:
	var near := false
	for evo in EvolutionService.options(all, p):
		if EvolutionService.can_evolve(evo, p, stats):
			return false
		var got: Array = EvolutionService.progress(evo, p, stats)
		near = near or got[0] == got[1] - 1
	return near
