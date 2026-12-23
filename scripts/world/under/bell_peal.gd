class_name BellPeal
extends Node3D
## The Peal (step 427, docs/PLAN-knellborn.md): four bells play a phrase; strike it back. Three phrases, 3, 4 and 5 notes long, new every run and
## never the same bell twice running. A wrong bell answers with a low ring to jump (LowRing), and the phrase plays again. Wait and it plays
## again too, so nothing has to be remembered for long. It sleeps until the room's fight is won (`wake`).

signal said(text: String)
signal phrase_done(n: int)
signal missed(index: int)
signal solved

enum State { ASLEEP, PLAYING, LISTENING, PAUSE, SOLVED }

const LENGTHS := [3, 4, 5]
const BEAT := 0.85
const LEAD := 1.3          # quiet before a phrase plays
const PATIENCE := 9.0      # seconds without a strike before it plays again

var mode: Enums.Mode = Enums.Mode.NORMAL
var points: Array[Vector3] = []     # the four bells, local
var bells: Array[PealBell] = []
var phrases: Array = []
var stage := 0             # which phrase
var heard := 0             # notes struck back right so far
var state := State.ASLEEP
var wrong := 0
var _t := 0.0
var _note := 0
var _plaque: Label3D


## The run's three phrases.
static func compose(rng: RandomNumberGenerator, bell_count := 4) -> Array:
	var out := []
	for n in LENGTHS:
		var ph: Array[int] = []
		while ph.size() < n:
			var b := rng.randi_range(0, bell_count - 1)
			if ph.is_empty() or ph[-1] != b:
				ph.append(b)
		out.append(ph)
	return out


func _ready() -> void:
	for i in points.size():
		var b := PealBell.new()
		b.index = i
		b.position = points[i]
		add_child(b)
		b.struck.connect(_on_struck)
		bells.append(b)
	_plaque = Interactable.label(self, "", Color(0.8, 0.93, 1.0), 4.2, 60)


func wake() -> void:
	if state != State.ASLEEP:
		return
	said.emit("The bells stir. Listen, then strike the phrase back.")
	_play()


func _play() -> void:
	state = State.PLAYING
	heard = 0
	_note = 0
	_t = -LEAD
	_say("Listen")


func _say(text: String) -> void:
	if _plaque:
		_plaque.text = text


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	if state in [State.ASLEEP, State.SOLVED]:
		return
	_t += delta
	match state:
		State.PLAYING:
			var ph: Array = phrases[stage]
			if _note < ph.size() and _t >= BEAT * _note:
				bells[ph[_note]].ring(2.0)
				_note += 1
			elif _note >= ph.size() and _t >= BEAT * (ph.size() - 0.3):
				state = State.LISTENING
				_t = 0.0
				_say("Your turn: 0 of %d" % ph.size())
		State.LISTENING:
			if _t > PATIENCE:
				_play()
		State.PAUSE:
			if _t >= 0.0:
				_play()


func _on_struck(i: int) -> void:
	if state == State.SOLVED or state == State.ASLEEP:
		bells[i].ring(-6.0)   # it still sounds, and means nothing
		return
	if state != State.LISTENING:
		return   # it is playing: strikes don't count
	var ph: Array = phrases[stage]
	if heard > 0 and ph[heard - 1] == i and ph[heard] != i:
		bells[i].ring(-8.0)
		return   # the bell just struck, struck again by the same combo
	_t = 0.0
	if ph[heard] != i:
		wrong += 1
		if is_inside_tree():
			Sfx.play("peal_wrong", bells[i].global_position + Vector3(0, 1.4, 0), 2.0)
			LowRing.send(self, bells[i].position, mode)
		missed.emit(i)
		_say("Wrong bell: jump!")
		state = State.PAUSE
		_t = -2.0
		return
	heard += 1
	bells[i].ring(0.0)
	_say("Your turn: %d of %d" % [heard, ph.size()])
	if heard < ph.size():
		return
	stage += 1
	phrase_done.emit(stage)
	if stage >= phrases.size():
		state = State.SOLVED
		_say("")
		if is_inside_tree():
			Sfx.play("plate_solved", global_position, 1.0)
		solved.emit()
		return
	_say("Phrase %d of %d" % [stage, phrases.size()])
	state = State.PAUSE
	_t = -1.2
