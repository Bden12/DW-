extends "res://tools/trailer.gd"
## Step 594: the fights of the COMBAT trailer (tools/combat_cut.py), staged like the play shots of tools/trailer.gd but fought by a
## pilot that moves as a player does (`_fence`). It never stands and swings: it circles what it fights, faces it while its legs go
## the other way, steps out of red warnings a beat after they show, parries blows as they land, hits two to four times and slips
## to a flank, and keeps a gun's distance. Only the player's own moves are used (stick, block, swing, shoot, charge, cast).
##   tools/sh/trailer_combat.sh [name[:seconds] ...]      SEED=n: another take (the pilot and the enemies roll dice)
## Every take prints what happened ("EV seconds what"), so the good stretch of a take can be found without watching it all:
##   hit, crit, kill, hurt (a blow got through), parry, evade (left a warning before it landed), react <name>, swing, cast.
## A shot: region, at, form, weapon, grade, run, foes [kind, metres ahead, aside, blows it takes]; hits [least, most] blows before it slips away; parry 0-1 how
## often it answers a blow with the shield rather than its feet; range (m, guns); pace: the foes' speed; cam start and end; calm: the foes keep to small blows; wild: statuses
## are let be (elsewhere they are wiped, or a stray reaction covers the weapon being shown);
## cues [[seconds, what]]: "charge", "cast:<spell>", "special:<foe>" (it uses its big move now), "mark:<STATUS>" (the next blow
## leaves it), "grade:<n>" (the same weapon, that grade), "hold:<s>" (the attack button held that long: a charged blow),
##   "burst>fight" (fight once the parry chain has burst), "wait" / "fight" (circle without hitting / fight again).

