class_name ReactionFx
extends RefCounted
## Step 150 (GDD 22, GDD 16): each reaction has its own SHAPE, so colour is never the only signal. Since steps 565 and
## 569 each has a moment of its own on the shared ImpactFeel layer, with its own shape, rhythm and pitch (ComboFx):
##   Shatter (ShatterFx): ice locks, cracks and bursts; spikes run out along the ground.
##   Conduct (ConductFx): a strike from above, then arcs crawling the ground from enemy to enemy.
##   Blight Flare (BlightFx): the body swells, a green fireball rolls up, embers drift and die.
##   Sunder (SunderFx): a cleave splits the ground while armour plates fly off and land.
##   Arc Bleed (ArcBleedFx): three cuts, then slashes leaping enemy to enemy, a beat apart. Rose, not red.
##   Overload (OverloadFx): everything pulls inward, then blasts out with bouncing sparks; robots lose plates.
##   Cauterize (CauterizeFx, step 599): one white-hot seam drawn slowly shut, then steam straight up.
##   Septic (SepticFx, step 599): two heartbeats of rot, then it all runs down and gobs land on two others.
##   Rupture (RuptureFx, step 599): a held breath, then a low crown of blades opens out to 3 m.
##   Immolate (ImmolateFx, step 600): two sparks, then one narrow pillar of fire straight up.
##   Frostbite (FrostbiteFx, step 600): frost runs in along the ground, then ice teeth snap shut on the legs and hold.
##   Exsanguinate (ExsanguinateFx, step 600): threads stream out of the enemy to the player who set it off.
##   Slag (SlagFx, step 605): it melts from the top down, then pours out in slow tongues that crust over.
##   Black Ice (BlackIceFx, step 605): dark crooked seams skitter along the floor to up to three others.
##   Deep Freeze (DeepFreezeFx, step 605): one quiet bank of frost rolls out and everything in it goes white.
##   Brittle (BrittleFx, step 606): one straight cut, a held beat, and the top half slides off the bottom.
##   Neurotoxin (NeurotoxinFx, step 606): sparks climb in jerks and fire as a crown of filaments at the head.
##   Short Out (ShortOutFx, step 606): two stutters and a pop, then it goes dark from the head down.
##   Lightning Rod (LightningRodFx, step 608): a rod stands up, the bolt finds its tip, and high arches leap overhead.
##   Wither (WitherFx, step 608): stalks close over it, then go limp, bow to the floor and dry away.
##   Blister (BlisterFx, step 608): three clear bubbles swell and pop, and small ones pop outward on the floor.
## Each has a kill version. They stay low and see-through enough never to hide an enemy's tell.


## `extra`: "burst" (who the burst hurt), "radius" (its reach) and "known" (ComboFx.remember of everyone near, taken
## before the damage), "by" (the player who set it off),
## "strong" (it hit harder than usual).
static func play(parent: Node, id: StringName, at: Vector3, linked: Array, target: Node3D = null, extra := {}) -> void:
	if parent == null or not parent.is_inside_tree() or not FxKit.enabled:
		return
	var burst: Array = extra.get("burst", [])
	var radius := float(extra.get("radius", Tuning.REACTION_BURST_RADIUS))
	var known: Dictionary = extra.get("known", {})
	var fx: ComboFx = null
	match id:
		&"shatter":
			ShatterFx.play(parent, target, at, linked, burst, radius, known)
		&"conduct":
			fx = ConductFx.new()
		&"blight":
			fx = BlightFx.new()
		&"sunder":
			fx = SunderFx.new()
		&"arc_bleed":
			fx = ArcBleedFx.new()
		&"overload":
			fx = OverloadFx.new()
		&"cauterize":
			fx = CauterizeFx.new()
		&"septic":
			fx = SepticFx.new()
		&"rupture":
			fx = RuptureFx.new()
		&"immolate":
			fx = ImmolateFx.new()
		&"frostbite":
			fx = FrostbiteFx.new()
		&"exsanguinate":
			fx = ExsanguinateFx.new()
		&"slag":
			fx = SlagFx.new()
		&"black_ice":
			fx = BlackIceFx.new()
		&"deep_freeze":
			fx = DeepFreezeFx.new()
		&"brittle":
			fx = BrittleFx.new()
		&"neurotoxin":
			fx = NeurotoxinFx.new()
		&"short_out":
			fx = ShortOutFx.new()
		&"lightning_rod":
			fx = LightningRodFx.new()
		&"wither":
			fx = WitherFx.new()
		&"blister":
			fx = BlisterFx.new()
	if fx != null:
		fx.strong = extra.get("strong", false)
		if extra.get("by") != null:
			fx.by = weakref(extra.by)
		fx.begin(parent, target, at, linked, burst, radius, known)
