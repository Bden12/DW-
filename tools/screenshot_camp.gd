extends SceneTree
## Renders step-6 views and saves PNGs:
##   camp — the Frontier Camp with its stalls and the talk prompt
##   menu — the Chip socketing page of the bag menu
##   shop — the Armory buy list
##   controls — the HUD's controls list (H); TEXT_SIZE=2 renders any view at Larger (step 387)
##   loot — rarity-colored item drops, shards and gold on the camp floor
##   levelup / chest / evoseq — the reward effects (step 58)
##   spells — step 59: a pack fight: a bolt in flight, a nova bursting, Jolt/Numb/Poison on bodies
##   evolve — the Evolution Shrine page (step 8)
##   evoform / evotree — one branch's page and its read-only tree map (step 350)
##   reroll — the Forge reroll page: old and new perk side by side (step 165)
##   forge  — the Forge upgrade page for a Prime Longblade (step 8)
##   imprint — a Prime Imprint: the weapons it can move to (step 420)
##   aetherforge — the Forge's Mythics: one Aetherforged, one with the Faultglass for it (step 410)
##   forms  — Cindrel, Pyrefang, Flarelock and Magmaul side by side in camp (step 8)
##   modes  — the Mode Stone page after a first clear (step 9)
##   fault  — the Aether Fault gate's page (step 401)
##   talk / quests — the Shardkeeper's first words, and the quest log part-way (step 458)
##   jobs / jobboard — the job board's page, and the board, one job done (step 467)
##   coats — the coats page with most coats earned and Russet worn (step 468)
##   trophy[:<boss>] / trophies / banners — the plinth, its page, the region banners (step 470)
##   records / compare / plaque — the records page, a friend's code beside yours, and the plaque on the wall (step 447)
##   weekly — this week's Fault (step 439)
##   overload — Overload's level page (step 400)
##   portal — the Realm Portal in the middle of the plaza, its region menu open
##   plaza  — where you arrive: the Realm Portal ahead (step 49)
##   hub    — the whole camp from high up, no menu (the look: art README 6, Camp)
##   look:<x>:<z>[:<distance>[:<stage>]] — stand anywhere in camp (metres from its middle), no HUD; stage 1/2
##            shows the camp after the Spire's clear / its Hard clear (step 309)
##   street — the Market street at the game camera's distance, no menu
##   bag    — the bag's first page: the character column, gear with rarity, the Stats card (GDD 16)
##   weapons — choosing a weapon: a Legendary greatblade focused, compared with the equipped one
##   masteries — the same page, the card scrolled to its end (step 368)
##   baglist / bagtype — a full bag, cursor on the last row / sorted by Type under group headers (step 361)
##   bagchips — the chip picker in groups (step 361)
##   chiplevels / chiptry — Delta chips' levels: the list, and one chip's attempts (step 436)
##   chipup — the Shardkeeper's chip upgrades, a Gamma Rend ready for Delta (step 433)
##   lootfilter — the loot filter page: rules, rule sentence and bag preview (steps 372, 588)
##   lootrule / loottypes — one rule's page, and its weapon, core and board list (step 588)
##   lootcolors — the "loot" drops, two of them recoloured by a rule (step 588)
##   tree   — step 255: a passive tree's radial map (some owned, some to buy, some short of shards, some shut)
##   hurt   — the HUD mid-fight: low HP (danger red), the damage chip, a boss bar, messages
##   compendium[:<section>[:<row>[:<scroll>]]] — step 107: the Compendium (root, or a section with a row focused and the card scrolled)
##   status — step 33: the status row under the HP bar, a Chill field and a gold Rallied banner field
##   xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/screenshot_camp.gd -- <view> out.png

var arena: Node
var frames := 0
var view := "camp"
var out_path := "user://camp.png"


func _initialize() -> void:
	GameSettings.ensure_loaded()   # step 387: TEXT_SIZE=0|1|2 renders that Text size (never saved)
	if OS.get_environment("TEXT_SIZE") != "":
		GameSettings.set_value("text_size", int(OS.get_environment("TEXT_SIZE")))
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		view = args[0]
	if args.size() > 1:
		out_path = args[1]
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.use_save = false   # never touch the player's save
	root.add_child(arena)
	root.gui_disable_input = true   # step 575: a pad in use on this PC pressed buttons in the menu being drawn


