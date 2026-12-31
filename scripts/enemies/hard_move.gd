class_name HardMove
extends Node
## Hard's extra boss attack (step 388, owner: "in hard mode the bosses should get another attack ... and this should all scale up"; GDD 18
## "Hard's extra attack"). From Hard up every boss works one more move into its own rotation, a HardStrike: it takes a turn of its
## own (never on top of another move), first after one ordinary move, then after every Tuning.HARD_MOVE_EVERY[mode] of them.
##   The boss:  var t := hard_move_time()   # Enemy: 0 = not now (always on Normal), else it has begun and takes t s
## The node is the move's host: blows go through the boss's own move_deal when it has one. It ticks itself and stops
## the move the moment the boss topples, roars, is stunned or falls. A boss gets one only by asking, so echoes and copies never do.

## Per kind: shape, the word shown, element, colour, clips (tell, strike, ready: "" none), and optionally `reach` (m), `dmg` (x its
## blows, for a boss without move_deal) and `step` (how much one of its moves counts).
const DATA := {
	"Sluiceguard": {"shape": HardStrike.Shape.RINGS, "name": "Undertow!", "element": Enums.Element.WATER, "col": Color(0.4, 0.8, 1.0),
		"clips": ["sg_brace", "", ""]},
	"Spire Leviathan": {"shape": HardStrike.Shape.RINGS, "name": "Riptide!", "element": Enums.Element.WATER, "col": Color(0.4, 0.85, 0.95),
		"clips": ["lev_call", "", ""], "reach": 24.0, "dmg": 1.3},
	"Thornwarden": {"shape": HardStrike.Shape.CHASE, "name": "Grasping roots!", "element": Enums.Element.GROUND, "col": Color(0.75, 0.55, 0.3),
		"clips": ["tw_root", "tw_rip", ""], "dmg": 1.4},
	"Gloam Matriarch": {"shape": HardStrike.Shape.WEDGE, "name": "Rot breath!", "element": Enums.Element.DARK, "col": Color(0.6, 0.85, 0.3),
		"clips": ["gm_swell", "", "gm_ready"], "reach": 16.0, "dmg": 1.3},
	"Patient Nine": {"shape": HardStrike.Shape.LANES, "name": "Live wires!", "element": Enums.Element.THUNDER, "col": Color(0.55, 0.85, 1.0),
		"clips": ["pn_crouch", "", ""], "dmg": 1.3},
	"Custodian": {"shape": HardStrike.Shape.WEDGE, "name": "Purge!", "element": Enums.Element.THUNDER, "col": Color(0.6, 0.85, 1.0),
		"clips": ["cu_plant", "", ""], "reach": 11.0, "dmg": 1.3},
	"Specimen Zero": {"shape": HardStrike.Shape.CHASE, "name": "Core flares!", "element": Enums.Element.FIRE, "col": Color(1.0, 0.55, 0.25),
		"clips": ["sz_flare", "", "sz_ready"], "dmg": 1.2, "mode_dmg": Tuning.SZ_DMG_MULT},
	"Solarch": {"shape": HardStrike.Shape.RINGS, "name": "Sunquake!", "element": Enums.Element.FIRE, "col": Color(1.0, 0.65, 0.25),
		"clips": ["so_crouch", "so_land", "so_ready"], "reach": 18.0},
	"Lunarch": {"shape": HardStrike.Shape.LANES, "name": "Moonbeams!", "element": Enums.Element.WATER, "col": Color(0.7, 0.75, 1.0),
		"clips": ["td_pulse", "td_spit", ""]},
	"Astrarch": {"shape": HardStrike.Shape.WEDGE, "name": "Eclipse!", "element": Enums.Element.THUNDER, "col": Color(0.85, 0.9, 1.0),
		"clips": ["as_lines", "as_stamp", "as_ready"], "reach": 18.0},
	"Tolmarrow": {"shape": HardStrike.Shape.WEDGE, "name": "Undertow!", "element": Enums.Element.WATER, "col": Color(0.4, 0.8, 1.0),
		"clips": ["tm_call", "tm_slam", "tm_ready"], "reach": 18.0},
	"Lode Warden": {"shape": HardStrike.Shape.RINGS, "name": "Aftershock!", "element": Enums.Element.GROUND, "col": Color(1.0, 0.72, 0.36),
		"clips": ["lw_raise", "lw_slam", "lw_ready"], "reach": 18.0},
	"Wickgulper": {"shape": HardStrike.Shape.RINGS, "name": "Backwash!", "element": Enums.Element.DARK, "col": Color(0.66, 0.56, 0.85),
		"clips": ["wg_gape", "wg_snap", "wg_ready"], "reach": 16.0},
	"Bellwether": {"shape": HardStrike.Shape.LANES, "name": "Stampede!", "element": Enums.Element.DARK, "col": Color(0.62, 0.86, 1.0),
		"clips": ["be_rear", "be_hook", "be_ready"]},
	"Klaxon": {"shape": HardStrike.Shape.RINGS, "name": "Alarm!", "element": Enums.Element.NEUTRAL, "col": Color(0.55, 0.85, 1.0),
		"clips": ["kx_ring", "kx_toll", "kx_ready"], "reach": 20.0},
	"Vesper": {"shape": HardStrike.Shape.WEDGE, "name": "Nightfall!", "element": Enums.Element.NEUTRAL, "col": Color(0.72, 0.88, 1.0),
		"clips": ["vs_call", "vs_cut", "vs_ready"], "reach": 18.0},
	"Zenith Sovereign": {"shape": HardStrike.Shape.LANES, "name": "Zenith cross!", "element": Enums.Element.NEUTRAL, "col": Color(1.0, 0.92, 0.6),
		"clips": ["zv_raise", "zv_strike", "zv_ready"], "step": 2},
}

