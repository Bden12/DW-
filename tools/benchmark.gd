extends SceneTree
## Performance benchmark: runs the real game scene through fixed scenarios and records frame
## times and render counts for each. The camera slowly circles the player while it measures, so
## every scenario sees all directions.
##   camp    - the Frontier Camp: stalls, vendors, the waystone
##   meadow  - Saltmere Flats' south bank, a pack nearby, grass all round
##   vista   - a long, high look over the field (the most grass and terrain on screen)
##   crowd   - the meadow with 16 extra enemies awake and fighting the player
##   flock   - the meadow with a Gullrake flock (9) and a Brinecrab Sentinel awake (step 39: a
##             swarm is many bodies at once)
##   dungeon - an ambush room in the Drowned Spire, sealed with its wave dropped in
##   boss    - the Spire's boss arena with the boss awake
##   skyreach / citadel / sovereign3 - region 4 (step 344): the Skyreach field's widest view, the citadel's sealed
##             arena (Sovereign in phase 1), the master sent into phase 3 (the shattered isles)
##   siege1 / siege2 / siege3 - the three sieges at their heaviest (step 429): a tier-2 ward on every plinth, the last wave
##             on its lanes, seen from the Wardheart. siege1_heart / 2 / 3 - the same yard at the risen heart, sacs up.
##             siegeN_yard is the same view with the wards and no walkers, siegeN_bare before any ward (named only, not in `all`).
##             `prim` draws the primitives the siege models replaced (steps 413-415), for a before / after; `nospores` takes the walkers' drifting spores off.
## Usage (any renderer; on a real machine leave out xvfb):
##   godot --path . --script res://tools/benchmark.gd -- [scenarios,...|all] [frames=600]
##       [warmup=120] [out=user://bench.json] [off=ssao,msaa,glow,fog,shadows,ink] [scale=0.5] [quality=low|medium|high] [ink] [toon]
## or in this container: tools/sh/bench.sh [same args]
## Writes a JSON report (see docs/perf/README.md) and prints a table. The draw call, object and
## triangle counts depend only on the scene, not the GPU; the timings only mean something on
## real hardware (the software Vulkan driver here is ~100x slower than a GPU).

const SCENARIOS := ["camp", "meadow", "vista", "crowd", "flock", "dungeon", "boss", "gloamfen", "hollow", "aetherworks", "crucible", "skyreach", "citadel", "sovereign3",
	"siege1", "siege1_heart", "siege2", "siege2_heart", "siege3", "siege3_heart"]
const SIEGE_PARTS := ["siege1_bare", "siege1_yard", "siege2_bare", "siege2_yard", "siege3_bare", "siege3_yard"]
const HERD_PARTS := ["herd", "herd_bare"]   # step 568 (named only): Saltmere's stampede at full run round you, and the same spot without it
const CROWD := ["Gristlehop", "Rustcarapace", "Mirebulb", "Stormwing", "Hexlantern", "Gristlehop",
	"Rustcarapace", "Mirebulb", "Stormwing", "Gristlehop", "Hexlantern", "Rustcarapace",
	"Gristlehop", "Mirebulb", "Stormwing", "Gristlehop"]   # step 45 C: 12 → 16 (+30% density)
const FLOCK := ["Gullrake", "Gullrake", "Gullrake", "Gullrake", "Gullrake", "Gullrake", "Gullrake",
	"Gullrake", "Gullrake", "Brinecrab Sentinel"]   # step 45 C: 7 → 9 Gullrakes (the Hard swarm pack)
const SETTLE := 20    # frames after teleporting before the warm-up counts (zone look, spawns)

var arena: Node
var scenarios: Array = []
var sample_frames := 600
var warmup := 120
var out_path := "user://bench.json"
var off: Array = []
var scale := 1.0