const FIGHTS := {
	# How it works: read the warning, step out, hit back; parry; hold for a charged blow
	"c_read": {"region": "skyreach", "at": 0, "form": "cindrel", "weapon": "Longblade", "grade": 2, "run": 4.0, "hits": [3, 4], "parry": 0.0,
		"foes": [["Comet Toad", 1.0, 0.0, 9]], "cues": [[-1.0, "wait"], [1.6, "special:0"], [4.2, "fight"]],
		"cam": [[-34, 22, 7.6, 40], [8, 25, 6.4, 38]]},
	"c_parry": {"region": "saltmere", "at": [25, 21], "form": "pyrefang", "weapon": "Longblade", "grade": 3, "run": 0.6, "hits": [3, 4], "parry": 1.0, "calm": true,
		"foes": [["Gristlehop", 2.0, 0.0, 9], ["Gristlehop", 1.0, 2.2, 9], ["Gristlehop", 1.0, -2.2, 9]],
		"cues": [], "cam": [[-26, 25, 6.0, 40], [16, 25, 5.4, 38]]},
	"c_charge": {"region": "saltmere", "at": [20, 22], "form": "cindrel", "weapon": "Greatblade", "grade": 4, "run": 3.6, "hits": [2, 3], "parry": 0.2,
		"foes": [["Rustcarapace", 0.6, 0.0, 6], ["Gristlehop", 1.6, 1.8, 2], ["Gristlehop", 2.0, -1.6, 2]],
		"cues": [[1.0, "hold:1.0"], [4.5, "hold:1.0"]], "lean": 0.25, "cam": [[-36, 27, 7.4, 40], [-4, 26, 6.6, 38]]},
	# Eight kinds of weapon
	"c_twin": {"region": "gloamfen", "at": 0, "form": "pyrefang", "weapon": "Twinblades", "grade": 3, "run": 4.0, "hits": [4, 6], "parry": 0.4,
		"foes": [["Brinecrab Sentinel", 0.8, 0.0, 10], ["Gristlehop", 3.0, -1.8, 5], ["Gristlehop", 3.0, 1.8, 5]],
		"cues": [], "cam": [[-32, 27, 6.6, 40], [2, 26, 5.8, 38]]},
	"c_spear": {"region": "saltmere", "at": [20, 22], "form": "cindrel", "weapon": "Spear", "grade": 4, "run": 4.0, "hits": [3, 4], "parry": 0.2,
		"foes": [["Gristlehop", 0.6, 0.0, 4], ["Gristlehop", 2.0, 0.3, 4], ["Rustcarapace", 3.4, 0.0, 6], ["Gristlehop", 2.6, 2.0, 4]],
		"cues": [], "cam": [[-34, 26, 6.0, 40], [2, 25, 5.2, 38]]},
	"c_axe": {"region": "aetherworks", "at": [25, 42], "form": "magmaul", "weapon": "Double-Head Axe", "grade": 4, "run": 3.2, "hits": [3, 3], "parry": 0.2,
		"foes": [["Voltoad", 0.8, 0.0, 6], ["Splicerling", 0.6, 2.0, 3], ["Splicerling", 0.8, -2.0, 3], ["Voltoad", 3.2, 0.8, 5]],
		"cues": [], "cam": [[-34, 27, 8.0, 40], [0, 26, 7.2, 38]]},
	"c_hammer": {"region": "skyreach", "at": 0, "form": "magmaul", "weapon": "Warhammer", "grade": 5, "run": 3.4, "hits": [2, 3], "parry": 0.2,
		"foes": [["Starshell Sentinel", 0.8, 0.0, 6], ["Comet Toad", 2.6, -2.0, 4], ["Comet Toad", 3.0, 1.8, 4]],
		"cues": [], "cam": [[-32, 26, 8.6, 40], [-2, 25, 7.8, 38]]},
	"c_rifle": {"region": "aetherworks", "at": 1, "form": "flarelock", "weapon": "Rifle", "grade": 3, "run": 4.0, "hits": [2, 3], "parry": 0.0, "range": 5.4,
		"foes": [["Voltoad", 2.6, 0.0, 5], ["Voltoad", 4.0, -2.4, 5], ["Cablestalker", 3.6, 2.0, 4]],
		"cues": [], "cam": [[-40, 31, 7.4, 40], [-14, 28, 6.6, 38]]},
	"c_shot": {"region": "saltmere", "at": [25, 21], "form": "flarelock", "weapon": "Scattergun", "grade": 4, "run": 3.6, "hits": [1, 2], "parry": 0.0, "range": 3.2,
		"foes": [["Gristlehop", 1.4, 0.0, 7], ["Gristlehop", 2.8, 1.6, 7], ["Gristlehop", 3.2, -1.6, 7], ["Rustcarapace", 4.4, 0.2, 26]],
		"cues": [], "cam": [[-92, 24, 6.2, 40], [-58, 23, 5.6, 38]]},
	"c_lob": {"region": "gloamfen", "at": 0, "form": "flarelock", "weapon": "Lobber", "grade": 4, "run": 3.4, "hits": [2, 3], "parry": 0.0, "range": 5.6,
		"foes": [["Gloomtoad", 2.6, 0.0, 4], ["Leechling", 3.4, -1.4, 2], ["Leechling", 3.6, 1.2, 2], ["Leechling", 4.2, 0.0, 2]],
		"cues": [], "cam": [[-46, 32, 7.8, 40], [-22, 29, 7.0, 38]]},
	"c_talons": {"region": "saltmere", "at": [25, 21], "form": "cindrel", "weapon": "Talons", "grade": 4, "run": 3.4, "hits": [5, 7], "parry": 0.4,
		"foes": [["Rustcarapace", 0.6, 0.0, 12], ["Gristlehop", 2.2, -1.8, 6]],
		"cues": [], "cam": [[-24, 25, 6.2, 40], [12, 25, 5.6, 38]]},
	"c_staff": {"region": "skyreach", "at": 1, "form": "ashveil", "weapon": "Staff", "grade": 5, "run": 3.2, "hits": [2, 3], "parry": 0.0,
		"foes": [["Starmote", 1.6, 0.0, 5], ["Starmote", 2.4, -1.6, 5], ["Starmote", 2.6, 1.4, 5], ["Comet Toad", 3.4, 0.0, 9]],
		"cues": [[0.7, "cast:maelstrom"], [2.4, "cast:chain_spark"]], "cam": [[-34, 27, 6.8, 40], [2, 26, 6.0, 38]]},
	# One weapon, seven grades: a grade a bar, foes all the way
	"c_tiers": {"region": "saltmere", "at": [20, 22], "form": "cindrel", "weapon": "Lance", "grade": 0, "run": 4.0, "hits": [9, 9], "parry": 0.0, "slip": 0.3, "calm": true, "pace": 0.45,
		"foes": [["Gristlehop", 0.6, 0.0, 4], ["Gristlehop", 3.4, 0.5, 4], ["Gristlehop", 6.4, -0.4, 4], ["Gristlehop", 9.6, 0.4, 4], ["Gristlehop", 12.6, -0.3, 4], ["Gristlehop", 15.4, 0.4, 5]],
		"room": 20.0, "cues": [[1.02, "grade:1"], [2.04, "grade:2"], [3.06, "grade:3"], [4.09, "grade:4"], [5.11, "grade:5"], [6.13, "grade:6"], [7.0, "hold:0.7"]],
		"cam": [[2, 18, 5.6, 38], [14, 18, 5.0, 38]]},
	# Six pairs of statuses
	"c_shatter": {"wild": true, "calm": true, "region": "saltmere", "at": [20, 22], "form": "cindrel", "weapon": "Longblade", "grade": 4, "run": 1.6, "hits": [2, 3], "parry": 0.0,
		"foes": [["Rustcarapace", 1.8, 0.0, 9], ["Gristlehop", 2.4, 1.5, 6], ["Gristlehop", 2.6, -1.5, 6]],
		"cues": [[-1.0, "wait"], [0.4, "cast:frost_breath"], [1.7, "cast:inferno_pillar"], [3.4, "fight"]], "cam": [[-30, 28, 7.4, 40], [-6, 27, 6.8, 38]]},
	"c_conduct": {"wild": true, "calm": true, "region": "skyreach", "at": 1, "form": "ashveil", "weapon": "Staff", "grade": 4, "run": 1.8, "hits": [2, 3], "parry": 0.0,
		"foes": [["Comet Toad", 1.8, 0.0, 9], ["Starmote", 2.6, 1.6, 6], ["Starmote", 2.8, -1.6, 6]],
		"cues": [[-1.0, "wait"], [0.4, "cast:chain_spark"], [1.7, "cast:frost_breath"], [3.4, "fight"]], "cam": [[-30, 28, 8.2, 40], [-8, 27, 7.6, 38]]},
	"c_blight": {"wild": true, "calm": true, "region": "gloamfen", "at": 0, "form": "flarelock", "weapon": "Burner", "grade": 4, "run": 2.4, "hits": [2, 3], "parry": 0.0, "range": 4.0,
		"foes": [["Gloomtoad", 1.8, 0.0, 14], ["Leechling", 2.6, 1.4, 9], ["Leechling", 2.8, -1.4, 9]],
		"cues": [[-1.0, "wait"], [0.4, "cast:rot_cloud"], [1.7, "mark:BURN"], [1.7, "fight"]], "cam": [[-34, 29, 8.2, 40], [-14, 28, 7.6, 38]]},
	"c_sunder": {"wild": true, "calm": true, "region": "aetherworks", "at": [25, 42], "form": "magmaul", "weapon": "Mace", "grade": 4, "run": 2.6, "hits": [3, 4], "parry": 0.0,
		"foes": [["Bulwark", 0.8, 0.0, 9], ["Voltoad", 2.6, -1.8, 8], ["Voltoad", 2.8, 1.6, 8]],
		"cues": [[-1.0, "wait"], [0.4, "cast:dread_howl"], [1.5, "mark:EXPOSED"], [1.5, "fight"]], "cam": [[-52, 28, 7.6, 40], [-30, 26, 7.0, 38]]},
	"c_arc": {"wild": true, "calm": true, "region": "gloamfen", "at": 0, "form": "pyrefang", "weapon": "Honed Axe", "grade": 4, "run": 2.6, "hits": [3, 3], "parry": 0.0,
		"foes": [["Brinecrab Sentinel", 0.8, 0.0, 9], ["Gristlehop", 2.4, -1.8, 6], ["Gristlehop", 2.4, 1.8, 6]],
		"cues": [[-1.0, "wait"], [0.4, "cast:chain_spark"], [1.5, "mark:BLEED"], [1.5, "fight"]], "cam": [[-30, 28, 8.0, 40], [-8, 27, 7.4, 38]]},
	"c_overload": {"wild": true, "calm": true, "region": "saltmere", "at": [25, 21], "form": "flarelock", "weapon": "Launcher", "grade": 5, "run": 1.8, "hits": [2, 3], "parry": 0.0,
		"foes": [["Rustcarapace", 2.0, 0.0, 9], ["Gristlehop", 2.8, 1.8, 8], ["Gristlehop", 3.0, -1.8, 8]],
		"cues": [[-1.0, "wait"], [0.4, "cast:chain_spark"], [1.7, "cast:inferno_pillar"], [3.4, "fight"]], "cam": [[-32, 28, 6.8, 40], [-8, 27, 6.2, 38]]},
	# All of it at once
	"c_star": {"wild": true, "region": "skyreach", "at": 1, "form": "ashveil", "weapon": "Wand", "grade": 6, "run": 2.6, "hits": [4, 4], "parry": 0.0, "range": 5.0,
		"foes": [["Zenith Marshal", 2.4, 0.0, 9], ["Comet Toad", 3.4, -2.0, 5], ["Comet Toad", 3.6, 1.8, 5], ["Starmote", 1.6, 1.6, 2]],
		"cues": [[0.6, "cast:falling_star"]], "cam": [[-34, 29, 7.6, 40], [0, 27, 6.6, 38]]},
	"c_last": {"wild": true, "region": "aetherworks", "at": [25, 42], "form": "magmaul", "weapon": "Breakers", "grade": 6, "run": 3.4, "hits": [3, 3], "parry": 0.6,
		"foes": [["Custodian", 1.6, 0.0, 14]], "cues": [[2.6, "special:0"], [5.0, "hold:1.0"]], "cam": [[-34, 24, 8.8, 40], [4, 23, 7.8, 38]]},
	"c_mob": {"wild": true, "region": "saltmere", "at": [20, 22], "form": "cindrel", "weapon": "Greatblade", "grade": 6, "run": 4.0, "hits": [3, 3], "parry": 0.4,
		"foes": [["Gristlehop", 0.4, 0.0, 2], ["Gristlehop", 1.4, 1.4, 2], ["Gristlehop", 1.6, -1.6, 2], ["Rustcarapace", 3.0, 0.4, 4], ["Gristlehop", 3.0, 2.4, 2], ["Stormwing", 3.6, -2.0, 2], ["Gristlehop", 4.4, -0.6, 2]],
		"cues": [], "cam": [[-34, 27, 7.6, 40], [4, 25, 6.8, 38]]},
	# The seven grades of one weapon, planted in a row, and somebody walking past them
	"c_row": {"region": "saltmere", "at": [20, 22], "form": "cindrel", "weapon": "Longblade", "grade": 0, "run": 0.0, "hits": [1, 1], "parry": 0.0, "row": "Lance", "foes": [], "cues": [],
		"cam": [[0, 9, 3.0, 36], [0, 9, 3.0, 36]]},
}


