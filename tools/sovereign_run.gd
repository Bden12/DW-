extends SceneTree
## Step 334 (R4-22): a scripted fight with the Zenith Sovereign (`-- dps=195 hit=0.55 seed=1`), no engine physics: a stand-in
## player with endless HP hits it at `dps` x `hit` (the share of the time it is in reach) while it is closed, and every blow in a
## lock or a topple counts in full. Prints the cycle log (the ring, the lock, the gem broken), the time to kill and the openings
## used (`shield=25`: seconds the stand-in takes to open phase 3's shield; `echo=ignore`: it never kills an echo;
## `gems=keep`: no gem breaks, so phase 2's Conjunction runs every cycle). Specimen Zero's measured pace on Normal is about 195 HP/s at 55% uptime (3-4 minutes for its 41,000 HP at Lv 51).

func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	await process_frame
	var dps := 195.0
	var hit := 0.55
	var keep_gems := false
	var shield_after := 25.0   # step 342: seconds to cross to the Sun isle and beam the mirror once the shield is up
	var echo_kill := true      # the stand-in turns on an echo and kills it (echo=ignore: it lets the move come)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shield="):
			shield_after = float(a.substr(7))
		if a == "echo=ignore":
			echo_kill = false
		if a == "gems=keep":
			keep_gems = true   # step 342: no gem ever breaks (a player who never aims at them), so every ring stays in the rotation
		if a.begins_with("dps="):
			dps = float(a.substr(4))
		if a.begins_with("hit="):
			hit = float(a.substr(4))
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	root.add_child(pc)
	pc.global_position = Vector3(-1150 + 9, 0, 1150)
	pc.max_hp = 1.0e9
	pc.hp = pc.max_hp
	var e := ZenithSovereign.new()
	e.setup("Zenith Sovereign", 51, Enums.Variant.NORMAL, 7)
	root.add_child(e)
	e.global_position = Vector3(-1150, 0, 1150)
	e.target = pc
	e._physics_process(0.0)
	e._retarget = 1.0e9
	var clock := {"t": 0.0}
	var dt := 0.05
	var open_t := 0.0
	e.gem_broken.connect(func(r): print("  %6.1fs  gem %s broken (HP %.0f%%)" % [clock.t, ZenithSovereign.RING_NAMES[r], e.hp / e.max_hp * 100.0]))
	e.toppled_now.connect(func(): print("  %6.1fs  TOPPLED (HP %.0f%%)" % [clock.t, e.hp / e.max_hp * 100.0]))
	e.phase_changed.connect(func(p): print("  %6.1fs  phase %d" % [clock.t, p]))
	e.echo_called.connect(func(r): print("  %6.1fs  echo of the %s (HP %.0f%%)" % [clock.t, RoyalEcho.KINDS[r], e.hp / e.max_hp * 100.0]))
	e.shield_broken.connect(func(): print("  %6.1fs  the last shield breaks (orrery x%.1f)" % [clock.t, e.orrery_speed()]))
	var shield_t := 0.0
	e.locked.connect(func(r): print("  %6.1fs  lock on the %s (HP %.0f%%, gems %d)" % [clock.t, ZenithSovereign.RING_NAMES[r] + " ring" if r >= 0 else "bare crown", e.hp / e.max_hp * 100.0, e.gems_broken()]))
	while not e.is_dead() and clock.t < 1800.0:
		e._physics_process(dt)
		for n in root.get_children():
			if n is AttackTelegraph:
				n._process(dt)
		clock.t += dt
		var share := 1.0 if e.is_open() else hit
		if e.is_open():
			open_t += dt
		if e.shield_up:
			shield_t += dt
			if shield_t >= shield_after:
				e.shield_lit(dt)
			continue
		if echo_kill and e.echo_live():
			e.echo.receive({"damage": maxi(1, roundi(dps * dt * hit)), "crit": false, "blocked": false}, pc)
			continue
		if e.stage != ZenithSovereign.Stage.ROAR:
			e.receive({"damage": maxi(1, roundi(dps * dt * share)), "crit": false, "blocked": false}, pc)
		if keep_gems:
			for i in 3:
				e.gem_hp[i] = e.gem_max
	print("\n%s after %.0f s (%.1f min): %d cycles, %d topples, gems %d, open %.0f s (%.0f%%), lances %d orbits %d pulls %d, borrows %s, conjunctions %s, orrery x%.1f, echoes %s (%d cast), carried %d" % [
		"DEAD" if e.is_dead() else "ALIVE at %.0f%%" % (e.hp / e.max_hp * 100.0), clock.t, clock.t / 60.0, e.cycles, e.topples, e.gems_broken(), open_t, open_t / clock.t * 100.0,
		e.lances, e.orbits, e.pulls, str(e.borrows), str(e.conj_pairs), e.orrery_speed(), str(e.echoes_called), e.echoes_cast, e.carried])
	quit(0)
