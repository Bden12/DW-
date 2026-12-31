extends SceneTree
## Step 674: three pictures of the Ascendancy page in different directions, for the owner to pick from (playtest 6 row A).
##   tools/sh/render.sh ascendancy_looks <out_dir> [a b c]
## Pictures only: Pyrefang, four of six points spent, "Rending claws" in focus. The page itself is built after the pick.

const S := Vector2(1600, 900)
const INK := Color(0.02, 0.02, 0.035)
const EMBER := Color(1.0, 0.5, 0.12)
const HOT := Color(1.0, 0.86, 0.55)
const OWN := [&"start", &"pa1", &"pa2", &"pa3", &"pb1"]
const BUY := [&"pb2", &"pc1", &"pcap"]
const FOCUS := &"pb2"
const GLYPH := {&"pa1": "st_hastened", &"pa2": "st_burn", &"pa3": "slash", &"pb1": "weapon", &"pb2": "st_bleed", &"pb3": "heart",
	&"pc1": "evolve", &"pc2": "st_hastened", &"pc3": "st_fortified"}
const LINKS := [[&"start", &"pa1"], [&"pa1", &"pa2"], [&"pa2", &"pa3"], [&"pa3", &"pcap"], [&"start", &"pb1"], [&"pb1", &"pb2"], [&"pb2", &"pb3"],
	[&"pb3", &"pcap"], [&"start", &"pc1"], [&"pc1", &"pc2"], [&"pc2", &"pc3"], [&"pc3", &"pcap"]]

const NOISE := "
float h21(vec2 p){ p=fract(p*vec2(123.34,456.21)); p+=dot(p,p+45.32); return fract(p.x*p.y); }
float vn(vec2 p){ vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(h21(i),h21(i+vec2(1,0)),f.x),mix(h21(i+vec2(0,1)),h21(i+vec2(1,1)),f.x),f.y); }
float fbm(vec2 p){ float a=0.5,s=0.0; for(int i=0;i<5;i++){ s+=a*vn(p); p=p*2.03+17.1; a*=0.5; } return s; }
"
const FIRE := "shader_type canvas_item; render_mode blend_add;
uniform float lit_a=1.0; uniform float lit_b=1.0; uniform float len=200.0; uniform float seed=0.0; uniform float wide=100.0;
uniform vec3 deep=vec3(0.85,0.12,0.02); uniform vec3 mid=vec3(1.0,0.45,0.08); uniform vec3 hot=vec3(1.0,0.9,0.6);
" + NOISE + "
void fragment(){
	float u=UV.x*len/90.0+seed; float v=(UV.y-0.5)*2.0;
	float n=fbm(vec2(u*1.5-TIME*1.6, v*1.7+seed*3.0)); float n2=fbm(vec2(u*3.6-TIME*2.6, v*3.2+9.0));
	float w=v+(n-0.48)*0.95+(n2-0.5)*0.35;
	float lit=mix(lit_a,lit_b,smoothstep(0.15,0.85,UV.x));
	float body=smoothstep(0.62,0.0,abs(w))*(0.55+0.9*n2);
	float core=exp(-w*w*46.0);
	float edge=smoothstep(1.0,0.72,abs(v));
	vec3 c=deep*body*0.9+mid*pow(body,1.8)*1.1+hot*core*0.95;
	float wisp=smoothstep(0.16,0.0,abs(v+(n-0.48)*0.35));
	vec3 off=vec3(0.32,0.16,0.12)*wisp*(0.35+0.7*n2);
	COLOR=vec4((c*lit+off*(1.0-lit))*edge,1.0);
}"
const HALO := "shader_type canvas_item; render_mode blend_add; uniform vec4 col:source_color=vec4(1.0,0.5,0.1,1.0); uniform float p=2.6;
void fragment(){ float d=length(UV-0.5)*2.0; COLOR=vec4(col.rgb*col.a*pow(max(1.0-d,0.0),p),1.0); }"
const EMBERS := "shader_type canvas_item; render_mode blend_add; uniform float amount=0.12; uniform vec2 drift=vec2(0.4,1.0); uniform vec3 tint=vec3(1.0,0.5,0.15);
" + NOISE + "
void fragment(){ vec3 c=vec3(0.0);
	for(int k=0;k<4;k++){ float s=9.0+float(k)*7.0; vec2 p=UV*vec2(1.778,1.0)*s; p+=vec2(-drift.x,drift.y)*TIME*(0.5+0.2*float(k))+float(k)*11.3; p.x+=sin(p.y*1.3+float(k))*0.4;
		vec2 id=floor(p); float r=h21(id+float(k)*3.7); if(r<amount){ vec2 o=vec2(h21(id+1.3),h21(id+7.7))*0.6+0.2; float d=length((fract(p)-o)*vec2(1.0,0.8));
			float z=0.03+0.07*h21(id+5.0); c+=tint*(smoothstep(z,0.0,d)*1.3+0.12*smoothstep(z*5.0,0.0,d))*(0.4+0.6*h21(id+2.0)); } }
	COLOR=vec4(c,1.0); }"
