class_name WagerRelics
extends RefCounted
## Step 736 (GDD 23 Rewards): the Long Wager's relics in a fight, one of these for each player. The worn relic's rule calls `go`
## (the BuildEvents effect "wager_relic"); what needs more than a rule is here: a staff's charged spell, a boss toppling, the
## counterburst and the hit that knocks the crown off. Their blows set nothing else off. Numbers: Tuning.RELIC_*.

const SHADOW := &"second_shadow"
const STORM := &"bottled_storm"
const CROWN := &"stolen_crown"
const WATCH_EVERY := 0.1

var pc: PlayerController
var crown_t := 0.0
var shadow: SecondShadow
var storms: Array = []
var _shadow_cd := 0.0
var _storm_cd := 0.0
var _crown: StolenCrown
var _watch := 0.0
var _was: StringName = &""
var _toppled := {}   # a boss's instance id -> the topples it had when last seen


func _init(p: PlayerController) -> void:
	pc = p


func worn() -> StringName:
	return pc.relic2.id if pc.relic2 != null else &""


## Called whenever your rules are built again, which every change of stats does: only another relic ends what the last one did.
func relic_changed() -> void:
	if worn() != _was:
		_was = worn()
		reset()


func reset() -> void:
	crown_t = 0.0
	_shadow_cd = 0.0
	_storm_cd = 0.0
	_toppled.clear()
	if is_instance_valid(shadow):
		shadow.queue_free()
	for s in storms:
		if is_instance_valid(s):
			s.queue_free()
	storms.clear()
	_drop_crown()


func tick(delta: float) -> void:
	_shadow_cd = maxf(_shadow_cd - delta, 0.0)
	_storm_cd = maxf(_storm_cd - delta, 0.0)
	if crown_t > 0.0:
		crown_t -= delta
		if crown_t <= 0.0 or worn() != CROWN:
			crown_t = 0.0
			_drop_crown()
	if worn() == CROWN:
		_watch -= delta
		if _watch <= 0.0:
			_watch = WATCH_EVERY
			_watch_bosses()


func go(id: StringName) -> void:
	match id:
		SHADOW: _leave_shadow()
		STORM: _let_storm()
		CROWN: crown()


## A staff lets a spell go instead of a charged blow.
func charged_spell() -> void:
	if worn() in [SHADOW, STORM]:
		go(worn())


## What the HUD says after the relic's name.
func hud_text() -> String:
	match worn():
		CROWN when crown_t > 0.0:
			return "%d s" % ceili(crown_t)
		SHADOW when _shadow_cd > 0.0:
			return "%d s" % ceili(_shadow_cd)
		STORM when live_storms() > 0:
			return "%d of %d" % [live_storms(), Tuning.RELIC_STORM_MAX]
	return ""


# --- Their blows --------------------------------------------------------------------------------

## A blow's worth of damage on `e`, rolled as your own: the weapon in hand, your element, crits and what adds to your hits.
func strike(e: Combatant, mult: float, charged: bool, sound: String = "impact_spirit") -> void:
	if e.is_dead() or pc.weapon == null or pc.weapon_item == null:
		return
	var w := pc.weapon
	var elem: Array = pc.weapon_item.hit_element()
	var eq := pc.progress.equipment
	var ctx := {"enemy": e, "charged": charged}
	mult *= (1.0 + eq.power()) * maxf(0.0, 1.0 + pc.build.mod(BuildEvents.MOD_HIT_DMG, ctx))
	var magic := w.uses_wisdom()
	var expected := DamageCalc.physical(pc.weapon_item.shown_atk(), pc.stats.wisdom if magic else pc.stats.strength,
		pc.progress.tech.get_tech(w.type), mult * w.damage_scale * (1.0 + elem[1]), e.stats.spirit if magic else e.stats.defense,
		e.stats.get_res(elem[0]))
	var r := DamageCalc.roll(pc.rng, expected, false, 0.0, 0.0, w.crit_chance + eq.crit_bonus() + pc.build.mod(BuildEvents.MOD_CRIT_CHANCE, ctx),
		w.crit_mult + PrimeUpgrade.crit_dmg_bonus(pc.weapon_item) + pc.build.mod(BuildEvents.MOD_CRIT_DMG, ctx))
	r["sfx"] = sound
	r["wtype"] = w.type
	r["heavy"] = charged
	e.receive(r, pc)


## Your weapon's plain damage a second, in blows (1.0 = one plain hit of its combo's first swing).
static func blows_a_second(w: WeaponDef) -> float:
	var sum := 0.0
	for m: float in w.combo:
		sum += m
	return sum / maxi(w.combo.size(), 1) * maxi(w.pellets, 1) / maxf(w.swing_time, 0.1)


