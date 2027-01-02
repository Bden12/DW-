extends TestCase
## Step 31: balance pass. Enemies on Hard (and Very Hard) get more HP and hit harder
## (Tuning.MODE_ENEMY_*), bosses and summons included; Normal is unchanged and rewards don't move.


func _enemy(kind: String, mode: Enums.Mode) -> Enemy:
	var e := Enemy.new() if kind != "Spire Leviathan" else SpireLeviathan.new()
	e.setup(kind, 16, Enums.Variant.NORMAL, 7, mode)
	return e


func test_mode_multipliers() -> void:
	eq(Difficulty.mode_hp_mult(Enums.Mode.NORMAL), 1.0, "Normal keeps its HP")
	eq(Difficulty.mode_dmg_mult(Enums.Mode.NORMAL), 1.0, "and its damage")
	check(Difficulty.mode_hp_mult(Enums.Mode.HARD) > 1.0, "Hard enemies are tougher")
	check(Difficulty.mode_dmg_mult(Enums.Mode.HARD) > Difficulty.mode_dmg_mult(Enums.Mode.NORMAL) * 1.5, "and hit harder")
	check(Difficulty.mode_hp_mult(Enums.Mode.VERY_HARD) >= Difficulty.mode_hp_mult(Enums.Mode.HARD), "Very Hard no softer")


func test_enemies_scale_by_mode() -> void:
	for kind in ["Gristlehop", "Sluiceguard", "Spire Leviathan"]:
		var n := _enemy(kind, Enums.Mode.NORMAL)
		var h := _enemy(kind, Enums.Mode.HARD)
		near(h.max_hp, n.max_hp * Difficulty.mode_hp_mult(Enums.Mode.HARD) * Difficulty.early_boss_mult(kind, Enums.Mode.HARD)
			* Tuning.by_mode(Tuning.BOSS_HP, kind, Enums.Mode.HARD), 0.5, kind + ": Hard HP")
		var own: float = Tuning.LEVIATHAN_MODE_DMG[Enums.Mode.HARD] if kind == "Spire Leviathan" else 1.0   # step 621
		own *= Tuning.by_mode(Tuning.BOSS_OWN_DMG, kind, Enums.Mode.HARD) / Tuning.by_mode(Tuning.BOSS_OWN_DMG, kind, Enums.Mode.NORMAL)   # step 703
		near(h.dmg_mult, n.dmg_mult / Difficulty.mode_dmg_mult(Enums.Mode.NORMAL) * Difficulty.mode_dmg_mult(Enums.Mode.HARD) * own, 0.0001, kind + ": Hard damage")
		eq(h.reward_mult, n.reward_mult, kind + ": same rewards")
		eq(h.mode, Enums.Mode.HARD)
		n.free()
		h.free()


func test_default_is_normal() -> void:
	var e := Enemy.new()
	e.setup("Gristlehop", 5, Enums.Variant.NORMAL, 3)
	eq(e.mode, Enums.Mode.NORMAL, "setup without a mode is Normal")
	e.free()


func test_disk_drops_trimmed() -> void:
	var total := 0.0
	for k in Tuning.DROP_KIND_WEIGHTS:
		total += Tuning.DROP_KIND_WEIGHTS[k]
	near(total, 100.0 + 15.0 * (Tuning.CHIP_DROP_MULT - 1.0), 0.001, "drop kinds: 100 plus the chip bonus")
	check(Tuning.DROP_KIND_WEIGHTS["disk"] / total <= 0.06 + 0.0001, "disks are at most 6% of item drops")
	# Over many drops, disks land near their share.
	var rng := RandomNumberGenerator.new()
	rng.seed = 27
	var disks := 0
	for i in 4000:
		if LootFactory._pick_kind(rng) == "disk":
			disks += 1
	near(disks / 4000.0, 0.06, 0.015, "about 6% of drops are disks")