const BACK_A := "shader_type canvas_item;" + NOISE + "
void fragment(){ vec2 p=UV*vec2(1.778,1.0); vec2 h=p-vec2(0.52,0.52);
	float sm=fbm(p*2.3+vec2(-TIME*0.05,TIME*0.03)+fbm(p*3.0)*1.4); float g=exp(-dot(h,h)*2.6);
	float far=exp(-pow(p.y-0.5,2.0)*7.0)*exp(-pow(p.x-1.2,2.0)*2.2);
	vec3 c=vec3(0.018,0.013,0.022)+vec3(0.42,0.10,0.025)*g*(0.25+1.1*sm*sm)+vec3(0.20,0.045,0.03)*far*(0.2+sm);
	c+=vec3(0.05,0.03,0.055)*sm; c*=1.0-0.55*smoothstep(0.35,0.95,length((UV-0.5)*vec2(1.0,1.15))*1.2);
	COLOR=vec4(c,1.0); }"
const BACK_B := "shader_type canvas_item;" + NOISE + "
void fragment(){ vec2 p=UV*vec2(1.778,1.0); vec2 q=mat2(vec2(0.82,0.57),vec2(-0.57,0.82))*(p-vec2(0.7,0.5));
	float w=fbm(p*2.2+3.0); float n=fbm(q*vec2(1.6,3.6)+w*1.6+TIME*0.01); float band=exp(-pow(q.y+0.08*sin(q.x*3.0),2.0)*9.0);
	vec3 c=mix(vec3(0.010,0.014,0.040),vec3(0.028,0.022,0.075),UV.y);
	c+=band*(vec3(0.17,0.09,0.30)*pow(n,1.5)*1.7+vec3(0.55,0.22,0.12)*pow(n,4.0)*2.6); c-=band*0.10*smoothstep(0.5,0.75,fbm(q*vec2(3.0,8.0)+7.0));
	for(int k=0;k<4;k++){ float s=26.0+float(k)*24.0; vec2 g=p*s+float(k)*5.1; vec2 id=floor(g); float r=h21(id);
		if(r<0.10+0.16*band){ vec2 o=vec2(h21(id+3.1),h21(id+8.4))*0.7+0.15; float d=length(fract(g)-o); float z=0.05+0.10*pow(h21(id+6.0),4.0);
			c+=mix(vec3(0.6,0.75,1.0),vec3(1.0,0.78,0.55),h21(id+4.0))*smoothstep(z,0.0,d)*(0.35+0.65*h21(id+9.0)); } }
	COLOR=vec4(max(c,vec3(0.0)),1.0); }"
## The beast as a star chart: its own rendering turned into engraved lines and a breath of nebula.
const CHART := "shader_type canvas_item; render_mode blend_add;" + NOISE + "
float lum(sampler2D t, vec2 u){ vec4 c=texture(t,u); return dot(c.rgb,vec3(0.35,0.5,0.15))*c.a; }
void fragment(){ vec2 e=TEXTURE_PIXEL_SIZE*1.3; float a=texture(TEXTURE,UV).a;
	float ax=texture(TEXTURE,UV+vec2(e.x,0)).a-texture(TEXTURE,UV-vec2(e.x,0)).a; float ay=texture(TEXTURE,UV+vec2(0,e.y)).a-texture(TEXTURE,UV-vec2(0,e.y)).a;
	float lx=lum(TEXTURE,UV+vec2(e.x,0))-lum(TEXTURE,UV-vec2(e.x,0)); float ly=lum(TEXTURE,UV+vec2(0,e.y))-lum(TEXTURE,UV-vec2(0,e.y));
	float rim=clamp(length(vec2(ax,ay)),0.0,1.0); float inn=smoothstep(0.10,0.45,length(vec2(lx,ly)))*a;
	float n=fbm(UV*vec2(7.0,7.0)+3.0); float L=lum(TEXTURE,UV); float g=0.0;
	for(int i=1;i<9;i++){ float r=float(i)*3.0; for(int k=0;k<8;k++){ float t=6.2832*float(k)/8.0; g+=texture(TEXTURE,UV+vec2(cos(t),sin(t))*r*TEXTURE_PIXEL_SIZE).a; } }
	g/=64.0; float around=g*(1.0-a);
	vec3 c=vec3(0.55,0.75,1.0)*rim*0.85+vec3(0.35,0.52,0.95)*inn*0.42+a*(vec3(0.02,0.03,0.11)+vec3(0.09,0.10,0.26)*L*(0.3+n))+vec3(0.12,0.2,0.55)*around*0.7;
	vec4 raw=texture(TEXTURE,UV); float fire=smoothstep(0.25,0.7,raw.r-raw.b)*a; c=mix(c,vec3(1.0,0.40,0.08)*(0.35+0.7*L),fire*0.9);
	COLOR=vec4(c,1.0); }"
