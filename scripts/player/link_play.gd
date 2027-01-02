class_name LinkPlay
extends RefCounted
## Step 724 (docs/PLAN-armor-links.md): the armor links in a fight, one for each player. The worn core's signature goes off (`signature`),
## the worn board answers. Numbers and words: ArmorLinks, Tuning.ARMOR_LINK.

var pc: PlayerController
var loads := 0      ## Siege: signatures waiting for the next charged blow (0 .. LINK_PARRY)
var kept := 0.0    ## Siege: the share of a charge a raised guard saved
var resume := false   ## Siege: attack was held as the guard went up, so the charge goes on by itself after it
var blow_load := 0 ## the load the charged blow now in the air took with it
var bolt := {}     ## a wand's bolt (or its whole volley) landing now; empty otherwise
var _answer_cd := 0.0
var _guard_cd := 0.0


func _init(p: PlayerController) -> void:
	pc = p


func reset() -> void:
	loads = 0
	kept = 0.0
	resume = false
	blow_load = 0


func tick(delta: float) -> void:
	_answer_cd = maxf(_answer_cd - delta, 0.0)
	_guard_cd = maxf(_guard_cd - delta, 0.0)


## The worn piece of `family`, or null.
func worn(family: String) -> GearItem:
	if pc.progress == null or pc.progress.equipment == null:
		return null
	for g: GearItem in [pc.progress.equipment.core, pc.progress.equipment.board]:
		if g != null and g.armor.family == family:
			return g
	return null


# --- The cores ------------------------------------------------------------------------

func guarded() -> void:
	if _guard_cd <= 0.0 and worn("Bark Plate") != null:
		_guard_cd = Tuning.LINK_CD
		_bark(1)


func parried() -> void:
	if worn("Bark Plate") != null:
		_bark(int(Tuning.LINK_PARRY))


func _bark(times: int) -> void:
	add_ward(ArmorLinks.value(worn("Bark Plate"), "v") * times)
	signature(times)


## A charged blow has landed and spent what it had.
func charged_landed() -> void:
	if worn("Bloodrust Cage") != null:
		signature(1)


# --- The boards -----------------------------------------------------------------------

## The worn core's signature went off; `times` is 2 for a parry. A board answers once every LINK_CD s; a parry always counts.
func signature(times: int) -> void:
	pc.build.fire(BuildEvents.SIGNATURE, {"times": times})
	if _answer_cd > 0.0 and times < 2:
		return
	_answer_cd = Tuning.LINK_CD
	if worn("Bulwark Board") != null:
		add_ward(ArmorLinks.num("Bulwark Board", "v") * times)
	if worn("Siege Board") != null and loads < int(Tuning.LINK_PARRY):
		loads = mini(loads + times, int(Tuning.LINK_PARRY))
		pc.popup_text("Charge %d%%" % roundi(loads * ArmorLinks.num("Siege Board", "fill") * 100), Color(1.0, 0.85, 0.35))


## The most ward the worn pieces hold, as a share of max HP: each brings its own room.
func ward_cap() -> float:
	var bark := worn("Bark Plate")
	return (ArmorLinks.value(bark, "cap") if bark != null else 0.0) + (ArmorLinks.num("Bulwark Board", "cap") if worn("Bulwark Board") != null else 0.0)


func add_ward(share: float) -> void:
	var cap := pc.max_hp * ward_cap()
	if pc.barrier < cap:   # gain_barrier would cut a bigger ward down to the cap
		pc.gain_barrier(pc.max_hp * share, cap)


## The share of max HP Bulwark would spend of the ward now.
func _spendable() -> float:
	return minf(pc.barrier / maxf(pc.max_hp, 1.0), ArmorLinks.num("Bulwark Board", "spend")) if worn("Bulwark Board") != null else 0.0


## What the links add to a weapon blow (a share, beside the trees'). All a blow strikes gets the same: a shot and a wand's volley remember
## theirs in `pull`, any other blow spends once it is over (`spent`).
func blow_bonus(heavy: bool, charged: bool, pull: Dictionary) -> float:
	if not heavy:
		return 0.0
	if pull.has("link"):
		return pull.link
	var v := 0.0
	var ward := _spendable()
	if ward > 0.0:
		v += ward * ArmorLinks.value(worn("Bulwark Board"), "per")
	var siege := worn("Siege Board")
	if charged and siege != null:
		v += int(pull.get("load", blow_load)) * ArmorLinks.value(siege, "v")
	if not pull.is_empty():
		pull["link"] = v
		spent()
	return v


## A finisher or charged blow landed: Bulwark's ward is used up.
func spent() -> void:
	var ward := _spendable()
	if ward <= 0.0:
		return
	pc.spend_ward(ward * pc.max_hp)
	pc.popup_text("Ward spent +%d%%" % roundi(ward * ArmorLinks.value(worn("Bulwark Board"), "per") * 100), Color(0.6, 0.85, 1.0))
	if pc.is_inside_tree():
		ImpactFx.burst(pc.get_parent(), pc.global_position + Vector3(0, 1.0, 0), Vector3.UP, Color(0.6, 0.85, 1.0), 12)


# --- Siege: the charge ----------------------------------------------------------------

func _filled() -> float:
	return loads * ArmorLinks.num("Siege Board", "fill")


## How full a charge starts on a fresh press. Never so full that a tap becomes a charged blow.
func start() -> float:
	return minf(_filled() + kept, Tuning.LINK_START_MAX) if worn("Siege Board") != null else 0.0


## The guard went up on a charge `share` full.
func keep(share: float) -> void:
	if worn("Siege Board") == null:
		return
	kept = clampf(share - _filled(), 0.0, 1.0)
	resume = true


## The guard is down and attack was held all along: how full the charge goes on.
func resumed() -> float:
	resume = false
	return minf(_filled() + kept, 1.0) if worn("Siege Board") != null else 0.0


## A charge was let go.
func launch() -> void:
	blow_load = loads if worn("Siege Board") != null else 0
	loads = 0
	kept = 0.0
	if blow_load > 0:
		pc.popup_text("Siege +%d%%" % roundi(blow_load * ArmorLinks.value(worn("Siege Board"), "v") * 100), Color(1.0, 0.85, 0.35))
