class_name SocketMods
extends RefCounted
## Step 515 (GDD 06 "Special sockets"): a chip socket that dropped with a modifier, on gear above Epsilon. The modifier
## belongs to the gear (`GearItem.socket_mods`, one id per slot, "" = plain), never to the chip: chips of one stack share
## a ChipDef, so what a socket does to its chip is worked out on a copy (`worn`) that is never saved or bagged.
## Numbers: `Tuning.SOCKET_MODS`. An id this build doesn't know loads as plain.


static func has(id: StringName) -> bool:
	return Tuning.SOCKET_MODS.has(id)


## "Surge Socket".
static func display_name(id: StringName) -> String:
	return "%s Socket" % Tuning.SOCKET_MODS[id].name if has(id) else ""


static func describe(id: StringName) -> String:
	if not has(id):
		return ""
	var d: Dictionary = Tuning.SOCKET_MODS[id]
	return String(d.text) % roundi((float(d.boost) - 1.0 if d.has("boost") else 1.0 - float(d.glass_cost)) * 100)


## Whether this modifier does anything for this chip.
static func helps(id: StringName, c: ChipDef) -> bool:
	if c == null or not has(id):
		return false
	match String(Tuning.SOCKET_MODS[id].on):
		"trigger": return c.family == ChipDef.Family.TRIGGER
		"glass": return c.glass
	return true


## The chip as it works in a socket with this modifier: itself when nothing changes, else an unsaved copy.
static func worn(id: StringName, c: ChipDef) -> ChipDef:
	if not helps(id, c):
		return c
	var out := c.at_grade(c.grade)
	out.boost = float(Tuning.SOCKET_MODS[id].get("boost", 1.0))
	out.glass_cost = float(Tuning.SOCKET_MODS[id].get("glass_cost", 1.0))
	return out


## Rolls a fresh drop's sockets: at most one is special, by the grade's chance. Draws nothing for lower grades.
static func roll(rng: RandomNumberGenerator, g: GearItem) -> void:
	var chance := float(Tuning.SOCKET_MOD_CHANCE.get(g.grade(), 0.0))
	if chance <= 0.0 or g.chip_slots <= 0 or rng.randf() >= chance:
		return
	g.socket_mods.fill(&"")
	g.socket_mods[rng.randi() % g.chip_slots] = pick(rng)


static func pick(rng: RandomNumberGenerator) -> StringName:
	var total := 0.0
	for id in Tuning.SOCKET_MODS:
		total += Tuning.SOCKET_MODS[id].weight
	var r := rng.randf() * total
	for id in Tuning.SOCKET_MODS:
		r -= Tuning.SOCKET_MODS[id].weight
		if r < 0.0:
			return id
	return Tuning.SOCKET_MODS.keys()[-1]


## ", Surge Socket" for the pickup line ("" when every socket is plain).
static func pickup_text(g: GearItem) -> String:
	return "".join(g.socket_mods.filter(func(id): return has(id)).map(func(id): return ", " + display_name(id)))
