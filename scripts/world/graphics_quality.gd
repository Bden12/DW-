class_name GraphicsQuality
## Step 485 (PLAN-steam S9): what each Graphics quality level draws. High is the approved look (WorldLook and the
## project settings, untouched) and the default; the lower levels only take cost off it, never change its colours or
## light. `level` is set by GameSettings when the options are applied, so tools and tests that never apply them stay on High.

enum { LOW, MEDIUM, HIGH }
const NAMES := ["Low", "Medium", "High"]

## Nodes WorldLook.build makes: the environment and the sun a level changes.
const ENV_GROUP := &"quality_env"
const SUN_GROUP := &"quality_sun"
## Set on an Environment while its place has damp air (the Lantern Deep's volumetric fog).
const DAMP := &"damp_air"

## Low draws the sun's shadows in two steps instead of four, so moving things are drawn again fewer times. That and the
## missing contact shading (SSAO) and MSAA are most of the saving; FXAA costs little and keeps the edges tidy.
const LEVELS := [
	{"ssao": false, "damp": false, "msaa": Viewport.MSAA_DISABLED, "fxaa": true, "atlas": 2048,
		"filter": RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, "splits": DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,
		"blend": false, "distance": 50.0},
	{"ssao": true, "damp": true, "msaa": Viewport.MSAA_2X, "fxaa": false, "atlas": 2048,
		"filter": RenderingServer.SHADOW_QUALITY_SOFT_LOW, "splits": DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS,
		"blend": false, "distance": 70.0},
	{"ssao": true, "damp": true, "msaa": -1, "fxaa": false, "atlas": -1,   # -1: as the project settings say
		"filter": -1, "splits": DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, "blend": true, "distance": 90.0},
]

static var level := HIGH


static func now() -> Dictionary:
	return LEVELS[level]


## Switches the whole game to a level at once: the main view, the shadow maps, and any world already built.
static func use(l: int) -> void:
	level = clampi(l, LOW, HIGH)
	var q := now()
	RenderingServer.directional_shadow_atlas_set_size(
		_or_project(q.atlas, "rendering/lights_and_shadows/directional_shadow/size"),
		ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/16_bits"))
	RenderingServer.directional_soft_shadow_filter_set_quality(
		_or_project(q.filter, "rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality"))
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return
	tree.root.msaa_3d = _or_project(q.msaa, "rendering/anti_aliasing/quality/msaa_3d") as Viewport.MSAA
	tree.root.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if q.fxaa else Viewport.SCREEN_SPACE_AA_DISABLED
	for w in tree.get_nodes_in_group(ENV_GROUP):
		dress_env((w as WorldEnvironment).environment)
	for s in tree.get_nodes_in_group(SUN_GROUP):
		dress_sun(s)


static func dress_env(env: Environment) -> void:
	env.ssao_enabled = now().ssao
	env.volumetric_fog_enabled = now().damp and env.has_meta(DAMP)


static func dress_sun(sun: DirectionalLight3D) -> void:
	sun.directional_shadow_mode = now().splits
	sun.directional_shadow_blend_splits = now().blend
	sun.directional_shadow_max_distance = now().distance


## The world's own resolution, as a share of the screen's; menus and the HUD always stay sharp. Below 100% the picture
## is scaled up with FSR, which keeps edges crisper than a plain stretch.
static func use_scale(share: float) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return
	tree.root.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if share >= 1.0 else Viewport.SCALING_3D_MODE_FSR
	tree.root.scaling_3d_scale = share


static func _or_project(v: int, setting: String) -> int:
	return v if v >= 0 else int(ProjectSettings.get_setting(setting))
