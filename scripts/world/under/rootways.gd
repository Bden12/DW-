class_name Rootways
extends Node3D
## The Rootways (step 434, docs/PLAN-knellborn.md): old roots run from a sap tap to a bell choked with rot, over twelve stumps, each with a root that
## crosses it straight or bent. Turn the stumps, then open the tap: the sap runs at a walk's pace, live, so a stump ahead of it can still be turned. It
## must wash both galls on its way. Where it meets no root it spills: rot on the floor and leeches out of it. Nothing else is lost; the stumps stay as you
## left them. Another way through than the one it was made with counts just as well. It sleeps until the room's fight is won.
## Local space: the room's middle. Cells (col 0-3, row 0-2); directions 0 north, 1 east, 2 south, 3 west.

signal said(text: String)
signal spilled(at: Vector3)      # local
signal solved

const COLS := 4
const ROWS := 3
const STEP := 4.5
const SAP_TIME := 1.5            # s across one stump
const TAP := Vector3(-12.0, 0, -3.0)
const BELL := Vector3(12.0, 0, -3.0)
const START := Vector2i(0, 1)
const LAST := Vector2i(3, 1)
const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const MIN_WAY := 8

enum Shape { STRAIGHT, BENT }

var stumps := {}                 # Vector2i -> RootStump
var answer: Array = []           # [cell, turn] along the way it was made with
var galls: Array[Vector2i] = []
var tap: SapTap
var awake := false
var done := false
var runs := 0
var spills := 0
var washed := {}
var sap := {}                    # running: {cell, from (dir it came in by), t}
var last_spill := ""
var _lines: Array[MeshInstance3D] = []
var _bell_mat: ShaderMaterial


## A board: {shape: {cell: Shape}, turn: {cell: 0-3}, answer: [[cell, turn], ...], galls: [cell, cell]}. It never starts solved.
static func compose(rng: RandomNumberGenerator) -> Dictionary:
	var way: Array[Vector2i] = []
	while way.size() < MIN_WAY:
		way = _wander(rng)
	var shape := {}
	var turn := {}
	var ans := []
	for i in way.size():
		var into := 3 if i == 0 else DIRS.find(way[i - 1] - way[i])
		var out := 1 if i == way.size() - 1 else DIRS.find(way[i + 1] - way[i])
		shape[way[i]] = Shape.STRAIGHT if (into + 2) % 4 == out else Shape.BENT
		for t in 4:
			if ends(shape[way[i]], t).has(into) and ends(shape[way[i]], t).has(out):
				ans.append([way[i], t])
				break
	for c in COLS:
		for r in ROWS:
			var cell := Vector2i(c, r)
			if not shape.has(cell):
				shape[cell] = rng.randi_range(0, 1)
			turn[cell] = rng.randi_range(0, 3)
	# The galls lie a third and two thirds along, so no short cut washes both by luck.
	var g: Array[Vector2i] = [way[way.size() / 3], way[(way.size() * 2) / 3 + 1]]
	var b := {"shape": shape, "turn": turn, "answer": ans, "galls": g}
	while flows(b).ok:
		turn[way[rng.randi() % way.size()]] = rng.randi_range(0, 3)
	return b


static func _wander(rng: RandomNumberGenerator) -> Array[Vector2i]:
	var way: Array[Vector2i] = [START]
	while way[-1] != LAST:
		var open := DIRS.map(func(d): return way[-1] + d).filter(func(n): return n.x >= 0 and n.x < COLS and n.y >= 0 and n.y < ROWS and not way.has(n))
		if open.is_empty():
			return []
		way.append(open[rng.randi() % open.size()])
	return way


## The two directions a stump's root reaches.
static func ends(shape: int, turn: int) -> Array:
	return [turn % 4, (turn + 2) % 4] if shape == Shape.STRAIGHT else [turn % 4, (turn + 1) % 4]


## Where sap let in now would go: {ok, cells, washed}.
static func flows(b: Dictionary) -> Dictionary:
	var cell := START
	var into := 3
	var been := []
	while b.shape.has(cell) and been.size() < 40:
		var e := ends(b.shape[cell], b.turn[cell])
		if not e.has(into):
			return {"ok": false, "cells": been}
		been.append(cell)
		var out: int = e[0] if e[1] == into else e[1]
		if cell == LAST and out == 1:
			return {"ok": b.galls.all(func(g): return been.has(g)), "cells": been}
		cell += DIRS[out]
		into = (out + 2) % 4
	return {"ok": false, "cells": been}


static func point(cell: Vector2i) -> Vector3:
	return Vector3((cell.x - (COLS - 1) * 0.5) * STEP, 0, (cell.y - 1) * STEP - 3.0)