## The living enemies whose body reaches into `radius` of `at`. Ones underground or out of reach overhead are not hit.
func near(at: Vector3, radius: float) -> Array:
	return pc.get_tree().get_nodes_in_group("enemies").filter(func(n):
		var c := n as Combatant
		if c == null or c.is_dead() or c.hit_radius() < 0.0:
			return false
		var d := c.global_position - at
		return Vector2(d.x, d.z).length() <= radius + c.hit_radius() and absf(d.y) < 3.5)


# --- Second Shadow --------------------------------------------------------------------------------

static func shadow_reach(w: WeaponDef) -> float:
	return Tuning.RELIC_SHADOW_REACH if w == null or w.ranged else maxf(Tuning.RELIC_SHADOW_REACH, w.reach * 1.15)


func _leave_shadow() -> void:
	if _shadow_cd > 0.0 or not pc.is_inside_tree() or pc.get_parent() == null:
		return
	_shadow_cd = Tuning.RELIC_SHADOW_CD
	shadow = SecondShadow.new()
	shadow.relics = self
	shadow.reach = shadow_reach(pc.weapon)
	pc.get_parent().add_child(shadow)


## Its blow, once its time is up.
func shadow_strikes(at: Vector3, reach: float) -> void:
	for e in near(at, reach):
		strike(e, Tuning.CHARGE_MULT * Tuning.RELIC_SHADOW_POWER * maxi(pc.weapon.pellets, 1), true, PlayerController.hit_sound(pc.weapon))


# --- Bottled Storm --------------------------------------------------------------------------------

func live_storms() -> int:
	storms = storms.filter(func(s): return is_instance_valid(s) and not s.gone)
	return storms.size()


func _let_storm() -> void:
	if _storm_cd > 0.0 or not pc.is_inside_tree() or pc.get_parent() == null:
		return
	if live_storms() >= Tuning.RELIC_STORM_MAX:
		return
	_storm_cd = Tuning.RELIC_STORM_CD
	var s := BottledStorm.new()
	s.relics = self
	storms.append(s)
	pc.get_parent().add_child(s)


func storm_tick(at: Vector3, reach: float) -> void:
	for e in near(at, reach):
		strike(e, blows_a_second(pc.weapon) * Tuning.RELIC_STORM_DPS * Tuning.RELIC_STORM_TICK, false)


## Two of them met.
func storms_burst(at: Vector3) -> void:
	for e in near(at, Tuning.RELIC_STORM_BURST_REACH):
		strike(e, blows_a_second(pc.weapon) * Tuning.RELIC_STORM_BURST, false)
	var host := pc.get_parent()
	WaveRing.pulse(host, at, 0.4, Tuning.RELIC_STORM_BURST_REACH, 0.4, UiStyle.AQUA, 0.6)
	ImpactFx.burst(host, at + Vector3(0, 0.8, 0), Vector3.UP, Color(0.7, 0.92, 1.0), 26)
	Sfx.play("finish_cluster", at + Vector3(0, 0.6, 0), -3.0, 0.8, true)


# --- Stolen Crown ---------------------------------------------------------------------------------

func crowned() -> bool:
	return crown_t > 0.0


## What gets through to you while you wear it.
func taken_mult() -> float:
	return 1.0 - Tuning.RELIC_CROWN_CUT if crowned() else 1.0


func crown() -> void:
	if pc.is_dead():
		return
	var fresh := not crowned()
	crown_t = Tuning.RELIC_CROWN_SECS
	if not fresh or not pc.is_inside_tree():
		return
	pc.popup_text("Crowned!", UiStyle.AQUA)
	Sfx.play("buff_on", pc.global_position, 0.0)
	_drop_crown()
	_crown = StolenCrown.new()
	_crown.who = pc
	pc.drawn().add_child(_crown)


## The parry chain's burst. It crowns you, but never renews a crown you wear: three parries every few seconds would keep it for good.
func counterburst() -> void:
	if worn() == CROWN and not crowned():
		crown()


## A blow got past your guard.
func struck() -> void:
	if not crowned():
		return
	crown_t = 0.0
	pc.popup_text("Crown lost", Color(0.85, 0.85, 0.9))
	if is_instance_valid(_crown):
		_crown.knock_off()
		_crown = null


func _drop_crown() -> void:
	if is_instance_valid(_crown):
		_crown.queue_free()
	_crown = null


## Every boss with a break gauge counts its own topples: one more since last look crowns you.
func _watch_bosses() -> void:
	if not pc.is_inside_tree():
		return
	for n in pc.get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e == null or e.boss_rank == "" or not "topples" in e:
			continue
		var id := e.get_instance_id()
		var now := int(e.get("topples"))
		if now > int(_toppled.get(id, now)):
			crown()
		_toppled[id] = now
