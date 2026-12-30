extends SceneTree
## Animation filmstrips (docs/art/README.md §7): one PNG per creature, a row per clip, frames
## left to right at a fixed step, so timing, arcs and spacing can be judged on paper.
##   xvfb-run godot --path . --rendering-driver vulkan --script res://tools/anim_sheet.gd -- <out_dir> [id ...]
##   ... -- <out_dir> reel <id>   one PNG per frame at 30 fps (run, stop, the attack chain, a
##                                flinch and a fall), for making a GIF.
##   ... -- <out_dir> moves [family ...]       a sheet per weapon family (MoveSets): its whole
##                                combo at the weapon's real pace, then a held charge and its
##                                release; add "reel" for GIF frames instead.
##   ... -- <out_dir> enemies [id ...]         a sheet per enemy kind (EnemyMoves): its basic
##                                blow and each special, tell → blow → recovery at real timing,
##                                moving as it does in play (a leap, a roll, a dive).
## Clips: walk, run (the creature's real top speed), the attack chain (forehand → backhand →
## finisher), cast, and a flinch then a death.

const PANEL := Vector2i(200, 240)
const COLS := 12
const DT := 1.0 / 60.0
const BG := Color(0.86, 0.87, 0.89)

var out_dir := "res://docs/art/anim"
var ids: Array = []
var vp: SubViewport
var cam: Camera3D
var stage: Node3D
var ground: Node3D
var _jobs: Array = []     # [id, clip]
var _sheet: Image
var _row := 0
var _col := 0
var _model: CreatureModel
var _mover: CharacterBody3D
var _clip: Dictionary
var _sim_t := 0.0
var _wait := 0
var _cur_id: StringName
var _h := 1.0
var _reel := false
var _frame := 0
var _moves := false
var _families: Array = []
var _cols := COLS
var _sheet_name := ""
var _rows := 0
var _family := ""
var _enemies := false
var _form := StringName(OS.get_environment("FORM")) if OS.get_environment("FORM") != "" else &"pyrefang"   # who swings on the `moves` sheets


## The pose of each waiting job (KindJob); a nurse and a rescuer have none of their own.
const JOB_CLIPS := {
	"dare": [[0.0, "jb_dare", 0.9]], "stare": [[0.0, "jb_stare", 2.0]], "press": [[0.0, "jb_press", 2.0]], "brace": [[0.0, "jb_brace", 2.0]],
	"shield": [[0.0, "jb_plant", 0.9]], "spotlight": [[0.0, "jb_scan", 2.0]], "gust": [[0.0, "jb_gust", 1.1]],
	"thorns": [[0.0, "jb_shake", 1.2]], "pour": [[0.0, "jb_tip", 1.6]], "slack": [[0.0, "jb_slack", 1.4]], "star": [[0.0, "jb_star", 1.0]],
	"bud": [[0.0, "jb_bud", 0.9]], "ember": [[0.0, "jb_gather", 2.0]], "mouthful": [[0.0, "gt_tongue", 0.45], [0.45, "jb_cheeks", 1.2], [1.65, "jb_spit", 0.5]],
	"snatch": [[0.0, "jb_carry", 0.5]],
}


## An enemy kind's move clips: [name, [[t, action, length], ...], [[t, speed], ...]] at the timing
## Enemy gives them (EnemyProfiles tells, travel speeds). A negative speed moves backwards.
## A kind's on-death effect as DeathEffect plays it: die, the held fuse, the pop (GDD 08).
static func _death_row(kind: String) -> Array:
	var d: Dictionary = EnemyProfiles.DATA[kind].death
	var pc: float = DeathEffect.POP_LEN * EnemyMoves.CONTACT[d.pop]
	var settle: float = d.settle
	var tell: float = d.tell
	return ["death", [[0.0, "die", 0.9], [settle, d.fuse, tell - pc], [settle + tell - pc, d.pop, DeathEffect.POP_LEN]], []]


