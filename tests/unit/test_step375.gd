extends TestCase
## Step 375 (PLAN-ui-polish U1): every boss with a break gauge says so to the HUD through Enemy's "Boss bar" hooks,
## not just the Leviathan and the Gloam Matriarch.

func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _boss(script: GDScript, kind: String) -> Enemy:
	var e: Enemy = script.new()
	e.setup(kind, 30, Enums.Variant.NORMAL, 7)
	_root().add_child(e)
	return e


## [script, kind, property holding the stage, its toppled value, an opening of its own (or -1)]
func _bosses() -> Array:
	return [
		[SpireLeviathan, "Spire Leviathan", "stage", SpireLeviathan.Stage.TOPPLED, SpireLeviathan.Stage.STRANDED],
		[GloamMatriarch, "Gloam Matriarch", "stage", GloamMatriarch.Stage.TOPPLED, GloamMatriarch.Stage.SUNK],
		[Custodian, "Custodian", "cu", Custodian.Cu.TOPPLED, Custodian.Cu.VENT],
		[PatientNine, "Patient Nine", "pn", PatientNine.Pn.TOPPLED, PatientNine.Pn.STUCK],
		[SpecimenZero, "Specimen Zero", "stage", SpecimenZero.Stage.TOPPLED, SpecimenZero.Stage.VENT],
		[Solarch, "Solarch", "stage", Solarch.Stage.TOPPLED, -1],
		[Lunarch, "Lunarch", "stage", Lunarch.Stage.TOPPLED, Lunarch.Stage.OPEN],
		[Astrarch, "Astrarch", "stage", Astrarch.Stage.TOPPLED, -1],
		[ZenithSovereign, "Zenith Sovereign", "stage", ZenithSovereign.Stage.TOPPLED, ZenithSovereign.Stage.LOCK],
	]


func test_every_boss_reports_its_gauge_and_openings() -> void:
	for row in _bosses():
		var e := _boss(row[0], row[1])
		var who: String = row[1]
		check(e.has_break_gauge(), "%s has a break gauge on the bar" % who)
		eq(e.break_fill(), 0.0, "%s: an empty gauge" % who)
		e.set("break_gauge", float(e.get("break_max")) * 3.0)
		eq(e.break_fill(), 1.0, "%s: the fill stops at full" % who)
		e.set("break_gauge", -5.0)
		eq(e.break_fill(), 0.0, "%s: and at empty" % who)
		e.set(row[2], row[3])
		eq(e.break_fill(), 1.0, "%s: toppled shows a full bar" % who)
		check(e.bar_state_text().begins_with("TOPPLED  ·  STRIKE NOW"), "%s toppled reads '%s'" % [who, e.bar_state_text()])
		if int(row[4]) >= 0:
			e.set(row[2], row[4])
			check(e.is_open(), "%s is open here" % who)
			check(e.bar_state_text().contains("STRIKE NOW"), "%s open reads '%s'" % [who, e.bar_state_text()])
		e.free()


func test_the_royals_openings_are_named_after_the_move() -> void:
	for row in [[Solarch, "Solarch", CoronaBeam, "PANTING"], [Astrarch, "Astrarch", StarfallMove, "KNEELING"],
			[Astrarch, "Astrarch", CometCharge, "ANTLERS PINNED"]]:
		var e := _boss(row[0], row[1])
		var m: BossMove = row[2].new()
		m.beat = BossMove.Beat.OPENING
		e.get("moves").running.append(m)
		eq(e.bar_state_text(), "%s  ·  STRIKE NOW" % row[3], "%s's opening" % row[1])
		e.free()


func test_an_ordinary_enemy_has_nothing_to_add() -> void:
	var e := Enemy.new()
	check(not e.has_break_gauge(), "no gauge")
	eq(e.bar_phase_text() + e.bar_state_text(), "", "no words")
	e.free()
