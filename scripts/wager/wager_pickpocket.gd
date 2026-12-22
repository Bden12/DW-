class_name WagerPickpocket
extends WagerEffect
## Pickpocket (GDD 23): once a wave a thief comes for the pot. It has to touch you to steal; then it
## runs until its time is up. Kill it first and what it took goes back.

var thief: WagerThief
var held := 0
var _t := 0.0
var _sent := false


func share() -> float:
	return minf(Tuning.WAGER_THIEF_SHARE + Tuning.WAGER_THIEF_RANK * (rank - 1), Tuning.WAGER_THIEF_SHARE_MAX)


func _begin() -> void:
	held = 0
	thief = null
	_sent = false
	_t = Tuning.WAGER_THIEF_AFTER


func _tick(delta: float) -> void:
	_t -= delta
	if _sent or _t > 0.0 or arena.run.pot <= 0:
		return
	_sent = true
	SpawnStyle.start(arena, "drop", arena.rim_spot(arena.rng.randf() * TAU), _make, 1, WagerArena.GROUP)
	arena.said.emit("A pickpocket is after your pot!", 4.0)


func _make(spot: Vector3) -> Enemy:
	thief = WagerThief.new()
	thief.setup("Gristlehop", WagerRun.enemy_level(player().progress.level, arena.run.mode), Enums.Variant.NORMAL,
		arena.rng.randi() | 1, arena.run.mode)
	thief.arena = arena
	thief.dress()
	thief.grabbed.connect(_on_grab)
	thief.got_away.connect(_on_away)
	arena.add_enemy(thief, spot)
	return thief


func _on_grab() -> void:
	held = arena.run.steal(share())
	player().popup_text("-%s marks" % WagerRun.marks(held), WagerTable.COLOR)
	arena.said.emit("The pickpocket has %s marks! Kill it within %d seconds." % [WagerRun.marks(held),
		roundi(Tuning.WAGER_THIEF_TIME)], 5.0)


func _on_away() -> void:
	if held > 0:
		arena.said.emit("The pickpocket got away with %s marks." % WagerRun.marks(held), 5.0)
	held = 0
	thief = null


func enemy_died(e: Enemy) -> void:
	if e != thief:
		return
	if held > 0:
		arena.run.give_back(held)
		e.popup_text("+%s marks back" % WagerRun.marks(held), WagerTable.COLOR)
		Sfx.play("cleanse", e.global_position, 0.0, 1.2)
	held = 0
	thief = null


func status() -> String:
	if on and held > 0 and is_instance_valid(thief):
		return "%s taken, %d s" % [WagerRun.marks(held), ceili(thief.time_left())]
	return ""
