class_name FxMarks
extends RefCounted
## Step 569: the ground marks and small meshes the combos throw about, drawn once in code. Each mark is its own SHAPE
## (colour is never the only signal): Conduct a branching fern of scorch, Blight and flashfire a ragged blot, Sunder a
## split, Arc Bleed three claw scratches, Overload a spoked ring. White with alpha: whoever lays it tints it.

static var _tex := {}
static var _box: BoxMesh
static var _spark_mat: StandardMaterial3D
static var _lit := {}   # [roughness, metallic, emission] -> material


## A unit box: sparks, embers, plates and drops are this, scaled per piece.
static func box() -> BoxMesh:
	if _box == null:
		_box = BoxMesh.new()
		_box.size = Vector3.ONE
	return _box


## Unshaded, coloured per piece: sparks and embers.
static func spark_material() -> StandardMaterial3D:
	if _spark_mat == null:
		_spark_mat = StandardMaterial3D.new()
		_spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_spark_mat.vertex_color_use_as_albedo = true
		_spark_mat.vertex_color_is_srgb = true
	return _spark_mat


## Lit, coloured per piece: stone, metal, ash. `glow` is a little light of its own (under the glow threshold) so a
## piece still reads in shade and by night.
static func lit_material(roughness: float, metallic := 0.0, glow := 0.0) -> StandardMaterial3D:
	var key := [roughness, metallic, glow]
	if not _lit.has(key):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true   # the colours are picked by eye
		m.roughness = roughness
		m.metallic = metallic
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = Color(glow, glow, glow)
		_lit[key] = m
	return _lit[key]


static func mark(kind: StringName) -> ImageTexture:
	if not _tex.has(kind):
		_tex[kind] = _draw(kind)
	return _tex[kind]


static func _draw(kind: StringName) -> ImageTexture:
	const SIZE := 128
	const MID := SIZE / 2.0
	var a := PackedByteArray()
	a.resize(SIZE * SIZE)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	var centre := Vector2(MID, MID)
	match kind:
		&"fern":   # where the lightning went into the ground: a Lichtenberg figure
			for i in 7:
				var ang := TAU * (i + rng.randf_range(-0.3, 0.3)) / 7.0
				_branch(a, SIZE, rng, centre, ang, MID * rng.randf_range(0.65, 0.95), 2.2, 2)
			_disc(a, SIZE, centre, 9.0, 0.9)
		&"blot":   # a burn that spread: thick in the middle, a ragged rim and spatters
			var noise := FastNoiseLite.new()
			noise.seed = 569
			noise.frequency = 0.05
			for y in SIZE:
				for x in SIZE:
					var r := Vector2(x - MID, y - MID).length() / MID
					var n := noise.get_noise_2d(x, y)
					var rim := 1.0 - smoothstep(0.5, 0.85, r + n * 0.45)
					a[y * SIZE + x] = int(255.0 * rim * clampf(0.7 + noise.get_noise_2d(x * 3.0, y * 3.0) * 0.6, 0.2, 1.0))
			for i in 40:
				_disc(a, SIZE, centre + Vector2.from_angle(rng.randf() * TAU) * MID * rng.randf_range(0.6, 0.95), rng.randf_range(0.8, 2.6), 0.8)
		&"fissure":   # a split along X: one jagged crack, widest in the middle, short branches off it
			var at := Vector2(3, MID)
			while at.x < SIZE - 3:
				var next := Vector2(at.x + rng.randf_range(4.0, 9.0), clampf(at.y + rng.randf_range(-9.0, 9.0), MID - 14, MID + 14))
				next.y = lerpf(next.y, MID, 0.3)
				var w := 1.0 + 4.5 * sin(PI * clampf(at.x / SIZE, 0.0, 1.0))
				_line(a, SIZE, at, next, w, 1.0)
				if rng.randf() < 0.5:
					_branch(a, SIZE, rng, at, rng.randf_range(0.6, 2.4) * (1.0 if rng.randf() < 0.5 else -1.0), rng.randf_range(12.0, 30.0), 1.4, 0)
				at = next
		&"scratches":   # three claw strokes side by side
			for k in 3:
				var off := (k - 1) * 22.0
				var prev := Vector2.ZERO
				for i in 25:
					var u := i / 24.0
					var p := Vector2(lerpf(14.0, SIZE - 14.0, u), MID + off + sin(u * PI) * -16.0 + (u - 0.5) * 30.0)
					if i > 0:
						_line(a, SIZE, prev, p, 0.6 + 5.0 * sin(PI * u), 1.0)
					prev = p
		&"spokes":   # a blast ring: two circles and scorched spokes between them
			for i in 96:
				var d0 := Vector2.from_angle(TAU * i / 96.0)
				var d1 := Vector2.from_angle(TAU * (i + 1) / 96.0)
				_line(a, SIZE, centre + d0 * MID * 0.92, centre + d1 * MID * 0.92, 2.4, 0.9)
				_line(a, SIZE, centre + d0 * MID * 0.36, centre + d1 * MID * 0.36, 2.0, 0.8)
			for i in 14:
				var d := Vector2.from_angle(TAU * (i + rng.randf_range(-0.2, 0.2)) / 14.0)
				_line(a, SIZE, centre + d * MID * 0.4, centre + d * MID * rng.randf_range(0.7, 0.9), rng.randf_range(1.5, 3.5), 0.85)
			_disc(a, SIZE, centre, 12.0, 0.75)
	var bytes := PackedByteArray()
	bytes.resize(SIZE * SIZE * 4)
	bytes.fill(255)
	for i in SIZE * SIZE:
		bytes[i * 4 + 3] = a[i]
	var img := Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGBA8, bytes)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _branch(a: PackedByteArray, size: int, rng: RandomNumberGenerator, from: Vector2, ang: float, length: float,
		width: float, depth: int) -> void:
	var at := from
	var done := 0.0
	while done < length:
		var step := rng.randf_range(4.0, 8.0)
		var next := at + Vector2.from_angle(ang + rng.randf_range(-0.55, 0.55)) * step
		var share := done / length
		_line(a, size, at, next, maxf(width * (1.0 - share), 0.7), lerpf(1.0, 0.45, share))
		if depth > 0 and rng.randf() < 0.4:
			_branch(a, size, rng, at, ang + rng.randf_range(0.6, 1.2) * (1.0 if rng.randf() < 0.5 else -1.0),
				(length - done) * 0.55, width * 0.6, depth - 1)
		at = next
		done += step


static func _line(a: PackedByteArray, size: int, p: Vector2, q: Vector2, width: float, alpha: float) -> void:
	var n := maxi(int(p.distance_to(q)), 1)
	for i in n + 1:
		_disc(a, size, p.lerp(q, float(i) / n), width * 0.5, alpha)


static func _disc(a: PackedByteArray, size: int, at: Vector2, r: float, alpha: float) -> void:
	var reach := int(ceil(r)) + 1
	for dy in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var x := int(at.x) + dx
			var y := int(at.y) + dy
			if x < 0 or y < 0 or x >= size or y >= size:
				continue
			var k := clampf(r + 0.5 - Vector2(x + 0.5 - at.x, y + 0.5 - at.y).length(), 0.0, 1.0) * alpha
			var v := int(255.0 * k)
			if v > a[y * size + x]:
				a[y * size + x] = v
