extends TestCase
## Step 404: the Lantern Deep's first playable descent (GDD 20). The rules; tools/deep_check.gd plays the trip.


func test_hush_warns_then_builds_then_clears() -> void:
	var h := DeepHush.new()
	var lost := 0.0
	for i in 19:
		lost += h.tick(0.1, false)
	eq(lost, 0.0, "nothing is lost in the grace")
	eq(h.count(), 0)
	check(h.grip() > 0.4, "but the dark is closing in")
	var last := 0.0
	for s in 4:
		var now := 0.0
		for i in 10:
			now += h.tick(0.1, false)
		check(now > last, "second %d out costs more than the one before" % (s + 1))
		last = now
	check(h.count() in [3, 4], "about a stack a second (%d)" % h.count())
	for i in 400:
		h.tick(0.1, false)
	eq(h.count(), int(Tuning.DEEP_HUSH.max), "capped")
	near(h.tick(1.0, false), float(Tuning.DEEP_HUSH.max) * float(Tuning.DEEP_HUSH.share), 0.0001, "the cap's drain")
	for i in 30:
		eq(h.tick(0.1, true), 0.0, "light never hurts")
	eq(h.count(), 0, "and takes it off within three seconds")
	near(h.grip(), 0.0, 0.001)


## A slip off the edge is survivable; staying out is not.
func test_hush_is_fair() -> void:
	var h := DeepHush.new()
	var hp := 1.0
	var t := 0.0
	while hp > 0.0 and t < 60.0:
		hp -= h.tick(0.1, false)
		t += 0.1
		if absf(t - 7.0) < 0.05:
			check(hp > 0.85, "seven seconds out costs less than 15%% (%.2f)" % hp)
	check(t > 14.0 and t < 25.0, "from full HP it takes %.0f s to kill" % t)


func test_hush_status_shows_and_lapses() -> void:
	var s := StatusEffects.new()
	s.hold(Enums.Status.HUSH, 3)
	check(s.has(Enums.Status.HUSH), "on the status row")
	eq((s.active[Enums.Status.HUSH].timers as Array).size(), 3, "three stacks")
	near(s.dealt_mult(), 1.0, 0.0001, "it changes no other number")
	s.hold(Enums.Status.HUSH, 0)
	check(not s.has(Enums.Status.HUSH), "gone at none")


func test_waves_use_real_kinds() -> void:
	for waves in DeepDungeon.WAVES + [DeepDungeon.STEAD_WAVES] + DeepDungeon.LURKERS.map(func(l): return [l[3]]):
		for w in waves:
			for e in w:
				check(EnemyProfiles.DATA.has(e.kind), "%s is an enemy" % e.kind)
				check(e.style in ["burrow", "rise"], "and comes out of the walls or the floor")
	eq(DeepDungeon.WAVES.size(), DeepSegment.STOPS.size(), "a fight for every stop")


func test_save_keeps_the_deep() -> void:
	var p := PlayerProgress.new()
	p.deep_open = true
	p.deepglass = 37
	p.deep_best = 1
	var d := SaveService.to_dict(p)
	var back := SaveService.from_dict(d)
	check(back.deep_open and back.deepglass == 37 and back.deep_best == 1, "saved and read back")
	d.erase("deep")
	back = SaveService.from_dict(d)
	check(not back.deep_open and back.deepglass == 0, "an older save has not been down")
