extends TestCase
## Step 650: once the lampstead is held the Hush still hurts past the lamps, at half strength; your reward stands in light.


## Share of max HP lost and grip after `secs` out of the light.
func _out(strength: float, secs: float) -> Vector2:
	var h := DeepHush.new()
	h.strength = strength
	var lost := 0.0
	for i in roundi(secs * 10.0):
		lost += h.tick(0.1, false)
	return Vector2(lost, h.grip())


func test_full_half_and_lit() -> void:
	var held := float(Tuning.DEEP_HUSH_HELD)
	near(held, 0.5, 0.0001, "half the strength")
	var full := _out(1.0, 15.0)
	var half := _out(held, 15.0)
	near(half.x, full.x * held, 0.0001, "half the drain")
	near(half.y, full.y * held, 0.0001, "and the screen closes half as far")
	eq(_out(held, 1.9).x, 0.0, "the grace is the same")
	var h := DeepHush.new()
	h.strength = held
	for i in 100:
		eq(h.tick(0.1, true), 0.0, "light never hurts")


func test_every_reward_stands_in_light() -> void:
	var seen := {}
	for kind: StringName in DeepChart.KINDS + [DeepChart.SHUT, DeepChart.HAZARD, DeepChart.COLOSSUS]:
		for biome: StringName in DeepBiome.NAMES:
			for n in seeds(1, 12):
				_check(kind, biome, 100 + n * 37, false)
				seen[kind] = true
	_check(DeepChart.ROAD, DeepBiome.NAMES.keys()[0], 1, true)      # the hand-made first cave
	eq(seen.size(), 8, "every cave kind")


func _check(kind: StringName, biome: StringName, seed_value: int, first: bool) -> void:
	var d := DeepDungeon.new()
	d.prepare(1 if first else 14, Enums.Mode.NORMAL, seed_value, first, kind, biome)
	tree.root.add_child(d)
	own(d)
	d.seg.beetle.place_at(d.seg.road.get_baked_length())
	d._win()
	near(d.hush.strength, float(Tuning.DEEP_HUSH_HELD), 0.0001, "weaker once held")
	# What the win brings up over a second or two, as it stands once it has.
	if not d.seg.stead_circle.is_empty():
		d.seg.stead_circle.power = 1.0
	if d.hall != null:
		d.hall._all.power = 1.0
	if d.lair != null:
		d.lair._all.power = 1.0
	var spots := {"beetle": d.seg.beetle.global_position, "way up": d.portal.global_position}
	if d.hall == null:
		spots["lampstead"] = d.to_global(d.seg.place(d.map.stead))
	var rewards := d.chests.slice((d.map.chests as Array).size())      # not the caches out in the dark
	check(not rewards.is_empty(), "%s: a reward chest" % kind)
	for i in rewards.size():
		spots["chest %d" % i] = rewards[i].global_position
	for what in spots:
		var lit: float = d.seg.light.light_at(spots[what])
		check(lit >= 1.0, "%s %s seed %d: %s is %.1f m inside the light" % [kind, biome, seed_value, what, lit])
	d.free()
