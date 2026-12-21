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

## Step 336 (R4-25, PLAN-region4 "Lab terminals -> star murals"): region 4's kinds, studied by reading a star mural
## (LabTerminal.apply, entry kind "mural", the same rule and the same +10%). Merged into LINES below.
const SKY_LINES := {
	"Cloudmaw": "Its shadow grows 1 s before it breaches: step off the edge, then hit it while it hangs in the air.",
	"Starshell Sentinel": "Shots glance off the shell. Pull it with the Starhook: Exposed for 4 s, and it takes full blows.",
	"Skyrake": "It marks its dive line first. Sidestep the red line and its recovery is open.",
	"Aurorawing": "The aurora curtains cut the arena in lanes: stand in a lane's gap and shoot it between waves.",
	"Zenith Marshal": "Its banner gives the pack a Royal aspect: break the banner and the aspect ends.",
	"Starmote": "They flare when one dies: kill them apart, or all at once.",
	"Comet Toad": "Its crater is a Starhook anchor: use it to cross, then strike the toad while it recovers.",
	"Voidstalker": "It surfaces on moonlight paths: strike where it rises, and keep clear of its snare ring.",
	"Prism Sentry": "Blind its lens with the Sunlens, or turn a mirror to send its beam back at it.",
	"Dawn Lion": "Its glare heats you: fight it in shade and punish the pounce.",
	"Tidemoth": "Its gravity rings pull, then push: step out on the push and hit it between pulses.",
	"Starstag": "Break the star nodes with the hook and the constellation lines go dark.",
}
const SKY_KINDS := ["Cloudmaw", "Starshell Sentinel", "Skyrake", "Aurorawing", "Zenith Marshal", "Starmote",
	"Comet Toad", "Voidstalker", "Prism Sentry", "Dawn Lion", "Tidemoth", "Starstag"]

## The progress dict the live run reads (bound by the scene, and by a read terminal).
static var _store: Dictionary = {}
static var _all: Dictionary = {}


static func bind(p: PlayerProgress) -> void:
	_store = p.studied if p != null else {}


static func studied(kind: String) -> bool:
	return _store.has(kind)


## Damage taken multiplier for an enemy kind.
static func mult(kind: String) -> float:
	return 1.0 + BONUS if _store.has(kind) else 1.0


static func line(kind: String) -> String:
	return String(all_lines().get(kind, ""))


## Every studyable kind's line: region 3's LINES and region 4's SKY_LINES.
static func all_lines() -> Dictionary:
	if _all.is_empty():
		_all = LINES.duplicate()
		_all.merge(SKY_LINES)
	return _all


## Studies `kind`; false when unknown or already studied.
static func study(p: PlayerProgress, kind: String) -> bool:
	if not all_lines().has(kind) or p.studied.has(kind):
		return false
	p.studied[kind] = true
	bind(p)
	return true
