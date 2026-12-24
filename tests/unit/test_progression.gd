extends TestCase


func test_stat_block_at_level() -> void:
	var base := StatBlock.make(150, 60, 70, 95, 55, 55, 75)
	var growth := StatBlock.make(14, 4, 3, 3, 2, 2, 2)
	var s := StatBlock.at_level(base, growth, 10)
	near(s.hp, 150 + 14 * 9)
	near(s.strength, 70 + 3 * 9)
	near(StatBlock.at_level(base, growth, 1).hp, 150)


func test_xp_curve() -> void:
	eq(Leveling.xp_to_next(1), 50)
	eq(Leveling.xp_to_next(2), 152)
	eq(Leveling.xp_to_next(10), 1991)
	eq(Leveling.xp_to_next(Tuning.LEVEL_CAP), 0)


func test_add_xp_levels_up_and_caps() -> void:
	var st := {"level": 1, "xp": 0}
	eq(Leveling.add_xp(st, 50), 1)
	eq(st.level, 2)
	eq(st.xp, 0)
	Leveling.add_xp(st, 100000000)
	eq(st.level, Tuning.LEVEL_CAP)
	eq(st.xp, 0)


func test_tech_gain_formula() -> void:
	near(TechProgress.gain_per_hit(true, 1, 1, false), Tuning.TECH_PER_HIT * 2.0, 0.0001, "specialty doubles")
	near(TechProgress.gain_per_hit(false, 30, 30, false), Tuning.TECH_PER_HIT * 0.66, 0.0001)
	near(TechProgress.gain_per_hit(false, 61, 61, false), Tuning.TECH_PER_HIT * 0.25, 0.0001)
	near(TechProgress.gain_per_hit(false, 30, 10, false), Tuning.TECH_PER_HIT * 0.66 * 0.25, 0.0001, "weak enemies floor at 0.25")
	near(TechProgress.gain_per_hit(false, 10, 40, false), Tuning.TECH_PER_HIT * 1.5, 0.0001, "strong enemies cap at 1.5")
	near(TechProgress.gain_per_hit(false, 1, 1, true), Tuning.TECH_PER_HIT * 0.5, 0.0001, "blocked = half")


func test_tech_cap_and_gating() -> void:
	var t := TechProgress.new()
	check(t.can_equip(Enums.WeaponType.SLASH, Enums.Grade.ALPHA), "Alpha is always usable")
	check(not t.can_equip(Enums.WeaponType.SLASH, Enums.Grade.BETA), "Beta needs 150")
	var hits := 0
	while t.get_tech(Enums.WeaponType.SLASH) < 150.0:
		t.add_hit(Enums.WeaponType.SLASH, true, 1, 1)
		hits += 1
	eq(hits, TechProgress.hits_between(0, 150, Tuning.TECH_PER_HIT * 2.0), "add_hit follows the curve")
	check(t.can_equip(Enums.WeaponType.SLASH, Enums.Grade.BETA), "150 unlocks Beta")
	check(not t.can_equip(Enums.WeaponType.BLUNT, Enums.Grade.BETA), "tech is per type")
	t.values[Enums.WeaponType.SLASH] = Tuning.TECH_CAP - 0.01   # step 195: the pace is slow, so start next to the cap
	for i in 10:
		t.add_hit(Enums.WeaponType.SLASH, true, 1, 50)
	near(t.get_tech(Enums.WeaponType.SLASH), Tuning.TECH_CAP)
	eq(t.dominant_type(), Enums.WeaponType.SLASH)


func test_tech_curve_slows_as_tech_rises() -> void:
	near(TechProgress.curve_factor(0), 1.0)
	near(TechProgress.curve_factor(400), pow(2.0, -1.2), 0.0001)
	check(TechProgress.curve_factor(2600) < 0.1, "late tech gains under 10% per hit")
	near(TechProgress.gain_per_hit(true, 1, 1, false, 400), Tuning.TECH_PER_HIT * 2.0 * pow(2.0, -1.2), 0.0001)
	# Each grade takes longer to reach than the one before, counting from the previous grade.
	var prev_span := 0
	for g in range(1, Tuning.GRADE_TECH_REQ.size()):
		var span := TechProgress.hits_between(Tuning.GRADE_TECH_REQ[g - 1], Tuning.GRADE_TECH_REQ[g], Tuning.TECH_PER_HIT * 2.0)
		check(span > prev_span, "grade %d span %d should exceed %d" % [g, span, prev_span])
		prev_span = span


func test_tech_roundtrip() -> void:
	var t := TechProgress.new()
	t.add_hit(Enums.WeaponType.SHOT, false, 1, 1)
	var t2 := TechProgress.new()
	t2.from_dict(t.to_dict())
	near(t2.get_tech(Enums.WeaponType.SHOT), Tuning.TECH_PER_HIT)