static func enemy_clips(id: StringName) -> Array:
	var c := []
	match id:
		&"gristlehop":
			var gs: Array = EnemyProfiles.DATA["Gristlehop"].string_time
			c = [["bite", [[0.0, "gh_coil", 0.35], [0.35, "gh_bite", gs[0]], [0.35 + gs[0], "gh_bite2", gs[1]],
					[0.35 + gs[0] + gs[1], "gh_hop_back", 0.4]],
					[[0.35 + gs[0] + gs[1], -8.75], [0.75 + gs[0] + gs[1], 0.0]]],
				["pounce", [[0.0, "gh_coil", 0.55], [0.55, "gh_leap", 0.35]], [[0.55, 16.0], [0.9, 0.0]]]]
		&"rustcarapace":
			c = [["jab", [[0.0, "rc_lower", 0.75], [0.75, "rc_jab", 0.4]], []],
				["roll", [[0.0, "rc_curl", 1.0], [1.0, "rc_roll", 0.9], [1.9, "rc_dazed", 1.3]],
					[[1.0, 11.0], [1.9, 0.0]]],
				["stomp", [[0.0, "rc_stomp", 0.7 / EnemyMoves.CONTACT["rc_stomp"]], [0.97, "rc_dazed", 1.3]], []],
				_death_row("Rustcarapace")]
		&"mirebulb":
			c = [["spit", [[0.0, "mb_spit", 0.5]], []], ["puff", [[0.0, "mb_puff", 0.75]], []],
				["plant", [[0.0, "mb_plant", 0.9]], []], ["ring", [[0.0, "mb_root", 1.6]], []],
				["trail", [[0.0, "mb_chase", 3.0]], []], _death_row("Mirebulb")]
		&"stormwing":
			c = [["spit", [[0.0, "sw_spit", 0.5]], []],
				["dive", [[0.0, "sw_rear", 1.0], [1.0, "sw_dive", 0.6]], [[1.0, 18.0], [1.6, 0.0]]],
				["feint", [[0.0, "sw_feint", 1.6], [1.6, "sw_dive", 0.6]], [[1.6, 18.0], [2.2, 0.0]]]]
		&"hexlantern":
			c = [["bolt", [[0.0, "hx_bolt", 0.5]], []], ["ward", [[0.0, "hx_ward", 0.95]], []],
				["tether", [[0.0, "hx_tether", 1.0]], []], ["blink", [[0.0, "hx_blink", 0.6]], []]]
		&"warden":
			c = [["bolt", [[0.0, "wd_bolt", 0.5]], []], ["blink", [[0.0, "hx_blink", 0.6]], []]]
		&"mender":
			c = [["pulse", [[0.0, "mn_pulse", 0.6]], []], ["blink", [[0.0, "hx_blink", 0.6]], []]]
		&"sluiceguard":
			c = [["swing", [[0.0, "sg_swing", 0.667], [0.6, "sg_follow", 0.4]], []],
				["charge", [[0.0, "sg_shield", 1.0], [1.0, "sg_charge", 0.8]], [[1.0, 14.0], [1.8, 0.0]]],
				["jets", [[0.0, "sg_brace", 1.1]], []]]
		&"zenith_sovereign":
			c = [["lance", [[0.0, "zv_raise", 1.0], [1.0, "zv_strike", 0.6], [1.6, "zv_ready", 0.5]], []],
				["borrow", [[0.0, "zv_cast", 1.4], [1.4, "zv_strike", 0.6], [2.0, "zv_lock", 3.0], [5.0, "zv_recover", 0.5]], []],
				["topple", [[0.0, "zv_topple", 2.0]], []],
				["roar", [[0.0, "zv_roar", 1.8]], []]]
		&"lode_warden":
			c = [["rush", [[0.0, "lw_scent", 1.1], [1.1, "lw_rush", 0.7], [1.8, "lw_stuck", 4.0], [5.8, "lw_wrench", 0.6]], []],
				["rake", [[0.0, "lw_cock", 0.9], [0.9, "lw_rake", 0.6]], []],
				["slam", [[0.0, "lw_raise", 1.1], [1.1, "lw_slam", 0.2], [1.3, "lw_hands", 1.6]], []],
				["pull", [[0.0, "lw_pull", 4.9], [4.9, "lw_slam", 0.7]], []],
				["throw", [[0.0, "lw_brace", 1.5], [1.5, "lw_throw", 0.4], [1.9, "lw_spent", 3.0]], []],
				["dive", [[0.0, "lw_dive", 0.8], [0.8, "lw_erupt", 0.6], [1.4, "lw_half", 3.2]], []],
				["topple", [[0.0, "lw_topple", 5.0]], []],
				["roar", [[0.0, "lw_roar", 1.8]], []]]
		&"vesper":
			c = [["cut", [[0.0, "vs_spread", 0.95], [0.95, "vs_cut", 0.4], [1.35, "vs_spent", 2.4], [3.75, "vs_up", 0.5]], []],
				["resound", [[0.0, "vs_draw", 1.0], [1.0, "vs_sing", 0.7], [1.7, "vs_sing", 0.6], [2.3, "vs_spent", 2.0]], []],
				["knell", [[0.0, "vs_fold", 1.6], [1.6, "vs_toll", 2.4]], []],
				["dive", [[0.0, "vs_tuck", 1.0], [1.0, "vs_dive", 1.0], [2.0, "vs_fallen", 2.0]], [[1.0, 12.0], [2.0, 0.0]]],
				["drop", [[0.0, "vs_rear", 1.1], [1.1, "vs_drop", 0.4], [1.5, "vs_stuck", 2.0]], []],
				["fly", [[0.0, "vs_ready", 2.0]], [[0.0, 3.4]]],
				["call", [[0.0, "vs_call", 1.2], [1.2, "vs_ready", 1.0]], []],
				["roar", [[0.0, "vs_roar", 1.8]], []]]
		&"klaxon":
			c = [["snap", [[0.0, "kx_open", 0.95], [0.95, "kx_snap", 0.4], [1.35, "kx_jam", 2.6], [3.95, "kx_up", 0.5]], []],
				["hammer", [[0.0, "kx_raise", 1.15], [1.15, "kx_fall", 0.35], [1.5, "kx_raise", 1.0], [2.5, "kx_fall", 0.3], [2.8, "kx_stuck", 2.4]], []],
				["dash", [[0.0, "kx_open", 1.0], [1.0, "kx_dash", 1.0], [2.0, "kx_jam", 2.0]], [[1.0, 12.0], [2.0, 0.0]]],
				["knell", [[0.0, "kx_wind", 1.6], [1.6, "kx_toll", 2.4]], []],
				["ring", [[0.0, "kx_ring", 1.3], [1.3, "kx_crouch", 1.2]], []],
				["topple", [[0.0, "kx_topple", 2.0]], []],
				["roar", [[0.0, "kx_roar", 1.8]], []]]
		&"bellwether":
			c = [["hook", [[0.0, "be_rear", 0.95], [0.95, "be_hook", 0.4], [1.35, "be_stuck", 2.6], [3.95, "be_up", 0.5]], []],
				["drive", [[0.0, "be_paw", 1.0], [1.0, "be_charge", 1.0], [2.0, "be_wall", 2.0]], [[1.0, 12.0], [2.0, 0.0]]],
				["knell", [[0.0, "be_bow", 1.6], [1.6, "be_toll", 2.4]], []],
				["call", [[0.0, "be_call", 1.2], [1.2, "be_ready", 1.0]], []],
				["walk", [[0.0, "be_ready", 2.0]], [[0.0, 3.4]]],
				["topple", [[0.0, "be_topple", 2.5], [2.5, "be_up", 0.5]], []],
				["roar", [[0.0, "be_roar", 1.6]], []]]
		&"tolmarrow":
			c = [["slam", [[0.0, "tm_raise", 0.95], [0.95, "tm_slam", 0.4], [1.35, "tm_stuck", 2.6], [3.95, "tm_up", 0.5]], []],
				["roll", [[0.0, "tm_tuck", 1.0], [1.0, "tm_flail", 3.0], [4.0, "tm_up", 0.5]], []],
				["knell", [[0.0, "tm_tuck", 1.6], [1.6, "tm_toll", 2.4]], []],
				["call", [[0.0, "tm_call", 1.2], [1.2, "tm_ready", 1.0]], []],
				["walk", [[0.0, "tm_ready", 2.0]], [[0.0, 3.0]]],
				["roar", [[0.0, "tm_roar", 1.6]], []]]
		&"astrarch":
			c = [["starfall", [[0.0, "as_starfall", 1.2], [1.2, "as_stamp", 0.6], [1.8, "as_kneel", 2.0], [3.8, "as_recover", 0.5]], []],
				["lines", [[0.0, "as_lines", 4.7], [4.7, "as_recover", 0.5]], []],
				["comet", [[0.0, "as_coil", 0.8], [0.8, "as_dash", 0.8], [1.6, "as_pinned", 1.6], [3.2, "as_recover", 0.5]], [[0.8, 28.0], [1.6, 0.0]]],
				["topple", [[0.0, "as_topple", 2.0]], []],
				["roar", [[0.0, "as_roar", 1.6]], []]]
		&"specimen_zero":
			c = [["sweep", [[0.0, "sz_flare", 0.9], [0.9, "sz_sweep", 1.6]], []],
				["vent", [[0.0, "sz_vent", 3.0], [3.0, "sz_recover", 0.5]], []],
				["lunge", [[0.0, "sz_coil", 0.8], [0.8, "sz_lunge", 0.45], [1.25, "sz_slam", 0.6]], [[0.8, 26.0], [1.25, 0.0]]],
				["pinned", [[0.0, "sz_pinned", 1.6], [1.6, "sz_recover", 0.5]], []],
				["topple", [[0.0, "sz_topple", 2.0]], []],
				["roar", [[0.0, "sz_roar", 1.6]], []]]
		&"solarch":
			c = [["beam", [[0.0, "so_flare", 0.9], [0.9, "so_sweep", 2.4], [3.3, "so_pant", 2.5]], []],
				["pounce", [[0.0, "so_crouch", 0.8], [0.8, "so_leap", 0.7], [1.5, "so_land", 0.6]], [[0.8, 10.0], [1.5, 0.0]]],
				["glare", [[0.0, "so_glare", 2.5], [2.5, "so_land", 0.6]], []],
				["topple", [[0.0, "so_topple", 2.0]], []],
				["roar", [[0.0, "so_roar", 1.6]], []]]
		&"patient_nine":
			c = [["swipe", [[0.0, "pn_ready", 0.5], [0.5, "pn_swipe", 0.55]], []],
				["dive", [[0.0, "pn_crouch", 0.45], [0.45, "pn_leap", 0.5]], [[0.45, 9.0], [0.95, 0.0]]],
				["burst", [[0.0, "pn_burst", 0.6], [0.6, "pn_stuck", 1.2]], [[0.0, 10.0], [0.3, 0.0]]],
				["pounce", [[0.0, "pn_crouch", 0.4], [0.4, "pn_leap", 0.6]], [[0.4, 15.0], [1.0, 0.0]]],
				["gulp", [[0.0, "pn_gulp", 1.2]], []],
				["topple", [[0.0, "pn_topple", 1.5]], []]]
		&"thornwarden":
			c = [["smash", [[0.0, "tw_ready", 0.75], [0.75, "tw_smash", 0.6]], []],
				["thorns", [[0.0, "tw_root", 0.8], [0.8, "tw_rip", 0.5]], []],
				["roots", [[0.0, "tw_stamp", 1.1]], []],
				["uproot", [[0.0, "tw_heave", 1.1], [1.1, "tw_charge", 1.2], [2.3, "tw_stuck", 1.0]], [[1.1, 12.0], [2.3, 0.0]]],
				["block", [[0.0, "tw_block", 0.3]], []]]
		&"gloam_matriarch":
			c = [["leap", [[0.0, "gm_swell", 1.2], [1.2, "gm_leap", 0.8], [2.0, "gm_flop", 0.6], [2.6, "gm_sunk", 2.4], [5.0, "gm_rise", 0.8]], []],
				["tongue", [[0.0, "gm_aim", 1.0], [1.0, "gm_lash", 0.9]], []],
				["lodged", [[0.0, "gm_aim", 1.0], [1.0, "gm_lodged", 2.0]], []],
				["rain", [[0.0, "gm_rain", 1.4]], []],
				["bite", [[0.0, "gm_aim", 0.85], [0.85, "gm_bite", 0.6]], []],
				["hunt", [[0.0, "gm_dive", 0.9], [0.9, "gm_erupt", 0.5], [1.4, "gm_flop", 0.6]], []],
				["topple", [[0.0, "gm_topple", 2.5]], []],
				["roar", [[0.0, "gm_roar", 1.6]], []]]
		&"warcaller":
			var st: Array = EnemyProfiles.DATA["Warcaller"].string_time
			c = [["string", [[0.0, "wc_ready", 0.5], [0.5, "wc_sweep", st[0]], [0.5 + st[0], "wc_sweep2", st[1]],
					[0.5 + st[0] + st[1], "wc_thrust", st[2]]], []],
				["order", [[0.0, "wc_order", 1.0]], []], ["throw", [[0.0, "wc_throw", 0.6]], []],
				["horn", [[0.0, "wc_horn", 1.45]], []]]
		&"siltmaw":
			var ss: Array = EnemyProfiles.DATA["Siltmaw"].string_time
			c = [["bite", [[0.0, "sm_gape", 0.55], [0.55, "sm_bite", ss[0]], [0.55 + ss[0], "sm_snap", ss[1]]], []],
				["burst", [[0.0, "sm_burst", 0.6]], []], ["sink", [[0.0, "sm_sink", 0.75]], []]]
		&"reedlash":
			c = [["lash", [[0.0, "rl_lash", 0.85 / EnemyMoves.CONTACT["rl_lash"]]], []],
				["thorns", [[0.0, "rl_throw", 0.7]], []], ["sprout", [[0.0, "rl_sprout", 0.55]], []]]
		&"brinecrab_sentinel":
			c = [["snip", [[0.0, "bc_ready", 0.6], [0.6, "bc_snip", 0.4]], []], ["block", [[0.0, "bc_block", 0.3]], []],
				["slam", [[0.0, "bc_slam", 0.95 / EnemyMoves.CONTACT["bc_slam"]]], []], ["stuck", [[0.0, "bc_stuck", 1.5]], []]]
		&"gullrake":
			c = [["rake", [[0.0, "gr_rear", 0.7], [0.7, "gr_rake", 0.6]], [[0.7, 13.0], [1.3, 0.0]]], ["land", [[0.0, "gr_land", 0.8]], []]]
		&"tidepot":
			c = [["unfold", [[0.0, "tp_unfold", 0.7]], []], ["snap", [[0.0, "tp_ready", 0.5], [0.5, "tp_snap", 0.4]], []],
				["jet", [[0.0, "tp_aim", 0.85], [0.85, "tp_jet", 1.0]], []],
				["clam", [[0.0, "tp_clam", 1.3], [1.3, "tp_burst", 0.5]], []]]
		&"sporewing":
			c = [["spit", [[0.0, "sp_spit", 0.5]], []],
				["dive", [[0.0, "sp_rear", 1.05], [1.05, "sp_dive", 0.65]], [[1.05, 17.0], [1.7, 0.0]]],
				["rain", [[0.0, "sp_shake", 1.1]], []]]
		&"bogmarshal":
			var bs: Array = EnemyProfiles.of("Bogmarshal").string_time
			c = [["string", [[0.0, "bm_ready", 0.55], [0.55, "bm_sweep", bs[0]], [0.55 + bs[0], "bm_sweep2", bs[1]],
					[0.55 + bs[0] + bs[1], "bm_thrust", bs[2]]], []],
				["order", [[0.0, "bm_order", 1.0]], []], ["throw", [[0.0, "bm_throw", 0.6]], []],
				["horn", [[0.0, "bm_horn", 1.45]], []],
				["burrow", [[0.0, "bm_burrow", 1.1], [1.1, "bm_slam", 0.6]], []]]
		&"hollowstump":
			c = [["unfold", [[0.0, "hs_unfold", 0.7]], []], ["snap", [[0.0, "hs_ready", 0.5], [0.5, "hs_snap", 0.4]], []],
				["spit", [[0.0, "hs_aim", 0.85], [0.85, "hs_spit", 1.0]], []],
				["roots", [[0.0, "hs_dig", 1.1], [1.1, "hs_pull", 0.8]], []],
				["burst", [[0.0, "hs_root", 1.1], [1.1, "hs_burst", 0.6]], []]]
		&"gloomtoad":
			c = [["swipe", [[0.0, "gt_ready", 0.65], [0.65, "gt_swipe", 0.45]], []],
				["leap", [[0.0, "gt_crouch", 0.6], [0.6, "gt_leap", 0.4], [1.0, "gt_flop", 1.2]], [[0.6, 20.0], [1.0, 0.0]]],
				["tongue", [[0.0, "gt_aim", 0.95], [0.95, "gt_tongue", 0.55], [1.5, "gt_slam", 0.75 / EnemyMoves.CONTACT["gt_slam"]]], []],
				["flop", [[0.0, "gt_flop", 1.3]], []]]
		&"dawn_lion":
			var dp: Dictionary = EnemyProfiles.DATA["Dawn Lion"]
			c = [["swipe", [[0.0, "dl_ready", float(dp.windup)], [float(dp.windup), "dl_swipe", 0.45]], []],
				["pounce", [[0.0, "dl_crouch", 0.65], [0.65, "dl_leap", 0.35], [1.0, "dl_land", float(dp.pounce_recover)]], [[0.65, 22.0], [1.0, 0.0]]]]
		&"tidemoth":
			var tp: Dictionary = EnemyProfiles.DATA["Tidemoth"]
			c = [["spit", [[0.0, "td_spit", 0.8]], []],
				["ring", [[0.0, "td_pulse", float(tp.tell)], [float(tp.tell), "td_pull", float(tp.pull_time)],
					[float(tp.tell) + float(tp.pull_time), "td_rest", float(tp.ring_recover)]], []]]
		&"lunarch":   # step 330 (R4-18): well and ring tells, the strike, then the opening's fold
			c = [["well", [[0.0, "td_pulse", Tuning.RK_WELL_TELL], [Tuning.RK_WELL_TELL, "td_spit", 0.6]], []],
				["ring and fold", [[0.0, "td_pulse", Tuning.RK_TIDE_TELL], [Tuning.RK_TIDE_TELL, "td_spit", 0.5],
					[Tuning.RK_TIDE_TELL + 0.5, "lu_fold", Tuning.RK_TIDE_OPEN]], []]]
		&"starstag":
			var sp2: Dictionary = EnemyProfiles.DATA["Starstag"]
			c = [["swing", [[0.0, "ss_ready", float(sp2.windup)], [float(sp2.windup), "ss_swing", 0.45]], []],
				["bolt", [[0.0, "ss_bolt", 0.8]], []],
				["link", [[0.0, "ss_link", float(sp2.tell)], [float(sp2.tell), "ss_rest", float(sp2.line_recover)]], []]]
		&"overseer":
			var op: Dictionary = EnemyProfiles.DATA["Overseer"]
			c = [["lash", [[0.0, "ov_ready", float(op.windup)], [float(op.windup), "ov_lash", 0.4]], []],
				["order", [[0.0, "ov_order", float(op.order_tell)]], []],
				["lockdown", [[0.0, "ov_cast", float(op.lock_tell)]], []],
				["focus", [[0.0, "ov_cast", float(op.focus_tell)]], []]]
		&"guard_drone":
			c = [["bolt", [[0.0, "gd_bolt", 0.8]], []]]
		&"repair_drone":
			c = [["pulse", [[0.0, "rd_pulse", 0.9]], []]]
		&"sentry":
			var sp: Dictionary = EnemyProfiles.DATA["Sentry"]
			c = [["deploy", [[0.0, "sn_deploy", 0.9]], []],
				["lock", [[0.0, "sn_aim", float(sp.tell)], [float(sp.tell), "sn_lock", float(sp.lock_time) / EnemyMoves.CONTACT["sn_lock"]],
					[float(sp.tell) + float(sp.lock_time) / EnemyMoves.CONTACT["sn_lock"], "sn_recoil", float(sp.lock_recover)]], []]]
		&"custodian":
			c = [["bash", [[0.0, "cu_ready", 0.75], [0.75, "cu_bash", 0.5]], []],
				["plant", [[0.0, "cu_plant", 1.2]], []],
				["vent", [[0.0, "cu_vent", 2.5]], []],
				["topple", [[0.0, "cu_topple", 1.5]], []]]
		&"bulwark":
			var bp: Dictionary = EnemyProfiles.DATA["Bulwark"]
			c = [["bash", [[0.0, "bw_ready", float(bp.windup)], [float(bp.windup), "bw_bash", 0.4]], []],
				["block", [[0.0, "bw_block", 0.4]], []],
				["pound", [[0.0, "bw_pound", float(bp.tell) / EnemyMoves.CONTACT["bw_pound"]], [float(bp.tell) / EnemyMoves.CONTACT["bw_pound"], "bw_pounded", float(bp.pound_open)]], []],
				["charge", [[0.0, "bw_brace", float(bp.charge_tell)], [float(bp.charge_tell), "bw_charge", float(bp.charge_time)],
					[float(bp.charge_tell) + float(bp.charge_time), "bw_stuck", float(bp.stuck_time)]], [[float(bp.charge_tell), 9.0 / float(bp.charge_time)], [float(bp.charge_tell) + float(bp.charge_time), 0.0]]],
				["boot", [[0.0, "bw_boot", 0.9]], []]]
		&"leechling":
			c = [["hop", [[0.0, "lt_coil", 0.3], [0.3, "lt_hop", 0.25]], [[0.3, 20.0], [0.55, 0.0]]],
				["cling", [[0.0, "lt_cling", 0.5], [0.5, "lt_drain", 0.4], [0.9, "lt_jolt", 0.3]], []],
				["fling", [[0.0, "lt_fling", 0.5]], []]]
		&"rootstalker":
			var rt: Array = EnemyProfiles.DATA["Rootstalker"].string_time
			c = [["rake", [[0.0, "rs_ready", 0.6], [0.6, "rs_rake", rt[0]], [0.6 + rt[0], "rs_drag", rt[1]]], []],
				["burst", [[0.0, "rs_burst", 0.8]], []], ["sink", [[0.0, "rs_sink", 0.8]], []]]
		&"voltoad":
			c = [["swipe", [[0.0, "vt_ready", 0.65], [0.65, "vt_swipe", 0.45]], []],
				["leap", [[0.0, "vt_crouch", 0.6], [0.6, "vt_leap", 0.4], [1.0, "vt_flop", 1.2]], [[0.6, 20.0], [1.0, 0.0]]],
				["tongue", [[0.0, "vt_aim", 0.95], [0.95, "vt_tongue", 0.55], [1.5, "vt_slam", 0.75 / EnemyMoves.CONTACT["vt_slam"]]], []],
				["croak", [[0.0, "vt_croak", 1.3], [1.3, "vt_flop", 1.3]], []]]
		&"splicerling":
			c = [["hop", [[0.0, "sl_coil", 0.3], [0.3, "sl_hop", 0.25]], [[0.3, 20.0], [0.55, 0.0]]],
				["cling", [[0.0, "sl_cling", 0.5], [0.5, "sl_drain", 0.4], [0.9, "sl_jolt", 0.3]], []],
				["fling", [[0.0, "sl_fling", 0.5]], []]]
		&"cloudmaw":
			var cs: Array = EnemyProfiles.of("Cloudmaw").string_time
			c = [["bite", [[0.0, "cm_gape", 0.55], [0.55, "cm_bite", cs[0]], [0.55 + cs[0], "cm_snap", cs[1]]], []],
				["breach", [[0.0, "cm_burst", 0.7]], []], ["sink", [[0.0, "cm_sink", 0.75]], []]]
		&"starshell_sentinel":
			c = [["snip", [[0.0, "sh_ready", 0.6], [0.6, "sh_snip", 0.4]], []], ["block", [[0.0, "sh_block", 0.3]], []],
				["slam", [[0.0, "sh_slam", 0.95 / EnemyMoves.CONTACT["sh_slam"]]], []], ["stuck", [[0.0, "sh_stuck", 1.5]], []],
				["torn", [[0.0, "sh_torn", 0.7]], []]]
		&"skyrake":
			c = [["rake", [[0.0, "sk_rear", 0.95], [0.95, "sk_rake", 0.6]], [[0.95, 15.0], [1.55, 0.0]]],
				["land", [[0.0, "sk_land", 0.9]], []]]
		&"aurorawing":
			c = [["spit", [[0.0, "au_spit", 0.5]], []],
				["dive", [[0.0, "au_rear", 1.05], [1.05, "au_dive", 0.65]], [[1.05, 17.5], [1.7, 0.0]]],
				["draw", [[0.0, "au_draw", 1.4]], []]]
		&"zenith_marshal":
			var zs: Array = EnemyProfiles.of("Zenith Marshal").string_time
			c = [["string", [[0.0, "zm_ready", 0.55], [0.55, "zm_sweep", zs[0]], [0.55 + zs[0], "zm_sweep2", zs[1]],
					[0.55 + zs[0] + zs[1], "zm_thrust", zs[2]]], []],
				["banner", [[0.0, "zm_throw", 0.9]], []], ["order", [[0.0, "zm_order", 1.0]], []],
				["slam", [[0.0, "zm_slam", 0.7]], []]]
		&"starmote":
			c = [["hop", [[0.0, "tm_coil", 0.3], [0.3, "tm_hop", 0.25]], [[0.3, 20.0], [0.55, 0.0]]],
				["cling", [[0.0, "tm_cling", 0.5], [0.5, "tm_drain", 0.4], [0.9, "tm_jolt", 0.3]], []],
				["flare", [[0.0, "tm_flare", 0.9]], []], ["fling", [[0.0, "tm_fling", 0.5]], []]]
		&"comet_toad":
			c = [["swipe", [[0.0, "cx_ready", 0.65], [0.65, "cx_swipe", 0.45]], []],
				["leap", [[0.0, "cx_crouch", 0.6], [0.6, "cx_leap", 0.4], [1.0, "cx_flop", 1.2]], [[0.6, 20.0], [1.0, 0.0]]],
				["comet", [[0.0, "cx_crouch", 1.0], [1.0, "cx_flop", 1.6]], []],
				["tongue", [[0.0, "cx_aim", 0.95], [0.95, "cx_tongue", 0.55], [1.5, "cx_slam", 0.75 / EnemyMoves.CONTACT["cx_slam"]]], []]]
		&"voidstalker":
			var vt: Array = EnemyProfiles.of("Voidstalker").string_time
			c = [["rake", [[0.0, "vd_ready", 0.6], [0.6, "vd_rake", vt[0]], [0.6 + vt[0], "vd_drag", vt[1]]], []],
				["burst", [[0.0, "vd_burst", 0.8]], []], ["sink", [[0.0, "vd_sink", 0.8]], []]]
		&"prism_sentry":
			var pp: Dictionary = EnemyProfiles.of("Prism Sentry")
			var pl: float = float(pp.lock_time) / EnemyMoves.CONTACT["pm_lock"]
			c = [["deploy", [[0.0, "pm_deploy", 0.9]], []],
				["beam", [[0.0, "pm_aim", float(pp.tell)], [float(pp.tell), "pm_lock", pl],
					[float(pp.tell) + pl, "pm_recoil", float(pp.lock_recover)]], []]]
		&"cablestalker":
			var ct: Array = EnemyProfiles.DATA["Cablestalker"].get("string_time", EnemyProfiles.DATA["Rootstalker"].string_time)
			c = [["rake", [[0.0, "cs_ready", 0.6], [0.6, "cs_rake", ct[0]], [0.6 + ct[0], "cs_drag", ct[1]]], []],
				["burst", [[0.0, "cs_burst", 0.8]], []], ["sink", [[0.0, "cs_sink", 0.8]], []]]
		&"spire_leviathan":
			# GDD 18: rise, snap, spit, the lunge (held rear → lunge → stranded), topple, roar.
			c = [["rise", [[0.0, "lev_rise", 0.9]], []],
				["snap", [[0.0, "lev_snap", 0.7 / EnemyMoves.CONTACT["lev_snap"]]], []],
				["sweep", [[0.0, "lev_sweep", SpireLeviathan.SWEEP_TELL / EnemyMoves.CONTACT["lev_sweep"]]], []],
				["spit", [[0.0, "lev_spit", 1.1 / EnemyMoves.CONTACT["lev_spit"]]], []],
				["lunge", [[0.0, "lev_rear", 1.3], [1.3, "lev_lunge", 0.35 / EnemyMoves.CONTACT["lev_lunge"]],
					[1.65, "lev_stranded", 3.0]], []],
				["topple", [[0.0, "lev_topple", 5.0]], []],
				["roar", [[0.0, "lev_roar", 1.6]], []]]
	for kind in KindJob.JOBS:   # step 580: what it does while it waits
		if StringName(kind.to_snake_case()) == id and JOB_CLIPS.has(KindJob.JOBS[kind].job):
			c.append(["job", JOB_CLIPS[KindJob.JOBS[kind].job], []])
	var out := []
	for e in c:
		var span := 0.0
		for a in e[1]:
			span = maxf(span, a[0] + a[2])
		out.append({"name": e[0], "speed": 0.0, "warm": 0.3, "span": span + 0.2, "actions": e[1],
			"speeds": e[2]})
	return out