const STARLINK := "shader_type canvas_item; render_mode blend_add; uniform float lit_a=1.0; uniform float lit_b=1.0; uniform float len=200.0; uniform float seed=0.0; uniform float wide=40.0;
void fragment(){ float v=(UV.y-0.5)*wide; float lit=mix(lit_a,lit_b,smoothstep(0.2,0.8,UV.x)); float x=UV.x*len;
	float flow=pow(0.5+0.5*sin(x*0.055-TIME*4.0+seed),8.0); float line=exp(-v*v*0.35); float soft=exp(-v*v*0.022);
	vec3 on=vec3(1.0,0.80,0.5)*line*1.1+vec3(1.0,0.42,0.12)*soft*(0.42+0.75*flow); float dash=step(fract(x/13.0),0.5);
	COLOR=vec4(on*lit+vec3(0.42,0.55,0.85)*exp(-v*v*0.9)*0.55*dash*(1.0-lit),1.0); }"
## The sigil: a slab of black glass with channels cut in it. `cut` is the drawn channel mask (blurred by hand below).
const SLAB := "shader_type canvas_item; uniform vec2 centre=vec2(600.0,455.0); uniform float radius=408.0; varying vec2 pos;" + NOISE + "
void vertex(){ pos=VERTEX; }
float cut(vec2 p){ vec2 q=p-centre; float r=length(q); float a=atan(q.y,q.x); float d=1.0;
	d=min(d,smoothstep(0.0,5.0,abs(r-radius*0.985))); d=min(d,smoothstep(0.0,3.0,abs(r-radius*0.80)));
	d=min(d,smoothstep(0.0,3.0,abs(r-radius*0.21)));
	float k=a/6.28318*72.0; float id=floor(k); float fx=fract(k)-0.5; float hh=h21(vec2(id,4.0)); float ry=(r-radius*0.745)/(radius*0.036);
	if(abs(ry)<1.0){ float g=abs(fx+ (hh-0.5)*0.5*ry); d=min(d,smoothstep(0.03,0.10,g)); if(hh>0.45) d=min(d,max(smoothstep(0.04,0.16,abs(ry-(hh-0.7)*2.0)),step(0.36,abs(fx)))); }
	return d; }
float height(vec2 p){ float r=length(p-centre)/radius; float base=fbm(p*0.011)*0.7+fbm(p*0.05)*0.16; return base+cut(p)*0.34; }
void fragment(){ vec2 q=pos-centre; float r=length(q)/radius; float ang=atan(q.y,q.x);
	float rough=1.02+0.018*(fbm(vec2(ang*7.0,2.0))-0.5)*2.0; float disc=smoothstep(rough,rough-0.006,r);
	float e=1.4; float hx=height(pos+vec2(e,0))-height(pos-vec2(e,0)); float hy=height(pos+vec2(0,e))-height(pos-vec2(0,e));
	vec3 n=normalize(vec3(-hx*2.6,-hy*2.6,1.0)); vec3 l=normalize(vec3(-0.5,-0.75,0.6)); float dif=max(dot(n,l),0.0); float sp=pow(max(dot(reflect(-l,n),vec3(0,0,1)),0.0),14.0);
	float bev=smoothstep(rough-0.05,rough,r);
	vec3 rock=vec3(0.085,0.074,0.090)*(0.35+1.5*dif)+vec3(0.30,0.27,0.34)*sp*0.55; rock*=mix(1.0,0.55,1.0-cut(pos)); rock+=vec3(0.12,0.10,0.12)*bev*max(dot(normalize(vec3(q/radius,0.4)),l),0.0);
	float w=fbm(pos*0.0055+vec2(0.0,TIME*0.03)+fbm(pos*0.012)*1.5); float cr=1.0-smoothstep(0.0,0.05,abs(w-0.5)); 
	vec3 pit=vec3(0.014,0.010,0.014)+vec3(0.55,0.12,0.02)*cr*0.30+vec3(0.16,0.03,0.01)*pow(w,2.0); pit*=0.35+0.65*smoothstep(1.9,1.0,r); pit*=smoothstep(1.0,1.18,r)*0.8+0.2;
	COLOR=vec4(mix(pit,rock,disc),1.0); }"