var _p3 := false     # sovereign3: the master has been sent to phase 3
var _i := 0             # current scenario
var _f := 0             # frames into it
var _last_us := 0
var _samples := {}      # name -> Array of per-frame values
var _results := []
var _vp_rid: RID


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("frames="):
			sample_frames = int(a.substr(7))
		elif a == "extra=0":   # without the one more enemy of step 570
			for place in Tuning.EXTRA_BODIES:
				Tuning.EXTRA_BODIES[place] = 0
		elif a.begins_with("warmup="):
			warmup = int(a.substr(7))
		elif a.begins_with("out="):
			out_path = a.substr(4)
		elif a.begins_with("off="):
			off = Array(a.substr(4).split(",", false))
		elif a.begins_with("scale="):
			scale = float(a.substr(6))
		elif a.begins_with("quality="):   # step 485: a Graphics quality level; `off` still takes single things out
			GraphicsQuality.use(GraphicsQuality.NAMES.find(a.substr(8).capitalize()))
		elif a == "all":
			scenarios = SCENARIOS.duplicate()
		elif a == "prim":
			SiegeKit.use_art = false
		elif a in ["ink", "toon", "nospores"] or a.begins_with("vary="):   # vary: tools/shadow_view.gd
			pass
		else:
			for s in a.split(",", false):
				if s in SCENARIOS or s in SIEGE_PARTS or s in HERD_PARTS:
					scenarios.append(s)
				else:
					push_error("benchmark: unknown scenario '%s' (have %s)" % [s, ", ".join(SCENARIOS)])
	if scenarios.is_empty():
		scenarios = SCENARIOS.duplicate()
	var args := OS.get_cmdline_user_args()
	ModelLibrary.ink = "ink" in args and not "ink" in off
	ModelLibrary.toon = "toon" in args
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.use_save = false   # never touch the player's save
	root.add_child(arena)
	_vp_rid = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp_rid, true)


func _apply_quality() -> void:
	var vp := root.get_viewport()
	vp.scaling_3d_scale = scale
	if "msaa" in off:
		vp.msaa_3d = Viewport.MSAA_DISABLED
	var env: Environment = arena._env
	if "ssao" in off:
		env.ssao_enabled = false
	if "glow" in off:
		env.glow_enabled = false
	if "fog" in off:
		env.fog_enabled = false
	if "shadows" in off:
		arena._sun.shadow_enabled = false


func _process(_delta: float) -> bool:
	var player: PlayerController = arena.player
	player.hp = player.max_hp   # the player never dies mid-run
	# CORE="Bark Plate": an Omega core worn all run, to price it (docs/art/armor.md).
	if _f == 2 and OS.get_environment("CORE") != "":
		player.progress.equipment.core = GearItem.of_armor(SliceContent.armor(OS.get_environment("CORE"), Enums.Grade.OMEGA))
		player.recompute_stats()
	var now := Time.get_ticks_usec()
	var frame_ms := (now - _last_us) / 1000.0
	_last_us = now
	_f += 1
	if _i == 0 and _f == 1:
		_apply_quality()
	var name: String = scenarios[_i]
	if _f == 2:
		_enter(name, player)
	if name in ["crowd", "flock"] and _f == SETTLE + 10:
		for e in arena.get_tree().get_nodes_in_group("enemies"):
			if e.global_position.distance_to(player.global_position) < 20.0:
				e.wake()
	if name == "sovereign3" and _f >= 6 and not _p3:   # step 344 (R4-28): the master sent into phase 3 (screenshot_orrery.gd phase3)
		var d := arena.dungeon as OrreryCitadel
		for e in arena.get_tree().get_nodes_in_group(d.sovereign_room.group_name()):
			if e is ZenithSovereign:
				var zs := e as ZenithSovereign
				zs.target = player
				zs.hp = zs.max_hp * 0.29
				zs.phase = 2
				zs.echoes_called.assign([0])
				zs._advance_phase()
				_p3 = true
				print("benchmark: sovereign3 pushed to phase 3 at frame %d" % _f)
	if name.begins_with("siege"):
		_hold_siege(player)
	if name == "herd" and _f > 4:
		_hold_herd()
	var start := SETTLE + warmup
	if _f > start:
		# The camera circles once over the sample.
		arena.rig.yaw = TAU * float(_f - start) / float(sample_frames)
		_record(frame_ms)
	if _f >= start + sample_frames:
		_results.append(_summarise(name))
		print("benchmark: %s done" % name)
		_i += 1
		_f = 0
		_samples = {}
		if _i >= scenarios.size():
			_finish()
			return true
	return false


## Step 568: the herd runs its field over and over while it is measured.
func _hold_herd() -> void:
	var h := arena.field.waysides[0] as WaysideHerd
	if not h.running:
		h._bolt()
	if h.gone.has(true):
		h.over = false
		h._halo.visible = true
		for i in h.along.size():
			h.gone[i] = false
			h.along[i] = 5.0 * h.phase[i]


