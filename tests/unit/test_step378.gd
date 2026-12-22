extends TestCase
## Step 378 (PLAN-ui-polish U2): each disk has its own glyph; empty and locked relic lines leave the HUD; names fade.

func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _hud() -> Array:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	var hud := Hud.new()
	_root().add_child(hud)
	hud.player = pc
	return [hud, pc]


func test_every_disk_has_a_glyph_of_its_own() -> void:
	var seen := {}
	for id in SliceContent.DISK_IDS:
		var k := UiIcon.disk_kind(SliceContent.disk(id))
		check(UiIcon.KINDS.has(k), "%s has the glyph %s" % [id, k])
		seen[k] = true
	eq(seen.size(), SliceContent.DISK_IDS.size(), "no two disks share a glyph")


func test_empty_and_locked_relic_lines_are_hidden() -> void:
	var pair := _hud()
	var hud: Hud = pair[0]
	var pc: PlayerController = pair[1]
	pc.relic = null
	pc.relic2 = null
	hud._update_loadout()
	check(not hud._relic.visible and not hud._relic_icon.visible, "no relic, no line")
	check(not hud._relic2.visible and not hud._relic2_icon.visible, "a locked slot has no line")
	var bare: float = hud._favs.position.y
	var r := RelicDef.new()
	r.display_name = "Test Relic"
	r.weapon_type = (pc.weapon.type + 1) % Enums.WeaponType.size() as Enums.WeaponType
	pc.relic = r
	hud._update_loadout()
	check(hud._relic.visible, "a worn relic has its line")
	check(hud._relic.text.contains("inactive"), "an inactive relic says so: %s" % hud._relic.text)
	eq(hud._favs.position.y, bare + 28.0, "the favourites strip moves down for it")
	hud.free()
	pc.free()


func test_names_fade_when_quiet_and_a_hit_brings_them_back() -> void:
	var pair := _hud()
	var hud: Hud = pair[0]
	var pc: PlayerController = pair[1]
	hud._update_loadout()
	hud._quiet = Hud.FADE_AFTER + Hud.FADE_TIME
	hud._update_loadout()
	check(is_equal_approx(hud._weapon.modulate.a, Hud.FADE_TO), "half strength when quiet")
	eq(hud._hp_text.modulate.a, 1.0, "HP never fades")
	pc.damaged.emit(pc, {"damage": 1, "crit": false, "blocked": false})
	hud._update_loadout()
	eq(hud._weapon.modulate.a, 1.0, "back at once on a hit")
	hud._quiet = Hud.FADE_AFTER + Hud.FADE_TIME
	pc.caster.mp = 0.0
	hud._update_loadout()
	hud._quiet = Hud.FADE_AFTER + Hud.FADE_TIME
	hud._update_loadout()
	if pc.caster.active() != null:
		eq(hud._spell.modulate.a, 1.0, "a spell you can't afford stays at full strength")
	hud.free()
	pc.free()