class Late extends Node:
	## Runs after the player has moved this tick and before what is drawn is taken down (DrawnFrame, priority 1000).
	var run: Callable

	func _physics_process(delta: float) -> void:
		run.call(delta)


var _late: Late
var _dice := RandomNumberGenerator.new()
var _go := Vector3.ZERO        # where the stick points, eased as a thumb moves
var _yaw := 0.0                # where the body faces
var _mark := -1                # a status the next blow leaves
var _waiting := false
var _phase := "in"             # "in": in reach, hitting. "out": slipping to a flank
var _phase_t := 0.0
var _blows := 0
var _blows_max := 3
var _turn := 1.0               # which way round it circles
var _turn_t := 0.0
var _foe: Enemy
var _block_t := 0.0
var _answers := {}             # an enemy's wind-up: parry it or step away (rolled once each)
var _inside := {}              # warnings the pilot stands in
var _parried := 0
var _reacted := ""
var _toughness := {}           # an enemy: the blows it still takes
var _hold_t := -1.0
var _row: Array[Node3D] = []
var _round := 0.0              # degrees the camera has gone round to see past somebody


func _init() -> void:
	plays = FIGHTS


func _setup_play(player: PlayerController) -> void:
	var p: Dictionary = plays[shot]
	var n := int(OS.get_environment("SEED"))
	_dice.seed = hash("%s%d" % [shot, n])
	seed(_dice.seed)
	player.rng.seed = _dice.seed
	for type in Enums.WeaponType.values():   # any grade may be held
		player.progress.tech.values[type] = 2600.0
	super(player)
	_arm(player, p.get("grade", 2))
	_yaw = player.rotation.y
	_blows_max = _dice.randi_range(p.hits[0], p.hits[1])
	_turn = 1.0 if _dice.randf() < 0.5 else -1.0
	_late = Late.new()
	_late.process_physics_priority = 900
	_late.run = _fence
	arena.add_child(_late)
	player.weapon_hit.connect(_on_hit)
	player.damaged.connect(func(_who, r):
		if r.get("damage", 0) > 0 and not r.get("dot", false):
			_note("hurt" if not r.get("guarded", false) else "guard"))


