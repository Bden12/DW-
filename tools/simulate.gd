extends SceneTree
## 100k spawns and item rolls per mode, printed for checking against the GDD tables.

const N := 100000


func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for mode in Enums.Mode.values():
		var v := [0, 0, 0, 0]
		for i in N:
			v[VariantRoller.roll(rng, mode)] += 1
		var lr := LootRoller.new()
		var r := [0, 0, 0, 0, 0]
		for i in N:
			r[lr.roll_rarity(rng, mode)] += 1
		print("== %s ==" % Enums.MODE_NAMES[mode])
		print("  variants: " + _fmt(v, Enums.VARIANT_NAMES))
		print("  rarity:   " + _fmt(r, Enums.RARITY_NAMES))
	for n in [1, 10, 25, 50, 100]:
		print("Overload %3d: HP x%.1f  DMG x%.2f  XP x%.2f  Shards x%.2f  Elite %.2f%%  Super %.3f%%" % [
			n, Difficulty.overload_hp_mult(n), Difficulty.overload_dmg_mult(n),
			Difficulty.overload_xp_mult(n), Difficulty.overload_shard_mult(n),
			VariantRoller.odds(Enums.Mode.VERY_HARD, n)[1] * 100, VariantRoller.odds(Enums.Mode.VERY_HARD, n)[2] * 100])
	quit()


func _fmt(counts: Array, names: Array) -> String:
	var parts: Array[String] = []
	for i in counts.size():
		parts.append("%s %.3f%%" % [names[i], counts[i] * 100.0 / N])
	return ", ".join(parts)