## Step 429: keeps the siege on its lanes while it is measured (the Wardheart never falls, the next stage never comes).
func _hold_siege(player: PlayerController) -> void:
	var sg: GateSiege = arena.field.siege if is_instance_valid(arena.field) else null
	if sg == null or not sg.active():
		return
	sg.heart_hp = GateSiege.HEART_MAX
	if is_instance_valid(sg.rot_heart):
		sg.rot_heart.hp = sg.rot_heart.max_hp
	player.global_position = _siege_at
	if OS.get_cmdline_user_args().has("nospores"):
		for e in sg.walkers:
			if is_instance_valid(e):
				for n in e.find_children("*", "CPUParticles3D", true, false):
					(n as CPUParticles3D).hide()


var _siege_at := Vector3.ZERO


## Step 429: a siege scenario. A ward of each kind in turn on every plinth, tier 2; then the last wave, or the heart.
func _enter_siege(name: String, player: PlayerController) -> void:
	var id: StringName = [SaltmereFlats.ID, GloamfenField.ID, AetherworksField.ID][int(name.substr(5, 1)) - 1]
	for n in [1, 2]:   # the clears that open regions 2 and 3, on this throwaway profile
		var d := RegionDef.by_id([&"", GloamfenField.ID, AetherworksField.ID][n])
		if not arena.region_open(d.id):
			arena.progress.record_clear(d.unlock_after, 900.0, Enums.Mode.NORMAL)
	if arena.region != &"":
		arena.go_to_hub(player)
	arena.travel_to_region(player, id)
	if id == GloamfenField.ID:
		arena.field.skip_to_siege()
	var sg: GateSiege = arena.field.siege
	sg.start()
	sg.sap = 10000
	for i in (0 if name.ends_with("_bare") else sg.plinths.size()):
		sg.build_ward(i, WardDef.ORDER[i % WardDef.ORDER.size()])
		sg.upgrade_ward(i)
	var at: Vector3 = arena.field.waystone.global_position + Vector3(0, 0, 2.2)
	if name.ends_with("_heart"):
		sg.wave = sg.total_waves()
		sg._start_heart()
		at = sg.rot_heart.global_position + Vector3(0, 0, 6.0)
	elif name.ends_with("_yard") or name.ends_with("_bare"):
		sg.timer = 100000.0   # the breather holds: nothing on the lanes
	else:
		sg._launch(sg.total_waves())
	_siege_at = at + Vector3(0, 0.1, 0)
	player.global_position = _siege_at
	arena.rig.distance = 24.0
	arena.rig.global_position = _siege_at