func _arm(player: PlayerController, grade: int) -> void:
	player.equip_weapon(GearItem.of_weapon(SliceContent.weapon(plays[shot].weapon, grade), Enums.Rarity.RARE, 3))


func _now_tc() -> float:
	return (float(_drawn) / _fine - rec_at) / FPS


func _note(what: String) -> void:
	print("EV %.2f %s" % [_now_tc(), what])


func _on_hit(e: Combatant, r: Dictionary, _gain: float) -> void:
	_note("kill" if e.is_dead() else ("crit" if r.get("crit", false) else "hit"))
	var id := e.get_instance_id()
	_toughness[id] = int(_toughness.get(id, 99)) - 1
	if _toughness[id] <= 1 and not e.is_dead():
		e.hp = 1.0   # the next one ends it, whatever the weapon's numbers are
	if _mark >= 0 and not e.is_dead():
		var said: String = arena.player.inflict(e, _mark, r.get("damage", 0))
		_note("mark %s %s" % [Enums.STATUS_NAMES[_mark], said])
		_mark = -1


func _act_play(player: PlayerController, tc: float, delta: float) -> void:
	var p: Dictionary = plays[shot]
	if rec_at > 0 and frames >= rec_at - 45 and _foes.is_empty():
		for sp in p.foes:
			var e: Enemy = arena.spawn_test_enemy(sp[0], Enums.Variant.NORMAL)
			e.global_position = _anchor + Vector3(sp[1], 0.1, sp[2])
			e.rotation.y = PI / 2
			e.max_hp = 200000.0
			_toughness[e.get_instance_id()] = int(sp[3])
			e.hp = e.max_hp
			e.move_speed *= p.get("pace", 1.0)
			e.rng.seed = _dice.randi()
			e.wake()
			_foes.append(e)
	for e in _foes:
		if is_instance_valid(e) and not e.is_dead():
			_no_bubble(e)
			if p.get("calm", false):   # no big moves: the shot is about something else
				e._special_cd = 9.0
			if not p.get("wild", false):   # ... and no status or reaction of the weapon's own over the thing being shown
				e.statuses.active.clear()
	for n in get_nodes_in_group(StatusFx.PRIMED_GROUP):   # the gem over whoever you could set off: this close it hides the fight
		n.visible = false
	player.caster.mp = player.caster.max_mp
	if p.has("row"):
		_walk_row(player, p, tc)
		return
	var want := player.drawn().global_position
	if _foe and is_instance_valid(_foe) and not _foe.is_dead() and _foe.global_position.distance_to(want) < 9.0:
		want = want.lerp(_foe.drawn().global_position, float(p.get("lean", 0.42)))   # how far the camera looks from the hero toward the foe
	_play_focus = want if _play_focus == Vector3.INF else _play_focus.lerp(want, MoveFeel.smooth(2.6, delta))
	# Whoever is being fought must not stand between the hero and the camera: it goes round, slowly.
	var turn := 0.0
	if _foe and is_instance_valid(_foe):
		var to := (_foe.global_position - player.global_position)
		to.y = 0.0
		var back := Vector3.BACK.rotated(Vector3.UP, arena.rig.rotation.y)
		if to.length() < 5.0 and to.normalized().dot(back) > 0.1:
			turn = 34.0 * (-1.0 if to.dot(back.cross(Vector3.UP)) < 0.0 else 1.0)
	_round = lerpf(_round, clampf(_round + turn, -48.0, 48.0) if turn != 0.0 else _round, MoveFeel.smooth(0.9, delta))
	var up := Vector3(0, 0.8, 0)
	var c0: Array = p.cam[0]
	var c1: Array = p.cam[1]
	_cam(tc, [[0.0, up, c0[0] + _round, c0[1], c0[2], c0[3]], [seconds, up, c1[0] + _round, c1[1], c1[2], c1[3]]], _play_focus)


