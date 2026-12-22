class_name WagerEffect
extends Node3D
## One Long Wager modifier at work in the arena (GDD 23). It lives as long as the run and acts only
## while a wave is on. Its numbers come from `rank`; whatever it puts on the floor it clears in `_end`.

var arena: WagerArena
var rank := 1
var on := false            # a wave is being fought


func begin_wave() -> void:
	on = true
	_begin()


func end_wave() -> void:
	on = false
	_end()


func _physics_process(delta: float) -> void:
	if on:
		_tick(delta)


func _begin() -> void:
	pass


func _tick(_delta: float) -> void:
	pass


func _end() -> void:
	pass


## An enemy of the wave fell.
func enemy_died(_e: Enemy) -> void:
	pass


## What the run panel says after its name right now ("" = nothing to add).
func status() -> String:
	return ""


func player() -> PlayerController:
	return arena.player if is_instance_valid(arena.player) else null