func _enter(name: String, player: PlayerController) -> void:
	var rig: CameraRig = arena.rig
	rig.distance = 14.0
	rig.pitch_degrees = 55.0
	rig.clear_frame()
	if name.begins_with("siege"):
		_enter_siege(name, player)
		return
	# The camp is a hub of its own: the other scenarios go through the Realm Portal first, so the
	# region (field and Spire) is loaded.
	# Region 2 opens after the Spire's clear: give this throwaway profile (no save) that clear first.
	var fen := RegionDef.by_id(GloamfenField.ID)
	if name in ["gloamfen", "hollow"] and not arena.region_open(fen.id):
		arena.progress.record_clear(fen.unlock_after, 900.0, Enums.Mode.NORMAL)
	# Region 3 opens after the Hollow's clear (which itself needs the Spire's): give the throwaway profile both.
	var aw := RegionDef.by_id(AetherworksField.ID)
	if name in ["aetherworks", "crucible"] and not arena.region_open(aw.id):
		arena.progress.record_clear(fen.unlock_after, 900.0, Enums.Mode.NORMAL)
		arena.progress.record_clear(aw.unlock_after, 900.0, Enums.Mode.NORMAL)
	# Region 4 opens after the Crucible's clear (step 344, R4-28): the chain of clears, the trial and the three seals,
	# so the citadel's door is open and its waystone attuned (the retry entry, as tools/screenshot_orrery.gd does).
	var sky := RegionDef.by_id(SkyreachField.ID)
	var in_sky: bool = name in ["skyreach", "citadel", "sovereign3"]
	if in_sky and not arena.region_open(sky.id):
		arena.progress.record_clear(fen.unlock_after, 900.0, Enums.Mode.NORMAL)
		arena.progress.record_clear(aw.unlock_after, 900.0, Enums.Mode.NORMAL)
		arena.progress.record_clear(sky.unlock_after, 900.0, Enums.Mode.NORMAL)
		arena.progress.quests_done[OrreryCitadel.ORREY_STONE] = true
		arena.progress.quests_done[SkyreachField.TRIAL_FLAG] = true
		for seal in [SkyreachField.SEAL_DAWN, SkyreachField.SEAL_MOONWELL, SkyreachField.SEAL_STARFALL]:
			arena.progress.quests_done[seal] = true
	if in_sky:
		if arena.region != sky.id:
			arena.travel_to_region(player, sky.id)
		if name != "skyreach" and not arena.dungeon is OrreryCitadel:
			arena.dungeon_key = "citadel"
			arena.build_dungeon()
			arena.enter_dungeon(player)
	elif name in ["aetherworks", "crucible"]:
		if arena.region != aw.id:
			arena.travel_to_region(player, aw.id)
	elif name in HERD_PARTS:
		arena.forced_field_waysides = ["herd"]
		if arena.region == &"":
			arena.travel_to_region(player, SaltmereFlats.ID)
	elif name != "camp" and arena.region == &"":
		arena.travel_to_region(player, GloamfenField.ID if name in ["gloamfen", "hollow"] else SaltmereFlats.ID)
	elif name in ["gloamfen", "hollow"] and arena.region != GloamfenField.ID:
		arena.travel_to_region(player, GloamfenField.ID)
	var l: TileLayout = arena.field.layout if is_instance_valid(arena.field) else null
	var at: Vector3 = arena.CAMP_SPAWN
	match name:
		"camp":
			at = arena.CAMP_SPAWN
		"meadow", "crowd", "flock":
			at = l.center(20, 22)
		"herd", "herd_bare":
			var h := arena.field.waysides[0] as WaysideHerd
			at = h.path[h.path.size() / 2]
			if name == "herd_bare":
				h.over = true
				h.visible = false
		"vista":
			at = l.center(30, 21)
			rig.distance = 48.0
			rig.pitch_degrees = 38.0
		"gloamfen":   # Gloamfen's widest view (step 142): the swamp dressing over the mere and Stilthome
			at = l.center(24, 33)
			rig.distance = 48.0
			rig.pitch_degrees = 38.0
		"dungeon":
			var room: AmbushRoom = arena.dungeon.rooms[1]
			at = room.global_position + Vector3(0, 0, room.size.y / 2.0 - 3.0)
		"hollow":   # Blightroot Hollow's Rot Shaft (step 145): the pool, both lines of pads, the dressing
			var shaft: JumpCourse = (arena.dungeon as BlightrootHollow).courses.shaft
			at = shaft.global_position + Vector3(22.0, 0, 6.0)
			rig.distance = 40.0
			rig.pitch_degrees = 45.0
		"aetherworks":   # the Grounds' widest view (R3-20): the campus ring round the lab dome, relays, pods, dressing
			at = l.center(25, 42)
			rig.distance = 48.0
			rig.pitch_degrees = 38.0
		"crucible":   # the Reactor Climb (step 244): the coolant pit, its pads, the gates and the sweeper, the dressing
			var climb: JumpCourse = (arena.dungeon as Crucible).courses.climb
			at = climb.global_position + Vector3(24.0, 0, -12.0)
			rig.distance = 40.0
			rig.pitch_degrees = 45.0
		"skyreach":   # the Skyreach field's widest view (R4-28): the isles, the cloud sea, the star-glass dressing
			at = l.center(40, 30)
			rig.distance = 48.0
			rig.pitch_degrees = 38.0
		"citadel":   # the Orrery Citadel's arena, sealed, the Sovereign still in phase 1 (R4-28)
			at = (arena.dungeon as OrreryCitadel).arena_center() + Vector3(0, 0.1, OrreryCitadel.RING_RADII[1] + 6.0)
			rig.distance = 40.0
			rig.pitch_degrees = 50.0
		"sovereign3":   # the master's phase 3: the shattered isles, bridges and anchors (as screenshot_orrery.gd phase3)
			at = (arena.dungeon as OrreryCitadel).arena_center() + Vector3(0, 0.1, OrreryCitadel.RING_RADII[1] + 6.0)
			rig.distance = 40.0
			rig.pitch_degrees = 50.0
		"boss":
			var room: AmbushRoom = arena.dungeon.rooms[4]
			at = room.global_position + Vector3(0, 0, room.size.y / 2.0 - 3.0)
	player.global_position = at + Vector3(0, 0.1, 0)
	rig.global_position = player.global_position
	if name in ["crowd", "flock"]:
		for kind in (CROWD if name == "crowd" else FLOCK):
			arena.spawn_test_enemy(kind, Enums.Variant.NORMAL)