static var tally := {}   # kind -> uses this session (the bots print it)

var boss: Enemy
var data: Dictionary
var move: HardStrike
var uses := 0           # tests and the bots: how often it came
var _count := 0
var _held: Variant      # the boss's own beat when the move began: anything else means it was interrupted


func _init(p_boss: Enemy) -> void:
	boss = p_boss
	data = DATA.get(p_boss.kind, {})
	name = "HardMove"
	_count = every(boss.mode) - int(data.get("step", 1))   # so its second move of the fight is this one


## Ordinary moves between two of it (0 on Normal: never).
static func every(mode: int) -> int:
	return Tuning.HARD_MOVE_EVERY[clampi(mode, 0, Tuning.HARD_MOVE_EVERY.size() - 1)]


static func strikes(mode: int) -> int:
	return Tuning.HARD_MOVE_STRIKES[clampi(mode, 0, Tuning.HARD_MOVE_STRIKES.size() - 1)]


## The boss picks its next move: 0 = one of its own, else this has begun and takes that many seconds.
func pick() -> float:
	if data.is_empty() or strikes(boss.mode) <= 0:
		return 0.0
	if _count < every(boss.mode):
		_count += int(data.get("step", 1))
		return 0.0
	_count = 0
	return begin()


## Whether the next `pick` would begin it (a boss whose moves trail on waits for them first).
func due() -> bool:
	return not data.is_empty() and strikes(boss.mode) > 0 and _count >= every(boss.mode)


func begin() -> float:
	cancel()
	uses += 1
	tally[boss.kind] = int(tally.get(boss.kind, 0)) + 1
	move = HardStrike.new(data.shape, strikes(boss.mode), float(data.get("reach", Tuning.RK_TIDE_REACH)))
	move.element = data.element
	move.col = data.col
	_held = _beat_now()
	if boss.is_inside_tree():
		boss.popup_text(data.name, Color(1.0, 0.55, 0.4))
	move.start(self, boss.target)
	return move.length() + 0.1


func running() -> bool:
	return move != null and move.is_running()


func cancel() -> void:
	if move != null:
		move.cancel()
		move = null


func _physics_process(delta: float) -> void:
	tick(delta)


func tick(delta: float) -> void:
	if not running():
		return
	if boss.is_dead() or boss.is_open() or _beat_now() != _held:
		cancel()
		return
	move.tick(delta)
	if not running():
		move = null
		if data.clips[2] != "":
			boss.animate(data.clips[2], -1.0)


func _exit_tree() -> void:
	cancel()


func _beat_now() -> Variant:
	return boss.get("stage") if "stage" in boss else boss._state


# --- The move's host (BossMove's header) -----------------------------------------------------------------

func move_origin() -> Vector3:
	return boss.global_position


func move_parent() -> Node:
	return boss.get_parent()


func move_players() -> Array:
	return boss._players_where(func(_p): return true) if boss.is_inside_tree() else []


func move_deal(p: Combatant, mult: float, element: Enums.Element, can_block: bool) -> void:
	if boss.has_method("move_deal"):
		boss.call("move_deal", p, mult, element, can_block)
		return
	var share := float(data.get("dmg", 1.0)) * (float(data.mode_dmg[int(boss.mode)]) if data.has("mode_dmg") else 1.0)
	boss._deal(p, DamageCalc.unblockable(boss.stats.strength * boss.dmg_mult * mult * share, p.stats.spirit,
		p.stats.get_res(element)), can_block)


func move_beat(beat: String, seconds: float) -> void:
	var clip: String = data.clips[0 if beat == "tell" else 1]
	if clip != "":
		boss.animate(clip, seconds)


func move_set_pos(_p: Vector3) -> void:
	pass


func move_clamp(p: Vector3) -> Vector3:
	if boss.has_method("move_clamp"):
		return boss.call("move_clamp", p)
	return boss.call("_clamp_in_arena", p, 1.5) if boss.has_method("_clamp_in_arena") else p


func move_shove(_p, _v: Vector3) -> void:
	pass


func move_add_piece(_n: Node) -> void:
	pass
