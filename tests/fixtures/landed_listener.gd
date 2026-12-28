extends Node3D
## A hazard's stand-in for test_parry_chain: a scene node, not an enemy, that waits on a telegraph.

var hits := 0


func hit(_center: Vector3, _radius: float) -> void:
	hits += 1


func listen(t: AttackTelegraph) -> void:
	t.landed.connect(func(_c: Vector3, _r: float): hits += 1)
