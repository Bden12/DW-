extends SceneTree
## Renders step-6 views and saves PNGs:
##   camp — the Frontier Camp with its stalls and the talk prompt
##   menu — the Chip socketing page of the bag menu
##   shop — the Armory buy list
##   loot — rarity-colored item drops, shards and gold on the camp floor
##   xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/screenshot_camp.gd -- <view> out.png

var arena: Node
var frames := 0
var view := "camp"
var out_path := "user://camp.png"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		view = args[0]
	if args.size() > 1:
		out_path = args[1]
	arena = load("res://scenes/test_arena.tscn").instantiate()
	root.add_child(arena)


func _process(_delta: float) -> bool:
	frames += 1
	var player: PlayerController = arena.player
	var p := player.progress
	if frames == 3:
		match view:
			"camp":
				player.global_position = Vector3(-6.4, 0.1, 18.6)
				player.rotation.y = PI / 2
			"menu":
				var inv := p.inventory
				inv.add_chip(ChipDef.make(ChipDef.Family.POWER), 2)
				inv.add_chip(ChipDef.make(ChipDef.Family.KEEN))
				inv.add_chip(ChipDef.make(ChipDef.Family.ELEMENT, 1, Enums.Element.THUNDER))
				inv.add_chip(ChipDef.make(ChipDef.Family.RESIST, 0, Enums.Element.WATER), 3)
				var w := GearItem.of_weapon(SliceContent.weapon("Longblade"), Enums.Rarity.EPIC, 3, 1.06)
				w.affixes.append({"kind": "stat", "key": Enums.Stat.STR, "value": 6.0})
				w.affixes.append({"kind": "res", "key": Enums.Element.DARK, "value": 27.0})
				w.socket(ChipDef.make(ChipDef.Family.POWER), 0)
				inv.add_gear(w)
				player.equip_weapon(w)
				var m: MenuScreen = arena.menu
				GameMenus.open_bag(m, player)
				m.push(w.full_name(), func(): return GameMenus._chip_slot_page(m, player, w))
				m.push("Slot 2 of %s" % w.display_name(), func(): return GameMenus._chip_pick_page(m, player, w, 1))
			"shop":
				var m: MenuScreen = arena.menu
				GameMenus.open_shop(m, player, arena.shops[&"armory"])
				m.push("Armory: buy", func(): return GameMenus._buy_page(m, player, arena.shops[&"armory"]),
					arena.shops[&"armory"].greeting)
			"loot":
				player.global_position = Vector3(1.5, 0.1, 23.0)
				player.rotation.y = 0.0
				var r := RandomNumberGenerator.new()
				r.seed = 11
				var spots := [Vector3(-4, 0, 21), Vector3(-0.5, 0, 19.5), Vector3(3.5, 0, 21), Vector3(-2.5, 0, 17), Vector3(2.5, 0, 16.5)]
				var rar := [Enums.Rarity.COMMON, Enums.Rarity.RARE, Enums.Rarity.EPIC, Enums.Rarity.LEGENDARY, Enums.Rarity.RARE]
				for i in spots.size():
					var d := {"rarity": rar[i], "grade": Enums.Grade.ALPHA, "prime": i == 3, "chip_slots": 2,
						"stat_roll": 1.0, "affixes": Tuning.AFFIX_COUNT[rar[i]]}
					var item := LootFactory._gear(r, GearItem.of_weapon(SliceContent.weapon(SliceContent.FAMILIES[i * 2])), d)
					arena.drop_item(spots[i], item)
				arena._drop_currency(Vector3(5, 0, 24), 40, 30)
	if frames == 60:
		var img := root.get_viewport().get_texture().get_image()
		img.save_png(out_path)
		print("saved ", out_path)
		return true
	return false
