class_name WagerSpoils
extends RefCounted
## Step 736 (GDD 23 Rewards): what the Long Wager pays besides marks, and what you name before you go in (`PlayerProgress.wager_pledge`):
## a gear family (WagerPrize) and one relic. A relic is a burden turned on your enemies (RelicDef.wager = the burden's id): carry
## that burden for WAGER_RELIC_CARRY waves and it joins the pot from wave WAGER_RELIC_WAVE on. Cash out and it is yours. Once one
## has been in a pot of yours you can also buy it for marks, so a fall costs time and never the relic for good.

const NO_RELIC := "none"


static func relics() -> Array:
	return SliceContent.relics().filter(func(r): return r.wager != &"")


static func find(id: StringName) -> RelicDef:
	for r in relics():
		if r.id == id:
			return r
	return null


# --- The pledge -------------------------------------------------------------------------------

## The theme a saved id names ("wfam:Rapier", "afam:Bark Plate"), {} if this save can't have it.
static func theme_by_id(id: String, p: PlayerProgress) -> Dictionary:
	for t in BuildTargets.weapon_families() + BuildTargets.armor_families(p):
		if t.id == id:
			return t
	return {}


## The gear you named; the family in your hand until you name one.
static func theme(p: PlayerProgress) -> Dictionary:
	var t := theme_by_id(str(p.wager_pledge.get("prize", "")), p)
	if not t.is_empty():
		return t
	var held := p.equipment.weapon
	return BuildTargets.weapon_family_theme(held.weapon.family if held != null else "Longblade")


static func pledge_prize(p: PlayerProgress, id: String) -> void:
	if not theme_by_id(id, p).is_empty():
		p.wager_pledge["prize"] = id


## The relic you play for: the one you named while you don't own it, else the first you don't own. Null: none, or you have them all.
static func relic(p: PlayerProgress) -> RelicDef:
	var id := str(p.wager_pledge.get("relic", ""))
	if id == NO_RELIC:
		return null
	var left := relics().filter(func(r): return not r.owned_by(p))
	for r in left:
		if String(r.id) == id:
			return r
	return left[0] if not left.is_empty() else null


static func pledge_relic(p: PlayerProgress, id: String) -> void:
	if id == NO_RELIC or find(StringName(id)) != null:
		p.wager_pledge["relic"] = id


## Puts what `p` named on a run about to start.
static func stake(run: WagerRun, p: PlayerProgress) -> void:
	run.prize = WagerPrize.new(theme(p), run.mode, p)
	var r := relic(p)
	run.relic = r.id if r != null else &""
	run.relic_burden = r.wager if r != null else &""


# --- The way out ------------------------------------------------------------------------------

## Hands over a pot ({"pot", "prize", "relic"}: WagerRun.winnings, or the one a save held). The prize goes in over a full bag.
static func take(p: PlayerProgress, won: Dictionary) -> void:
	p.wagermarks += maxi(int(won.get("pot", 0)), 0)
	var g: GearItem = won.get("prize")
	if g != null:
		p.inventory.add_prize(g)
	var r := find(StringName(won.get("relic", &"")))
	if r != null:
		p.relics_found[r.id] = true


## "1,210 Wagermarks, an Epic Rapier Beta and Second Shadow".
static func words(won: Dictionary) -> String:
	var out: Array[String] = ["%s Wagermarks" % WagerRun.marks(int(won.get("pot", 0)))]
	var g: GearItem = won.get("prize")
	if g != null:
		out.append(WagerPrize.plain(g))
	var r := find(StringName(won.get("relic", &"")))
	if r != null:
		out.append(r.display_name)
	var last: String = out.pop_back()
	return last if out.is_empty() else "%s and %s" % [", ".join(out), last]


# --- The marks shop ---------------------------------------------------------------------------

static func buy_blocker(p: PlayerProgress, r: RelicDef) -> String:
	if r.owned_by(p):
		return "yours already"
	if not p.wager_seen.has(r.id):
		return "win it into a pot first"
	if p.wagermarks < Tuning.WAGER_RELIC_PRICE:
		return "needs %s marks" % WagerRun.marks(Tuning.WAGER_RELIC_PRICE)
	return ""


static func buy(p: PlayerProgress, r: RelicDef) -> bool:
	if buy_blocker(p, r) != "":
		return false
	p.wagermarks -= Tuning.WAGER_RELIC_PRICE
	p.relics_found[r.id] = true
	return true
