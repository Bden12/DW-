extends TestCase
## Step 19: synthesised sound effects (docs/audio/README.md): hits, whooshes and footsteps.


func _peak(buf: PackedFloat32Array, from: int, to: int) -> float:
	var p := 0.0
	for i in range(from, mini(to, buf.size())):
		p = maxf(p, absf(buf[i]))
	return p


func _rms(buf: PackedFloat32Array, from: int, to: int) -> float:
	var s := 0.0
	var n := 0
	for i in range(from, mini(to, buf.size())):
		s += buf[i] * buf[i]
		n += 1
	return sqrt(s / maxf(n, 1))


## How bright a stretch is: the share of its energy in sample-to-sample change.
func _brightness(buf: PackedFloat32Array, from: int, to: int) -> float:
	var d := 0.0
	var e := 0.0
	for i in range(from + 1, mini(to, buf.size())):
		d += pow(buf[i] - buf[i - 1], 2)
		e += buf[i] * buf[i]
	return d / maxf(e, 1e-9)


func test_every_sound_renders() -> void:
	var nth := 0
	for name in SfxSynth.SOUNDS:
		nth += 1
		for i in seeds(1, SfxSynth.VARIANTS):   # an ordinary run hears one variant of each, a different one from sound to sound
			var v := (nth + i) % SfxSynth.VARIANTS
			var b := SfxSynth.render(name, v)
			eq(b.size(), int(SfxSynth.SOUNDS[name] * SfxSynth.RATE), "%s is its set length" % name)
			var p := _peak(b, 0, b.size())
			check(p > 0.3 and p <= 1.0, "%s/%d is audible and doesn't clip (%.2f)" % [name, v, p])
			var n := b.size()
			check(_rms(b, n - n / 10, n) < _rms(b, 0, n / 4) * 0.5, "%s/%d dies away" % [name, v])
			near(b[n - 1], 0.0, 0.01, "%s/%d ends at silence (no click)" % [name, v])


func test_variants_differ_and_repeat() -> void:
	for name in ["hit_slash", "step_stone", "whoosh"]:
		var a := SfxSynth.render(name, 0)
		var b := SfxSynth.render(name, 1)
		var diff := 0.0
		for i in a.size():
			diff += absf(a[i] - b[i])
		check(diff / a.size() > 0.01, "%s: variants aren't copies" % name)
		eq(SfxSynth.render(name, 0), a, "%s: the same variant renders the same" % name)
	SfxSynth.use_baked = false   # the recipe's own stream (step 50 bakes hit_blunt)
	var w: AudioStreamWAV = SfxSynth.stream("hit_blunt", 2)
	check(w == SfxSynth.stream("hit_blunt", 2), "streams are cached")
	SfxSynth.use_baked = true
	eq(w.mix_rate, SfxSynth.RATE)
	eq(w.format, AudioStreamWAV.FORMAT_16_BITS)
	eq(w.data.size(), int(SfxSynth.SOUNDS["hit_blunt"] * SfxSynth.RATE) * 2, "16-bit mono")


func test_hits_have_a_sharp_attack() -> void:
	var r := SfxSynth.RATE
	for name in ["hit_slash", "hit_blunt", "hit_shot", "block"]:
		var b := SfxSynth.render(name, 0)
		var first := _peak(b, 0, r / 100)     # the first 10 ms
		check(first > 0.4, "%s hits at once (%.2f in 10 ms)" % [name, first])
	# A slash is brighter than a blunt hit, which is mostly body.
	check(_brightness(SfxSynth.render("hit_slash", 0), 0, r / 20) > _brightness(SfxSynth.render("hit_blunt", 0), 0, r / 20),
			"slash is brighter than blunt")
	check(_brightness(SfxSynth.render("step_grass", 0), 0, r / 5) > _brightness(SfxSynth.render("step_dirt", 0), 0, r / 5),
			"grass rustles brighter than a dirt step")
	# Whooshes build up rather than snapping on.
	var wh := SfxSynth.render("whoosh", 0)
	check(_rms(wh, 0, r / 100) < _rms(wh, 0, wh.size()), "a whoosh swells in")


