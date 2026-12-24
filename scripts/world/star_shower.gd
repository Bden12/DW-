class_name StarShower
extends Node3D
## Step 513: the shard meteor, now a shower with an end. SMALL stars come down round the spot, each on a red
## closing circle; what lands leaves a few shards. Then the heart of it: a wide circle, a long fall, a
## crater, and a crust of star iron over the crystal, still hot. Break the crust and the bloom inside is
## yours. `tick` runs the clock (tests step it); `landed` and `opened` tell the owner.

signal scattered(at: Vector3)
signal landed
signal opened

const SMALL := 6
const FIRST := 0.6
const GAP := 0.85
const WARN := 1.25
const HEART_WARN := 2.1
const SMALL_R := 1.7
const HEART_R := 4.2
const SMALL_SHARE := 0.07
const HEART_SHARE := 0.16
const CRUST_HITS := 4
const EMBER := Color(1.0, 0.5, 0.16)

var mode: Enums.Mode = Enums.Mode.NORMAL
var rng := RandomNumberGenerator.new()
var open_at := Callable()
var theme := {}
var crust: StrikeProp
var t := 0.0
var down := false
## {"at", "t", "ring", "r", "heart"}: what is on its way.
var falling: Array[Dictionary] = []
var _sent := 0
var _hot: OmniLight3D


static func heart_time() -> float:
	return FIRST + GAP * SMALL


func tick(delta: float, players: Array) -> void:
	if down and falling.is_empty():
		if _hot:
			_hot.light_energy = maxf(_hot.light_energy - delta * 0.35, 0.9)
		return
	t += delta
	while _sent < SMALL and t >= FIRST + GAP * _sent:
		_send(_place(_sent), SMALL_R, WARN, false)
		_sent += 1
	if _sent == SMALL and t >= heart_time():
		_sent += 1
		_send(Vector3.ZERO, HEART_R, HEART_WARN, true)
	for f in falling.duplicate():
		f.t += delta
		EventStage.warn_to(f.ring, f.t / f.warn)
		if f.t >= f.warn:
			falling.erase(f)
			f.ring.queue_free()
			_land(f, players)


func _place(i: int) -> Vector3:
	for k in 10:
		var a := i * 2.4 + rng.randf() * 0.8
		var at := Vector3(cos(a), 0, sin(a)) * rng.randf_range(3.0, 7.5)
		if not open_at.is_valid() or open_at.call(WorldPos.of(self) + at):
			return at
	return Vector3(2.5, 0, 0)


func _send(at: Vector3, r: float, warn: float, heart: bool) -> void:
	falling.append({"at": at, "t": 0.0, "ring": EventStage.warn(self, at, r), "r": r, "warn": warn, "heart": heart})
	if not is_inside_tree():
		return
	var rock := Node3D.new()
	EventStage.deep(rock, &"geode" if heart else &"quartz_chips", Vector3.ZERO, 1.5 if heart else 0.7)
	EventStage.fall(self, rock, at, warn, EMBER, Vector3(-12, 38, -15) if heart else Vector3(-7, 24, -9))
	Sfx.play("comet_whoosh" if heart else "star_fall", to_global(at) + Vector3(0, 6, 0), 1.0 if heart else -6.0, 0.8 if heart else 1.15)


func _land(f: Dictionary, players: Array) -> void:
	var at: Vector3 = f.at
	EventStage.hurt(self, players, WorldPos.of(self) + at, f.r, HEART_SHARE if f.heart else SMALL_SHARE, mode, Enums.Element.FIRE)
	if is_inside_tree():
		EventStage.thud(self, at, f.r, EMBER)
		Sfx.play("comet_impact" if f.heart else "star_crash", to_global(at), 2.0 if f.heart else -5.0)
	if f.heart:
		_heart()
	else:
		scattered.emit(WorldPos.of(self) + at)


## The crater: scorched earth, a lip of thrown rock, and the crust over the bloom.
func _heart() -> void:
	down = true
	var scorch := GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.STAIN, Vector2(3.4, 3.4),
		Color(0.1, 0.06, 0.04, 0.0), Color(0.1, 0.065, 0.045, 0.62), 0.9, 0.03)
	add_child(scorch)
	for i in 9:
		var a := TAU * i / 9.0 + 0.2 * (i % 3)
		EventStage.rock(self, theme, Vector3(cos(a), -0.12, sin(a)) * (2.7 + 0.3 * (i % 2)), 0.26 + 0.1 * (i % 3), a * 2.0)
	crust = StrikeProp.make(self, Vector3.ZERO, CRUST_HITS, 1.25, "strike_metal")
	crust.height = 2.0
	crust.note = "cracked open!"
	EventStage.deep(crust, &"geode", Vector3.ZERO, 1.55)
	for i in 5:   # the seams still glow
		var a := TAU * i / 5.0
		var ember := MeshInstance3D.new()
		ember.mesh = FxKit.shard()
		ember.material_override = EnvMaterials.flat(EMBER, EMBER, 1.6)
		ember.position = Vector3(cos(a) * 1.1, 0.35, sin(a) * 1.1)
		ember.rotation = Vector3(-1.1, a, 0)
		ember.scale = Vector3.ONE * 0.9
		crust.add_child(ember)
	_hot = EventStage.light(self, EMBER, 3.4, 9.0, 1.6)
	crust.struck.connect(func(_left):
		if is_inside_tree():
			RewardFx.burst(self, global_position + Vector3(0, 1.2, 0), EMBER, 14, 4.0, 0.6))
	crust.broken.connect(_open)
	landed.emit()


func _open() -> void:
	crust.queue_free()
	if _hot:
		_hot.light_color = EventStage.AETHER
	if is_inside_tree():
		EventStage.payoff(self, global_position, EventStage.AETHER, 1)
	opened.emit()