func _record(frame_ms: float) -> void:
	var v := {
		"frame_ms": frame_ms,
		"gpu_ms": RenderingServer.viewport_get_measured_render_time_gpu(_vp_rid),
		"render_cpu_ms": RenderingServer.viewport_get_measured_render_time_cpu(_vp_rid),
		"process_ms": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		"physics_ms": Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"objects": Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		"primitives": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
	}
	for k in v:
		if not _samples.has(k):
			_samples[k] = []
		_samples[k].append(v[k])


static func _pct(sorted: Array, p: float) -> float:
	if sorted.is_empty():
		return 0.0
	return sorted[clampi(int(round(p * (sorted.size() - 1))), 0, sorted.size() - 1)]


static func _mean(a: Array) -> float:
	var s := 0.0
	for x in a:
		s += x
	return s / maxf(1.0, a.size())


func _summarise(name: String) -> Dictionary:
	var ft: Array = _samples.get("frame_ms", []).duplicate()
	ft.sort()
	var avg := _mean(ft)
	# "1% low": the average fps of the slowest 1% of frames.
	var worst := ft.slice(int(ft.size() * 0.99))
	var r := {
		"scenario": name,
		"frames": ft.size(),
		"fps_avg": 1000.0 / maxf(avg, 0.001),
		"fps_1pct_low": 1000.0 / maxf(_mean(worst), 0.001),
		"frame_ms_avg": avg,
		"frame_ms_p50": _pct(ft, 0.5),
		"frame_ms_p95": _pct(ft, 0.95),
		"frame_ms_p99": _pct(ft, 0.99),
		"frame_ms_max": ft.back() if not ft.is_empty() else 0.0,
		"enemies": arena.get_tree().get_nodes_in_group("enemies").size(),
	}
	for k in ["gpu_ms", "render_cpu_ms", "process_ms", "physics_ms", "draw_calls", "objects", "primitives"]:
		var a: Array = _samples.get(k, []).duplicate()
		a.sort()
		r[k + "_avg"] = _mean(a)
		r[k + "_max"] = a.back() if not a.is_empty() else 0.0
	return r


func _finish() -> void:
	var vp := root.get_viewport()
	var report := {
		"godot": Engine.get_version_info().string,
		"adapter": RenderingServer.get_video_adapter_name(),
		"vendor": RenderingServer.get_video_adapter_vendor(),
		"api": RenderingServer.get_video_adapter_api_version(),
		"method": ProjectSettings.get_setting("rendering/renderer/rendering_method"),
		"resolution": "%dx%d" % [vp.get_visible_rect().size.x, vp.get_visible_rect().size.y],
		"scale_3d": scale,
		"off": off,
		"ink": ModelLibrary.ink,
		"vram_mb": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		"texture_mem_mb": Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
		"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		"static_mem_mb": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		"frames": sample_frames,
		"warmup": warmup,
		"date": Time.get_datetime_string_from_system(),
		"scenarios": _results,
	}
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(report, "  "))
		f.close()
	else:
		push_error("benchmark: can't write %s" % out_path)
	print("")
	print("benchmark: %s, %s, %s %s, 3D scale %.2f%s" % [report.adapter, report.api, report.method,
		report.resolution, scale, (", off: " + ",".join(off)) if not off.is_empty() else ""])
	print("benchmark: VRAM %.0f MB (textures %.0f MB), %d nodes" % [report.vram_mb, report.texture_mem_mb, report.nodes])
	print("| scenario | fps avg | 1% low | ms p50 | ms p99 | GPU ms | draw calls | objects | triangles |")
	print("|---|---|---|---|---|---|---|---|---|")
	for r in _results:
		print("| %s | %.0f | %.0f | %.1f | %.1f | %.1f | %.0f | %.0f | %.0fk |" % [r.scenario, r.fps_avg,
			r.fps_1pct_low, r.frame_ms_p50, r.frame_ms_p99, r.gpu_ms_avg, r.draw_calls_avg, r.objects_avg,
			r.primitives_avg / 1000.0])
	print("benchmark: wrote %s" % ProjectSettings.globalize_path(out_path))
