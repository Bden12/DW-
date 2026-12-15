extends TestCase
## E2: the Sluiceguard room spawns 1 + int(mode) Sluiceguards together.


func test_count_per_mode() -> void:
	for m in [Enums.Mode.NORMAL, Enums.Mode.HARD, Enums.Mode.VERY_HARD]:
		var wave := DrownedSpire.sluice_wave(m)
		var n := 0
		for e in wave:
			eq(e.kind, "Sluiceguard", "only Sluiceguards")
			n += int(e.count)
		eq(n, 1 + int(m), "count for mode %d" % m)


func test_spots_apart_and_inside_room() -> void:
	var wave := DrownedSpire.sluice_wave(Enums.Mode.VERY_HARD)
	for i in wave.size():
		check(absf(wave[i].at.x) <= 6.0 and absf(wave[i].at.z) <= 10.0, "inside the 25 m room")
		for j in range(i + 1, wave.size()):
			check(wave[i].at.distance_to(wave[j].at) >= 5.0, "spawn points apart")
