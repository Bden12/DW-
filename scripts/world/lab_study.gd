class_name LabStudy
extends RefCounted
## Step 227 (plan row R3-09, PLAN-region3 "Knowledge pays"): a lab terminal's log STUDIES a robot or experiment kind.
## A studied kind shows its weakness line in the Compendium and takes +10% damage from you for good
## (`PlayerProgress.studied`, kind -> true; older saves have none). Optional power, never a gate.

const BONUS := 0.10

## kind -> the weakness line (also the Compendium's). Every region 3 kind has one.
const LINES := {
	"Sentry": "Soft back, plated front: circle it while it locks, or jump the tripwires it watches. Shock shorts it out.",
	"Bulwark": "Its shield only faces forward: the soft back is open after every charge. Blunt and Crush bite its plates.",
	"Overseer": "The relay coil on its back is the opening: hit it and the Reboot pulse stalls for 3 s.",
	"Guard Drone": "Fragile and fast: Shock drops it at once, and a spent drone leaves a wreck the Overseer can reboot.",
	"Repair Drone": "It only mends robots: kill it first and the plates stay off.",
	"Voltoad": "Charged skin: Fire (Burn) bites it harder than blades, and a Bind keeps it from leaping.",
	"Splicerling": "Hatches in clutches: smash the specimen tank before it drains and the brood never comes.",
	"Cablestalker": "It travels through conduits: strike where the cable surfaces, and keep out of its snare line.",
}

## The progress dict the live run reads (bound by the scene, and by a read terminal).
static var _store: Dictionary = {}


static func bind(p: PlayerProgress) -> void:
	_store = p.studied if p != null else {}


static func studied(kind: String) -> bool:
	return _store.has(kind)


## Damage taken multiplier for an enemy kind.
static func mult(kind: String) -> float:
	return 1.0 + BONUS if _store.has(kind) else 1.0


static func line(kind: String) -> String:
	return String(LINES.get(kind, ""))


## Studies `kind`; false when unknown or already studied.
static func study(p: PlayerProgress, kind: String) -> bool:
	if not LINES.has(kind) or p.studied.has(kind):
		return false
	p.studied[kind] = true
	bind(p)
	return true
