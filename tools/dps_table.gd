extends SceneTree
## Single-target damage per second of the gun families, worked out from the real formula and data
## (WeaponDef, DamageCalc, Tuning), no bot run: every pellet lands, no crit, no block, no defence.
## Columns: direct (shots/s x pellets x hit), burn (status DoT while it stays lit), special (the
## every-3rd round's extra, averaged), total. Used by the W1 Burner pass; compare families, not units.
##   $GODOT --headless --path . --script res://tools/dps_table.gd [-- str=40 spd=0 tech=N]
## tech=N: the player's tech in the weapon's type for every row; without it each grade uses its own
## requirement (Tuning.GRADE_TECH_REQ), i.e. a player who just meets it. tech=0 turns the multiplier off.

const FAMS := ["Handcannon", "Rifle", "Scattergun", "Launcher", "Lobber", "Burner"]


func _initialize() -> void:
	var strength := 40.0
	var spd := 0.0
	var tech := -1.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("str="):
			strength = float(a.substr(4))
		if a.begins_with("spd="):
			spd = float(a.substr(4))
		if a.begins_with("tech="):
			tech = float(a.substr(5))
	print("STR %d SPD %d TECH %s (grade: family  swing  atk  hit  shots/s  direct  burn  special  TOTAL)" % [strength, spd, "by grade" if tech < 0.0 else str(tech)])
	for g in 3:
		for fam in FAMS:
			var w := SliceContent.weapon(fam, g)
			var tc := tech if tech >= 0.0 else float(Tuning.GRADE_TECH_REQ[g])
			var hit := DamageCalc.physical(w.atk() * Tuning.WEAPON_DAMAGE_MULT, strength, tc, w.damage_scale, 0.0, 0.0)
			var rate := (1.0 + spd / 2000.0) / w.swing_time
			var pel := maxi(w.pellets, 1)
			var direct := rate * pel * hit
			var burn := 0.0
			if w.status == Enums.Status.BURN:
				# every hit may light; a lit target keeps the strongest tick, one tick per second
				var p_lit := 1.0 - pow(1.0 - w.status_chance, rate * pel * 3.0)
				burn = p_lit * hit * float(Tuning.STATUSES[Enums.Status.BURN].share)
			var special := 0.0
			if fam == "Burner":
				special = rate / float(Tuning.SPECIAL_SHOT_EVERY) * pel * Tuning.FIRE_PULSES * Tuning.FIRE_PULSE_POWER * hit
			elif fam == "Launcher":
				special = rate / float(Tuning.SPECIAL_SHOT_EVERY) * 3.0 * Tuning.CLUSTER_POWER * hit
			elif fam == "Lobber":
				special = rate / float(Tuning.SPECIAL_SHOT_EVERY) * Tuning.AFTERBURST_POWER * hit
			print("%-6s %-10s %.2f %5.1f %6.1f %5.2f  %7.1f %6.1f %6.1f  %7.1f" % [
				Enums.GRADE_NAMES[g], fam, w.swing_time, w.atk(), hit, rate, direct, burn, special,
				direct + burn + special])
	quit()