# --- The pilot ---------------------------------------------------------------------

func _fence(delta: float) -> void:
	var pl: PlayerController = arena.player
	if rec_at < 0 or frames < rec_at - 40 or pl.is_dead():
		return
	var p: Dictionary = plays[shot]
	if p.has("row"):
		return
	var tc := _now_tc()
	var me := pl.global_position
	_foe = _choose(me)
	_cues(pl, p, tc)
	_hold_t -= delta
	if _hold_t > -1.0:
		_press("attack", _hold_t > 0.0)
	if pl.last_reaction != _reacted:
		_reacted = pl.last_reaction
		_note("react " + str(_reacted))
	if pl.parries > _parried:
		_parried = pl.parries
		_note("parry")
		_blows = 0
		_phase = "in"
	if tc > 0.0 and int(tc * 2.0) != int((tc - delta) * 2.0):   # how fast it goes, twice a second: a take that stands about is no use
		_note("pace %.1f" % Vector2(pl.velocity.x, pl.velocity.z).length())
	_phase_t -= delta
	_turn_t -= delta
	_watch(me)
	var gun: bool = pl.weapon.ranged
	var open := _foe != null and _foe._state in [Enemy.State.DAZED, Enemy.State.RECOVER]
	if _phase == "out" and (_phase_t <= 0.0 or (open and _phase_t < 0.35)):
		_phase = "in"
		_blows = 0
		_blows_max = _dice.randi_range(p.hits[0], p.hits[1])
	if _turn_t <= 0.0:
		_turn_t = _dice.randf_range(1.1, 2.0)
		if _dice.randf() < 0.45:
			_turn = -_turn
	# A blow on its way: the shield, or the feet.
	var guard := false
	_block_t -= delta
	var blow := _blow_on(me, 0.55)
	if blow != null and _answers[blow.get_instance_id()] == "parry":
		guard = true
		if blow._timer <= 0.13 and _block_t <= -0.2 and pl._window_age >= Tuning.PARRY_COOLDOWN:
			_block_t = 0.3
			_foe = blow
	_press("block", _block_t > 0.0)
	# The feet: the best of sixteen ways to go.
	var best := -INF
	var go := Vector3.ZERO
	var danger := _covered(me, 0.45)
	for i in 17:
		var d := Vector3.ZERO if i == 16 else Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 16.0)
		var s := _score(pl, me, d, gun, guard)
		if s > best:
			best = s
			go = d
	_go = _go.lerp(go, MoveFeel.smooth(16.0 if danger else 9.0, delta))
	_stick(_go * (0.8 if _waiting and not danger else 1.0))
	# The body: it faces what it fights; far from everything it faces the way it runs.
	var face := _go
	if _foe:
		var to := _foe.global_position - me
		to.y = 0.0
		if gun or _waiting or to.length() < 5.0 or _go.length() < 0.2:
			face = to
	if face.length() > 0.1:
		_yaw = lerp_angle(_yaw, atan2(-face.x, -face.z), MoveFeel.smooth(15.0, delta))
	pl.rotation.y = _yaw
	_hands(pl, me, gun, danger, guard)


