class_name Jobs
extends RefCounted
## The camp's job board (step 467, roadmap Phase 6): three small repeatable jobs, each "do N more of something the game
## already counts" (PlayerProgress.kills). Only what you have met is asked for, so no job is out of reach. No clock and no
## daily list: collect one and the next is pinned up; a dungeon clear lets you swap one you don't like.

const SLOTS := 3
const CHEST_EVERY := 5          # every fifth job collected adds a targeted chest
const DONE := &"jobs_done"      # the counter of jobs collected
## Shards by type, times the highest mode open (1 to 4). Three jobs stay near an eighth of a Normal clear (GDD 22).
const PAY := {"hunt": 150, "count": 150, "mini": 250, "boss": 400, "siege": 400}
## How many of a kind a hunt asks for, by what it does in a fight.
const HUNT := {"swarm": 15, "brute": 6, "commander": 2, "underling": 5, "support": 5, "mimic": 4}
const HUNT_DEFAULT := 10
## counter: [title, what to do, how many]
const COUNTS := {
	&"elite": ["Pick a bigger fight", "Defeat %d Elites.", 5],
	&"super_elite": ["Something worse", "Defeat %d Super Elites.", 2],
	&"chest": ["Treasure run", "Open %d chests.", 8],
	&"parry": ["Hold the line", "Parry %d hits.", 12],
}
## counter: [name, where, "mini" or "boss"]
const BOSSES := {
	&"sluiceguard": ["the Sluiceguard", "the Drowned Spire", "mini"], &"spire_leviathan": ["the Spire Leviathan", "the Drowned Spire", "boss"],
	&"thornwarden": ["the Thornwarden", "Blightroot Hollow", "mini"], &"gloam_matriarch": ["the Gloam Matriarch", "Blightroot Hollow", "boss"],
	&"patient_nine": ["Patient Nine", "the Crucible", "mini"], &"custodian": ["the Custodian", "the Crucible", "mini"],
	&"specimen_zero": ["Specimen Zero", "the Crucible", "boss"], &"solarch": ["the Solarch", "the Dawn Sanctum", "boss"],
	&"lunarch": ["the Lunarch", "the Moonwell Sanctum", "boss"], &"astrarch": ["the Astrarch", "the Starfall Sanctum", "boss"],
	&"zenith_sovereign": ["the Zenith Sovereign", "the Orrery Citadel", "boss"], &"lode_warden": ["the Lode Warden", "the Lantern Deep", "boss"],
	&"wickgulper": ["the Wickgulper", "the Lantern Deep", "mini"],
}
const SIEGES := {
	&"siege_wins": "the Drowned Spire's gate", &"siege_wins_gloamfen": "the Hollow's gate", &"siege_wins_aetherworks": "the Crucible's gate",
}


## What a saved id ("hunt:Mirebulb", "boss:sluiceguard") asks for: {title, desc, key, need, type}; {} if unknown.
static func read(id: String) -> Dictionary:
	var what := id.get_slice(":", 1)
	match id.get_slice(":", 0):
		"hunt":
			if Encounter.ROLES.has(what):
				var n: int = HUNT.get(Encounter.ROLES[what], HUNT_DEFAULT)
				return {"title": "Thin them out: %s" % what, "desc": "Defeat %d %s. Seen in %s." % [n, what, haunt(what)],
					"key": Goals.kill_key(what), "need": n, "type": "hunt"}
		"count":
			if COUNTS.has(StringName(what)):
				var c: Array = COUNTS[StringName(what)]
				return {"title": c[0], "desc": c[1] % c[2], "key": StringName(what), "need": c[2], "type": "count"}
		"boss":
			if BOSSES.has(StringName(what)):
				var b: Array = BOSSES[StringName(what)]
				return {"title": "Once more: %s" % b[0], "desc": "Defeat %s in %s." % [b[0], b[1]], "key": StringName(what), "need": 1, "type": b[2]}
		"siege":
			if SIEGES.has(StringName(what)):
				return {"title": "Hold the gate again", "desc": "Win the siege at %s. Its waystone starts it." % SIEGES[StringName(what)],
					"key": StringName(what), "need": 1, "type": "siege"}
	return {}


static func haunt(kind: String) -> String:
	if kind in Encounter.REGION2_KINDS:
		return "Gloamfen and Blightroot Hollow"
	if kind in Encounter.REGION3_KINDS:
		return "the Aetherworks Grounds and the Crucible"
	if kind in Encounter.REGION4_KINDS:
		return "the Skyreach Isles"
	return "Saltmere Flats and the Drowned Spire"


