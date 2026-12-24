extends SceneTree
## Checks an exported pack: every script, scene, model, sound, picture and shader the game has in the repo is in it and loads,
## and no tests or tools are. Run by tools/sh/export.sh, from outside the project so nothing can come from the repo:
##   godot --headless --main-pack ShardFall.pck --script /abs/tools/export_check.gd -- <file list> [licence file to write]

func _initialize() -> void:
	var missing: Array[String] = []
	var broken: Array[String] = []
	var n := 0
	for line in FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]).split("\n", false):
		var path := "res://" + line
		n += 1
		if not ResourceLoader.exists(path):
			missing.append(path)
		elif load(path) == null:
			broken.append(path)
	var extra := 0
	for d in ["tests", "tools", "docs", "site"]:
		extra += 1 if DirAccess.dir_exists_absolute("res://" + d) else 0
	for p in missing.slice(0, 20):
		print("MISSING ", p)
	for p in broken.slice(0, 20):
		print("BROKEN ", p)
	var ok := n > 0 and missing.is_empty() and broken.is_empty() and extra == 0
	print("export check: %d files, %d missing, %d broken, %d developer folders: %s" % [n, missing.size(), broken.size(), extra, "PASSED" if ok else "FAILED"])
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		_write_licences(args[1])
	quit(0 if ok else 1)


## Godot's licence and those of the libraries inside it have to travel with the game.
func _write_licences(to: String) -> void:
	var text := "This game is made with Godot Engine (https://godotengine.org).\n\n" + Engine.get_license_text() + "\n\nParts of Godot:\n"
	for c: Dictionary in Engine.get_copyright_info():
		text += "\n" + str(c.name) + "\n"
		for part: Dictionary in c.parts:
			text += "  (c) " + "\n  (c) ".join(part.copyright) + "\n  Licence: " + str(part.license) + "\n"
	var all := Engine.get_license_info()
	for key: String in all:
		text += "\n\n==== " + key + " ====\n\n" + str(all[key])
	var f := FileAccess.open(to, FileAccess.WRITE)
	f.store_string(text.replace("\n", "\r\n"))
