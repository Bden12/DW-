extends SceneTree
## Writes variant 0 of every GDScript recipe (SfxSynth.render; the baked step-50 sounds are
## tools/audio/sfx_forge.py --wav) to docs/audio/*.wav for listening.
## godot --headless --path . --script res://tools/export_sfx.gd [-- out_dir] [all]
## "all" writes every variant (name_v0.wav … name_v4.wav).


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 and args[0] != "all" else "res://docs/audio"
	var every := args.has("all")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	for name in SfxSynth.SOUNDS:
		for v in (SfxSynth.VARIANTS if every else 1):
			var file := "%s/%s%s.wav" % [out, name, "_v%d" % v if every else ""]
			var err := SfxSynth.to_wav(SfxSynth.render(name, v)).save_to_wav(file)
			print(file, " ", "ok" if err == OK else "error %d" % err)
	quit()
