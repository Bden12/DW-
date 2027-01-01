extends SceneTree
## Hits to kill, worked out from the damage formula (DamageCalc) instead of counted in a bot run:
## the player's weapon hit against each regular kind's HP and defence, by rank, at the levels each
## stage meets them (enemy level follows the player's, clamped to the area's band). Seconds, not
## minutes; deterministic. Compare with the GDD 09 minimums (weak fodder 2, the rest 3, Elites 8).
##
##   $GODOT --headless --path . --script res://tools/hits_table.gd [-- save=user://bot_spire_entry.json]
##
## Stages: the starter kit at Lv 1 and 3 (the field), then the player from `save` (default: the Spire
## entry a full bot run writes) at its own level and at the Normal clear's level (Lv 13), Normal; and
## that player at Hard's start (Lv 16, Hard band). Columns: hits with the weakest combo swing / the
## strongest combo swing / a crit on the strongest, no block. The minimum is checked on the strongest
## swing without a crit (a lucky crit may still save a hit).
## weapon=Double-Head_Axe puts another family in the same hands (step 708; the family's damage_scale counts since then).
## Below each stage (step 512): casts to kill a normal-rank enemy with each of the form's damage spells, plain / crit, same minimum.

const KINDS := ["Gullrake", "Gristlehop", "Siltmaw", "Stormwing", "Reedlash", "Mirebulb", "Hexlantern",
	"Tidepot", "Warcaller", "Rustcarapace", "Brinecrab Sentinel"]
const RANKS := [Enums.Variant.NORMAL, Enums.Variant.RARE, Enums.Variant.ELITE]
## The minimum hits a blow may take (GDD 09): by role, then Elite.
const MIN_WEAK := 2
const MIN_REST := 3
const MIN_ELITE := 8


func _initialize() -> void:
	var path := "user://bot_spire_entry.json"
	if not SaveService.exists(path):
		path = "res://tests/fixtures/spire_entry.json"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("save="):
			path = a.substr(5)
	var starter := PlayerProgress.new()
	starter.form_id = &"cindrel"
	SliceContent.starter_kit(starter)
	var stages: Array = [["field, starter Lv 1", starter, 1, Enums.Mode.NORMAL],
		["field, starter Lv 3", starter, 3, Enums.Mode.NORMAL]]
	var saved := SaveService.load_progress(path)
	if saved:
		stages.append(["Spire entry Lv %d" % saved.level, saved, saved.level, Enums.Mode.NORMAL])
		stages.append(["Spire, Normal clear Lv 13", saved, 13, Enums.Mode.NORMAL])
		stages.append(["Hard start Lv 16", saved, 16, Enums.Mode.HARD])
		stages.append(["Very Hard start Lv 31", saved, 31, Enums.Mode.VERY_HARD])
		stages.append(["Nightmare start Lv 46", saved, 46, Enums.Mode.NIGHTMARE])
	else:
		print("(no %s: run a full bot run for the Spire stages)" % path)
	# Region 2 (steps 201, 209): the Gloamfen entry fixture against region 2's kinds at the Normal floor,
	# the plain band floor and the floor as Normal meets it now (RegionDef.level_bonus).
	var g := SaveService.load_progress("res://tests/fixtures/gloamfen_entry.json")
	var gd := RegionDef.gloamfen()
	if g:
		for band in [gd.dungeon_band, gd.dungeon_band_for(Enums.Mode.NORMAL)]:
			stages.append(["Gloamfen entry Lv %d, floor Lv %d" % [g.level, band.x], g, g.level, Enums.Mode.NORMAL,
				band, Encounter.REGION2_KINDS])
	# Region 4 (step 343, R4-27): the Skyreach entry player (just out of the Crucible) against region 3's kinds at the
	# Crucible's Normal band, then region 4's kinds at the field's and the citadel's Normal bands. Plan target (PLAN-region4
	# "hard stat checks"): about +30% hits and +20% enemy STR over the Crucible with the same weapon.
	var s := SaveService.load_progress("res://tests/fixtures/skyreach_entry.json")
	if s:
		var cr := RegionDef.aetherworks().dungeon_band_for(Enums.Mode.NORMAL)
		stages.append(["Skyreach entry Lv %d vs the Crucible's kinds (band %d-%d)" % [s.level, cr.x, cr.y], s, s.level,
			Enums.Mode.NORMAL, cr, Encounter.REGION3_KINDS])
		var sd := RegionDef.by_key("skyreach")
		for b in [sd.field_band_for(Enums.Mode.NORMAL), sd.dungeon_band_for_key("citadel", Enums.Mode.NORMAL)]:
			stages.append(["Skyreach entry gear at Lv %d vs region 4's kinds (band %d-%d)" % [b.x, b.x, b.y], s, b.x,
				Enums.Mode.NORMAL, b, Encounter.REGION4_KINDS])
	var flagged := 0
	for st in stages:
		flagged += _stage(st[0], st[1], st[2], st[3], st[4] if st.size() > 4 else Vector2i(DrownedSpire.ZONE_MIN, DrownedSpire.ZONE_MAX),
			st[5] if st.size() > 5 else KINDS)
	print("\n%d below the minimum" % flagged)
	quit(0)


