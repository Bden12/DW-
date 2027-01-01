extends TestCase
## Step 651 (docs/PLAN-playtest-6.md row D): Normal 25% harder. What a pack's hits are worth, the Elite in a led pack, the softer Super
## Elite on Hard, the soft bosses, and the parry sign of the Ordeals' guardians.

const FAR := Vector3(4000, 0, 4000)


func _enemy(kind: String, level: int, variant := Enums.Variant.NORMAL, mode := Enums.Mode.NORMAL) -> Enemy:
	var e := SliceContent.make_enemy(kind)
	e.setup(kind, level, variant, 7, mode)
	own(e)
	return e


func test_a_packs_hits_by_mode_level_and_rank() -> void:
	eq(Tuning.BLOW_PLAIN.size(), Enums.Mode.size())
	eq(Tuning.BLOW_RED.size(), Enums.Mode.size())
	near(_enemy("Siltmaw", 8).blow_mult(true), 1.0, 0.0001, "the first hour is as it was")
	near(_enemy("Siltmaw", 15).blow_mult(true), 1.25, 0.0001, "half way")
	near(_enemy("Siltmaw", 22).blow_mult(true), 1.5, 0.0001, "red specials")
	near(_enemy("Siltmaw", 36).blow_mult(true), 1.5, 0.0001, "region 2 ends before the second climb")
	near(_enemy("Siltmaw", 36).blow_mult(false), 1.15, 0.0001, "plain blows")
	near(_enemy("Siltmaw", 38).blow_mult(true), 2.0, 0.0001, "region 3 on: red specials")
	near(_enemy("Siltmaw", 60).blow_mult(false), 1.4, 0.0001, "and plain blows")
	near(_enemy("Siltmaw", 60, Enums.Variant.ELITE).blow_mult(true), 2.0, 0.0001, "Elites too")
	near(_enemy("Siltmaw", 60, Enums.Variant.SUPER_ELITE).blow_mult(true), 1.0, 0.0001, "a Super Elite keeps its damage")
	near(_enemy("Siltmaw", 60, Enums.Variant.NORMAL, Enums.Mode.HARD).blow_mult(true), 1.2, 0.0001)
	near(_enemy("Siltmaw", 100, Enums.Variant.NORMAL, Enums.Mode.NIGHTMARE).blow_mult(true), 1.0, 0.0001, "Nightmare as it was")
	near(_enemy("Specimen Zero", 50).blow_mult(true), 1.0, 0.0001, "never a boss")
	near(_enemy("Custodian", 50).blow_mult(true), 1.0, 0.0001, "nor a mini-boss")


func test_a_blow_is_raised_to_the_cap_and_never_lowered() -> void:
	var e := _enemy("Siltmaw", 60)
	near(e.raised_blow(200.0, true, 1000.0), 400.0, 0.01, "under the cap: the whole raise")
	near(e.raised_blow(400.0, true, 1000.0), 450.0, 0.01, "stopped at the cap")
	near(e.raised_blow(560.0, true, 1000.0), 560.0, 0.01, "one that stood above it stays")
	near(_enemy("Siltmaw", 60, Enums.Variant.ELITE).raised_blow(400.0, true, 1000.0), 450.0, 0.01, "Elites as well")
	near(_enemy("Siltmaw", 60, Enums.Variant.NORMAL, Enums.Mode.HARD).raised_blow(400.0, true, 1000.0), 480.0, 0.01, "Normal alone has a cap")


func test_a_super_elite_is_softer_on_hard_only_in_hp() -> void:
	var by := []
	for m in Enums.Mode.values():
		var e := _enemy("Siltmaw", 60, Enums.Variant.SUPER_ELITE, m)
		by.append(e.max_hp / Tuning.MODE_ENEMY_HP[m])
	near(by[1] / by[0], 0.7, 0.001)
	near(by[2] / by[0], 0.85, 0.001)
	near(by[3] / by[0], 1.0, 0.001)
	near(Tuning.VARIANT_MULTS[Enums.Variant.SUPER_ELITE].hp, 15.0, 0.0001, "the shared number stands")


func test_specimen_zero_by_mode_and_the_wickgulper_left_alone() -> void:
	eq(Tuning.SZ_DMG_MULT, [2.35, 2.1, 1.7, 1.2])   # 1.8 / 1.6 / 1.3 before step 703
	eq(SliceContent.BOSSES["Wickgulper"].stats[2], 34, "its row is its own copy")
	eq(SliceContent.BOSSES["Custodian"].stats[2], 54)
	eq(SliceContent.BOSSES["Patient Nine"].stats[2], 51)


func test_one_led_pack_in_five_brings_an_elite_past_region_1() -> void:
	var f := GloamfenField.new()
	f.rng.seed = 651
	var n := 0
	for i in 2000:
		var v := [-1, -1, -1]
		f._bring_elite(v)
		n += v.count(Enums.Variant.ELITE)
	near(n / 2000.0, Tuning.LED_PACK_ELITE, 0.03, "about one in five, and one Elite")
	var has := [Enums.Variant.ELITE, -1]
	var pinned := [Enums.Variant.RARE]
	for i in 100:
		f._bring_elite(has)
		f._bring_elite(pinned)
	eq(has, [Enums.Variant.ELITE, -1], "a pack that has one gets no second")
	eq(pinned, [Enums.Variant.RARE], "a pinned rank stays")
	f.free()
	var s := SaltmereFlats.new()
	var v := [-1, -1, -1]
	for i in 200:
		s._bring_elite(v)
	eq(v, [-1, -1, -1], "never in Saltmere")
	s.free()


## The sign comes PARRY_WINDOW and a beat before the blow, however long the blow is held, and only once a blow.
func test_a_guardian_calls_the_parry_before_a_held_blow() -> void:
	var g := OrdealGuardian.make("Dawn Lion", 55, Enums.Mode.NORMAL, [&"shatter"], {"special_range": [98.0, 99.0], "special_cd": [90.0, 99.0],
		"glare_range": null, "string": null, "windup": 0.62, "delay_chance": 1.0, "delay": 0.42}, 5)
	own(g)
	TestCase.tree.root.add_child(g)
	g.global_position = FAR
	g._begin_windup()
	near(g.blow_in(), 0.62 + 0.42, 0.2, "the hold is in it")
	var lead := Tuning.PARRY_WINDOW + Sluiceguard.CUE_LEAD
	g._timer = lead + 0.2
	g._physics_process(0.01)
	check(g._parry_call == null, "not yet")
	g._timer = lead
	g._physics_process(0.01)
	check(g._parry_call != null and g._parry_call.visible, "now")
	g._state = Enemy.State.RECOVER
	g._timer = 5.0
	g._physics_process(0.01)
	check(not g._parry_call.visible, "gone once it has struck")
	g._begin_windup()
	check(not g._called, "and the next blow has its own")
