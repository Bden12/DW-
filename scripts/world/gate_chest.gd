class_name GateChest
extends Chest
## The chest at a region's dungeon gate (step 722, GDD 09 "The gate chest"): what the walk there was worth. Every field event you
## win lights one of its five lamps; at LAMPS_REAL it holds a real prize, at all of them an Epic or better whose kind you pick.
## It opens once a trip, and only once the gate has been won. The lamps live on the field, so a knock-out or going home puts
## them out, and a trip that began at this gate's waystone never lights any.

const LAMPS := 5
const LAMPS_REAL := 3
## Events that ask nothing of you light nothing.
const NO_LAMP: Array[StringName] = [&"trader", &"well"]
const LIT := Color(1.0, 0.78, 0.36)

var field: FieldArea
## Walked past the whole field by waystone: no lamps this trip.
var skipped := false
var _heads: Array[MeshInstance3D] = []
var _lights: Array[OmniLight3D] = []
var _shown := -1


func _ready() -> void:
	loot_table = "gate_3"
	super()
	for i in LAMPS:
		var a := lerpf(-1.15, 1.15, i / float(LAMPS - 1))
		_lamp(Vector3(sin(a) * 2.6, 0, 0.5 - cos(a) * 1.9), 1.25 + 0.55 * cos(a))   # an arc behind it, tallest in the middle
	refresh()


## How many lamps are lit: this trip's won events, five at the most.
func lit() -> int:
	if skipped or field == null:
		return 0
	return mini(LAMPS, field.events.filter(func(ev): return ev.done and not ev.get("failed", false) and not ev.kind in NO_LAMP).size())


## Lamps you would lose by leaving now.
func at_stake() -> int:
	return 0 if opened else lit()


func gate_won() -> bool:
	return field == null or field.siege == null or field.siege.gate_open


static func table_for(n: int) -> String:
	return "gate_5" if n >= LAMPS else ("gate_3" if n >= LAMPS_REAL else "gate_1")


static func worth_text(n: int) -> String:
	if n >= LAMPS:
		return "an Epic or better, and you pick what kind"
	if n >= LAMPS_REAL:
		return "a piece of gear, more often Epic than not"
	return "a piece of gear, Rare or better" if n > 0 else "nothing yet"


## For the HUD panel: short, and true at every stage.
func panel_line() -> String:
	if opened:
		return "gate chest opened"
	return "gate lamps %d of %d" % [lit(), LAMPS]


## Said when an event is won, if it lit one: " Gate lamp 3 of 5: ...". "" if it did not.
func lamp_line(ev: Dictionary) -> String:
	if opened or skipped or ev.get("failed", false) or ev.kind in NO_LAMP:
		return ""
	var n := lit()
	if n in [1, LAMPS_REAL, LAMPS]:
		return " Gate lamp %d of %d: the chest at the gate holds %s." % [n, LAMPS, worth_text(n)]
	return " Gate lamp %d of %d." % [n, LAMPS]


func prompt() -> String:
	if not gate_won():
		return "%d of %d lamps lit. Win the siege to open the gate chest" % [lit(), LAMPS]
	if lit() == 0:
		return "the gate chest (no lamps lit: win events on the way here)"
	return "open the gate chest (%d of %d lamps: %s)" % [lit(), LAMPS, worth_text(lit())]


func needs_button() -> bool:
	return gate_won() and lit() > 0


func interact(p: PlayerController) -> void:
	if opened or not needs_button():
		return
	loot_table = table_for(lit())
	if lit() < LAMPS:
		super(p)
		return
	var fam := String(p.weapon.family) if p != null and p.weapon != null else ""
	var opts: Array = []
	for pick in [["family", "A %s" % fam, "The kind you are holding"], ["weapon", "A weapon", "Any family"], ["armor", "Armor", "Any kind you have found your way to"]]:
		if pick[0] == "family" and fam == "":
			continue
		opts.append({"text": pick[1], "desc": pick[2] + ". Epic or better", "action": _open_as.bind(pick[0], p)})
	field.choice_requested.emit("All five lamps are lit", "The gate chest waits on your word. What should be in it?", opts)


## What the five-lamp pick asked the loot for: "" (either), "weapon", "armor" or "family".
var pick := ""
var pick_family := ""


func _open_as(kind: String, p: PlayerController) -> void:
	if opened:
		return
	pick = kind
	pick_family = String(p.weapon.family) if p != null and p.weapon != null else ""
	super.interact(p)


## The lamps follow the events; a newly lit one flares.
func refresh() -> void:
	var n := 0 if opened else lit()
	if n == _shown:
		return
	for i in LAMPS:
		var on := i < n
		_heads[i].material_override = EnvMaterials.flat(LIT, LIT, 1.1, 0.3) if on else EnvMaterials.flat(Color(0.2, 0.22, 0.27), Color.BLACK, 0.0, 0.35, 0.2)
		_lights[i].visible = on
		if on and i >= _shown and _shown >= 0 and is_inside_tree():
			_heads[i].create_tween().tween_property(_heads[i], "scale", Vector3.ONE, 0.5).from(Vector3.ONE * 2.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_shown = n


## The lamps say how good it is: no crown over this one.
func _crown(_rank: int) -> void:
	pass


func _lamp(at: Vector3, tall: float) -> void:
	var post := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.07
	c.bottom_radius = 0.13
	c.height = tall
	c.radial_segments = 8
	post.mesh = c
	post.material_override = EnvMaterials.flat(Color(0.3, 0.3, 0.33), Color.BLACK, 0.0, 0.7, 0.35)
	post.position = at + Vector3(0, tall * 0.5, 0)
	add_child(post)
	var head := MeshInstance3D.new()
	head.mesh = Pickup._crystal(0.19, 0.34)
	head.position = at + Vector3(0, tall + 0.27, 0)
	head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(head)
	_heads.append(head)
	var l := OmniLight3D.new()
	l.light_color = LIT
	l.light_energy = 0.7
	l.omni_range = 3.0
	l.shadow_enabled = false
	l.position = head.position
	l.visible = false
	add_child(l)
	_lights.append(l)