## The blow, when there is one to strike.
func _hands(pl: PlayerController, me: Vector3, gun: bool, danger: bool, guard: bool) -> void:
	if _waiting or _foe == null or guard or pl.guarding or pl._swing_cd > 0.0 or pl._cast_lock > 0.0 or pl._jolt_t > 0.0 or _block_t > 0.0 or _hold_t > -0.4:
		return
	if (danger and not gun) or (_phase == "out" and not gun):
		return
	var to := _foe.global_position - me
	to.y = 0.0
	var reach: float = pl.weapon.reach + _foe.hit_radius() - (0.25 if not gun else 1.0)
	if to.length() > reach or rad_to_deg(pl.forward().angle_to(to.normalized())) > (14.0 if gun else 28.0):
		return
	if gun and not pl.weapon.uses_wisdom():
		pl.shoot()
	else:
		pl.swing()
	_blows += 1
	var ended: bool = pl._combo_index == 0 and not gun   # the finisher just went off: now is the time to move
	if (_blows >= _blows_max or ended) and _foe._state != Enemy.State.DAZED:
		_phase = "out"
		_phase_t = pl._swing_cd * 0.8 + _dice.randf_range(0.45, 0.8) * float(plays[shot].get("slip", 1.0))
		if _dice.randf() < 0.5:
			_turn = -_turn


