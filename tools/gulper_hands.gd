extends "res://tools/deep_check.gd"
## Step 687: the Wickgulper in its real lair (cave hazards, caps, the Hush), fought by the balance bot's hands with real HP: how long it lasts and what it costs.
##   $GODOT --headless --fixed-fps 60 --path . --script res://tools/gulper_hands.gd -- colossus seed=1 [hands=skilled] [kit=aetherworks lv=0] [depth=20]
## The way there is skipped. Prints one GULPER line: seconds from the first hit to its fall, damage taken as a share of max HP by what dealt it, falls, disks.
const HumanHand := preload("res://tools/human_hand.gd")

var hand
var boss: Wickgulper
var clock := -1.0        # s since the first hit
var took := {}
var falls := 0
var disks := 0
var cast_t := 0.0


func _arg(key: String, other: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(key + "="):
			return a.substr(key.length() + 1)
	return other


func _initialize() -> void:
	Sim.repeat(int(_arg("seed", "1")))
	var fx := SaveService.load_progress(RegionDef.by_key(_arg("kit", "aetherworks")).entry_fixture())   # the build a player brings to that region
	fx.level = maxi(fx.level, int(_arg("lv", "0")))
	SaveService.save(fx, SAVE)
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.save_path = SAVE
	root.add_child(arena)
	_run.call_deferred()


func _physics_process(delta: float) -> bool:
	Sim.advance(delta)
	if hand != null and is_instance_valid(boss):
		_fight(delta)
	return super(delta)


func _fight(delta: float) -> void:
	if clock >= 0.0:
		clock += delta
	elif boss.hp < boss.max_hp:
		clock = 0.0
	if p.is_dead():
		return
	hand.begin()
	var to: Vector3 = boss.global_position - p.global_position
	to.y = 0.0
	if to.length() > boss.hit_radius() + 1.3:
		hand.stick = to.normalized()
	else:
		hand.face_at = boss.global_position
		hand.swing = true
	cast_t += delta
	if cast_t > 1.5 and to.length() < 9.0:
		for i in PlayerInput.SPELL_ACTIONS.size():
			var sp = p.caster.spell_in(i)
			if sp != null and p.caster.can_cast(sp):
				hand.spell = i
				cast_t = 0.0
				break
	if hand.wants_heal(p) and p._disk_cd <= 0.0 and p.use_disk_id(&"hp_disk_a"):
		disks += 1
	hand.finish(p, self, delta)


func _run() -> void:
	await _frames(5)
	p = arena.player
	var pr: PlayerProgress = arena.progress
	pr.inventory.add_disk(SliceContent.disk(&"hp_disk_a"), 10)
	var depth := int(_arg("depth", "20"))
	pr.deep_best = depth - 1
	pr.deep_held.assign([DeepChart.FIRST, DeepChart.GATE])
	var id: int = DeepChart.of(pr).values().filter(func(c): return c.depth == depth and c.kind == DeepChart.COLOSSUS)[0].id
	arena.enter_deep(p, id)
	var d := _deep()
	await _frames(60)
	for st in d.stops:
		st.logic.state = AmbushRoomState.State.CLEARED
		st.set_physics_process(false)
	d.seg.beetle._halt = d.stops.size()
	d.seg.beetle.state = Glimmerwick.State.CRAWL
	d.seg.beetle.place_at(d.seg.road.get_baked_length() - 14.0)
	await _follow(func(): return d.seg.beetle.state == Glimmerwick.State.DONE, 60.0)
	await _wait(func(): return d.stead.is_sealed(), 8.0, func(): _stand(d.lair.global_position + Vector3(0, 0, 6)))
	var found := func() -> Array: return get_nodes_in_group("enemies").filter(func(e): return e is Wickgulper)
	await _wait(func(): return not found.call().is_empty(), 10.0)
	p.recompute_stats(true)
	p.hp = p.max_hp
	boss = found.call()[0]
	var lv := boss.level
	var hp := boss.max_hp
	p.damaged.connect(func(_w, r): took[str(r.get("by", "?"))] = float(took.get(str(r.get("by", "?")), 0.0)) + float(r.damage) / p.max_hp)
	hand = HumanHand.new(_arg("hands", "skilled"), Sim.dice())
	node_added.connect(hand.saw)
	var won := [false]
	boss.died.connect(func(_w): won[0] = true)
	var was_dead := false
	for i in 60 * 400:
		if won[0] or not is_instance_valid(boss):
			break
		if p.is_dead() and not was_dead:
			falls += 1
			break
		await physics_frame
	print("GULPER ", JSON.stringify({"won": won[0], "s": snappedf(clock, 0.1), "lv": lv, "hp": hp, "plv": pr.level, "php": p.max_hp, "took": took, "disks": disks, "falls": falls, "tally": hand.tally}))
	quit(0)