func test_voice_limits() -> void:
	eq(Sfx.group_of("step_dirt"), "step")
	eq(Sfx.group_of("hit_slash"), "hit")
	eq(Sfx.group_of("kill"), "kill")
	check(Sfx.may_start("hit_slash", [], -1.0, 0.0), "free to play")
	check(not Sfx.may_start("hit_slash", [], 1.0, 1.01), "the same sound twice in 10 ms is one sound")
	check(Sfx.may_start("hit_slash", [], 1.0, 1.05), "but fine a beat later")
	check(not Sfx.may_start("hit_blunt", ["hit_slash", "hit_slash", "hit_shot", "hit_blunt"], -1.0, 0.0), "at most 4 hits at once")
	check(Sfx.may_start("step_dirt", ["hit_slash", "hit_slash", "hit_shot", "hit_blunt"], -1.0, 0.0), "hits don't block steps")
	check(not Sfx.may_start("step_dirt", ["step_dirt", "step_grass", "step_dirt", "step_dirt", "step_wood", "step_dirt"], -1.0, 0.0), "at most 6 steps")
	for last in SfxSynth.VARIANTS:
		for roll in 20:
			var v := Sfx.next_variant(last, roll)
			check(v != last and v >= 0 and v < SfxSynth.VARIANTS, "never the same variant twice in a row")
	check(Sfx.may_start("step_dirt", ["step_dirt", "step_grass", "step_dirt", "step_dirt", "step_wood", "step_dirt"], 1.0, 1.0, true),
			"but the player's own steps always play")
	eq(Sfx.pick_voice([true, false, true], [0, 0, 0], [0.0, 0.0, 0.0], 2), 1, "a free voice first")
	eq(Sfx.pick_voice([true, true, true], [2, 0, 0], [0.0, 2.0, 1.0], 2), 2, "else the oldest least important")
	eq(Sfx.pick_voice([true, true], [3, 3], [0.0, 1.0], 0), -1, "a step never cuts a kill")


func test_surfaces() -> void:
	var f := SaltmereFlats.new()
	f.rng.seed = 11
	f.build()
	var l: TileLayout = f.layout
	var want := {"=": "wood", "s": "sand", ",": "dirt"}
	for ch in want:
		var cells := l.find(ch)
		check(not cells.is_empty(), "the field has '%s' cells" % ch)
		if not cells.is_empty():
			eq(f.surface_at(l.center_v(cells[0])), want[ch], "'%s' sounds like %s" % [ch, want[ch]])
	var grass := ""
	for r in l.height:
		for c in l.width:
			if l.at(c, r) == "." and not f._on_track(c, r):
				grass = f.surface_at(l.center(c, r))
				break
		if grass != "":
			break
	eq(grass, "grass", "open valley floor is grass")
	for e in f.pack_enemies + f.event_enemies:
		e.free()
	f.free()
	var d := DrownedSpire.new()
	d._build()
	eq(d.surface_at(d.layout.room_center("A")), "stone", "the Spire is stone")
	d.free()


func test_models_step_in_time() -> void:
	var mover := CharacterBody3D.new()
	var m := ModelLibrary.build(&"cindrel", Color.WHITE, Enums.Element.FIRE)
	m.mover = mover
	m._ready()
	var steps: Array = []
	m.stepped.connect(func(_at, w): steps.append(w))
	for i in 120:
		m._process(1.0 / 60.0)
	eq(steps.size(), 0, "standing still makes no footsteps")
	mover.velocity = Vector3(0, 0, -2.0)
	for i in 240:
		m._process(1.0 / 60.0)
	var walk := steps.size()
	check(walk >= 4 and walk <= 14, "walking for 4 s: %d steps" % walk)
	steps.clear()
	mover.velocity = Vector3(0, 0, -7.0)
	for i in 240:
		m._process(1.0 / 60.0)
	check(steps.size() > walk, "running steps faster (%d vs %d)" % [steps.size(), walk])
	check(steps.max() > 0.9, "and harder")
	m.free()
	mover.free()