func _process(_delta: float) -> bool:
	frames += 1
	var player: PlayerController = arena.player
	var p := player.progress
	if frames == 3 and view.begins_with("compendium"):
		var cp := view.split(":")
		p.level = 12
		p.mode = Enums.Mode.HARD
		p.tech.values[Enums.WeaponType.SLASH] = 210.0
		var rel := GearItem.of_weapon(SliceContent.weapon("Longblade", Enums.Grade.BETA), Enums.Rarity.RARE, 2, 1.04)
		rel.socket(ChipDef.make(ChipDef.Family.POWER, 1), 0)
		p.inventory.add_gear(rel)
		player.equip_weapon(rel)
		player.recompute_stats()
		for k in ["Gristlehop", "Rustcarapace", "Mirebulb", "Spire Leviathan"]:
			Records.mark_met(p, k)
		p.add_kill(Goals.kill_key("Gristlehop"), 20)
		if OS.get_environment("BEATEN") != "":
			p.add_kill(Goals.kill_key("Spire Leviathan"), 3)
		Records.mark_hazard(p, int(FloorHazard.Kind.SHOCK))
		Records.mark_hazard(p, int(FloorHazard.Kind.MIRE))
		var m: MenuScreen = arena.menu
		GameMenus.open_bag(m, player, arena)
		Compendium.push(m, p)
		if cp.size() > 1:
			var c := Compendium.context(p)
			c["menu"] = m
			if cp[1] == "search":   # compendium:search:<what is typed>:<scroll>
				CompendiumSearch.open(c)
				c["query"] = cp[2] if cp.size() > 2 else ""
				m.go_to_row(1 if c.query != "" else 0)
			else:
				Compendium.open_section(c, cp[1])
	elif frames == 3 and view.begins_with("look"):
		var a := view.split(":")
		player.global_position = FrontierCamp.ORIGIN + Vector3(float(a[1]), 0.1 + FrontierCamp.floor_y(Vector3(float(a[1]), 0, float(a[2]))), float(a[2]))
		if a.size() > 3:
			arena.rig.distance = float(a[3])
		if a.size() > 4 and int(a[4]) > 0:
			p.record_clear(DrownedSpire.ID, 655.0, Enums.Mode.HARD if int(a[4]) > 1 else Enums.Mode.NORMAL)
			arena.camp.apply_progress(p)
		player.snap_visual()
		arena.rig.global_position = player.global_position
		arena.hud.visible = false
	elif frames == 3:
		if view.begins_with("stall_"):   # a stall's keeper close up (step 301): stall_forge, stall_curio...
			for v in get_nodes_in_group("vendors"):
				if v.vendor_id == StringName(view.trim_prefix("stall_")):
					var k: Vector3 = v.keeper.global_position
					player.global_position = k + v.keeper.global_basis * Vector3(-0.7, 0.1, -2.0)
					arena.rig.distance = 4.6
					arena.rig.pitch_degrees = 32.0
					arena.rig._current_distance = arena.rig.distance
					arena.hud.visible = false
		if view.begins_with("trophy") or view in ["trophies", "banners"]:   # step 470
			for id in Trophies.BOSSES:
				p.add_kill(id)
			for id in [DrownedSpire.ID, BlightrootHollow.ID, AetherworksField.CRUCIBLE_ID, SkyreachField.CITADEL_ID]:
				p.record_clear(id, 800.0, Enums.Mode.NORMAL)
			p.trophy = StringName(view.get_slice(":", 1)) if ":" in view else Trophies.FIRST
			arena.camp.apply_progress(p)
			player.global_position = FrontierCamp.ORIGIN + (Vector3(-4.5, 0.1, -10.2) if view != "banners" else Vector3(0, FrontierCamp.RISE + 0.1, -29.0))
			player.rotation.y = 0.0
			arena.rig.distance = 9.0 if view != "banners" else 26.0
			arena.hud.visible = view == "trophies"
			if view == "trophies":
				GameMenus.open_trophies(arena.menu, player, arena.camp.trophy, func(): pass)
		match view:
			"camp":
				player.global_position = FrontierCamp.ORIGIN + Vector3(-17.0, 0.1, -3.0)
				player.rotation.y = PI / 2
			"hub":
				player.global_position = FrontierCamp.ORIGIN + Vector3(-1.5, 0.1, 3.0)
				player.rotation.y = 0.0
				arena.rig.distance = 62.0
				arena.hud.visible = false
			"plaza":
				# Where you arrive: the Realm Portal ahead, the stalls either side (step 49).
				player.global_position = FrontierCamp.SPAWN
				player.rotation.y = 0.0
			"street":
				player.global_position = FrontierCamp.ORIGIN + Vector3(-18.0, 0.1, 1.0)
				arena.hud.visible = false
			"portal":
				player.global_position = FrontierCamp.SPAWN
				player.rotation.y = 0.0
				GameMenus.open_realm_portal(arena.menu, player, arena)
			"chiplevels", "chiptry":
				p.overload_open = true
				p.chip_attempts = {3: 2, 6: 1, 8: 4}
				var worn := ChipDef.make(ChipDef.Family.POWER, 3)
				worn.level = 3
				var lw := GearItem.of_weapon(SliceContent.weapon("Longblade", Enums.Grade.OMEGA), Enums.Rarity.MYTHIC, 4, 1.1)
				lw.socket(worn, 0)
				p.inventory.add_gear(lw)
				p.equipment.weapon = lw
				var top := ChipDef.make(ChipDef.Family.KEEN, 3)
				top.level = 5
				p.inventory.add_chip(top)
				p.inventory.add_chip(ChipDef.make(ChipDef.Family.TRIGGER, 3, Enums.Element.NEUTRAL, &"rend"), 2)
				GameMenus.open_shardkeeper(arena.menu, player)
				arena.menu.push("Raise Delta chips", func(): return GameMenus._chip_level_page(arena.menu, player, null))
				if view == "chiptry":
					arena.menu.push("Raise a chip", func(): return GameMenus._chip_attempt_page(arena.menu, player, null, {"gear": lw, "slot": 0}))
			"chipup":
				p.overload_open = true
				p.shards_carried = 24000
				p.inventory.add_chip(ChipDef.make(ChipDef.Family.TRIGGER, 2, Enums.Element.NEUTRAL, &"rend"), 3)
				p.inventory.add_chip(ChipDef.make(ChipDef.Family.TRIGGER, 3, Enums.Element.NEUTRAL, &"mark"))
				p.inventory.add_chip(ChipDef.make(ChipDef.Family.KEEN, 1), 2)
				GameMenus.open_shardkeeper(arena.menu, player)
				arena.menu.push("Upgrade chips", func(): return GameMenus._chip_upgrade_page(arena.menu, player))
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
				m.push("Equipment", func(): return GameMenus.equipment_page(m, player), "", false, Callable(), GameMenus.PAPER_LIST)
				m.push(w.full_name(), func(): return GameMenus._chip_slot_page(m, player, w))
				m.push("Slot 2 of %s" % w.display_name(), func(): return GameMenus._chip_pick_page(m, player, w, 1))
			"sockets", "socketpick", "socketcard":   # step 515: a piece with a special socket: its slots, the chips for one, its card in the bag
				var inv := p.inventory
				inv.add_chip(ChipDef.make(ChipDef.Family.POWER, 2), 2)
				inv.add_chip(ChipDef.make(ChipDef.Family.TRIGGER, 2, Enums.Element.NEUTRAL, &"riposte"))
				var w := GearItem.of_weapon(SliceContent.weapon("Longblade", Enums.Grade.OMEGA), Enums.Rarity.LEGENDARY, 4, 1.2)
				w.socket_mods[0] = &"surge"
				if view != "socketpick":
					w.socket(ChipDef.make(ChipDef.Family.POWER, 2), 0)
				w.socket(ChipDef.make(ChipDef.Family.KEEN, 2), 1)
				inv.add_gear(w)
				p.tech.values[Enums.WeaponType.SLASH] = 3000.0
				player.equip_weapon(w)
				var m: MenuScreen = arena.menu
				GameMenus.open_bag(m, player)
				if view == "socketcard":
					m.push("Weapons", func(): return [GameMenus.gear_entry(player, w)])
				else:
					m.push(w.full_name(), func(): return GameMenus._chip_slot_page(m, player, w))
				if view == "socketpick":
					m.push("Slot 1 of %s" % w.display_name(), func(): return GameMenus._chip_pick_page(m, player, w, 0))
			"root", "materials", "bag", "bagcard", "weapons", "masteries", "baglist", "bagtype", "bagchips", "dismantle", "marklist", "lootfilter", "lootrule", "loottypes", "options", "loadouts", "spellpick":   # root: the pause menu's first page (step 354)
				var inv := p.inventory
				p.level = 6
				var w := GearItem.of_weapon(SliceContent.weapon("Longblade", Enums.Grade.BETA), Enums.Rarity.RARE, 2, 1.04)
				w.socket(ChipDef.make(ChipDef.Family.POWER), 0)
				inv.add_gear(w)
				player.equip_weapon(w)
				inv.add_gear(GearItem.of_weapon(SliceContent.weapon("Greatblade", Enums.Grade.BETA), Enums.Rarity.LEGENDARY, 2, 1.1))
				inv.add_gear(GearItem.of_weapon(SliceContent.weapon("Longblade", Enums.Grade.GAMMA), Enums.Rarity.EPIC, 3, 0.98))
				inv.add_gear(GearItem.of_armor(SliceContent.armor("Bark Plate", Enums.Grade.BETA), Enums.Rarity.EPIC, 1))
				if OS.get_environment("CORE") != "":   # CORE="Tide Mail": one worn, at Delta (docs/art/armor.md)
					var core := GearItem.of_armor(SliceContent.armor(OS.get_environment("CORE"), Enums.Grade.DELTA), Enums.Rarity.EPIC, 1)
					inv.add_gear(core)
					p.equipment.equip(core, p)
					if core.armor.slot == ArmorDef.Slot.CORE:
						p.equipment.core = core   # whatever the level gate says, for the picture
					else:
						p.equipment.board = core
				player.recompute_stats()
				var m: MenuScreen = arena.menu
				for g in inv.gear.slice(2):   # step 377: the extra pieces are fresh loot
					g.is_new = view in ["bag", "bagcard", "weapons", "baglist"]
				GameMenus.open_bag(m, player, arena)
				if view == "options":   # step 376: the pause menu's Options
					GameMenus.open_options(m)
					if OS.get_environment("TAB") != "":   # TAB=0..3, ROW=n, BINDS=key|pad
						m._view.strip.pick(int(OS.get_environment("TAB")))
					if OS.get_environment("BINDS") != "":
						var kind := OS.get_environment("BINDS")
						m._view.strip.pick(OptionsView.TAB_CONTROLS)
						m._entries[0 if kind == "key" else 3].action.call()
					if OS.get_environment("ROW") != "":
						m._view.move_to(int(OS.get_environment("ROW")))
				if view != "root" and view != "options":
					m.push("Equipment", func(): return GameMenus.equipment_page(m, player, arena), "", false, Callable(), GameMenus.PAPER_LIST)
				if view == "spellpick":   # step 548: the spell picker, two dungeons cleared
					for id in [&"drowned_spire", &"blightroot_hollow"]:
						p.record_clear(id, 600.0, Enums.Mode.NORMAL)
					m.push("Slot 1 spell", func(): return GameMenus._spell_pick_page(m, player, 0))
				if view in ["weapons", "masteries", "bagcard"] and not (view == "bagcard" and OS.get_environment("CORE") != ""):
					m.push("Choose a weapon", func(): return GameMenus._weapon_page(player, m), "", false, Callable(), GameMenus.PAPER)
				if view == "bagchips":   # step 361: the chip picker in groups
					for f in [ChipDef.Family.WARD, ChipDef.Family.POWER, ChipDef.Family.KEEN]:
						for gr in 3:
							inv.add_chip(ChipDef.make(f, gr))
					GameSettings.set_value("bag_sort", BagSort.Mode.TYPE)
					m.push("Slot 2 of %s" % w.display_name(), func(): return GameMenus._chip_pick_page(m, player, w, 1))
				if view == "bagtype":   # step 361: the bag sorted by Type, under family headers
					GameSettings.set_value("bag_sort", BagSort.Mode.TYPE)   # not saved
				if view == "baglist" or view == "bagtype":   # a full 60 bag: the cursor starts on the last row (scrolling)
					while not inv.is_full():
						inv.add_gear(GearItem.of_weapon(SliceContent.weapon(SliceContent.FAMILIES[inv.gear.size() % 21], inv.gear.size() % 4), inv.gear.size() % 5, 1))
					inv.add_material(Materials.PARTS, 7)
					m.push("Bag", func(): return GameMenus._bag_list(m, player, arena), "", false, Callable(), GameMenus.PAPER)
				if view == "materials":   # step 706: what each material is for, and what you need it for next
					inv.add_material(Materials.PARTS, 38)
					inv.add_material(Tuning.PRIME_MATERIAL, 1)
					inv.add_material(Tuning.LAB_SCRAP, 4)
					Sapstones.add(p, 2)
					p.unlock_mode(Enums.Mode.HARD)
					m.push("Materials", func(): return GameMenus._materials_page(m, player), "", false, Callable(), GameMenus.PAPER)
				if view == "marklist":   # step 194: mark mode with two items marked
					inv.add_gear(GearItem.of_weapon(SliceContent.weapon("Mace", Enums.Grade.ALPHA), Enums.Rarity.COMMON, 1, 1.0))
					inv.add_gear(GearItem.of_weapon(SliceContent.weapon("Spear", Enums.Grade.ALPHA), Enums.Rarity.COMMON, 1, 1.0))
					inv.gear[3].locked = true
					GameMenus._marks.clear()
					GameMenus._marks.mark_rarity(p, inv.gear, Enums.Rarity.COMMON)
					m.push("Mark to sell or dismantle", func(): return GameMenus._mark_page(m, player))
				if view in ["lootfilter", "lootrule", "loottypes"]:   # steps 372, 588: the rules in a sentence and the bag preview
					inv.add_gear(GearItem.of_weapon(SliceContent.weapon("Mace", Enums.Grade.DELTA), Enums.Rarity.COMMON, 1, 1.0))
					GameSettings.set_value("loot_rarity", 2)   # Rare or below, grade Any (not saved)
					GameSettings.set_value("loot_tier", 0)
					_loot_rules()
					LootFilterPage._at = 0
					m.push("Loot filter", func(): return LootFilterPage.root(m, player))
					if view != "lootfilter":
						m.push("Rule 1", func(): return LootFilterPage.rule_page(m, player))
					if view == "loottypes":
						m.push("Weapons and armor", func(): return LootFilterPage.family_page(m))
				if view == "loadouts":   # step 382: one as worn, one with a gone piece and another weapon, one empty
					var bark: GearItem = inv.gear[inv.gear.size() - 1]
					player.toggle_armor(bark)
					var spare := GearItem.of_armor(SliceContent.armor("Scout Board"), Enums.Rarity.RARE, 1)
					inv.add_gear(spare)
					player.toggle_armor(spare)
					player.equip_weapon(inv.gear[2])
					Loadouts.store(player, 1)
					player.toggle_armor(spare)
					inv.remove_gear(spare)
					player.equip_weapon(w)
					Loadouts.store(player, 0)
					m.push("Loadouts", func(): return GameMenus._loadouts_page(m, player))
				if view == "dismantle":
					var dg: GearItem = inv.gear[2]
					inv.add_material(Materials.PARTS, 7)
					m.push("Bag", func(): return GameMenus._bag_list(m, player, arena), "", false, Callable(), GameMenus.PAPER)
					m.push(dg.full_name(), func(): return GameMenus._bag_item_page(m, player, dg, arena))
			"away":   # step 485: the pause when the window or the pad goes away
				for c in arena.get_children():
					if c is AwayPause:
						c.away("pad")
			"hurt":
				player.global_position = Vector3(0, 0.1, 212.0)
				var b: Enemy = arena.spawn_test_enemy("Rustcarapace", Enums.Variant.ELITE)
				b.set_physics_process(false)
				arena.hud.boss = b
				b.hp = b.max_hp * 0.62
				arena.hud.message("The gates slam shut!", 30.0)
				arena.hud.message("Rare Gristlehop dropped Power Chip Beta", 30.0)
				arena.hud.banner("Ambush!")
			"status":   # step 33: the status row and two enemy fields (set up just before the shot)
				pass
			"ascendancy":   # step 170: Pyrefang's ascendancy page with four points earned, two spent
				p.level = 16
				p.form_id = &"pyrefang"
				player.become(SliceContent.pyrefang())
				p.kills[&"spire_leviathan"] = 1
				p.kills[&"crown_broken"] = 1
				p.kills[&"distorted_drowned_spire"] = 1
				p.dungeon_records[Goals.SPIRE] = {"best_time": 700.0, "best_mode": 2}
				Ascendancy.buy(p, &"pyrefang", &"pa1")
				Ascendancy.buy(p, &"pyrefang", &"pa2")
				p.items_held[PassiveTree.RESPEC_ITEM] = 1
				player.recompute_stats()
				var m: MenuScreen = arena.menu
				GameMenus.open_shardkeeper(m, player)
				m.push("Passive trees", func(): return GameMenus._trees_page(m, player))
				AscendancyPage.push_map(m, player, &"pyrefang")
			"minortrait":   # step 170: the Evolution Shrine's minor-trait pick for an evolved Pyrefang
				p.level = 16
				p.form_id = &"pyrefang"
				player.become(SliceContent.pyrefang())
				player.recompute_stats()
				var m: MenuScreen = arena.menu
				GameMenus.open_evolution(m, player, arena.evolutions)
				m.push("Minor trait", func(): return AscendancyPage.pick_page(m, player, &"pyrefang"), "Permanent, like the branch.")
			"tree":
				var tree: PassiveTree = PassiveTrees.for_form(p.form_id)
				p.shards_banked = 100000
				var bought := 0
				for k in 3:   # buy along the cheapest open nodes, a few deep
					for id in tree.nodes:
						if bought < 6 and tree.buy_blocker(p, id) == "" and tree.buy(p, id):
							bought += 1
				p.shards_banked = 1500
				player.recompute_stats()
				var m: MenuScreen = arena.menu
				GameMenus.open_shardkeeper(m, player)
				m.push("Passive trees", func(): return GameMenus._trees_page(m, player))
				GameMenus.push_tree_map(m, player, tree)
			"jobs", "jobboard":   # step 467
				p.record_clear(DrownedSpire.ID, 655.0, Enums.Mode.NORMAL)
				for k in ["Mirebulb", "Gristlehop", "Warcaller"]:
					p.add_kill(Goals.kill_key(k), 5)
				p.add_kill(&"chest", 3)
				p.add_kill(&"spire_leviathan")
				arena.camp.apply_progress(p)
				p.add_kill(Jobs.read(p.jobs[0].id).key, 20)
				arena.camp.apply_progress(p)
				if view == "jobs":
					GameMenus.open_jobs(arena.menu, player, arena.camp.jobs, func(): pass)
				else:
					player.global_position = FrontierCamp.ORIGIN + FrontierCamp.HOOKS["jobs"] + Vector3(-0.8, 0.1, 2.0)
					player.rotation.y = 0.0
					arena.rig.distance = 10.0
			"coats":   # step 468
				for id in Coats.ALL:
					if Coats.ALL[id][2] is StringName and id != &"dusk":
						p.goals_claimed[Coats.ALL[id][2]] = true
				p.kills[Jobs.DONE] = 7
				player.wear_coat(&"russet")
				GameMenus.open_bag(arena.menu, player, arena)
				arena.menu.push("Coats", func(): return GameMenus.coats_page(arena.menu, player, p))
			"talk":   # step 458
				arena._tell("keeper", "Shardkeeper", Vendor.KEEPERS[&"shardkeeper"], func(): pass)
			"talk3":   # step 478: the longest page anyone says
				p.record_clear(QuestLog.CRUCIBLE, 1000.0, Enums.Mode.NORMAL)
				arena._tell("keeper", "Shardkeeper", Vendor.KEEPERS[&"shardkeeper"], func(): pass)
				arena.menu._entries[0].action.call()
			"quests", "quests2":
				p.quests_done[QuestLog.KEEPER] = true
				p.quests_done[QuestLog.GATE] = true
				if view == "quests2":   # step 476: two chapters open
					p.record_clear(Goals.SPIRE, 700.0, Enums.Mode.NORMAL)
					p.quests_done[QuestLog.IDOLS] = true
				GameMenus.open_bag(arena.menu, player, arena)
				arena.menu.push(QuestLog.page_title(p), func(): return GameMenus.quest_page(p), "", false, Callable(), GameMenus.PAPER_QUESTS)
			"controls":   # step 387: the H overlay
				arena.hud.toggle_controls()
			"shop":
				var m: MenuScreen = arena.menu
				GameMenus.open_shop(m, player, arena.shops[&"armory"])
				m.push("Armory: buy", func(): return GameMenus._buy_page(m, player, arena.shops[&"armory"]),
					arena.shops[&"armory"].greeting)
			"gamble", "gamblewin":   # step 731: a shelf row of the Arms Dealer, and a try that paid
				var gm: MenuScreen = arena.menu
				var dealer: Shop = Shop.arms_dealer(true)
				var on_shelf: Dictionary = dealer.entries.filter(func(x): return x.name == "Longblade Gamma")[0]
				p.gold = 24000
				GameMenus.open_shop(gm, player, dealer)
				gm.push("Arms Dealer: " + on_shelf.group, func(): return GameMenus._buy_page(gm, player, dealer, on_shelf.group), dealer.greeting)
				if view == "gamblewin":
					for i in 5000:
						p.gold = 24000
						Shop.buy(p, on_shelf)
						if on_shelf.got.rarity == Enums.Rarity.LEGENDARY:
							break
						p.inventory.remove_gear(on_shelf.got)
					var won := {"g": on_shelf.got}
					gm.push("Bought: " + on_shelf.name, func(): return GameMenus._gamble_page(gm, player, on_shelf, won))
			"loot", "lootcolors":
				if view == "lootcolors":
					_loot_rules()
				player.global_position = FrontierCamp.ORIGIN + Vector3(0, 0, -8) + Vector3(1.5, 0.1, 2)
				player.rotation.y = 0.0
				var r := RandomNumberGenerator.new()
				r.seed = 11
				var spots := [FrontierCamp.ORIGIN + Vector3(0, 0, -8) + Vector3(-4, 0, 0), FrontierCamp.ORIGIN + Vector3(0, 0, -8) + Vector3(-0.5, 0, -1.5), FrontierCamp.ORIGIN + Vector3(0, 0, -8) + Vector3(3.5, 0, 0), FrontierCamp.ORIGIN + Vector3(0, 0, -8) + Vector3(-2.5, 0, -4), FrontierCamp.ORIGIN + Vector3(0, 0, -8) + Vector3(2.5, 0, -4.5)]
				var rar := [Enums.Rarity.COMMON, Enums.Rarity.RARE, Enums.Rarity.EPIC, Enums.Rarity.LEGENDARY, Enums.Rarity.RARE]
				for i in spots.size():
					var d := {"rarity": rar[i], "grade": Enums.Grade.ALPHA, "prime": i == 3, "chip_slots": 2,
						"stat_roll": 1.0, "affixes": Tuning.AFFIX_COUNT[rar[i]]}
					var item := LootFactory._gear(r, GearItem.of_weapon(SliceContent.weapon(SliceContent.FAMILIES[i * 2])), d)
					arena.drop_item(spots[i], item)
				arena._drop_currency(FrontierCamp.ORIGIN + Vector3(0, 0, -8) + Vector3(5, 0, 3), 40, 30)
			"levelup":   # step 58: the level-up column and ring
				player.global_position = FrontierCamp.ORIGIN + Vector3(0, 0.1, -8)
				arena.hud.visible = false
			"chest":   # step 58: chests bursting in common, rare, epic and legendary colours
				player.global_position = FrontierCamp.ORIGIN + Vector3(0, 0.1, -4)
				arena.hud.visible = false
				for i in 4:
					var c := Chest.new()
					arena.add_child(c)
					c.global_position = FrontierCamp.ORIGIN + Vector3(-4.5 + i * 3.0, 0, -6.8)
					c.opened = true
					c._lid.rotation.x = -1.9
			"evoseq":   # step 58: the evolution sequence in the menu
				pass   # started at frame 52 so the shot catches it mid-way
			"evolve":
				p.level = 15
				p.tech.values[Enums.WeaponType.SLASH] = 312.0
				p.tech.values[Enums.WeaponType.BLUNT] = 140.0
				p.tech.values[Enums.WeaponType.SHOT] = 162.0
				p.tech.values[Enums.WeaponType.CAST] = 96.0
				p.record_clear(DrownedSpire.ID, 803.0, Enums.Mode.NORMAL)
				player.recompute_stats(true)
				var m: MenuScreen = arena.menu
				GameMenus.open_evolution(m, player, arena.evolutions)
			"evoform", "evotree", "evogun", "evoguntree", "evocast", "evocasttree":   # step 350: one branch's page (Magmaul, not ready; evogun: Flarelock; evocast: Ashveil), and its read-only tree map
				p.level = 15
				p.tech.values[Enums.WeaponType.BLUNT] = 140.0
				player.recompute_stats(true)
				var m: MenuScreen = arena.menu
				var evo: EvolutionDef = arena.evolutions[2 if view.begins_with("evogun") else (3 if view.begins_with("evocast") else 1)]
				var to := SliceContent.form(evo.to_form)
				GameMenus.open_evolution(m, player, arena.evolutions)
				GameMenus._push_evolution_form(m, player, arena.evolutions, evo, to)
				if view.ends_with("tree"):
					GameMenus.push_tree_preview(m, PassiveTrees.for_form(to.id), to)
			"forge", "forgepiece", "forgeroot", "forgepick":   # step 707: the pick, one piece, its Prime page
				var inv := p.inventory
				var prime := SliceContent.prime_longblade()
				prime.prime_level = 2
				inv.add_material(Materials.PARTS, 38)
				p.gold = 2400
				inv.add_gear(prime)
				inv.add_material(Tuning.PRIME_MATERIAL)
				for fam in ["Greatblade", "Honed Axe", "Rifle", "Twinblades"]:
					inv.add_gear(GearItem.of_weapon(SliceContent.weapon(fam, Enums.Grade.BETA), Enums.Rarity.EPIC))
				var m: MenuScreen = arena.menu
				GameMenus.open_forge(m, player)
				if view == "forgepiece":
					prime.masterwork = 2
					m.push("Prime " + prime.base_name(), func(): return GameMenus._forge_piece(m, player, prime), "", false, Callable(), GameMenus._on_anvil(prime))
				elif view == "forgepick":   # step 730: a tier's two effects
					prime.prime_level = maxi(prime.prime_level, 3)
					prime.prime_choice = [-1, -1, -1]
					GameMenus._push_pick(m, player, prime, 0)
				elif view == "forge":
					m.push("Upgrade %s" % prime.display_name(), func(): return GameMenus._forge_item(m, player, prime), "", false, Callable(),
						{"paper": 2, "slots": false, "hold": prime})
			"imprint":
				var old := SliceContent.prime_longblade()
				old.prime_level = 7
				old.masterwork = 4
				p.inventory.add_gear(old)
				p.inventory.add_material(Tuning.PRIME_MATERIAL)
				for fam in ["Greatblade", "Twinblades"]:
					p.inventory.add_gear(GearItem.of_weapon(SliceContent.weapon(fam, Enums.Grade.OMEGA), Enums.Rarity.MYTHIC))
				var im: MenuScreen = arena.menu
				GameMenus.open_forge(im, player)
				im.push("Imprint: the weapon to lift", func(): return GameMenus._forge_imprint_to(im, player, old))
			"aetherforge":
				p.overload_open = true
				p.inventory.add_material(Aetherforge.GLASS, 2 * Tuning.AETHERFORGE_COST)
				p.items_held[BuildTargets.CACHE_ITEM] = 2
				var cr := RandomNumberGenerator.new()
				cr.seed = 12
				for fam in ["Longblade", "Rifle"]:
					BuildTargets.open_cache(p, BuildTargets.weapon_family_theme(fam), cr)
				Aetherforge.forge(p, p.inventory.gear[-2])
				var fm: MenuScreen = arena.menu
				GameMenus.open_forge(fm, player)
				fm.push("Forge: a Mythic", func(): return GameMenus._forge_piece(fm, player, p.inventory.gear[-1]), "", false, Callable(), GameMenus._on_anvil(p.inventory.gear[-1]))
			"blightwell", "corrupt", "ascend", "ascend_card":   # step 398: the device in camp, and its page; step 406: a seed's odds, an ascended card
				player.global_position = FrontierCamp.ORIGIN + FrontierCamp.HOOKS["blightwell"] + Vector3(-2.6, 0.1, -0.4)
				player.rotation.y = -PI / 2
				if view == "corrupt":
					p.gold = 2400
					Sapstones.add(p, 2)
					for fam in ["Greatblade", "Honed Axe", "Rifle"]:
						p.inventory.add_gear(GearItem.of_weapon(SliceContent.weapon(fam, Enums.Grade.ALPHA), Enums.Rarity.EPIC))
					GameMenus.open_corruption(arena.menu, player)
				elif view != "blightwell":
					var ar := RandomNumberGenerator.new()
					ar.seed = 12
					var blade := LootFactory.finish_gear(ar, GearItem.of_weapon(SliceContent.weapon("Longblade", Enums.Grade.GAMMA)),
						{"rarity": Enums.Rarity.MYTHIC, "grade": Enums.Grade.GAMMA, "prime": true, "chip_slots": 4, "stat_roll": 1.2, "affixes": 3})
					blade.prime_level = 10
					blade.masterwork = 5
					p.inventory.add_gear(blade)
					BlightSeeds.add(p, &"slash", 3)
					GameMenus.open_corruption(arena.menu, player)
					var bm: MenuScreen = arena.menu
					if view == "ascend":
						bm.push("Corrupt %s?" % blade.base_name(), func(): return GameMenus._ascend_confirm(bm, player, blade, null))
					else:
						Ascension.corrupt(ar, p, blade, "ascend")
						bm.push("Bag", func(): return GameMenus._bag_list(bm, player, arena), "", false, Callable(), GameMenus.PAPER)
			"reroll":   # step 165 (B10): the Forge reroll page with a new roll waiting next to the old one
				var r := RandomNumberGenerator.new()
				r.seed = 21
				var piece := LootFactory.finish_gear(r, GearItem.of_weapon(SliceContent.weapon("Longblade", Enums.Grade.ALPHA)),
					{"rarity": Enums.Rarity.EPIC, "grade": Enums.Grade.ALPHA, "prime": false, "chip_slots": 2, "stat_roll": 1.0, "affixes": 3})
				piece.rerolls = 1
				p.inventory.add_gear(piece)
				p.gold = 2400
				Sapstones.add(p, 2)
				var t := {"kind": "perk"}
				var state := {"old": Reroll.current(piece, t), "result": Reroll.roll_new(r, piece, t)}
				var m: MenuScreen = arena.menu
				GameMenus.open_forge(m, player)
				m.push("Reroll", func(): return GameMenus._forge_reroll_pay(m, player, piece, t, state))
			"modes":
				p.record_clear(DrownedSpire.ID, 655.0, Enums.Mode.NORMAL)
				arena.refresh_shops()
				var m: MenuScreen = arena.menu
				GameMenus.open_modes(m, player, arena)
				m._focus_later.call_deferred(m._list.get_child(1))
			"records", "compare", "plaque":
				FaultWeekly.forced_week = 2972
				p.record_clear(DrownedSpire.ID, 512.3, Enums.Mode.HARD)
				p.record_clear(&"crucible", 1100.0, Enums.Mode.NORMAL)
				p.fault_best = 9
				p.fault_time = 601.0
				p.deep_best = 6
				for i in 10:
					p.fault_weeks[2963 + i] = {"rules": 1, "tier": 3 + i % 7, "time": 500.0 + i * 9, "level": 99 if i % 3 else 87, "form": "pyrefang", "family": "Double-Head Axe"}
				arena.camp.apply_progress(p)
				if view == "plaque":
					player.global_position = arena.camp.plaque.global_position + Vector3(0, 0.1, 2.0)
				else:
					GameMenus.open_records(arena.menu, player)
				if view == "compare":
					arena.menu.push("Compare a run", func(): return GameMenus._compare_page(arena.menu, p, FaultCode.read(FaultCode.of(2972, {"tier": 6, "time": 480.0, "level": 99, "form": "magmaul", "family": "Lance"}))))
			"weekly":
				p.overload_open = true
				p.fault_key = 9
				p.fault_weeks = {2972: {"tier": 7, "time": 512.0, "level": 99, "form": "pyrefang", "family": "Longblade"}}
				FaultWeekly.forced_week = 2972
				GameMenus.open_fault(arena.menu, player, arena)
				arena.menu.push("This week's Fault", func(): return GameMenus._weekly_page(arena.menu, player, arena, {"tier": 9}))
			"fault":   # step 401: the Fault gate's page
				p.overload_open = true
				p.fault_key = 9
				p.fault_best = 8
				p.fault_time = 512.0
				GameMenus.open_fault(arena.menu, player, arena)
			"overload":   # step 400: a dungeon picked, its level page
				p.record_clear(DrownedSpire.ID, 655.0, Enums.Mode.NORMAL)
				p.overload_open = true
				OverloadLadder.record_clear(p, DrownedSpire.ID, 7)
				var m: MenuScreen = arena.menu
				GameMenus.open_modes(m, player, arena)
				var st := {"dungeon": DrownedSpire.ID, "name": "Drowned Spire", "level": 8}
				m.push("Overload", func(): return GameMenus._overload_page(m, player, arena, st),
					"Harder at every level, with no end. Each dungeon keeps its own best.")
			"forms":
				player.global_position = FrontierCamp.ORIGIN + Vector3(0, 0, -8) + Vector3(0.0, 0.1, 0)
				player.rotation.y = 0.0
				var i := 1
				for fid in [&"pyrefang", &"magmaul", &"flarelock", &"ashveil"]:
					var pp := PlayerProgress.new()
					pp.player_id = i
					pp.form_id = fid
					SliceContent.starter_kit(pp)
					var other := PlayerController.new()
					other.setup(pp, SliceContent.form(fid))
					arena.add_child(other)
					other.remove_from_group("players")
					other.set_physics_process(false)
					other.set_process(false)
					other.global_position = FrontierCamp.ORIGIN + Vector3(0, 0, -8) + Vector3([-3.2, 3.2, 1.6, -1.6][i - 1], 0.1, 0)
					Interactable.label(other, SliceContent.form(fid).display_name, Color(1, 0.9, 0.6), 2.6)
					i += 1
				Interactable.label(player, "Cindrel", Color(1, 0.9, 0.6), 2.3)
	if frames == 50 and view == "status":
		var foe: Enemy = arena.spawn_test_enemy("Gristlehop", Enums.Variant.NORMAL)
		foe.set_physics_process(false)
		foe.global_position = player.global_position + Vector3(3.0, 0, -3.5)
		player.apply_status(Enums.Status.POISON, 20.0)
		player.apply_status(Enums.Status.POISON, 20.0)
		player.apply_status(Enums.Status.CHILL)
		player.apply_status(Enums.Status.WEAKEN)
		player.statuses.tick(1.5)
		var chill := FieldEffect.place(arena, foe, player.global_position + Vector3(-2.5, 0, -2.0), Enums.Status.CHILL, 2.5)
		if chill:
			chill.advance(1.2)
		FieldEffect.place(arena, foe, foe.global_position, Enums.Status.RALLIED, 2.5)
		# Its buffs in gold over its head (its physics is off, so draw them here).
		foe.apply_status(Enums.Status.RALLIED)
		foe.apply_status(Enums.Status.HASTENED)
		foe._update_buff_look()
	if frames == 52 and view == "evoseq":
		arena.menu.show()
		arena.menu.play_evolution(SliceContent.cindrel(), SliceContent.pyrefang())
		for i in 140:   # step 502: on to the name card (watch the whole film with tools/sh/evolution_film.sh)
			arena.menu._sequence._process(0.1)
	if frames == 40 and view == "spells":
		var o := FrontierCamp.ORIGIN + Vector3(0, 0.1, -8)
		player.global_position = o
		player.rotation.y = 0.0
		arena.hud.visible = false
		var kinds := ["Gristlehop", "Rustcarapace", "Mirebulb", "Stormwing"]
		var sts := [Enums.Status.SHOCK, Enums.Status.NUMB, Enums.Status.POISON, Enums.Status.BURN]
		for i in 4:
			var foe: Enemy = arena.spawn_test_enemy(kinds[i], Enums.Variant.NORMAL)
			foe.set_physics_process(false)
			foe.global_position = o + Vector3(-3.6 + i * 2.4, 0, -4.2 - (i % 2) * 1.6)
			foe.apply_status(sts[i])
	if frames == 57 and view == "spells":
		player._cast_lock = 0.0
		player.caster.mp = player.caster.max_mp
		player.cast(SliceContent.spell(&"flare_burst"))
	if frames == 40 and view == "mend":
		arena.hud.visible = false
		player.hp = int(player.max_hp * 0.5)
	if frames == 58 and view == "mend":   # the release lands a moment later, so the shot catches it
		SpellFx.mend_release(player)
	if frames == 58 and view == "spells":
		player._cast_lock = 0.0
		player.caster._cooldowns.clear()
		player.cast(SliceContent.spell(&"ember_bolt"))
	if frames == 54 and view == "levelup":   # fire late so the shot catches the effect in flight
		RewardFx.level_up(arena, player.global_position)
	if frames == 54 and view == "chest":
		var n := 0
		for c in arena.get_children():
			if c is Chest:
				var r: int = [0, 1, 2, 4][n]
				c.burst(r, LootFactory.RARITY_COLORS[r])
				n += 1
	if frames == 54 and view == "hurt":
		arena.player.hp = int(arena.player.max_hp * 0.2)
	if frames == 40 and view in ["weapons", "masteries"]:
		var m: MenuScreen = arena.menu
		(m._list.get_child(m._selectable(2, 1)) as Button).grab_focus()
	if frames == 46 and view == "masteries":
		arena.menu._detail_scroll.scroll_vertical = 9999
	# bagcard with CORE: the core chooser. FOCUS=n highlights row n; TRY=1 leaves your creature trying it on.
	if view == "bagcard" and OS.get_environment("CORE") != "":
		var m: MenuScreen = arena.menu
		if frames == 40:
			for e in m._entries:
				if e.get("id", "") == "core":
					e.action.call()
					break
		if frames == 46:
			(m._list.get_child(m._selectable(int(OS.get_environment("FOCUS")), 1)) as Button).grab_focus()
			if OS.get_environment("TRY") == "":
				m.toggle_full_card()
	elif frames == 40 and view == "bagcard":   # step 688: the whole card where the creature stands
		var m: MenuScreen = arena.menu
		(m._list.get_child(m._selectable(2, 1)) as Button).grab_focus()
		m.toggle_full_card()
	if frames == 40 and view == "baglist":
		var m: MenuScreen = arena.menu
		(m._list.get_child(m._list.get_child_count() - 1) as Button).grab_focus()
	if frames == 40 and view == "dismantle":
		var m: MenuScreen = arena.menu
		(m._list.get_child(m._selectable(1, 1)) as Button).grab_focus()
	if frames == 40 and view == "tree":
		var tm: TreeMap = arena.menu._view
		for k in tm.entries.size():
			if tm.entries[k].get("map_state", "") in [TreeMap.BUY, TreeMap.POOR]:
				tm.move_to(k)
				break
	if frames == 40 and view == "loadouts":
		var m: MenuScreen = arena.menu
		(m._list.get_child(1) as Button).grab_focus()
	if frames == 40 and view == "spellpick":
		var m: MenuScreen = arena.menu
		(m._list.get_child(3) as Button).grab_focus()
	if frames == 40 and view == "bag":
		var m: MenuScreen = arena.menu
		(m._list.get_child(6) as Button).grab_focus()
	if frames == 40 and view.begins_with("compendium"):
		var cp := view.split(":")
		var m: MenuScreen = arena.menu
		if cp.size() > 2 and cp[1] != "search":
			(m._list.get_child(_compendium_row(m, int(cp[2]))) as Button).grab_focus()
	if frames == 42 and view.begins_with("compendium") and view.split(":").size() > 4:   # compendium:enemies:1:0:<pose> opens the model viewer
		var m: MenuScreen = arena.menu
		m._entries[_compendium_row(m, int(view.split(":")[2]))].action.call()
		(m._view as BestiaryView).show_pose(int(view.split(":")[4]))
	if frames == 50 and view.begins_with("compendium"):
		var cp2 := view.split(":")
		if cp2.size() > 3:
			arena.menu._detail_scroll.scroll_vertical = int(cp2[3])
	if frames == 60:
		var img := root.get_viewport().get_texture().get_image()
		img.save_png(out_path)
		print("saved ", out_path)
		return true
	return false


## The list row of a section's page number `n` (headings are rows too, but not pages).
func _compendium_row(m: MenuScreen, n: int) -> int:
	for i in m._entries.size():
		if not m._entries[i].get("header", false):
			n -= 1
			if n < 0:
				return i
	return 0


## Step 588: example loot filter rules (not saved).
func _loot_rules() -> void:
	GameSettings.set_value("loot_rules", [
		LootRules.fresh(LootRules.Action.RECOLOR).merged({"families": ["Longblade", "Twinblades", "Greatblade", "Rapier", "Bark Plate"], "rarity_min": 0, "color": 8, "loud": true}, true),
		LootRules.fresh(LootRules.Action.RECOLOR).merged({"rarity_min": 1, "color": 2}, true),
		LootRules.fresh(LootRules.Action.KEEP).merged({"slots": 4}, true),
		LootRules.fresh(LootRules.Action.DISMANTLE).merged({"families": ["Warhammer", "Mace", "Flail", "Scout Board"], "rarity_max": 2}, true)])
