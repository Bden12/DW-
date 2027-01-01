class_name CompendiumStage
extends Control
## Step 692: the focused creature, large, between the Compendium's list and its page. It turns by itself; selecting the row
## opens the full viewer. The model is built a moment after the cursor stops, so running down the list builds nothing.

const WAIT := 0.15

var kind := ""          ## the kind asked for
var view: BestiaryView  ## the one built
var _left := 0.0


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func want(p_kind: String) -> void:
	if p_kind == kind:
		return
	kind = p_kind
	_left = WAIT
	if view != null:
		view.visible = view.kind == kind


func build() -> void:
	_left = 0.0
	if view != null and view.kind == kind:
		view.show()
		return
	if view != null:
		view.queue_free()
		remove_child(view)
	view = BestiaryView.new(kind, true)
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(view)


func _process(delta: float) -> void:
	if _left > 0.0 and is_visible_in_tree():
		_left -= delta
		if _left <= 0.0:
			build()
