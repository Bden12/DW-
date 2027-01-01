class_name BulkMark
extends RefCounted
## Step 194: mark many bag items, then sell or dismantle them all with one confirm (playtest note).
## Equipped, locked and not-in-the-bag items can never be marked; a mark that goes stale (the item was
## equipped or locked since) is skipped when the action runs, never acted on.

var marked: Array = []   # GearItem


## Why `g` can't be marked ("" if it can). Same rules as selling.
static func mark_blocker(p: PlayerProgress, g: GearItem) -> String:
	return Shop.sell_blocker(p, g)


func is_marked(g: GearItem) -> bool:
	return marked.has(g)


## Flips the mark. Returns false (and changes nothing) when the item can't be marked.
func toggle(p: PlayerProgress, g: GearItem) -> bool:
	if marked.has(g):
		marked.erase(g)
		return true
	if mark_blocker(p, g) != "":
		return false
	marked.append(g)
	return true


## Marks every markable item in `items` of `rarity` (-1: any rarity). Returns how many were added.
func mark_rarity(p: PlayerProgress, items: Array, rarity: int = -1) -> int:
	var n := 0
	for g in items:
		if (rarity < 0 or g.rarity == rarity) and not marked.has(g) and mark_blocker(p, g) == "":
			marked.append(g)
			n += 1
	return n


func clear() -> void:
	marked.clear()


## Marked items that can still be sold now.
func sellable(p: PlayerProgress) -> Array:
	return marked.filter(func(g): return Shop.sell_blocker(p, g) == "")


## Marked items that can still be dismantled now (weapons the player didn't buy from a shop).
func dismantlable(p: PlayerProgress) -> Array:
	return marked.filter(func(g): return Dismantle.blocker(p, g) == "")


func sell_gold(p: PlayerProgress) -> int:
	var n := 0
	for g in sellable(p):
		n += g.sell_price()
	return n


## What a dismantle of the marked items would give (`Dismantle.gains`, summed).
func dismantle_preview(p: PlayerProgress) -> Dictionary:
	var out := {"parts": 0, "hearts": 0, "glass": 0, "shards": 0}
	for g in dismantlable(p):
		var one := Dismantle.gains(g)
		for k in out:
			out[k] += one[k]
	return out


## "N Weapon Parts, N shards" a dismantle of the marked items would give (step 371: one wording everywhere).
func dismantle_text(p: PlayerProgress) -> String:
	return Dismantle.text(dismantle_preview(p))


## The running count (step 371): "3 marked: sell 420 gold, or dismantle 2 for 6 Weapon Parts, 12 shards" / "Nothing marked".
func summary(p: PlayerProgress) -> String:
	if marked.is_empty():
		return "Nothing marked"
	var s := "%d marked: sell %d gold" % [marked.size(), sell_gold(p)]
	var d := dismantlable(p).size()
	if d > 0:
		s += ", or dismantle %d for %s" % [d, dismantle_text(p)]
	return s


## How many marked items would need a "really?" on their own (Epic+, high grade, Prime) to dismantle or sell.
func risky_count(p: PlayerProgress) -> int:
	var n := 0
	for g in dismantlable(p):
		if Dismantle.needs_warning(g):
			n += 1
	return n


func chips_back(items: Array) -> int:
	var n := 0
	for g in items:
		n += Shop.chips_returned(g)
	return n


## Sells every marked item that is still sellable. Returns {count, gold, skipped}; marks are cleared.
func sell_all(p: PlayerProgress) -> Dictionary:
	var out := {"count": 0, "gold": 0, "skipped": 0}
	for g in marked.duplicate():
		var gold := Shop.sell(p, g)
		if gold > 0:
			out.count += 1
			out.gold += gold
		else:
			out.skipped += 1
	marked.clear()
	return out


## Dismantles every marked item that still can be. Returns {count, parts, hearts, glass, shards, disks, skipped}.
func dismantle_all(p: PlayerProgress, rng: RandomNumberGenerator = null) -> Dictionary:
	var out := {"count": 0, "parts": 0, "hearts": 0, "glass": 0, "shards": 0, "disks": 0, "skipped": 0}
	for g in marked.duplicate():
		var r := Dismantle.dismantle(p, g, rng)
		if r.is_empty():
			out.skipped += 1
			continue
		out.count += 1
		for k in ["parts", "hearts", "glass", "shards"]:
			out[k] += r[k]
		out.disks += r.disks.size()
	marked.clear()
	return out