func test_catchup_tech() -> void:
	var t := TechProgress.new()
	t.values[Enums.WeaponType.SLASH] = 400.0
	var base := TechProgress.gain_per_hit(false, 1, 1, false, 0.0)
	near(t.add_hit(Enums.WeaponType.SHOT, false, 1, 1), base * Tuning.CATCHUP_TECH_MULT, 0.0001, "below half of best: x1.5")
	# the best type itself gets no bonus
	var before: float = t.get_tech(Enums.WeaponType.SLASH)
	near(t.add_hit(Enums.WeaponType.SLASH, false, 1, 1), TechProgress.gain_per_hit(false, 1, 1, false, before), 0.0001, "best type: no bonus")
	# at exactly half of best the bonus is gone
	t.values[Enums.WeaponType.SLASH] = 400.0
	t.values[Enums.WeaponType.SHOT] = 400.0 * Tuning.CATCHUP_FRACTION
	near(t.catchup_mult(Enums.WeaponType.SHOT), 1.0, 0.0001, "at half: no bonus")
	t.values[Enums.WeaponType.SHOT] = 400.0 * Tuning.CATCHUP_FRACTION - 0.01
	near(t.catchup_mult(Enums.WeaponType.SHOT), Tuning.CATCHUP_TECH_MULT, 0.0001, "just under half: bonus")
	# nothing trained yet: nobody gets it; Cast never does
	var fresh := TechProgress.new()
	near(fresh.catchup_mult(Enums.WeaponType.SLASH), 1.0, 0.0001, "all zero: no bonus")
	near(t.catchup_mult(Enums.WeaponType.CAST), 1.0, 0.0001, "Cast excluded")
	# Cast tech does not raise the bar for weapon types
	var c := TechProgress.new()
	c.values[Enums.WeaponType.CAST] = 2000.0
	near(c.catchup_mult(Enums.WeaponType.SLASH), 1.0, 0.0001, "Cast is not the best type")



func test_mode_tech_mult() -> void:
	eq(Tuning.MODE_TECH_MULT.size(), Enums.Mode.size(), "one per mode")
	for m in range(1, Enums.Mode.size()):
		check(Tuning.MODE_TECH_MULT[m] > Tuning.MODE_TECH_MULT[m - 1], "each harder mode gives more tech")
	var n := TechProgress.new()
	var h := TechProgress.new()
	var gn := n.add_hit(Enums.WeaponType.SHOT, false, 1, 1)
	var gh := h.add_hit(Enums.WeaponType.SHOT, false, 1, 1, false, Enums.Mode.HARD)
	near(gh, gn * Tuning.MODE_TECH_MULT[Enums.Mode.HARD], 0.0001, "Hard scales the gain")


func test_difficulty_scaling() -> void:
	eq(Difficulty.enemy_level(1, 15, 20, Enums.Mode.NORMAL), 15, "clamped to band top")
	eq(Difficulty.enemy_level(5, 15, 1, Enums.Mode.NORMAL), 5, "clamped to band bottom")
	eq(Difficulty.enemy_level(1, 15, 20, Enums.Mode.HARD), 28, "step 276: Hard is your level +8")
	eq(Difficulty.enemy_level(1, 15, 9, Enums.Mode.HARD), 17, "17 is over the Hard floor of 16")
	eq(Difficulty.enemy_level(1, 15, 50, Enums.Mode.HARD), 58, "no top from Hard up")
	eq(Difficulty.enemy_level(1, 15, 2, Enums.Mode.HARD), 16, "never below the Hard floor")
	eq(Difficulty.enemy_level(1, 15, 20, Enums.Mode.VERY_HARD), 32, "Very Hard is your level +12")
	eq(Difficulty.enemy_level(1, 40, 40, Enums.Mode.HARD), 48, "full game: over the floor of 41")
	near(Difficulty.overload_hp_mult(10), 5.2338, 0.001)
	near(Difficulty.overload_dmg_mult(10), 2.5937, 0.001)
	near(Difficulty.overload_xp_mult(10), 2.2)
	near(Difficulty.overload_shard_mult(10), 2.5)
	check(is_finite(Difficulty.overload_hp_mult(500)), "endless Overload stays finite")
	near(Difficulty.coop_hp_mult(4), 3.25)


func test_shardkeeper_costs() -> void:
	eq(Shardkeeper.stat_cost(0), 20)
	eq(Shardkeeper.stat_cost(3), 160)
	eq(Shardkeeper.ko_loss(105), 10)


