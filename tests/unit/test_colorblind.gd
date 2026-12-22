extends TestCase
## Step 111 (H5): the Colorblind palette (SignalPalette). Every entry exists for every mode, Off is
## the shipped look, each mode's danger and safe colours can be told apart once colour vision is
## simulated, and everything reads on the dark panels.

const INK := Color(0.03, 0.05, 0.085)
# Machado et al. 2009, severity 1.0, applied to linear RGB.
const PROTAN_M := [[0.152286, 1.052583, -0.204868], [0.114503, 0.786281, 0.099216], [-0.003882, -0.048116, 1.051998]]
const DEUTAN_M := [[0.367322, 0.860646, -0.227968], [0.280085, 0.672501, 0.047413], [-0.011820, 0.042940, 0.968881]]
const TRITAN_M := [[1.255528, -0.076749, -0.178779], [-0.078411, 0.930809, 0.147602], [0.004733, 0.691367, 0.303900]]


func _sim(c: Color, m: int) -> Color:
	if m == SignalPalette.Mode.OFF:
		return c
	var mat: Array = [PROTAN_M, DEUTAN_M, TRITAN_M][m - 1]
	var l := c.srgb_to_linear()
	var v := [l.r, l.g, l.b]
	var o := []
	for row in mat:
		o.append(clampf(row[0] * v[0] + row[1] * v[1] + row[2] * v[2], 0.0, 1.0))
	return Color(o[0], o[1], o[2]).linear_to_srgb()


func _lum(c: Color) -> float:
	var l := c.srgb_to_linear()
	return 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b


func _contrast(a: Color, b: Color) -> float:
	var x := _lum(a)
	var y := _lum(b)
	return (maxf(x, y) + 0.05) / (minf(x, y) + 0.05)


## Distance in a simple opponent space (lightness weighted), as seen with the given vision.
func _apart(a: Color, b: Color, m: int) -> float:
	var s := _sim(a, m)
	var t := _sim(b, m)
	return sqrt(pow(s.r - t.r, 2) + pow(s.g - t.g, 2) + pow(s.b - t.b, 2))


func test_every_entry_for_every_mode() -> void:
	for m in SignalPalette.MODE_NAMES.size():
		for k in SignalPalette.KEYS:
			var c := SignalPalette.color_in(m, k)
			check(c.a > 0.99, "%s has %s" % [SignalPalette.MODE_NAMES[m], k])
		for r in 5:
			check(SignalPalette.rarity_in(m, r).a > 0.99, "%s has rarity %d" % [SignalPalette.MODE_NAMES[m], r])


func test_off_is_the_shipped_look() -> void:
	GameSettings.set_value("colorblind", 0)
	eq(SignalPalette.get_color("danger"), UiStyle.DANGER, "danger")
	eq(SignalPalette.get_color("hp_ok"), UiStyle.HP_OK, "hp ok")
	eq(SignalPalette.get_color("gain"), UiStyle.GAIN, "gain")
	eq(SignalPalette.get_color("telegraph"), AttackTelegraph.DANGER, "telegraph red")
	eq(SignalPalette.get_color("buff"), AttackTelegraph.BUFF, "telegraph buff")
	for r in LootFactory.RARITY_COLORS.size():
		eq(SignalPalette.rarity_in(0, r), LootFactory.RARITY_COLORS[r], "rarity %d" % r)
	eq(SignalPalette.map_signal(Color(0.2, 0.3, 0.4)), Color(0.2, 0.3, 0.4), "other colours pass through")