## How good it is to go `d` from here, looked at a third of a second ahead.
func _score(pl: PlayerController, me: Vector3, d: Vector3, gun: bool, guard: bool) -> float:
	var q := me + d * 1.9
	var s := 0.0
	if d == Vector3.ZERO:
		s -= 0.7   # standing still is the last thing to do
	s += 0.45 * d.dot(_go)
	for t in _warnings():
		var left: float = t.duration - t._t
		if t._t < 0.16:   # nobody reads a warning in no time
			continue
		if _in_warning(t, q, 0.7):
			s -= 7.0 if left < 0.7 else 5.0
		elif _in_warning(t, me + d * 0.95, 0.5):
			s -= 1.5
		if _in_warning(t, me, 0.5) and not _in_warning(t, me + d * 3.2, 0.5):
			s += 2.0
	for e in _foes:
		if not is_instance_valid(e) or e.is_dead() or e.hit_radius() < 0.0:
			continue
		var gap := q.distance_to(e.global_position) - e.hit_radius()
		s -= 2.0 * maxf(0.0, 0.75 - gap)
		if e._state == Enemy.State.WINDUP and not guard:
			s -= 2.6 * clampf(e._reach() + 0.9 - gap, 0.0, 1.0)
		elif e != _foe:
			s -= 0.9 * maxf(0.0, 2.4 - gap)
	if _foe:
		var to := _foe.global_position - me
		to.y = 0.0
		var gap := q.distance_to(_foe.global_position)
		var want := pl.weapon.reach * 0.66 + _foe.hit_radius()
		var round := 0.75
		if gun:
			want = float(plays[shot].get("range", 6.0))
			round = 1.5
		elif _waiting:
			want = 3.7
			round = 1.7
		elif _phase == "out":
			want = 3.3
			round = 1.6
		s -= 1.1 * absf(gap - want)
		s += round * d.dot(to.normalized().cross(Vector3.UP)) * _turn * clampf(2.0 - absf(to.length() - want) * 0.5, 0.0, 1.0)
	s -= 0.6 * maxf(0.0, Vector2(q.x - _anchor.x, q.z - _anchor.z).length() - float(plays[shot].get("room", 5.5)))
	return s


func _choose(me: Vector3) -> Enemy:
	var best: Enemy = null
	var low := INF
	for e in _foes:
		if not is_instance_valid(e) or e.is_dead() or e.hit_radius() < 0.0:
			continue
		var c := e.global_position.distance_to(me)
		if e == _foe:
			c -= 1.6   # one at a time
		if e._state == Enemy.State.DAZED:
			c -= 2.0
		if c < low:
			low = c
			best = e
	return best


## The enemy whose blow lands on this spot within `soon` seconds, or null.
func _blow_on(me: Vector3, soon: float) -> Enemy:
	var first: Enemy = null
	for e in _foes:
		if not is_instance_valid(e) or e.is_dead():
			continue
		var id: int = e.get_instance_id()
		if e._state != Enemy.State.WINDUP:
			_answers.erase(id)
			continue
		if not _answers.has(id):
			_answers[id] = "parry" if _dice.randf() < float(plays[shot].parry) else "feet"
		if e._timer > soon or e.global_position.distance_to(me) > e._reach() + 1.1:
			continue
		if first == null or e._timer < first._timer:
			first = e
	return first


func _warnings() -> Array:
	return arena.get_tree().get_nodes_in_group(AttackTelegraph.GROUP).filter(func(t): return t.color.r > t.color.b and t._t < t.duration)