const LAVA := "shader_type canvas_item; uniform float lit_a=1.0; uniform float lit_b=1.0; uniform float len=200.0; uniform float seed=0.0; uniform float wide=40.0; uniform float groove=13.0;" + NOISE + "
void fragment(){ float x=UV.x*len; float v=(UV.y-0.5)*wide; float w=v+(vn(vec2(x*0.05,seed))-0.5)*3.0; float g=groove*(0.88+0.25*vn(vec2(x*0.07+seed,3.0)));
	float in_=smoothstep(g,g-1.6,abs(w)); float lip=smoothstep(g+4.5,g,abs(w))*(1.0-in_); float lit=mix(lit_a,lit_b,smoothstep(0.25,0.75,UV.x));
	float n=fbm(vec2(x*0.030-TIME*0.7+seed,v*0.075)); float n2=fbm(vec2(x*0.075-TIME*1.1,v*0.16+5.0)); float crust=smoothstep(0.47,0.62,n2)*smoothstep(0.1,1.0,abs(w)/g+0.25);
	float heat=clamp(1.15-abs(w)/g*0.75+(n-0.5)*1.3,0.0,1.0); vec3 lava=mix(vec3(0.75,0.07,0.01),vec3(1.0,0.45,0.05),smoothstep(0.15,0.6,heat)); lava=mix(lava,vec3(1.0,0.93,0.6),smoothstep(0.66,1.0,heat)); lava*=1.0-0.45*crust;
	vec3 cold=vec3(0.010,0.008,0.012)+vec3(0.05,0.045,0.055)*smoothstep(0.0,g,w)*0.9; vec3 c=mix(cold,lava,lit);
	vec3 lc=vec3(0.17,0.15,0.18)*step(0.0,w)+vec3(0.02); lc+=vec3(1.0,0.34,0.06)*lit*0.8; COLOR=vec4(mix(lc,c,in_),max(in_,lip*0.8)); }"

var out := "res://docs/art/ascendancy"
var looks: Array = []
var page: Control
var frame := 0
var pos := {}
var vp: SubViewport
var beast: CreatureModel


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.length() == 1:
			looks.append(a)
		else:
			out = a
	if looks.is_empty():
		looks = ["a", "b", "c"]


func _process(_d: float) -> bool:
	if page == null:
		if looks.is_empty():
			return true
		page = Control.new()
		page.size = S
		root.add_child(page)
		call("_look_" + looks[0])
		frame = 0
	frame += 1
	if frame == 12:
		var img := root.get_texture().get_image()
		img.save_png("%s/look_%s.png" % [out, looks[0]])
		page.queue_free()
		page = null
		looks.pop_front()
	return false


# --- shared parts --------------------------------------------------------------------------------

func _mat(code: String, params := {}) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = code
	var m := ShaderMaterial.new()
	m.shader = sh
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m


func _sheet(code: String, params := {}) -> ColorRect:
	var r := ColorRect.new()
	r.size = S
	r.material = _mat(code, params)
	page.add_child(r)
	return r


func _halo(at: Vector2, rad: float, col: Color, p := 2.6) -> void:
	var r := ColorRect.new()
	r.size = Vector2.ONE * rad * 2.0
	r.position = at - r.size * 0.5
	r.material = _mat(HALO, {"col": col, "p": p})
	page.add_child(r)


func _on(id: StringName) -> float:
	return 1.0 if id in OWN else 0.0


## A curve between two points, bowed to one side by `bow` pixels.
func _bow(a: Vector2, b: Vector2, bow: float) -> PackedVector2Array:
	var out_ := PackedVector2Array()
	var c := (a + b) * 0.5 + (b - a).normalized().orthogonal() * bow * 2.0
	for i in 25:
		var t := i / 24.0
		out_.append(a.lerp(c, t).lerp(c.lerp(b, t), t))
	return out_


func _ribbon(pts: PackedVector2Array, wide: float, code: String, la: float, lb: float, k: int, more := {}) -> void:
	var l := Line2D.new()
	l.points = pts
	l.width = wide
	l.joint_mode = Line2D.LINE_JOINT_ROUND
	var im := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	im.fill(Color.WHITE)
	l.texture = ImageTexture.create_from_image(im)
	l.texture_mode = Line2D.LINE_TEXTURE_STRETCH
	var n := 0.0
	for i in pts.size() - 1:
		n += pts[i].distance_to(pts[i + 1])
	var p := {"lit_a": la, "lit_b": lb, "len": n, "seed": k * 2.7, "wide": wide}
	p.merge(more, true)
	l.material = _mat(code, p)
	page.add_child(l)


func _beast(action: String, at: float, yaw: float, cam_at: Vector3, look: Vector3, fov: float, sz: Vector2, warm: bool) -> TextureRect:
	vp = SubViewport.new()
	vp.size = Vector2i(sz)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	page.add_child(vp)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.30, 0.22, 0.32) if warm else Color(0.6, 0.65, 0.8)
	e.ambient_light_energy = 0.35 if warm else 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	we.environment = e
	vp.add_child(we)
	var lamps := [[Vector3(-8, 100, 0), Color(1.0, 0.45, 0.14), 3.4], [Vector3(-25, -120, 0), Color(0.42, 0.5, 1.0), 1.0], [Vector3(35, 40, 0), Color(1.0, 0.35, 0.08), 1.0]] \
		if warm else [[Vector3(-40, -40, 0), Color.WHITE, 1.2]]
	for l in lamps:
		var d := DirectionalLight3D.new()
		d.rotation_degrees = l[0]
		d.light_color = l[1]
		d.light_energy = l[2]
		vp.add_child(d)
	var f := SliceContent.form(&"pyrefang")
	beast = ModelLibrary.build(&"pyrefang", f.color, f.element)
	var turn := Node3D.new()   # the model keeps its own rotation for its poses
	turn.rotation.y = yaw
	vp.add_child(turn)
	turn.add_child(beast)
	beast.trigger(action, 4.0)
	beast.set_process(false)
	for i in int(at * 60.0):
		beast._process(1.0 / 60.0)
	var cam := Camera3D.new()
	cam.fov = fov
	vp.add_child(cam)
	cam.look_at_from_position(cam_at, look)
	var t := TextureRect.new()
	t.texture = vp.get_texture()
	t.size = sz
	page.add_child(t)
	return t