## The two clips of a weapon family's sheet: the combo as a player mashing it plays it (each
## press when the weapon is ready, cutting the last swing's recovery short), and a charge.
static func move_clips(family: String) -> Array:
	var w := SliceContent.weapon(family)
	var s := MoveSets.of(family)
	var acts := []
	var t := 0.0
	var gun: bool = w.ranged and not w.uses_wisdom()   # a wand throws its bolts out of a combo (step 535)
	if gun:
		for i in 3:
			acts.append([t, s.shot, MoveSets.length(s.shot, w.swing_time)])
			t += w.swing_time
		var last: Array = acts[-1]
		t = last[0] + last[2]
	else:
		var n := w.combo.size()
		for i in n:
			var a := MoveSets.combo_action(family, i, n)
			var cd := w.swing_time * (1.6 if i == n - 1 else 1.0)
			acts.append([t, a, MoveSets.length(a, cd)])
			t += cd
		var last: Array = acts[-1]
		t = last[0] + last[2]
	var release: String = s.shot if gun else s.charge
	var rel_len := MoveSets.length(s.shot, w.swing_time * 1.4) if gun else MoveSets.charge_length(release)
	return [
		{"name": "combo", "speed": 0.0, "warm": 0.3, "span": t + 0.1, "actions": acts},
		{"name": "charge", "speed": 0.0, "warm": 0.3, "span": 0.6 + rel_len + 0.1,
			"actions": [[0.0, s.windup, 60.0], [0.6, release, rel_len]]},
	]