var board: Dictionary


func _ready() -> void:
	answer = board.answer
	galls.assign(board.galls)
	for cell in board.shape:
		var s := RootStump.new()
		s.shape = board.shape[cell]
		s.turned = board.turn[cell]
		s.gall = galls.has(cell)
		s.position = point(cell)
		s.enabled = false
		add_child(s)
		s.used.connect(func(_p): board.turn[cell] = s.turned)
		stumps[cell] = s
	tap = SapTap.new()
	tap.position = TAP
	tap.enabled = false
	add_child(tap)
	tap.used.connect(func(_p): open_tap())
	for a in [[TAP + Vector3(0.6, 0, 0), point(START) - Vector3(STEP * 0.5, 0, 0)], [point(LAST) + Vector3(STEP * 0.5, 0, 0), BELL - Vector3(0.8, 0, 0)]]:
		_lines.append(BellKit.rod(self, a[0] + Vector3(0, 0.16, 0), a[1] + Vector3(0, 0.16, 0), 0.2, BarrowKit.root()))
	_bell_mat = BellKit.own_bronze()
	BarrowKit.trilithon(self, BELL + Vector3(0.6, 0, 0), 2.6, 2.7, PI * 0.5, 2)
	BellKit.part(self, BellKit.bell(), _bell_mat, BELL + Vector3(0.5, 0.95, 0), Vector3.ONE * 0.85)


func wake() -> void:
	awake = true
	tap.enabled = true
	for s in stumps.values():
		s.enabled = true
	said.emit("The old roots loosen. Turn the stumps so the sap washes both galls and reaches the bell, then open the tap.")


func open_tap() -> void:
	if not awake or done or not sap.is_empty():
		return
	runs += 1
	washed.clear()
	for s in stumps.values():
		s.fill(false)
	tap.enabled = false
	_wet(0, true)
	_enter(START, 3)   # last: a first stump turned away spills here and now, and shuts the tap again
	if is_inside_tree():
		Sfx.play("toxic_bubble", tap.global_position, 1.0, 1.4)


## The sap comes to `cell` by its side `into`: on through the root, or out on the floor.
func _enter(cell: Vector2i, into: int) -> void:
	var s: RootStump = stumps.get(cell)
	if s == null or not ends(s.shape, s.turned).has(into):
		var edge := point(cell) + Vector3(DIRS[into].x, 0, DIRS[into].y) * STEP * 0.5
		_spill(Vector3(clampf(edge.x, -11.0, 11.0), 0, clampf(edge.z, -11.0, 8.0)), "The sap meets no root and spills.")
		return
	sap = {"cell": cell, "from": into, "t": 0.0}
	s.fill(true)
	if s.gall:
		washed[cell] = true
	if is_inside_tree():
		Sfx.play("toxic_bubble", s.global_position, -6.0, 1.5 + 0.05 * washed.size())


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	if sap.is_empty() or done:
		return
	sap.t += delta
	if sap.t < SAP_TIME:
		return
	var cell: Vector2i = sap.cell
	var s: RootStump = stumps[cell]
	var e := ends(s.shape, s.turned)
	var out: int = e[0] if e[1] == sap.from else e[1]
	if cell == LAST and out == 1:
		if galls.all(func(g): return washed.has(g)):
			_ring()
		else:
			_spill(BELL + Vector3(-1.5, 0, 0), "The bell coughs up rot. The sap must wash both galls first.")
		return
	_enter(cell + DIRS[out], (out + 2) % 4)


func _spill(at: Vector3, why: String) -> void:
	spills += 1
	last_spill = why
	sap = {}
	tap.enabled = true
	_wet(0, false)
	for s in stumps.values():
		s.fill(false)
	if is_inside_tree():
		Sfx.play("spore_burst", to_global(at), 0.0, 0.8)
	said.emit(why)
	spilled.emit(at)


func _ring() -> void:
	done = true
	sap = {}
	_wet(1, true)
	for s in stumps.values():
		s.enabled = false
	_bell_mat.set_shader_parameter(&"glow", 2.0)
	if is_inside_tree():
		Sfx.play("bell_toll", to_global(BELL) + Vector3(0, 1.5, 0), 1.0, 1.2)
		Sfx.play("plate_solved", global_position, 1.0)
		WaveRing.pulse(self, to_global(BELL), 0.6, 9.0, 1.0, BarrowKit.SAP, 0.4)
	solved.emit()


func _wet(i: int, on: bool) -> void:
	_lines[i].material_override = EnvMaterials.flat(BarrowKit.SAP, BarrowKit.SAP, 1.4) if on else BarrowKit.root()