## Every job this player could be given: things met, beaten or won before.
static func pool(p: PlayerProgress) -> Array[String]:
	var out: Array[String] = []
	for k in Encounter.ROLES:
		if int(p.kills.get(Goals.kill_key(k), 0)) > 0:
			out.append("hunt:" + k)
	for table in [["count", COUNTS], ["boss", BOSSES], ["siege", SIEGES]]:
		for key in table[1]:
			if int(p.kills.get(key, 0)) > 0:
				out.append("%s:%s" % [table[0], key])
	return out


## Pins up jobs until the board is full (or there is nothing left to ask). Never the same one twice at once, nor `not_this`;
## at most two hunts, while anything else is on offer.
static func fill(p: PlayerProgress, rng: RandomNumberGenerator, not_this := "", at := -1) -> void:
	while p.jobs.size() < SLOTS:
		var up: Array = p.jobs.map(func(j): return j.id)
		var free := pool(p).filter(func(id): return not id in up and id != not_this)
		if up.filter(func(id): return id.begins_with("hunt:")).size() >= 2:
			var other := free.filter(func(id): return not id.begins_with("hunt:"))
			free = other if not other.is_empty() else free
		if free.is_empty():
			return
		var id: String = free[rng.randi() % free.size()]
		var r := read(id)
		p.jobs.insert(at if at >= 0 and at <= p.jobs.size() else p.jobs.size(),
			{"id": id, "from": int(p.kills.get(r.key, 0)), "pay": int(PAY[r.type]) * tier(p)})
		at = -1


## 1 on Normal, up to 4 with Nightmare open.
static func tier(p: PlayerProgress) -> int:
	var top := 0
	for m in range(1, Enums.MODE_NAMES.size()):
		if p.mode_unlocked(m as Enums.Mode):
			top = m
	return mini(top + 1, 4)


static func done_so_far(p: PlayerProgress, job: Dictionary) -> int:
	var r := read(job.id)
	return clampi(int(p.kills.get(r.key, 0)) - int(job.from), 0, int(r.need))


static func is_done(p: PlayerProgress, job: Dictionary) -> bool:
	return done_so_far(p, job) >= int(read(job.id).need)


static func ready(p: PlayerProgress) -> int:
	return p.jobs.filter(func(j): return is_done(p, j)).size()


static func chest_next(p: PlayerProgress) -> bool:
	return (int(p.kills.get(DONE, 0)) + 1) % CHEST_EVERY == 0


## Pays job `i` and pins up the next in its place. Returns what it paid ("" if it isn't done).
static func collect(p: PlayerProgress, i: int, rng: RandomNumberGenerator) -> String:
	if i < 0 or i >= p.jobs.size() or not is_done(p, p.jobs[i]):
		return ""
	var job: Dictionary = p.jobs[i]
	var text := "%d shards" % int(job.pay)
	p.shards_banked += int(job.pay)
	if chest_next(p):
		p.items_held[BuildTargets.CHEST_ITEM] = BuildTargets.chests(p) + 1
		text += " + a targeted chest (open it at the Forge)"
	p.add_kill(DONE)
	var coat := Coats.of_job(int(p.kills[DONE]))   # step 468
	if coat != &"":
		text += " + the %s coat (Equipment, Coat)" % Coats.ALL[coat][0]
	p.jobs.remove_at(i)
	fill(p, rng, job.id, i)
	return text


## Trades an unfinished job for another: once per dungeon clear.
static func swap(p: PlayerProgress, i: int, rng: RandomNumberGenerator) -> bool:
	if p.job_swaps < 1 or i < 0 or i >= p.jobs.size() or is_done(p, p.jobs[i]):
		return false
	var job: Dictionary = p.jobs[i]
	var were := p.jobs.size()
	p.jobs.remove_at(i)
	fill(p, rng, job.id, i)
	if p.jobs.size() < were:
		p.jobs.insert(i, job)   # nothing else to ask for: it stays, and so does the swap
		return false
	p.job_swaps -= 1
	return true


static func to_save(p: PlayerProgress) -> Array:
	return p.jobs.map(func(j): return {"id": j.id, "from": j.from, "pay": j.pay})


## Saved jobs back; one this version doesn't know is dropped (the board pins up another).
static func from_save(p: PlayerProgress, saved: Variant) -> void:
	p.jobs.clear()
	if not saved is Array:
		return
	for j in saved:
		if j is Dictionary and p.jobs.size() < SLOTS and not read(String(j.get("id", ""))).is_empty():
			p.jobs.append({"id": String(j.id), "from": int(j.get("from", 0)), "pay": maxi(int(j.get("pay", 0)), 0)})
