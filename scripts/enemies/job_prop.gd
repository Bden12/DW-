class_name JobProp
extends StrikeProp
## Something a waiting enemy's job puts into the world for you to strike (step 580): a bud, a star, a shield slab, a fin, a root.
## Lives `life` s, then `ripe` is called; a blow or a shot that finishes it calls `popped`. A root or a cable is a line from `a` to `b`.

const GROUP := &"job_props"

var job_id := ""                 # counts as a job going on while it stands ("" for a part of the enemy's own)
var on_pc := 0
var life := 5.0
var age := 0.0
var ripe := Callable()
var popped := Callable()
var grows := false               # its look swells as it ripens
var look: Node3D
var a := Vector3.INF
var b := Vector3.INF


static func put(parent: Node, at: Vector3, id: String, pc: PlayerController, blows: int, r: float, h: float, secs: float) -> JobProp:
	var p := JobProp.new()
	p.job_id = id
	p.on_pc = pc.get_instance_id() if pc != null else 0
	p.hits = blows
	p.radius = r
	p.height = h
	p.life = secs
	p.note = ""
	p.look = Node3D.new()
	p.add_child(p.look)
	parent.add_child(p)
	WorldPos.place(p, at)
	return p


func _ready() -> void:
	super()
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_to_group(GROUP)
	broken.connect(func():
		if popped.is_valid():
			popped.call()
		queue_free())


func _physics_process(delta: float) -> void:
	advance(delta)


## Its clock (tests call it).
func advance(delta: float) -> void:
	age += delta
	if grows:
		look.scale = Vector3.ONE * lerpf(0.7, 1.45, clampf(age / life, 0.0, 1.0)) * (1.0 + 0.05 * sin(age * 9.0))
	if age >= life and live:
		set_live(false)
		if ripe.is_valid():
			ripe.call()
		queue_free()


func _near(p: Vector3) -> Vector3:
	if a == Vector3.INF:
		return WorldPos.of(self)
	return Geometry3D.get_closest_point_to_segment(Vector3(p.x, 0, p.z), Vector3(a.x, 0, a.z), Vector3(b.x, 0, b.z))


func surface_distance(from: Vector3) -> float:
	var c := _near(from)
	return maxf(Vector2(from.x - c.x, from.z - c.z).length() - radius, 0.0)


func hit_by_segment(from: Vector3, to: Vector3, pad: float) -> bool:
	if a == Vector3.INF:
		return super(from, to, pad)
	if not live:
		return false
	var pts := Geometry3D.get_closest_points_between_segments(Vector3(from.x, 0, from.z), Vector3(to.x, 0, to.z), Vector3(a.x, 0, a.z), Vector3(b.x, 0, b.z))
	return pts[0].distance_to(pts[1]) <= radius + pad and from.y <= maxf(a.y, b.y) + height + pad