func test_danger_and_safe_tell_apart_in_every_mode() -> void:
	for m in SignalPalette.MODE_NAMES.size():
		var n: String = SignalPalette.MODE_NAMES[m]
		for pair in [["danger", "safe"], ["telegraph", "buff"], ["hp_low", "hp_ok"], ["loss", "gain"]]:
			var a := SignalPalette.color_in(m, pair[0])
			var b := SignalPalette.color_in(m, pair[1])
			check(_apart(a, b, m) > 0.25, "%s: %s vs %s seen with that vision (%.2f)" % [n, pair[0], pair[1], _apart(a, b, m)])
		# the three HP steps differ from each other too
		var ok := SignalPalette.color_in(m, "hp_ok")
		var low := SignalPalette.color_in(m, "hp_low")
		check(_apart(ok, low, m) > 0.25, "%s: hp steps apart" % n)
		check(_apart(low, SignalPalette.color_in(m, "danger"), m) > 0.12 or _lum(low) > _lum(SignalPalette.color_in(m, "danger")) + 0.1,
			"%s: low hp is not the danger colour" % n)


func test_everything_reads_on_the_dark_panels() -> void:
	for m in SignalPalette.MODE_NAMES.size():
		for k in SignalPalette.KEYS:
			check(_contrast(SignalPalette.color_in(m, k), INK) >= (3.5 if k == "plate" else 4.5), "%s %s contrast (%.1f)" % [SignalPalette.MODE_NAMES[m], k, _contrast(SignalPalette.color_in(m, k), INK)])
		for r in 5:
			check(_contrast(SignalPalette.rarity_in(m, r), INK) >= 4.5, "%s rarity %d contrast" % [SignalPalette.MODE_NAMES[m], r])


func test_rarity_steps_are_distinct_in_every_mode() -> void:
	for m in SignalPalette.MODE_NAMES.size():
		for i in 5:
			for j in range(i + 1, 5):
				check(_apart(SignalPalette.rarity_in(m, i), SignalPalette.rarity_in(m, j), m) > 0.15,
					"%s: rarity %d and %d apart" % [SignalPalette.MODE_NAMES[m], i, j])


func test_compass_north_is_never_danger() -> void:
	for m in SignalPalette.MODE_NAMES.size():
		GameSettings.set_value("colorblind", m)
		for d in ["danger", "telegraph", "hurt", "plate"]:
			check(UiStyle.north() != SignalPalette.get_color(d), "%s: N is not %s" % [SignalPalette.MODE_NAMES[m], d])
		check(UiStyle.north() != UiStyle.DANGER, "N is not the Off danger red")
	GameSettings.set_value("colorblind", 0)


func test_setting_cycles_and_clamps() -> void:
	GameSettings.set_value("colorblind", 0)
	GameSettings.step_colorblind(-1)
	eq(int(GameSettings.get_value("colorblind")), 3, "wraps back to Tritanopia")
	GameSettings.step_colorblind(1)
	eq(int(GameSettings.get_value("colorblind")), 0, "and forward to Off")
	GameSettings.set_value("colorblind", 9)
	eq(int(GameSettings.get_value("colorblind")), 3, "clamped")
	GameSettings.set_value("colorblind", 0)


func test_readers_follow_the_mode() -> void:
	GameSettings.set_value("colorblind", 1)
	eq(UiStyle.hp_color(0.1), SignalPalette.get_color("danger"), "hp bar")
	eq(UiStyle.rarity_color(4), SignalPalette.rarity_in(1, 4), "rarity")
	eq(DamageNumbers.color_of(DamageNumbers.Kind.HURT), SignalPalette.get_color("hurt"), "damage numbers")
	eq(SignalPalette.map_signal(AttackTelegraph.DANGER), SignalPalette.get_color("telegraph"), "telegraph")
	check(is_equal_approx(SignalPalette.map_signal(Color(AttackTelegraph.DANGER, 0.3)).a, 0.3), "alpha kept")
	check(SignalPalette.stripes() == 1.0, "stripes on")
	check(SignalPalette.shot(Color(1, 0.1, 0.1)).h > 0.4, "a red round turns blue")
	GameSettings.set_value("colorblind", 0)
	check(SignalPalette.stripes() == 0.0, "stripes off")
	eq(SignalPalette.shot(Color(1, 0.1, 0.1)), Color(1, 0.1, 0.1), "rounds untouched when off")
	var bar := Nameplate.build(own(Node3D.new()))
	eq(bar.get_instance_shader_parameter("tint"), Color(0.9, 0.12, 0.1), "plate tint when off")
