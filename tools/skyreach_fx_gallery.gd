extends SceneTree
## Region 4's moves and tools on a bare night floor, one shot each, to judge how they read (step 386).
##   tools/sh/render.sh skyreach_fx_gallery out.png <hook|edge|fly|lens|corona|tide|well|lines|pounce>
## hook: the Starhook's mark on an anchor. fly: the line, mid-flight. lens: the Sunlens off a mirror onto a dial.
## The rest run that kit move from a bare host until it is live.

class Host:
	extends Node3D
	var player: Node3D
	func move_origin() -> Vector3: return AT + Vector3(0, 0, -5)
	func move_parent() -> Node: return self
	func move_players() -> Array: return []
	func move_deal(_p, _m, _e, _b) -> void: pass
	func move_beat(_n, _s) -> void: pass
	func move_set_pos(_p) -> void: pass
	func move_clamp(p: Vector3) -> Vector3: return p
	func move_add_piece(_n) -> void: pass
	func move_shove(_p, _v) -> void: pass

const AT := Vector3(4000, 0, 4000)   # clear of the camp; the kit draws at height 0

var arena: Node
var what := "hook"
var out_path := "user://fx.png"
var frames := 0
var host: Host
var move: BossMove
var stand: Node3D
var live := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out_path = args[0]
	if args.size() > 1: what = args[1]
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.save_path = "user://fx_gallery_%d.json" % OS.get_process_id()
	root.add_child(arena)


func _physics_process(delta: float) -> bool:
	frames += 1
	var p: PlayerController = arena.player
	if p == null or frames < 20:
		return false
	if frames == 20:
		_build(p)
	p.hp = p.max_hp
	if what == "lens" and frames > 30:
		p.rotation.y = 0.0
		Input.action_press(PlayerInput.action(p.player_id, "tool"))
	if what == "fly" and frames == 80:
		p._try_hook()
	if move != null and frames > 60:
		move.tick(delta)
		if move.beat == BossMove.Beat.ACTIVE:
			live += 1
	var due := frames == 110
	if what == "fly": due = frames == 90
	if move != null: due = live == {"tide": 55, "well": 60, "corona": 45, "lines": 20, "pounce": -1}.get(what, 30)
	if due:
		_shoot.call_deferred()
	if what == "pounce" and move != null and move.is_done():
		live += 1
	if what == "pounce" and move != null and move.is_done() and live > 45:
		_shoot.call_deferred()
	return false


func _shoot() -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out_path)
	print("saved ", out_path)
	quit()


func _build(p: PlayerController) -> void:
	host = Host.new()
	root.add_child(host)
	LevelGeometry.floor_rect(root, AT, Vector2(60, 60), Color(0.2, 0.22, 0.3))
	p.global_position = AT + Vector3(0, 0.1, 4)
	p.rotation.y = 0.0
	p.snap_visual()
	p.progress.grant_tool(ToolItem.STARHOOK)
	p.progress.grant_tool(ToolItem.SUNLENS)
	p.progress.tool_selected = ToolItem.SUNLENS if what == "lens" else ToolItem.STARHOOK
	match what:
		"hook", "edge", "fly":
			for x in [Vector3(0, 3.6, -0.5 if what == "hook" else -5.0)]:
				var a := StarAnchor.new()
				root.add_child(a)
				a.global_position = AT + x
		"lens":
			var m := SunMirror.new()
			root.add_child(m)
			m.global_position = AT + Vector3(0, 0, -4)
			m.rotation.y = deg_to_rad(135.0)
			var d := SunDial.new()
			root.add_child(d)
			d.global_position = AT + Vector3(-6, 0, -4)
			var d2 := SunDial.new()
			root.add_child(d2)
			d2.global_position = AT + Vector3(6, 0, -4)
		"tide": move = TideRing.new()
		"well": move = GravityWell.new()
		"corona": move = CoronaBeam.new()
		"pounce": move = SunfallPounce.new()
		"lines":
			var c := ConstellationLines.new()
			c.node_points = func(): return [Vector3(-7, 0, -6), Vector3(6, 0, -6), Vector3(8, 0, 1), Vector3(0, 0, 3), Vector3(-8, 0, 1), Vector3(-9, 0, -2)]
			move = c
	if move is ConstellationLines:
		var base: Array = (move as ConstellationLines).node_points.call()
		(move as ConstellationLines).node_points = func(): return base.map(func(v): return v + AT)
	if move != null:
		move.start(host, p)