## Step 235: the 18 Dec 2026 Normal playtest (region 1, region 2 to the Gloamfen gate) accepted the
## step 195 tech pace. Changing these numbers changes how fast grades open: replay it first (GDD 04, GDD 09).
func test_tech_pace_is_the_accepted_one() -> void:
	near(Tuning.TECH_PER_HIT, 0.24, 0.0001, "accepted tech per hit (0.22 until the owner's Normal clear, step 373)")
	eq(Tuning.GRADE_TECH_REQ, [0, 150, 400, 800, 1300, 1900, 2600], "accepted grade thresholds")
	near(Tuning.TECH_CURVE_K, 400.0, 0.0001, "accepted curve")
	near(Tuning.TECH_CURVE_EXP, 1.2, 0.0001, "accepted curve")
	eq(TechProgress.hits_between(0, 150, Tuning.TECH_PER_HIT * 2.0), 385, "Beta: 385 specialty hits (Lv 1-20, even level)")
	eq(TechProgress.hits_between(150, 400, Tuning.TECH_PER_HIT * 2.0), 977, "Gamma: 977 more")


## Step 501: a second of swinging earns about the same tech with any family.
func test_tech_speed_factor() -> void:
	var lb := SliceContent.weapon("Longblade")
	var tw := SliceContent.weapon("Twinblades")
	eq(TechProgress.speed_factor(lb), 1.0, "the pace was measured with a Longblade")
	var lb_rate := 1.0 / TechProgress.seconds_per_hit(lb)
	var tw_rate := TechProgress.speed_factor(tw) / TechProgress.seconds_per_hit(tw)
	near(tw_rate, lb_rate, lb_rate * 0.1, "Twinblades earn a Longblade's tech per second")
	eq(TechProgress.speed_factor(SliceContent.weapon("Launcher")), Tuning.TECH_SPEED_MAX, "slow: capped")
	eq(TechProgress.speed_factor(SliceContent.weapon("Scattergun")), Tuning.TECH_SPEED_MIN, "every pellet is a hit")
	for f in SliceContent.FAMILIES:
		var v := TechProgress.speed_factor(SliceContent.weapon(f))
		check(v >= Tuning.TECH_SPEED_MIN and v <= Tuning.TECH_SPEED_MAX, "%s: %f" % [f, v])
	var t := TechProgress.new()
	var half := t.add_hit(Enums.WeaponType.SLASH, false, 1, 1, false, Enums.Mode.NORMAL, INF, 0.5)
	near(half, TechProgress.gain_per_hit(false, 1, 1, false) * 0.5, 0.0001, "it reaches the hit")


## A Bell Shard is worth the same whatever is held: it never takes the speed factor.
func test_bell_shard_ignores_weapon_speed() -> void:
	var shard := TechProgress.new()
	var plain := TechProgress.new()
	UnderTrip.shard_tech(shard, Enums.WeaponType.SLASH, false, 1, 1, Enums.Mode.NORMAL)
	for i in Tuning.KB_SHARD_HITS:
		plain.add_hit(Enums.WeaponType.SLASH, false, 1, 1)
	near(shard.get_tech(Enums.WeaponType.SLASH), plain.get_tech(Enums.WeaponType.SLASH), 0.0001)


## Step 373: tougher enemies teach faster until Delta opens.
func test_late_enemies_raise_low_tech_faster() -> void:
	var slash := Enums.WeaponType.SLASH
	var t := TechProgress.new()
	t.values[slash] = 530.0
	near(t.late_mult(slash, 40), 1.0, 0.0001, "Lv 40 is not over it")
	near(t.late_mult(slash, 41), 1.65, 0.0001, "Lv 41 is: the Aetherworks")
	near(t.late_mult(slash, 53), 1.65, 0.0001, "and its top level, 53")
	near(t.late_mult(slash, 54), 4.0, 0.0001, "the Skyreach's floor gives the bigger bonus (step 487)")
	near(t.late_mult(Enums.WeaponType.CAST, 70), 1.0, 0.0001, "Cast is not a weapon")
	near(t.add_hit(slash, true, 58, 66), TechProgress.gain_per_hit(true, 58, 66, false, 530.0) * 4.0, 0.0001, "it reaches the hit")
	t.values[slash] = Tuning.TECH_LATE_BELOW
	near(t.late_mult(slash, 70), 1.0, 0.0001, "gone at Delta's requirement")
	eq(int(Tuning.TECH_LATE_BELOW), Tuning.GRADE_TECH_REQ[Enums.Grade.DELTA], "that is Delta's")
	# Step 487: the bands sit on the regions' Normal levels, so a retuned region has to move them too.
	var sky := RegionDef.by_id(&"skyreach")
	var lab := RegionDef.by_id(&"aetherworks")
	check(sky.field_band_for(Enums.Mode.NORMAL).x > Tuning.TECH_LATE_BANDS[1][0], "every Skyreach enemy is over the last band")
	check(lab.dungeon_band_for(Enums.Mode.NORMAL).y + 1 <= Tuning.TECH_LATE_BANDS[1][0], "no Aetherworks enemy is")