func _text(at: Vector2, s: String, size: int, col: Color, w := -1.0, centre := false, bold := 0.12, sp := 1) -> Label:
	var l := UiStyle.label(page, s, size, col, UiStyle.font(bold, sp), 6)
	if w > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = w
		l.set_deferred("size", Vector2(maxf(w, 300.0) if centre else w, 0))
	l.position = at
	if centre:
		l.size = Vector2(maxf(w, 300.0), 0)
		l.position.x = at.x - l.size.x * 0.5
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _glyph(id: StringName, at: Vector2, px: float, col: Color) -> void:
	var g := UiIcon.make(GLYPH[id], col, px, 0, false)
	g.position = at - Vector2.ONE * px * 0.5
	page.add_child(g)


func _draw_on(fn: Callable) -> void:
	var c := Control.new()
	c.size = S
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(fn.bind(c))
	page.add_child(c)


## Three claw cuts, the Ember Stalker's mark.
func _claws(c: CanvasItem, at: Vector2, k: float, col: Color) -> void:
	for i in 3:
		var x := (i - 1) * k * 0.55
		var top := at + Vector2(x + k * 0.32, -k * (1.0 if i == 1 else 0.8))
		var bot := at + Vector2(x - k * 0.32, k * (1.0 if i == 1 else 0.8))
		var side := Vector2(k * 0.17, k * 0.05)
		c.draw_colored_polygon(PackedVector2Array([top, at + Vector2(x, 0) + side, bot, at + Vector2(x, 0) - side]), col)


func _poly(at: Vector2, r: float, n: int, turn := 0.0) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n + 1:
		p.append(at + Vector2.from_angle(turn + TAU * i / n) * r)
	return p


func _names(off: float, tone: Color, beside := []) -> void:
	var t := Ascendancy.tree_for(&"pyrefang")
	for id in pos:
		if id == &"start":
			continue
		var own: bool = id in OWN
		var buy: bool = id in BUY
		var cap: bool = id == &"pcap"
		var y: float = pos[id].y + (off if not cap else off + 32.0)
		if id in beside:
			_text(pos[id] + Vector2(48, -14 - (8 if buy else 0)), t.nodes[id].name, 16, HOT if own else (UiStyle.TEXT if buy else tone), -1, false, 0.15)
			if buy:
				_text(pos[id] + Vector2(48, 2), "TAKE  ·  1 POINT", 12, UiStyle.GOLD, -1, false, 0.3, 2)
			continue
		_text(Vector2(pos[id].x, y), t.nodes[id].name, 20 if cap else 16, HOT if own else (UiStyle.TEXT if buy else tone), -1, true, 0.3 if cap else 0.15)
		if buy and not cap:
			_text(Vector2(pos[id].x, y + 21), "TAKE  ·  1 POINT", 12, UiStyle.GOLD, -1, true, 0.3, 2)
		elif cap:
			_text(Vector2(pos[id].x, y + 26), "CAPSTONE  ·  1 POINT", 12, UiStyle.GOLD, -1, true, 0.3, 2)