static func clips(id: StringName) -> Array:
	var top := 6.0 if id in [&"cindrel", &"pyrefang", &"magmaul", &"flarelock", &"ashveil"] else \
		float(SliceContent.enemy_data(String(id).capitalize()).get("speed", 3.0))
	return [
		{"name": "walk", "speed": 1.2, "warm": 1.0, "step": 0.06},
		{"name": "run", "speed": maxf(top, 2.0), "warm": 1.0, "step": 0.035},
		# W7 strafe: the model keeps facing -Z while it travels left, right and backwards at 0.55 x top.
		{"name": "strafe_left", "speed": 0.0, "vel": Vector3(-0.55 * top, 0, 0), "warm": 1.0, "step": 0.05},
		{"name": "strafe_right", "speed": 0.0, "vel": Vector3(0.55 * top, 0, 0), "warm": 1.0, "step": 0.05},
		{"name": "strafe_back", "speed": 0.0, "vel": Vector3(0, 0, 0.55 * top), "warm": 1.0, "step": 0.05},
		{"name": "combo", "speed": 0.0, "warm": 0.4, "step": 0.08,
			"actions": [[0.0, "attack", 0.3], [0.3, "attack2", 0.3], [0.6, "charge", 0.5]]},
		{"name": "cast", "speed": 0.0, "warm": 0.4, "step": 0.045, "actions": [[0.0, "cast", 0.45]]},
		{"name": "hit_die", "speed": 0.0, "warm": 0.4, "step": 0.09,
			"actions": [[0.0, "hit", 0.32], [0.36, "die", 0.9]]},
	]


