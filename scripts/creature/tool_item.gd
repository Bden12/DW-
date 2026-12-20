class_name ToolItem
extends RefCounted
## A tool on the Tool action (step 299, plan row R4-02; GDD 03 "Tools"). One is selected at a time
## (PlayerProgress.tool_selected); the Tool button uses it, tool_next cycles through the owned ones.
## The Sunlens (R4-03) is the second entry. `id` is what the save keeps.

const STARHOOK := &"starhook"
const SUNLENS := &"sunlens"

var id: StringName
var display_name: String
var blurb: String


static func make(p_id: StringName, p_name: String, p_blurb: String) -> ToolItem:
	var t := ToolItem.new()
	t.id = p_id
	t.display_name = p_name
	t.blurb = p_blurb
	return t


## Every tool in the game, in cycle order.
static func all() -> Array[ToolItem]:
	return [make(STARHOOK, "Starhook", "Zips you to a star anchor ahead of you; hang a moment to chain the next."),
		make(SUNLENS, "Sunlens", "Hold to aim a beam of sunlight: it lights sun-dials, burns thornglass, bounces off mirrors and blinds enemies.")]


static func find(p_id: StringName) -> ToolItem:
	for t in all():
		if t.id == p_id:
			return t
	return null
