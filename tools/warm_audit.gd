extends SceneTree
## Step 578: what the first kill of each creature kind costs, and what preparing it beforehand saves.
##   tools/sh/render.sh warm_audit          # every kind: ms to break the first one, then the next one
##   tools/sh/render.sh warm_audit warm     # the same after ComboFx.warm, as the loading screen leaves it

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var warm := "warm" in OS.get_cmdline_user_args()
	var world := Node3D.new()
	root.add_child(world)
	var first_total := 0.0
	var worst := 0.0
	var warm_total := 0.0
	var kinds := 0
	if warm:
		var began := Time.get_ticks_usec()
		ComboFx.warm_art()
		for kind: String in ComboFx.warm_list():
			ComboFx.warm_kind(kind)
		warm_total = (Time.get_ticks_usec() - began) / 1000.0
		print("loading screen's share: %d kinds in %.0f ms" % [ComboFx.warm_list().size(), warm_total])
	for kind: String in EnemyProfiles.DATA:
		var e := _enemy(world, kind)
		var info := ComboFx.remember(e)
		if not info.get("breaks", false):
			e.free()
			continue
		kinds += 1
		var first := _break(world, e)
		var again := _enemy(world, kind)
		var second := _break(world, again)
		first_total += first
		worst = maxf(worst, first)
		print("%-22s first %6.1f ms   next %6.1f ms" % [kind, first, second])
		await process_frame
	var began := Time.get_ticks_usec()
	FxKit.frost_texture()
	for mark: StringName in [&"fern", &"blot", &"fissure", &"scratches", &"spokes"]:
		FxMarks.mark(mark)
	print("ground marks first use: %.1f ms" % ((Time.get_ticks_usec() - began) / 1000.0))
	print("%d kinds break apart: first kills %.0f ms in all, worst %.1f ms; warm-up %.0f ms; %.1f MB video memory" % [
		kinds, first_total, worst, warm_total,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0])
	quit()


func _enemy(world: Node3D, kind: String) -> Enemy:
	var e := SliceContent.make_enemy(kind)
	e.setup(kind, 20, Enums.Variant.NORMAL, 3, Enums.Mode.NORMAL, 0)
	world.add_child(e)
	e.process_mode = Node.PROCESS_MODE_DISABLED
	return e


## Milliseconds to take `e` apart, as a kill does; both are freed after.
func _break(world: Node3D, e: Enemy) -> float:
	var fx := ComboFx.new()
	world.add_child(fx)
	fx.debris = fx._debris(FxMarks.box(), FxMarks.lit_material(0.9), FxKit.spike(), FxMarks.lit_material(0.9))
	var info := ComboFx.remember(e)
	var began := Time.get_ticks_usec()
	fx._break_apart(info, Vector3.ZERO, {"inner": ComboFx.inner_of(Color(0.68, 0.86, 0.97), Color(0.28, 0.52, 0.75))})
	var took := (Time.get_ticks_usec() - began) / 1000.0
	fx.free()
	e.free()
	return took