## [height, color, element] for a model id (as tools/model_sheet.gd).
static func info(id: StringName) -> Array:
	if id in [&"cindrel", &"pyrefang", &"magmaul", &"flarelock", &"ashveil"]:
		var f := SliceContent.form(id)
		return [f.body_height, f.color, f.element]
	var d: Dictionary = SliceContent.enemy_data(String(id).capitalize())
	return [d.get("height", 1.2 + d.radius) if id != &"spire_leviathan" else 2.9, d.color, d.element]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	for i in range(1, args.size()):
		if args[i] == "reel":
			_reel = true
		elif args[i] == "moves":
			_moves = true
		elif args[i] == "enemies":
			_enemies = true
		elif _moves:
			_families.append(args[i])
		else:
			ids.append(StringName(args[i]))
	if _moves and _families.is_empty():
		_families = MoveSets.FAMILIES.keys()
	if ids.is_empty() and not _enemies:
		ids = [&"cindrel", &"pyrefang", &"magmaul", &"gristlehop", &"rustcarapace", &"stormwing"]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	vp = SubViewport.new()
	vp.size = Vector2i(480, 420) if _reel else PANEL
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	stage = Node3D.new()
	vp.add_child(stage)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = BG
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.environment.ambient_light_energy = 0.55
	stage.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	stage.add_child(sun)
	# A striped floor, so the feet can be seen to stay put as the body passes over them.
	ground = Node3D.new()
	stage.add_child(ground)
	var light := StandardMaterial3D.new()
	light.albedo_color = Color(0.72, 0.74, 0.7)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.6, 0.62, 0.58)
	for i in 200:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(4, 0.02, 0.5)
		m.mesh = b
		m.material_override = light if i % 2 == 0 else dark
		m.position = Vector3(0, -0.01, 10.0 - i * 0.5)
		ground.add_child(m)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	stage.add_child(cam)
	cam.current = true
	if _moves:
		_cols = 16
		for fam in _families:
			var cl := move_clips(fam)
			if _reel:
				var acts: Array = cl[0].actions.duplicate()
				var off: float = cl[0].span + 0.3
				for a in cl[1].actions:
					acts.append([a[0] + off, a[1], a[2]])
				var span: float = off + cl[1].span + 0.3
				_jobs.append([_form, {"name": "reel", "speed": 0.0, "warm": 0.4, "step": 1.0 / 30.0,
					"frames": ceili(span * 30.0), "actions": acts}, fam, 1])
				continue
			for c in cl:
				c["step"] = float(c.span) / float(_cols - 1)
				_jobs.append([_form, c, fam, cl.size()])
		ids = []
	if _enemies:
		_cols = 14
		if ids.is_empty():
			ids = [&"gristlehop", &"rustcarapace", &"mirebulb", &"stormwing", &"hexlantern", &"sluiceguard", &"spire_leviathan", &"warcaller"]
		for id in ids:
			var cl := enemy_clips(id)
			for c in cl:
				c["step"] = float(c.span) / float(_cols - 1)
				_jobs.append([id, c, "", cl.size()])
		ids = []
	for id in ids:
		if _reel:
			_jobs.append([id, {"name": "reel", "speed": 0.0, "warm": 0.5, "step": 1.0 / 30.0, "frames": 150,
				"speeds": [[0.0, 1.4], [1.2, 6.0], [2.6, 0.0]], "jumps": [0.6, 1.9],
				"actions": [[3.0, "attack", 0.3], [3.3, "attack2", 0.3], [3.6, "charge", 0.5],
					[4.3, "hit", 0.4], [4.6, "die", 0.9]]}, "", 1])
			continue
		var cl := clips(id)
		for c in cl:
			_jobs.append([id, c, "", cl.size()])