func _stage(label: String, p: PlayerProgress, lv: int, mode: int, band: Vector2i, kinds: Array) -> int:
	var keep := p.level
	p.level = lv
	var pc := PlayerController.new()
	pc.setup(p, SliceContent.form(p.form_id))
	pc.recompute_stats(true)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("weapon="):   # the same player with another family in hand: weapon=Double-Head_Axe
			pc.weapon = SliceContent.weapon(a.substr(7).replace("_", " "), pc.weapon.grade)
			pc.weapon_item.weapon = pc.weapon
	var w: WeaponDef = pc.weapon
	var tech: float = p.tech.get_tech(w.type)
	var combo: Array = w.combo
	var lo: float = combo.min()
	var hi: float = combo.max()
	var crit: float = w.crit_mult + PrimeUpgrade.crit_dmg_bonus(pc.weapon_item)
	var elem: Array = pc.weapon_item.hit_element()
	print("\n== %s: %s (atk %d, STR %d, tech %d), combo %s, crit x%.2f" % [label, pc.weapon_item.full_name(),
		pc.weapon_item.atk(), pc.stats.strength, tech, combo, crit])
	print("  %-19s %-6s %7s  %s" % ["kind", "rank", "HP", "hits: weakest / strongest / crit  (min)"])
	var flagged := 0
	var dmg_note := {}
	for kind in kinds:
		for v in RANKS:
			var e := Enemy.new()
			var elv := Difficulty.enemy_level(band.x, band.y, lv, mode)
			e.setup(kind, elv, v, 7, mode)
			var hit := func(m: float) -> float:
				return DamageCalc.physical(pc.weapon_item.atk() * Tuning.WEAPON_DAMAGE_MULT, pc.stats.strength, tech, m * w.damage_scale * (1.0 + elem[1]),
					e.stats.defense, e.stats.get_res(elem[0])) * Tuning.VARIANCE_MAX
			var hp: float = e.max_hp + e.shield
			if v == Enums.Variant.NORMAL:   # what the enemy deals back: its blow's base before mitigation
				dmg_note[kind] = e.stats.strength
			var h_lo := ceili(hp / hit.call(lo))
			var h_hi := ceili(hp / hit.call(hi))
			var h_crit := ceili(hp / (hit.call(hi) * crit))
			var need := MIN_ELITE if v == Enums.Variant.ELITE \
				else (MIN_WEAK if Encounter.role(kind) in ["swarm", "skirmisher"] else MIN_REST)
			var bad := h_hi < need   # the strongest regular swing; a crit may still save one
			flagged += 1 if bad else 0
			print("  %-19s %-6s %7d  %3d / %3d / %3d  (%d)%s" % [kind, ["N", "Rare", "Elite"][v], roundi(hp),
				h_lo, h_hi, h_crit, need, "  << under" if bad else ""])
			e.free()
	flagged += _spell_rows(pc, lv, mode, band, kinds)
	print("  enemy STR (normal rank, Lv %d): %s" % [Difficulty.enemy_level(band.x, band.y, lv, mode), dmg_note])
	pc.free()
	p.level = keep
	return flagged


func _spell_rows(pc: PlayerController, lv: int, mode: int, band: Vector2i, kinds: Array) -> int:
	var flagged := 0
	for id in pc.form.spells:
		var s := SliceContent.spell(id)
		if s.mult <= 0.0:
			continue
		var out := []
		for kind in kinds:
			var e := Enemy.new()
			e.setup(kind, Difficulty.enemy_level(band.x, band.y, lv, mode), Enums.Variant.NORMAL, 7, mode)
			var hit := DamageCalc.player_spell(s.mult, pc.stats.wisdom, pc.weapon_item.shown_atk(), pc.spell_atk_share(),
				pc.progress.tech.get_tech(Enums.WeaponType.CAST), e.stats.spirit, e.stats.get_res(s.element)) \
				* (1.0 + pc.progress.equipment.focus()) * Tuning.VARIANCE_MAX
			var hp: float = e.max_hp + e.shield
			var n := ceili(hp / hit)
			var bad := n < (MIN_WEAK if Encounter.role(kind) in ["swarm", "skirmisher"] else MIN_REST)
			flagged += 1 if bad else 0
			out.append("%s %d/%d%s" % [kind, n, ceili(hp / (hit * Tuning.CRIT_MULT_BASE)), "<<" if bad else ""])
			e.free()
		print("  %s, casts (plain/crit): %s" % [s.display_name, ", ".join(out)])
	return flagged
