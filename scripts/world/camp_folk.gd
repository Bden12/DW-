class_name CampFolk
extends Npc
## Someone passing through the Frontier Camp (step 309): stands with a companion, the two of them
## chatting in turns, and has a few words for you that follow how far you have come. No floating
## name (the camp has none): the prompt says who it is.

## Lines per stage of the camp (FrontierCamp.stage_of); a stage without its own uses the last before.
var lines_at: Array = []
var partner: CampFolk
## The one that starts the talking; the other answers.
var leads := false
var _chat := 2.0
var _mine := true


func _ready() -> void:
	talk_range = 2.2
	if ModelLibrary.has_recipe(model_id):
		_add_person()
		if person is PersonModel:
			(person as PersonModel).max_turn = 1.1   # looks round at you, stays in the conversation
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.35
	cyl.height = 1.2
	cs.shape = cyl
	body.add_child(cs)
	body.position.y = 0.6
	add_child(body)


func set_stage(stage: int) -> void:
	if lines_at.is_empty():
		return
	lines.assign(lines_at[clampi(stage, 0, lines_at.size() - 1)])
	_next = 0


func _process(delta: float) -> void:
	if not leads or partner == null:
		return
	_chat -= delta
	if _chat > 0.0:
		return
	var who: CampFolk = self if _mine else partner
	var secs := randf_range(1.8, 3.6)
	if who.person:
		who.person.trigger("talk", secs)
	_mine = not _mine
	_chat = secs + randf_range(0.5, 2.5)
