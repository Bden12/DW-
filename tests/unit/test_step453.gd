extends TestCase
## Step 453: the Spire bot gives up on items it can't reach, whatever else lies beside them.

const DT := 1.0 / 60.0


## Seconds until every item is given up on, when the bot turns to the next one still wanted every `turn` seconds.
func _run(ids: Array, turn: float) -> float:
	var table := {}
	var c := ItemChase.new(table)
	var t := 0.0
	var next_turn := 0.0
	var i := 0
	while t < 120.0:
		var left := ids.filter(func(id): return table.get(id, 0.0) < ItemChase.LIMIT)
		if left.is_empty():
			return t
		if t >= next_turn:
			i += 1
			next_turn += turn
		c.tick(left[i % left.size()], DT)
		t += DT
	return INF


func test_one_item_is_given_up_on_and_stays_so() -> void:
	near(_run([11], 1.0), ItemChase.LIMIT, 0.1, "after the limit")
	var table := {}
	var c := ItemChase.new(table)
	while not c.tick(11, DT):
		pass
	c.tick(12, DT)
	c.tick(13, DT)
	check(table[11] >= ItemChase.LIMIT, "chasing others does not bring it back (step 444)")


func test_items_taking_turns_are_given_up_on() -> void:
	for turn in [0.1, 1.0, 3.0]:
		check(_run([11, 12], turn) < 30.0, "two items, a turn every %.1f s" % turn)
	check(_run([11, 12, 13], 1.0) < 45.0, "three items, well inside the 60 s stall limit")


func test_an_interrupted_chase_starts_over() -> void:
	var table := {}
	var c := ItemChase.new(table)
	for i in 180:
		c.tick(11, DT)   # 3 s
	c.tick(12, DT)
	check(not c.tick(11, DT) and table[11] < 1.0, "a short detour does not count against it")