func _start(id: StringName, clip: Dictionary, family: String, rows: int) -> void:
	if _model:
		_mover.queue_free()
	var sheet_name := String(id) if family == "" else "moves_" + family.to_snake_case().replace("-", "_")
	if _enemies:
		sheet_name = "enemy_" + String(id)
	if sheet_name != _sheet_name:
		_sheet_name = sheet_name
		_cur_id = id
		_family = family
		_rows = rows
		_h = info(id)[0]
		_sheet = Image.create(PANEL.x * _cols, PANEL.y * rows, false, Image.FORMAT_RGB8)
		_sheet.fill(BG)
		_row = 0
		_frame = 0
	_clip = clip
	_mover = CharacterBody3D.new()
	stage.add_child(_mover)
	var inf := info(id)
	_model = ModelLibrary.build(id, inf[1], inf[2])
	_model.mover = _mover
	_mover.add_child(_model)
	_model.set_process(false)   # after add_child: becoming ready turns processing back on
	if family != "":
		var w := SliceContent.weapon(family)
		_model.hold(ModelLibrary.weapon_shape(w))
		_model.hold_off(ModelLibrary.weapon_shape(w) if MoveSets.of(family).get("dual", false) else null)
	elif id in [&"cindrel", &"pyrefang"]:
		_model.hold(ModelLibrary.weapon_shape(SliceContent.weapon("Longblade")))
	elif id == &"flarelock":
		_model.hold(ModelLibrary.weapon_shape(SliceContent.weapon("Launcher")))
	elif id == &"magmaul":
		_model.hold(ModelLibrary.weapon_shape(SliceContent.weapon("Double-Head Axe")))
	if _model.flyer:
		_model.position.y = 0.9
	_mover.velocity = clip.get("vel", Vector3(0, 0, -float(clip.speed)))
	_sim_t = 0.0
	_col = 0
	_advance(float(clip.warm))


