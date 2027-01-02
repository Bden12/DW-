class_name Inventory
extends RefCounted
## One player's bag (GDD 06): gear (weapons + armor, capped), stacked chips and disks,
## materials, and the 4 disk quick slots.

var gear: Array[GearItem] = []
var chip_counts: Dictionary = {}     # chip id -> count
var chip_defs: Dictionary = {}       # chip id -> ChipDef
var disk_counts: Dictionary = {}     # disk id -> count
var disk_defs: Dictionary = {}       # disk id -> DiskDef
var materials: Dictionary = {}       # material id -> count
## Disk ids in quick slots 1..4 (&"" = empty).
var quick_slots: Array = []
## The quick slots as they were in camp, while you are in the Lantern Deep; empty anywhere else (DeepShop, step 409).
var camp_quick: Array = []
## Disk id -> the most you can hold, where it isn't DISK_MAX.
var disk_caps: Dictionary = {}


## Gear slots; PlayerProgress.refresh_bag() raises it as modes unlock.
var capacity: int = Tuning.BAG_SIZE


func _init() -> void:
	quick_slots.resize(Tuning.QUICK_SLOTS)
	quick_slots.fill(&"")


# --- Gear -------------------------------------------------------------------------------

func is_full() -> bool:
	return gear.size() >= capacity


## A Prime weapon (the first clear's one-time reward) is never turned away by a full bag: it
## goes in over the limit rather than being left behind in a dungeon that's freed on the way home.
func add_gear(g: GearItem) -> bool:
	if g == null or gear.has(g) or (is_full() and not g.prime):
		return false
	gear.append(g)
	return true


## Step 377: gear that was found or awarded (not bought or made) goes in marked NEW.
func add_loot(g: GearItem) -> bool:
	if not add_gear(g):
		return false
	g.is_new = true
	return true


## Step 736: a prize you staked a whole run on (the Long Wager): a full bag never turns it away.
func add_prize(g: GearItem) -> void:
	if g != null and not gear.has(g):
		gear.append(g)
		g.is_new = true


static func new_count(items: Array) -> int:
	return items.filter(func(g): return g.is_new).size()


func remove_gear(g: GearItem) -> bool:
	var i := gear.find(g)
	if i < 0:
		return false
	gear.remove_at(i)
	return true


func weapons() -> Array[GearItem]:
	var out: Array[GearItem] = []
	for g in gear:
		if g.is_weapon():
			out.append(g)
	return out


func armor(slot: ArmorDef.Slot) -> Array[GearItem]:
	var out: Array[GearItem] = []
	for g in gear:
		if not g.is_weapon() and g.armor.slot == slot:
			out.append(g)
	return out


# --- Chips ------------------------------------------------------------------------------

func add_chip(c: ChipDef, n: int = 1) -> void:
	var id := c.id()
	chip_defs[id] = c
	chip_counts[id] = chip_counts.get(id, 0) + n


func chip_count(id: StringName) -> int:
	return chip_counts.get(id, 0)


func take_chip(id: StringName, n: int = 1) -> ChipDef:
	if chip_count(id) < n:
		return null
	chip_counts[id] -= n
	var c: ChipDef = chip_defs[id]
	if chip_counts[id] == 0:
		chip_counts.erase(id)
	return c


## Chip ids held, sorted for stable menus.
func chip_ids() -> Array:
	var ids := chip_counts.keys()
	ids.sort()
	return ids


# --- Disks ------------------------------------------------------------------------------

## The bag holds at most DISK_MAX of each disk; extras are lost.
const DISK_MAX := 10


func add_disk(d: DiskDef, n: int = 1) -> void:
	disk_defs[d.id] = d
	disk_counts[d.id] = mini(disk_counts.get(d.id, 0) + n, disk_max(d.id))
	if not quick_slots.has(d.id) and not (d.is_thrown() and camp_quick.is_empty()):
		var free := quick_slots.find(&"")
		if free >= 0:
			quick_slots[free] = d.id


func disk_max(id: StringName) -> int:
	return int(disk_caps.get(id, DISK_MAX))


## The quick slots without what only the Lantern Deep uses: what a save keeps and camp gives back.
func camp_slots() -> Array:
	var out := quick_slots.duplicate()
	for i in out.size():
		if disk_defs.has(out[i]) and (disk_defs[out[i]] as DiskDef).is_thrown():
			out[i] = camp_quick[i] if i < camp_quick.size() else &""
	return out


func disk_count(id: StringName) -> int:
	return disk_counts.get(id, 0)


## Removes one disk and returns its def (null if none left).
func take_disk(id: StringName) -> DiskDef:
	if disk_count(id) <= 0:
		return null
	disk_counts[id] -= 1
	return disk_defs[id]


func disk_ids() -> Array:
	var ids := disk_counts.keys().filter(func(i): return disk_counts[i] > 0)
	ids.sort()
	return ids


func set_quick_slot(slot: int, id: StringName) -> void:
	if slot < 0 or slot >= quick_slots.size():
		return
	var other := quick_slots.find(id)
	if other >= 0 and id != &"":
		quick_slots[other] = &""
	quick_slots[slot] = id


# --- Materials --------------------------------------------------------------------------

func add_material(id: StringName, n: int = 1) -> void:
	materials[id] = materials.get(id, 0) + n
