extends SceneTree
# The comparison picture: three columns (A B C), three rows, big labels. args: out dir
var n := 0; var vp: SubViewport; var o := ""
func _t(s: String, r: Rect2, size: int, c: Color, al := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var l := Label.new(); l.text = s; l.position = r.position; l.size = r.size; l.horizontal_alignment = al; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", c); vp.add_child(l)
func _initialize() -> void:
	o = OS.get_cmdline_user_args()[0]
	vp = SubViewport.new(); vp.size = Vector2i(1620, 2240); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(vp)
	var bg := ColorRect.new(); bg.color = Color("16201f"); bg.size = vp.size; vp.add_child(bg)
	var ids := ["spark", "rogue", "puff"]; var nm := ["A  Plucky", "B  Cocky", "C  Cuddly"]
	for i in 3:
		_t(nm[i], Rect2(i * 540, 8, 540, 104), 68, Color("ffb45a"))
		var y := 120.0
		for v: Array in [["q34", 690, Rect2(90, 60, 900, 1150)], ["face", 640, Rect2(0, 0, 1080, 1200)], ["game", 600, Rect2(40, 60, 1000, 1111)]]:
			var t := TextureRect.new(); var at := AtlasTexture.new(); at.atlas = ImageTexture.create_from_image(Image.load_from_file("%s/%s_%s.png" % [o, ids[i], v[0]]))
			var w := 532.0; var h: float = v[1]; var rg: Rect2 = v[2]
			var k := minf(rg.size.x / w, rg.size.y / h); rg = Rect2(rg.get_center() - Vector2(w, h) * k * 0.5, Vector2(w, h) * k)
			at.region = rg; t.texture = at; t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.position = Vector2(i * 540 + 4, y); t.size = Vector2(w, h); vp.add_child(t)
			y += h + 8
	_t("Top: whole body.   Middle: face.   Bottom: seen from the game camera.", Rect2(0, 2084, 1620, 150), 42, Color("dfe8e4"))
func _process(_d: float) -> bool:
	n += 1
	if n == 8: vp.get_texture().get_image().save_png(o + "/board.png"); vp.get_texture().get_image().save_jpg(o + "/board.jpg", 0.9); return true
	return false