func _advance(seconds: float) -> void:
	var n := roundi(seconds / DT)
	for i in n:
		var t0 := _sim_t - float(_clip.warm)
		for sp in _clip.get("speeds", []):
			if t0 < sp[0] and t0 + DT >= sp[0]:
				_mover.velocity = Vector3(0, 0, -float(sp[1]))
		for a in _clip.get("actions", []):
			if t0 < a[0] and t0 + DT >= a[0]:
				_model.trigger(a[1], a[2], _mover.global_position + Vector3(0, 0, -3))
		for jt in _clip.get("jumps", []):
			if t0 < jt and t0 + DT >= jt:
				_mover.velocity.y = 6.0
		if _mover.velocity.y != 0.0 or _mover.position.y > 0.0:
			_mover.velocity.y -= 20.0 * DT
		_mover.position += _mover.velocity * DT
		if _mover.position.y <= 0.0 and _mover.velocity.y < 0.0:
			_mover.position.y = 0.0
			_mover.velocity.y = 0.0
		_model._process(DT)
		_sim_t += DT
	var at := _mover.global_position + Vector3(0, _h * 0.5, 0)
	cam.size = maxf(_h * (1.9 if _family != "" or _enemies else 1.5), 2.0)
	if _family != "" or _enemies:
		at.y += _h * 0.15
	# Long melee weapons (spear, lance) reach out of a normal frame: widen it and lead forward.
	if _family != "":
		var w := SliceContent.weapon(_family)
		if not w.ranged and w.reach > 3.0:
			cam.size *= w.reach / 3.0
			at.z -= 0.4 * (w.reach - 3.0)
	var dir := Vector3(1, 0.35, -0.35).normalized()
	cam.position = at + dir * 20.0
	cam.look_at(at, Vector3.UP)