## Title, points, the card for the node in focus and the hints: the same words in all three.
func _frame(edge: Color, card := Rect2(1236, 178, 328, 520)) -> void:
	_text(Vector2(44, 26), "PYREFANG  ›  ASCENDANCY", 14, Color(edge, 0.95), -1, false, 0.35, 4)
	_text(Vector2(42, 44), "Ember Stalker", 42, UiStyle.TEXT, -1, false, 0.4, 2)
	_draw_on(func(c: Control):
		for i in 6:
			var at := Vector2(1258 + i * 34, 82)
			var d := _poly(at, 13, 4)
			c.draw_colored_polygon(d.slice(0, 4), Color(edge, 0.95) if i >= 4 else Color(0.05, 0.04, 0.05, 0.8))
			c.draw_polyline(d, edge if i >= 4 else Color(edge, 0.45), 2.0, true)
		c.draw_rect(card, Color(0.025, 0.022, 0.035, 0.80))
		c.draw_rect(card, Color(edge, 0.35), false, 1.0)
		c.draw_rect(Rect2(card.position, Vector2(card.size.x, 3)), edge)
		c.draw_circle(card.position + Vector2(48, 58), 30, Color(0.06, 0.05, 0.07))
		c.draw_arc(card.position + Vector2(48, 58), 30, 0, TAU, 48, edge, 2.0, true)
		var b := Rect2(card.position + Vector2(20, 392), Vector2(card.size.x - 40, 52))
		c.draw_rect(b, Color(edge, 0.22))
		c.draw_rect(b, edge, false, 2.0)
		for i in 2:
			var r := Rect2(card.position.x + i * 168, 716, 160, 44)
			c.draw_rect(r, Color(0.025, 0.022, 0.035, 0.8))
			c.draw_rect(r, Color(edge, 0.35), false, 1.0))
	_text(Vector2(1244, 34), "2 POINTS LEFT OF 6", 15, UiStyle.TEXT, -1, false, 0.3, 2)
	var o := card.position
	_glyph(&"pb2", o + Vector2(48, 58), 36, UiStyle.TEXT)
	_text(o + Vector2(94, 30), "Rending claws", 24, UiStyle.TEXT, -1, false, 0.3)
	_text(o + Vector2(94, 62), "ARM OF THE FANG  ·  2 OF 3", 12, Color(edge, 1.0), -1, false, 0.3, 1)
	_text(o + Vector2(20, 118), "Three in five crits apply Bleed.", 19, UiStyle.TEXT, card.size.x - 40)
	_text(o + Vector2(20, 206), "Then: Gore feast. Kills of a Bleeding enemy raise a barrier worth 6% of max HP.", 15, UiStyle.DIM, card.size.x - 40)
	_text(o + Vector2(card.size.x * 0.5, 404), "TAKE  ·  1 POINT", 18, UiStyle.TEXT, card.size.x - 40, true, 0.35, 2)
	_text(o + Vector2(20, 462), "Only a respec stone gives a point back.", 13, UiStyle.DIM, card.size.x - 40)
	_text(Vector2(o.x + 80, 727), "Respec  ·  1", 15, UiStyle.TEXT, 160, true)
	_text(Vector2(o.x + 248, 727), "List view", 15, UiStyle.TEXT, 160, true)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	page.add_child(h)
	UiStyle.hints(h, [["↑ ↓ ← →", "Move"], ["ENTER", "Take"], ["ESC", "Back"]], false)
	h.position = Vector2(1210, 848)


# --- A: the beast and its three tails of fire ---------------------------------------------------------

func _look_a() -> void:
	_sheet(BACK_A)
	pos = {&"start": Vector2(386, 458), &"pa1": Vector2(640, 118), &"pa2": Vector2(806, 128), &"pa3": Vector2(966, 214), &"pb1": Vector2(640, 412), &"pb2": Vector2(800, 462),
		&"pb3": Vector2(952, 440), &"pc1": Vector2(560, 640), &"pc2": Vector2(748, 742), &"pc3": Vector2(944, 700), &"pcap": Vector2(1108, 440)}
	_halo(Vector2(330, 470), 620, Color(0.75, 0.2, 0.05, 0.55), 1.6)
	var t := _beast("evo_stalk", 2.2, deg_to_rad(-128), Vector3(0.0, 1.35, 3.3), Vector3(0.05, 1.28, 0), 30.0, Vector2(1000, 900), true)
	t.position = Vector2(-225, 0)
	var bows := {&"pa1": 38.0, &"pa2": 20.0, &"pa3": 16.0, &"pb1": -14.0, &"pb2": 10.0, &"pb3": -8.0, &"pc1": -34.0, &"pc2": -20.0, &"pc3": -16.0}
	for pass_ in 2:
		for i in LINKS.size():
			var a: StringName = LINKS[i][0]
			var b: StringName = LINKS[i][1]
			var bow: float = -bows.get(b, {&"pa3": -44.0, &"pb3": 0.0, &"pc3": 44.0}.get(a, 0.0))
			_ribbon(_bow(pos[a], pos[b], bow), 170.0 if pass_ == 0 and _on(b) > 0 else 96.0, FIRE, _on(a) * (0.5 if pass_ == 0 else 1.0), _on(b) * (0.5 if pass_ == 0 else 1.0), i + pass_ * 20)
	page.move_child(t, -1)   # the fire comes from behind the beast
	_sheet(EMBERS, {"amount": 0.10, "drift": Vector2(1.0, 0.7)})
	for id in pos:
		if id in OWN:
			_halo(pos[id], 92, Color(1.0, 0.42, 0.08, 0.95))
		elif id in BUY:
			_halo(pos[id], 130 if id == &"pcap" else 66, Color(1.0, 0.4, 0.1, 0.6 if id == &"pcap" else 0.45))
	_draw_on(func(c: Control):
		for id in pos:
			var at: Vector2 = pos[id]
			var own: bool = id in OWN
			if id == &"start":
				c.draw_circle(at, 13, HOT)
				c.draw_arc(at, 22, 0, TAU, 40, HOT, 2.0, true)
				continue
			var r := 54.0 if id == &"pcap" else 28.0
			var col := HOT if own else (EMBER if id in BUY else Color(0.45, 0.36, 0.36))
			if id == &"pcap":   # the crown: a ring of flame-shaped teeth
				for k in 12:
					var d := Vector2.from_angle(TAU * k / 12.0)
					var o := d.orthogonal()
					c.draw_colored_polygon(PackedVector2Array([at + d * r + o * 11, at + d * (r + (30 if k % 3 == 0 else 17)) + o * 5, at + d * r - o * 11]), Color(col, 0.9))
			c.draw_circle(at, r, Color(0.055, 0.032, 0.032, 0.96) if not own else Color(0.62, 0.17, 0.03))
			c.draw_arc(at, r, 0, TAU, 64, col, 4.0 if own or id == &"pcap" else (3.0 if id in BUY else 1.6), true)
			if own:
				c.draw_arc(at, r - 6, 0, TAU, 64, Color(1, 0.6, 0.2, 0.8), 1.5, true)
			if id == &"pcap":
				c.draw_arc(at, r - 8, 0, TAU, 64, Color(col, 0.5), 1.5, true)
				_claws(c, at, 26, HOT)
			if id == FOCUS:
				c.draw_arc(at, r + 9, 0, TAU, 64, UiStyle.TEXT, 3.0, true))
	for id in GLYPH:
		_glyph(id, pos[id], 32, UiStyle.TEXT if id in OWN or id in BUY else Color(0.55, 0.47, 0.47))
	_names(38, Color(0.66, 0.58, 0.58))
	_frame(EMBER)


