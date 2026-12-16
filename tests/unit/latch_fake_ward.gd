class_name LatchFakeWard
extends Node3D
## A stand-in host for the latch tests (step 127): anything with latch_drain can be latched onto.

var drained := 0.0


func latch_drain(amount: float, _source: Node = null) -> float:
	drained += amount
	return amount
