extends TestCase
## Step 356 (playtest 4, R1): after the Starhook trial the way to the Dawn Sanctum is plain: a star trail from the
## trial to Dawn's hook chain, a ledger goal that shows the moment the trial is won, and Aurelle's line.


func _layout() -> TileLayout:
	return TileLayout.new(SkyreachField.MAP, SkyreachField.ORIGIN_COL, 0.0, "")


func test_trail_runs_on_ground_from_the_trial_to_dawns_chain() -> void:
	var l := _layout()
	var cells := SkyreachField.trail_cells()
	check(cells.size() >= 20, "a trail, not a few dots (%d)" % cells.size())
	var shut := {}
	for c in SkyreachField.GLASS_CELLS + SkyreachField.VEIL_CELLS[&"moon"] + SkyreachField.VEIL_CELLS[&"star"]:
		shut[c] = true
	for p in cells:
		var c := Vector2i(roundi(p.x), roundi(p.y))
		check(not "v#".contains(l.at(c.x, c.y)), "glyph %s stands over land" % str(p))
		check(not shut.has(c), "glyph %s is on the open way (no veil or glass)" % str(p))
	for i in range(1, cells.size()):
		check(cells[i - 1].distance_to(cells[i]) <= SkyreachField.TRAIL_STEP + 0.01, "no gap in the trail at %d" % i)
	var trial_side: Vector2 = cells[0]
	check(trial_side.x < 24.0, "it starts on the trial isle")
	var foot: Vector2 = SkyreachField.HOOKS["dawn"].from
	check(cells[cells.size() - 1].distance_to(foot) < 1.5, "it ends at the foot of Dawn's hook chain")
	var stone := l.find("w")[0]
	for p in cells:
		check(p.distance_to(Vector2(stone)) > 0.9, "the trail steps round the hub waystone (%s)" % str(p))


func test_trail_glyphs_light_in_order() -> void:
	# The wave's head reaches glyph i before glyph i+1: brightest first at the trial end.
	var t := 0.5
	check(StarTrail.glow(int(t * StarTrail.SPEED), t) > StarTrail.glow(int(t * StarTrail.SPEED) + 2, t),
		"the glyph the wave is on outshines the next ones")
	check(StarTrail.glow(0, 0.0) >= StarTrail.PEAK - 0.01, "the wave starts at the trial end")
	check(StarTrail.glow(5, 0.0) <= StarTrail.BASE + 0.01, "further glyphs wait their turn")
	check(StarTrail.COLOR.b > StarTrail.COLOR.r, "blue-white: safe, never red")


func test_trail_is_not_a_hook_target() -> void:
	var tr := StarTrail.new()
	tr.build([Vector3.ZERO, Vector3(5, 0, 0)])
	check(not tr.is_in_group(StarAnchor.GROUP), "the trail joins no anchor group")
	for g in tr.glyphs:
		check(not g.is_in_group(StarAnchor.GROUP), "no glyph is grabbable")
	tr.free()


func test_goal_shows_after_the_trial_and_ends_at_dawn() -> void:
	var p := PlayerProgress.new()
	var g := Goals.find(&"skyreach_dawn_way")
	check(not g.is_empty(), "the goal exists")
	check(not Goals.is_visible(p, g), "hidden on a fresh save")
	p.quests_done[SkyreachField.TRIAL_FLAG] = true
	check(Goals.is_visible(p, g) and not Goals.is_done(p, g), "shows, not done, once the trial is won")
	check(g.desc.contains("star anchors"), "it says to follow the star anchors")
	p.quests_done[SkyreachField.DAWN_REACHED] = true
	check(Goals.is_done(p, g), "done at the Dawn door")
	check(Goals.claim(p, g.id), "claimable")


func test_celestial_leads_with_the_way_after_the_trial() -> void:
	check(SkyreachField.CELESTIAL_AFTER_TRIAL.contains("star anchors"), "Aurelle names the anchors")
	check(SkyreachField.CELESTIAL_AFTER_TRIAL.contains("Dawn Sanctum"), "and where they lead")