# --- B: the constellation ----------------------------------------------------------------------------

func _look_b() -> void:
	_sheet(BACK_B)
	var t := _beast("evo_howl", 2.2, deg_to_rad(-90), Vector3(0, 1.1, 6.0), Vector3(0, 1.1, 0), 24.0, Vector2(900, 900), false)
	t.position = Vector2(110, 36)
	t.material = _mat(CHART)
	pos = {&"start": Vector2(568, 372), &"pa1": Vector2(590, 268), &"pa2": Vector2(520, 160), &"pa3": Vector2(566, 44), &"pb1": Vector2(618, 500), &"pb2": Vector2(622, 672),
		&"pb3": Vector2(716, 850), &"pc1": Vector2(460, 500), &"pc2": Vector2(320, 580), &"pc3": Vector2(150, 440), &"pcap": Vector2(960, 250)}
	for id in pos:
		if id != &"pcap":
			pos[id] += Vector2(0, 16)
	_draw_on(func(c: Control):   # the chart: rings and degree marks round the moon
		for r in [130.0, 300.0, 520.0, 790.0]:
			c.draw_arc(pos[&"pcap"], r, 0, TAU, 200, Color(0.5, 0.65, 1.0, 0.13), 1.2, true)
		for k in 120:
			var d := Vector2.from_angle(TAU * k / 120.0)
			c.draw_line(pos[&"pcap"] + d * 520, pos[&"pcap"] + d * (532 if k % 5 else 546), Color(0.5, 0.65, 1.0, 0.18), 1.2, true))
	var bows := {&"pa3": -40.0, &"pb3": 70.0, &"pc3": 190.0}
	for i in LINKS.size():
		var a: StringName = LINKS[i][0]
		var b: StringName = LINKS[i][1]
		_ribbon(_bow(pos[a], pos[b], bows[a] if b == &"pcap" else 0.0), 44.0, STARLINK, _on(a), _on(b), i)
	_halo(pos[&"pcap"], 270, Color(1.0, 0.55, 0.25, 0.55), 2.2)
	for id in pos:
		if id != &"pcap":
			_halo(pos[id], 100 if id in OWN else (64 if id in BUY else 36), Color(1.0, 0.55, 0.2, 0.9) if id in OWN else Color(0.55, 0.7, 1.0, 0.6))
	_draw_on(func(c: Control):
		for id in pos:
			var at: Vector2 = pos[id]
			var own: bool = id in OWN
			if id == &"pcap":
				c.draw_circle(at, 62, Color(0.10, 0.06, 0.09))
				c.draw_arc(at, 62, 0, TAU, 80, HOT, 3.0, true)
				c.draw_arc(at, 74, 0, TAU, 80, Color(HOT, 0.45), 1.4, true)
				for k in 16:
					var d := Vector2.from_angle(TAU * k / 16.0)
					c.draw_line(at + d * 80, at + d * (112 if k % 4 == 0 else 94), Color(HOT, 0.75), 2.0, true)
				_claws(c, at, 30, HOT)
				continue
			var col := HOT if own else (Color(0.8, 0.9, 1.0) if id in BUY else Color(0.5, 0.6, 0.85))
			var r := 40.0 if own else (32.0 if id in BUY else 20.0)
			for k in 4:   # a four-point star behind the disc
				var d := Vector2.from_angle(PI * 0.5 * k)
				var o := d.orthogonal() * 7.0
				c.draw_colored_polygon(PackedVector2Array([at + o, at + d * (r + 22), at - o]), Color(col, 0.95 if own else 0.6))
			c.draw_circle(at, 22, Color(0.75, 0.32, 0.08) if own else Color(0.04, 0.05, 0.13))
			c.draw_arc(at, 22, 0, TAU, 48, col, 3.0 if own or id in BUY else 1.5, true)
			if id == FOCUS:
				c.draw_arc(at, 33, 0, TAU, 64, UiStyle.TEXT, 3.0, true))
	for id in GLYPH:
		_glyph(id, pos[id], 26, UiStyle.TEXT if id in OWN or id in BUY else Color(0.55, 0.63, 0.85))
	_names(34, Color(0.62, 0.7, 0.9), [&"pa1", &"pa2", &"pa3", &"pb1", &"pb2", &"pb3"])
	_frame(Color(1.0, 0.66, 0.32))