func _process(_delta: float) -> bool:
	if _wait > 0:
		_wait -= 1
		return false
	if _reel and _model:
		var shot := vp.get_texture().get_image()
		shot.convert(Image.FORMAT_RGB8)
		shot.save_png(out_dir.path_join("%s_%03d.png" % [_sheet_name, _frame]))
		_frame += 1
		if _frame >= int(_clip.frames):
			print(_sheet_name, " reel → ", out_dir)
			if _jobs.is_empty():
				return true
			var job: Array = _jobs.pop_front()
			_start(job[0], job[1], job[2], job[3])
			_wait = 3
			return false
		_advance(float(_clip.step))
		_wait = 1
		return false
	if _model == null or _col >= _cols:
		if _model and _col >= _cols:
			_row += 1
			if _row >= _rows:
				var path := out_dir.path_join(_sheet_name + ".png")
				_sheet.save_png(path)
				print(_sheet_name, " → ", path)
		if _jobs.is_empty():
			return true
		var job: Array = _jobs.pop_front()
		_start(job[0], job[1], job[2], job[3])
		_wait = 3
		return false
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	_sheet.blit_rect(img, Rect2i(Vector2i.ZERO, PANEL), Vector2i(PANEL.x * _col, PANEL.y * _row))
	_col += 1
	_advance(float(_clip.step))
	_wait = 2
	return false
