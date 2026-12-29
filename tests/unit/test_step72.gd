extends TestCase
## Step 72: the Bounty Elite (GDD 09 Field events): an opt-in post by the portal home; the quarry is a
## named Elite that gains a trait on a countdown and pays more for each, up to three.


func _field(bounty: int, hunt: int = 0, seed_value: int = 7) -> SaltmereFlats:
	var f := SaltmereFlats.new()
	f.forced_waysides = [""]   # not what these tests are about, and a third of the time a field takes to build
	f.rng.seed = seed_value
	f.forced_hunt = hunt
	f.forced_bounty = bounty
	f.build()
	return f


func test_post_only_when_offered_and_never_with_a_hunt() -> void:
	var on := _field(1)
	check(on.bounty_post != null and on.bounty == null, "forced on: a post, nothing taken yet")
	on.free()
	var off := _field(0)
	check(off.bounty_post == null, "forced off: no post")
	off.free()
	var rolled := _field(-1, 1)
	check(rolled.hunt != null and rolled.bounty_post == null, "a hunt trip has no post")
	rolled.free()
	var forced := _field(1, 1)
	check(forced.hunt == null and forced.bounty_post != null, "forcing a bounty clears the hunt: never both")
	forced.free()


func test_tiers_set_starting_traits() -> void:
	for pair in [["patient", 1], ["hardened", 2], ["mythic", 3]]:
		var f := _field(1)
		var e := f.take_bounty(pair[0])
		check(e != null, "%s: a quarry" % pair[0])
		eq(e.variant, Enums.Variant.ELITE, "an Elite")
		eq(e.traits.size(), pair[1], "%s starts with %d traits" % [pair[0], pair[1]])
		var distinct := {}
		for t in e.traits:
			distinct[t] = true
		eq(distinct.size(), e.traits.size(), "traits are distinct")
		eq(f.bounty.queue.size(), 3 - pair[1], "the rest are queued")
		check(e._plate != null and e._plate.text.contains("Bounty"), "the plate names the bounty")
		f.free()


func test_growing_pays_more_and_caps() -> void:
	var f := _field(1)
	var e := f.take_bounty("patient")
	var b := f.bounty
	var base := b.base_reward
	eq(e.reward_mult, base * Bounty.pay_for(1), "1 trait pay")
	var next: int = b.queue[0]
	var warned := []
	f.field_event.connect(func(k, _t, _a): warned.append(k))
	b.tick(Bounty.GROW_EVERY - 5.0)
	check(&"bounty_warn" in warned, "a warning comes before the trait")
	check(e._plate.text.contains(EliteTraits.NAMES[next]), "the plate names the NEXT trait")
	b.tick(5.0)
	eq(e.traits.size(), 2, "it gains the trait on time")
	check(e.has_trait(next), "the trait it was said to gain")
	eq(e.reward_mult, base * Bounty.pay_for(2), "pay rises with it")
	b.tick(Bounty.GROW_EVERY)
	eq(e.traits.size(), 3, "third trait")
	b.tick(Bounty.GROW_EVERY * 5.0)
	eq(e.traits.size(), Bounty.MAX_TRAITS, "capped at three")
	eq(e.reward_mult, base * Bounty.pay_for(3), "top pay")
	check(e.plate_note.contains("full strength"), "the plate says it has stopped growing")
	f.free()


func test_mythic_pays_a_premium_and_does_not_grow() -> void:
	var f := _field(1)
	var e := f.take_bounty("mythic")
	var base := f.bounty.base_reward
	eq(e.reward_mult, base * Bounty.pay_for(3, true), "premium over growing into it")
	f.bounty.tick(500.0)
	eq(e.traits.size(), 3, "does not grow")
	f.free()


func test_one_bounty_a_trip() -> void:
	var f := _field(1)
	check(f.take_bounty("patient") != null, "first taken")
	check(f.take_bounty("mythic") == null, "only one a trip")
	check(not f.bounty_post.enabled, "the post is spent")
	f.free()


## The Elite's trait roll is unseeded, so run it many times: both with and without Hasted rolled.
func test_hasted_applies_when_gained_mid_life() -> void:
	var with_it := 0
	var f := _field(1)
	for i in 40:   # one field, forty bounties: building it is the slow part
		f.rng.seed = i
		var e := f.take_bounty("patient")
		var had := e.has_trait(EliteTraits.Trait.HASTED)
		with_it += 1 if had else 0
		if had:
			# Already hasted: gaining it again must do nothing (no stacking, no duplicate).
			var fast := e.move_speed
			e.gain_trait(EliteTraits.Trait.HASTED)
			check(absf(e.move_speed - fast) < 0.001, "already Hasted: no stacking (%f vs %f)" % [e.move_speed, fast])
			_drop_bounty(f)
			continue
		var speed := e.move_speed
		e.gain_trait(EliteTraits.Trait.HASTED)
		check(absf(e.move_speed - speed * EliteTraits.HASTE_MULT) < 0.001,
			"Hasted speeds it up when gained (%f from %f, traits %s)" % [e.move_speed, speed, e.traits])
		var n := e.traits.size()
		e.gain_trait(EliteTraits.Trait.HASTED)
		eq(e.traits.size(), n, "a trait is never gained twice")
		check(absf(e.move_speed - speed * EliteTraits.HASTE_MULT) < 0.001, "and does not stack")
		_drop_bounty(f)
	f.free()
	check(with_it < 40, "some runs gained it mid-life")


## The bounty is gone and the field can give another (a trip gives only one).
func _drop_bounty(f: SaltmereFlats) -> void:
	f.bounty.target.free()
	f.bounty = null


func test_kill_leaves_a_heart_shard_by_traits() -> void:
	var f := _field(1)
	var e := f.take_bounty("hardened")
	var got := []
	f.field_event.connect(func(k, _t, _a): got.append(k))
	e.died.emit(e)
	check(&"bounty_done" in got, "a claim message")
	check(f.bounty.shard != null, "a heart-shard bloom")
	eq(Bounty.shards_for(2), 90, "two traits: 90 shards")
	f.free()