# --- C: the molten sigil -----------------------------------------------------------------------------

func _look_c() -> void:
	var mid := Vector2(600, 455)
	_sheet(SLAB)
	pos = {&"start": mid}
	var arms := ["pa", "pb", "pc"]
	var ends: Array[float] = []
	for a in 3:
		var base := deg_to_rad([210.0, -30.0, 90.0][a])
		for i in 3:
			pos[StringName(arms[a] + str(i + 1))] = mid + Vector2.from_angle(base + [-0.62, -0.08, 0.36][i]) * [158.0, 250.0, 360.0][i]
		ends.append(base + 0.36)
	pos[&"pcap"] = mid + Vector2(0, -360)
	var rim := 360.0
	for i in LINKS.size():
		var a: StringName = LINKS[i][0]
		var b: StringName = LINKS[i][1]
		var pts: PackedVector2Array
		if b == &"pcap":   # along the rim
			var from := (pos[a] - mid as Vector2).angle()
			var turn := wrapf(-PI * 0.5 - from, -PI, PI)
			pts = PackedVector2Array()
			for k in 61:
				pts.append(mid + Vector2.from_angle(from + turn * k / 60.0) * rim)
		else:
			pts = _bow(pos[a], pos[b], -26.0 if a == &"start" else -14.0)
		if _on(a) > 0.0:   # its light on the stone
			_ribbon(pts, 190.0, "shader_type canvas_item; render_mode blend_add; uniform float lit_a=1.0; uniform float lit_b=1.0; void fragment(){ float v=abs(UV.y-0.5)*2.0; COLOR=vec4(vec3(1.0,0.30,0.05)*pow(1.0-v,2.4)*0.55*mix(lit_a,lit_b,UV.x),1.0); }", _on(a), _on(b), i)
		_ribbon(pts, 44.0, LAVA, _on(a), _on(b), i, {"groove": 9.0 if b == &"pcap" else 12.0})
	for id in pos:
		if id in OWN:
			_halo(pos[id], 110, Color(1.0, 0.36, 0.06, 0.9))
		elif id in BUY:
			_halo(pos[id], 150 if id == &"pcap" else 74, Color(1.0, 0.34, 0.06, 0.5))
	_draw_on(func(c: Control):
		for id in pos:
			var at: Vector2 = pos[id]
			var own: bool = id in OWN
			var r := 58.0 if id == &"pcap" else (50.0 if id == &"start" else 31.0)
			var n := 8 if id == &"pcap" else 6
			var turn := PI / 8.0 if n == 8 else 0.0
			c.draw_colored_polygon(_poly(at, r + 8, n, turn).slice(0, n), Color(0.035, 0.03, 0.038))
			c.draw_polyline(_poly(at + Vector2(-1, -1), r + 8, n, turn), Color(0.32, 0.28, 0.32), 2.0, true)
			c.draw_colored_polygon(_poly(at, r, n, turn).slice(0, n), Color(0.86, 0.27, 0.04) if own else Color(0.07, 0.05, 0.06))
			if own:   # cut faces: a lit gem
				for k in n:
					var p1 := at + Vector2.from_angle(turn + TAU * k / n) * r
					var p2 := at + Vector2.from_angle(turn + TAU * (k + 1) / n) * r
					var up := -((p1 + p2) * 0.5 - at).normalized().dot(Vector2(0.55, 0.83))
					c.draw_colored_polygon(PackedVector2Array([p1, p2, at.lerp(p2, 0.68), at.lerp(p1, 0.68)]), Color(1.0, 0.75, 0.35, 0.75 * up) if up > 0 else Color(0.25, 0.02, 0.0, -0.7 * up))
			c.draw_polyline(_poly(at, r, n, turn), HOT if own else (EMBER if id in BUY else Color(0.36, 0.31, 0.34)), 3.0 if own or id in BUY else 1.5, true)
			if id == &"start" or id == &"pcap":
				_claws(c, at, 27, HOT)
			if id == FOCUS:
				c.draw_polyline(_poly(at, r + 15, n, turn), UiStyle.TEXT, 3.0, true))
	for id in GLYPH:
		_glyph(id, pos[id], 34, UiStyle.TEXT if id in OWN or id in BUY else Color(0.5, 0.45, 0.48))
	_sheet(EMBERS, {"amount": 0.05, "drift": Vector2(0.1, 0.8)})
	_names(42, Color(0.66, 0.6, 0.62))
	_frame(EMBER)