func _in_warning(t: AttackTelegraph, p: Vector3, margin: float) -> bool:
	match t.shape:
		AttackTelegraph.Shape.LINE:
			return AttackTelegraph.point_in_line(p, t.global_position, t.direction, t.length, t.width, margin)
		AttackTelegraph.Shape.CONE:
			return AttackTelegraph.point_in_cone(p, t.global_position, t.direction, t.radius, t.angle_degrees, margin)
	return AttackTelegraph.point_in_circle(p, t.global_position, t.radius, margin)


func _covered(me: Vector3, margin: float) -> bool:
	return _warnings().any(func(t): return t._t >= 0.16 and _in_warning(t, me, margin))


## Notes a warning left in time.
func _watch(me: Vector3) -> void:
	for t in _warnings():
		var id: int = t.get_instance_id()
		if _in_warning(t, me, 0.0):
			_inside[id] = true
		elif _inside.get(id, false):
			_inside[id] = false
			_note("evade %.2f left" % (t.duration - t._t))


func _cues(pl: PlayerController, p: Dictionary, tc: float) -> void:
	for i in p.cues.size():
		if tc < p.cues[i][0] or _did.has("q%d" % i):
			continue
		var what: String = p.cues[i][1]
		var arg := what.get_slice(":", 1)
		var done := true
		match what.get_slice(":", 0):
			"wait":
				_waiting = true
			"burst>fight":
				done = pl.parries >= Tuning.PARRY_CHAIN_BURST
				if done:
					_waiting = false
			"fight":
				_waiting = false
			"special":
				var e: Enemy = _foes[int(arg)]
				if is_instance_valid(e) and not e.is_dead():
					e._special_cd = 0.0
			"mark":
				_mark = Enums.Status[arg]
			"grade":
				done = pl._swing_cd <= 0.05
				if done:
					_arm(pl, int(arg))
			"hold":
				done = pl._swing_cd <= 0.0 and pl._cast_lock <= 0.0
				if done:
					_hold_t = float(arg)
			"charge":
				done = pl._swing_cd <= 0.0 and pl._cast_lock <= 0.0
				if done:
					pl.charge_attack()
			"cast":
				done = pl._swing_cd <= 0.0 and pl.cast(SliceContent.spell(StringName(arg)))
		if done:
			_did["q%d" % i] = true
			_note(what)


## Seven of one weapon stand in the ground, Alpha to Omega; the camera goes along them with somebody walking behind.
func _walk_row(player: PlayerController, p: Dictionary, tc: float) -> void:
	var gap := 1.3
	if _row.is_empty():
		for g in 7:
			var w := ModelLibrary.weapon_shape(SliceContent.weapon(p.row, g))
			arena.add_child(w)
			w.global_position = _anchor + Vector3((g - 3) * gap, 1.25, 0.0)
			w.rotation = Vector3(-PI / 2, 0.0, 0.0)
			w.scale = Vector3.ONE * 1.25
			_row.append(w)
		player.global_position = _anchor + Vector3(-4.6 * gap, 0.1, -1.5)
		player.snap_visual()
	var x := lerpf(-3.6, 3.2, clampf(tc / seconds, 0.0, 1.0)) * gap
	_cam(tc, [[0.0, Vector3(0, 0.85, 0), p.cam[0][0], p.cam[0][1], p.cam[0][2], p.cam[0][3]], [seconds, Vector3(0, 0.85, 0), p.cam[1][0], p.cam[1][1], p.cam[1][2], p.cam[1][3]]], _anchor + Vector3(x, 0, 0))
	_stick(Vector3(clampf((x - player.global_position.x) * 0.8, 0.0, 1.0), 0, 0))


func _press(action: String, on: bool) -> void:
	var a := PlayerInput.action(0, action)
	if on and not Input.is_action_pressed(a):
		Input.action_press(a)
	elif not on and Input.is_action_pressed(a):
		Input.action_release(a)


## The stick, as far over as `world` is long (0-1), in the camera's own directions.
func _stick(world: Vector3) -> void:
	world.y = 0.0
	var v := world.limit_length(1.0).rotated(Vector3.UP, -arena.rig.rotation.y)
	for pair in [["left", -v.x], ["right", v.x], ["up", -v.z], ["down", v.z]]:
		var a := PlayerInput.action(0, pair[0])
		if pair[1] > 0.02:
			Input.action_press(a, pair[1])
		else:
			Input.action_release(a)
