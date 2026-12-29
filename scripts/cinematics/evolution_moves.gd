class_name EvolutionMoves
## The acted poses of the evolution films (step 502). Same channels and easing as CreatureModel.KEYS, looked up by its
## `keys_of`. A pose that has to stay holds its last key: the film gives the action a longer time than the shot needs.

const KEYS := {
	# Head bowed over the ember, then it looks up.
	"evo_wake": [
		[0.02, {"head": 0.42, "lean": 0.14, "sq": -0.05, "arm": -0.12, "off": -0.12}, "io"],
		[0.55, {"head": 0.4, "lean": 0.13, "sq": -0.03, "arm": -0.12, "off": -0.12}, "io"],
		[0.8, {"head": -0.12, "lean": 0.0, "sq": 0.05, "arm": 0.1, "off": 0.1}, "io"],
		[1.0, {"head": -0.08, "sq": 0.02}, "io"]],
	# The ground moves: knees bent, arms up, looking about.
	"evo_brace": [
		[0.12, {"sq": -0.2, "lean": 0.3, "stance": 0.4, "arm": -1.0, "off": -1.0, "arm_yaw": 0.4, "off_yaw": 0.4, "head": -0.25}, "out"],
		[0.55, {"sq": -0.14, "lean": 0.2, "stance": 0.42, "arm": -1.1, "off": -1.2, "arm_yaw": 0.4, "off_yaw": 0.4, "head": -0.45, "twist": 0.15}, "io"],
		[1.0, {"sq": -0.24, "lean": 0.4, "stance": 0.42, "arm": -1.7, "off": -1.7, "arm_yaw": 0.6, "off_yaw": 0.6, "head": 0.3}, "io"]],
	# A hunter's bound: gathered, then stretched out with the claws leading.
	"evo_leap": [
		[0.16, {"sq": -0.28, "lean": 0.5, "arm": 0.9, "off": 0.9, "stance": 0.3, "head": -0.3}, "out"],
		[0.42, {"sq": 0.2, "lean": 0.55, "arm": -2.7, "off": -2.3, "stance": 0.75, "tuck": 1.0, "head": -0.55}, "out"],
		[1.0, {"sq": 0.12, "lean": 0.75, "arm": -2.4, "off": -2.0, "stance": 0.65, "tuck": 1.0, "head": -0.6}, "io"]],
	# Down on the toes and one hand, held low through the skid, then up, slowly.
	"evo_land": [
		[0.04, {"sq": 0.12, "lean": 0.3, "arm": -1.6, "off": -2.2, "stance": 0.3, "head": -0.3}, "out"],
		[0.1, {"sq": -0.34, "lean": 0.85, "arm": -0.7, "off": 1.3, "off_yaw": -0.5, "stance": 0.62, "head": -0.7, "rise": -0.16, "twist": 0.2}, "out"],
		[0.55, {"sq": -0.28, "lean": 0.78, "arm": -0.65, "off": 1.15, "off_yaw": -0.5, "stance": 0.6, "head": -0.65, "rise": -0.13, "twist": 0.2}, "io"],
		[1.0, {"sq": 0.0, "lean": 0.12, "arm": 0.2, "off": 0.2, "stance": 0.3, "head": -0.1}, "io"]],
	# A breath in, low; then the head goes back and stays there.
	"evo_howl": [
		[0.2, {"sq": -0.14, "lean": 0.3, "head": 0.4, "arm": 0.35, "off": 0.35, "stance": 0.28}, "io"],
		[0.36, {"sq": 0.16, "lean": -0.24, "head": -1.05, "arm": 0.75, "off": 0.75, "arm_yaw": -0.5, "off_yaw": -0.5, "stance": 0.32, "rise": 0.03}, "out"],
		[0.85, {"sq": 0.12, "lean": -0.2, "head": -0.98, "arm": 0.7, "off": 0.7, "arm_yaw": -0.5, "off_yaw": -0.5, "stance": 0.32, "rise": 0.03}, "io"],
		[1.0, {"stance": 0.25}, "io"]],
	# The Hunt's last pose: weight forward, claws out and low, looking up from under its brow.
	"evo_stalk": [
		[0.12, {"sq": -0.06, "lean": 0.24, "twist": 0.3, "arm": -0.55, "arm_yaw": -0.5, "off": 0.5, "off_yaw": -0.55, "stance": 0.42, "head": 0.02}, "out"],
		[1.0, {"sq": -0.03, "lean": 0.2, "twist": 0.26, "arm": -0.5, "arm_yaw": -0.5, "off": 0.45, "off_yaw": -0.55, "stance": 0.42, "head": -0.04}, "io"]],
	# Out of the rock: folded over its fists, then it heaves itself up to its full height and squares its shoulders.
	"evo_rise": [
		[0.01, {"sq": -0.34, "lean": 0.85, "head": 0.5, "arm": -0.75, "off": -0.75, "stance": 0.35, "rise": -0.12}, "out"],
		[0.3, {"sq": -0.3, "lean": 0.78, "head": 0.45, "arm": -0.7, "off": -0.7, "stance": 0.35, "rise": -0.1}, "io"],
		[0.8, {"sq": 0.1, "lean": -0.12, "head": -0.3, "arm": 0.25, "off": 0.25, "arm_yaw": -0.5, "off_yaw": -0.5, "stance": 0.3}, "io"],
		[1.0, {"sq": 0.02, "lean": 0.02, "head": -0.05, "arm": 0.1, "off": 0.1, "arm_yaw": -0.3, "off_yaw": -0.3, "stance": 0.3}, "io"]],
	# Both fists up, a hang at the top, then down with everything behind them.
	"evo_slam": [
		[0.24, {"sq": 0.2, "rise": 0.14, "lean": -0.3, "arm": -2.9, "off": -2.9, "head": -0.4, "stance": 0.25}, "io"],
		[0.31, {"sq": 0.22, "rise": 0.17, "lean": -0.3, "arm": -3.0, "off": -3.0, "head": -0.45, "stance": 0.25}, "io"],
		[0.38, {"sq": -0.3, "rise": -0.14, "lean": 0.85, "arm": -0.55, "off": -0.55, "head": -0.35, "stance": 0.5, "lunge": 0.12}, "in"],
		[0.75, {"sq": -0.22, "rise": -0.1, "lean": 0.76, "arm": -0.55, "off": -0.55, "head": -0.45, "stance": 0.5, "lunge": 0.12}, "out"],
		[1.0, {"stance": 0.3}, "io"]],
	# The Mountain's last pose: arms out from the body, chin down, not in any hurry.
	"evo_loom": [
		[0.15, {"sq": -0.05, "lean": 0.16, "arm": -0.25, "arm_yaw": -0.45, "off": -0.25, "off_yaw": -0.45, "stance": 0.34, "head": 0.05}, "out"],
		[1.0, {"sq": 0.02, "lean": 0.1, "arm": -0.18, "arm_yaw": -0.4, "off": -0.18, "off_yaw": -0.4, "stance": 0.34, "head": 0.0}, "io"]],
	# The Battery (step 530). Head back, arms loose: watching the shells hang.
	"evo_look_up": [
		[0.12, {"head": -0.85, "lean": -0.1, "sq": 0.04, "arm": 0.15, "off": 0.15, "stance": 0.22}, "io"],
		[1.0, {"head": -0.95, "lean": -0.14, "sq": 0.05, "arm": 0.12, "off": 0.12, "arm_yaw": -0.3, "off_yaw": -0.3, "stance": 0.24}, "io"]],
	# In the smoke: bent over, then slowly up as the chimneys light.
	"evo_bow": [
		[0.01, {"sq": -0.22, "lean": 0.6, "head": 0.45, "arm": -0.4, "off": -0.4, "stance": 0.32}, "out"],
		[0.25, {"sq": -0.2, "lean": 0.55, "head": 0.42, "arm": -0.4, "off": -0.4, "stance": 0.32}, "io"],
		[0.75, {"sq": 0.03, "lean": 0.02, "head": 0.1, "arm": 0.0, "off": 0.0, "stance": 0.3}, "io"],
		[1.0, {"sq": 0.03, "lean": 0.0, "head": 0.0, "stance": 0.3}, "io"]],
	# The gun comes up level and stays there (arm + blade = 0, as in every shot of the game).
	"evo_aim": [
		[0.3, {"arm": -1.4, "blade": -1.4, "off": -0.25, "off_yaw": -0.3, "twist": 0.22, "lean": 0.04, "sq": -0.05, "stance": 0.4, "head": 0.08}, "out"],
		[1.0, {"arm": -1.42, "blade": -1.42, "off": -0.25, "off_yaw": -0.3, "twist": 0.22, "lean": 0.06, "sq": -0.07, "stance": 0.4, "head": 0.1}, "io"]],
	"evo_fire": [
		[0.05, {"arm": -2.15, "blade": -1.4, "off": -0.1, "twist": 0.32, "lean": -0.16, "lunge": -0.1, "sq": -0.02, "stance": 0.42, "head": -0.08}, "out"],
		[0.4, {"arm": -1.7, "blade": -1.4, "off": -0.2, "twist": 0.25, "lean": 0.0, "stance": 0.4, "head": 0.05}, "io"],
		[1.0, {"arm": -1.42, "blade": -1.4, "off": -0.25, "twist": 0.22, "lean": 0.05, "stance": 0.4, "head": 0.08}, "io"]],
	# The Battery's last pose: square to you, the gun low and ready, chin down.
	"evo_captain": [
		[0.1, {"arm": -0.55, "blade": -0.25, "arm_yaw": -0.25, "off": 0.12, "off_yaw": -0.45, "twist": 0.16, "sq": -0.05, "lean": 0.1, "stance": 0.4, "head": 0.1}, "out"],
		[1.0, {"arm": -0.5, "blade": -0.25, "arm_yaw": -0.25, "off": 0.1, "off_yaw": -0.4, "twist": 0.14, "sq": 0.0, "lean": 0.06, "stance": 0.4, "head": 0.04}, "io"]],
	# The Wick (step 541). One claw writes a ring on the air: from the bottom, up the left, over the top, down the right.
	"evo_write": [
		[0.06, {"arm": -0.95, "arm_yaw": 0.35, "off": 0.25, "off_yaw": -0.3, "lean": 0.1, "head": 0.2, "stance": 0.3}, "out"],
		[0.32, {"arm": -1.55, "arm_yaw": 0.95, "off": 0.25, "off_yaw": -0.3, "twist": 0.2, "lean": 0.06, "head": 0.0, "stance": 0.3}, "io"],
		[0.56, {"arm": -2.45, "arm_yaw": 0.35, "off": 0.3, "off_yaw": -0.3, "twist": 0.0, "lean": -0.06, "head": -0.3, "sq": 0.08, "stance": 0.3}, "io"],
		[0.8, {"arm": -1.6, "arm_yaw": -0.45, "off": 0.3, "off_yaw": -0.3, "twist": -0.2, "lean": 0.02, "head": -0.05, "stance": 0.32}, "io"],
		[1.0, {"arm": -1.0, "arm_yaw": -0.35, "off": 0.3, "off_yaw": -0.3, "twist": -0.15, "lean": 0.08, "head": 0.05, "stance": 0.32}, "io"]],
	# It gives itself to the fire: up on its toes, arms down and away, face to the sky.
	"evo_candle": [
		[0.14, {"sq": -0.16, "lean": 0.3, "head": 0.3, "arm": -0.9, "off": -0.9, "arm_yaw": 0.5, "off_yaw": 0.5, "stance": 0.2}, "out"],
		[0.42, {"sq": 0.18, "lean": -0.16, "head": -0.85, "arm": 0.45, "off": 0.45, "arm_yaw": -0.6, "off_yaw": -0.6, "stance": 0.12, "rise": 0.05}, "io"],
		[1.0, {"sq": 0.2, "lean": -0.18, "head": -0.95, "arm": 0.5, "off": 0.5, "arm_yaw": -0.6, "off_yaw": -0.6, "stance": 0.12, "rise": 0.07}, "io"]],
	# In the smoke: folded right over itself, then it unrolls, head last.
	"evo_uncurl": [
		[0.01, {"sq": -0.3, "lean": 0.85, "head": 0.7, "arm": -0.7, "off": -0.7, "arm_yaw": 0.4, "off_yaw": 0.4, "stance": 0.25}, "out"],
		[0.2, {"sq": -0.27, "lean": 0.75, "head": 0.65, "arm": -0.6, "off": -0.6, "arm_yaw": 0.4, "off_yaw": 0.4, "stance": 0.25}, "io"],
		[0.55, {"sq": 0.0, "lean": 0.12, "head": 0.4, "arm": 0.05, "off": 0.05, "stance": 0.25}, "io"],
		[0.8, {"sq": 0.04, "lean": 0.0, "head": -0.04, "arm": 0.1, "off": 0.1, "stance": 0.25}, "io"],
		[1.0, {"sq": 0.03, "head": 0.0, "stance": 0.25}, "io"]],
	# A breath in, staff upright before it (a staff stands straight where blade - arm = 1.57).
	"evo_gather": [
		[0.3, {"arm": -0.95, "arm_yaw": -0.5, "blade": 0.6, "off": -0.95, "sq": -0.1, "lean": 0.12, "head": 0.25, "stance": 0.3}, "out"],
		[1.0, {"arm": -1.05, "arm_yaw": -0.5, "blade": 0.5, "off": -1.05, "sq": 0.06, "lean": -0.06, "head": -0.05, "stance": 0.3}, "io"]],
	"evo_lift": [
		[0.5, {"arm": -2.35, "arm_yaw": -0.45, "blade": -0.8, "off": -2.2, "sq": 0.14, "rise": 0.05, "lean": -0.14, "head": -0.25, "stance": 0.28}, "io"],
		[1.0, {"arm": -2.45, "arm_yaw": -0.45, "blade": -0.88, "off": -2.3, "sq": 0.17, "rise": 0.07, "lean": -0.17, "head": -0.3, "stance": 0.28}, "io"]],
	# Its foot meets the ground at EvolutionWick.CAST (0.12 s in).
	"evo_strike": [
		[0.11, {"arm": -0.88, "blade": 0.62, "off": -0.9, "lean": 0.12, "sq": -0.24, "rise": -0.07, "lunge": 0.1, "head": 0.15, "stance": 0.48}, "in"],
		[0.3, {"arm": -0.88, "blade": 0.64, "off": -0.9, "lean": 0.14, "sq": -0.28, "rise": -0.09, "lunge": 0.1, "head": 0.05, "stance": 0.5}, "out"],
		[1.0, {"arm": -0.92, "blade": 0.62, "off": -0.92, "lean": 0.08, "sq": -0.14, "rise": -0.04, "lunge": 0.1, "head": 0.0, "stance": 0.48}, "io"]],
	# The Wick's last pose: the staff stands beside it, a flame in the other palm, chin down.
	"evo_oracle": [
		[0.1, {"arm": -0.72, "arm_yaw": -0.5, "blade": 0.85, "off": -1.05, "off_yaw": -0.35, "twist": 0.14, "sq": -0.04, "lean": 0.08, "head": 0.08, "stance": 0.32}, "out"],
		[1.0, {"arm": -0.7, "arm_yaw": -0.5, "blade": 0.87, "off": -1.1, "off_yaw": -0.32, "twist": 0.12, "sq": 0.01, "lean": 0.04, "head": 0.03, "stance": 0.32}, "io"]],
	# The tools (step 558, ToolFilm): always the off hand, the weapon stays in the other. `off_elbow` is said in every key (step 559):
	# an arm that carries your weight or the line is straight, one that is cocked or hauling is bent.
	# It takes the thing out of the air and holds it up to the sky.
	"tool_raise": [
		[0.1, {"off": -1.6, "sq": -0.08, "lean": 0.12, "head": -0.3, "stance": 0.26, "off_elbow": 1.2}, "out"],
		[0.28, {"off": -2.95, "off_yaw": -0.1, "arm": 0.25, "sq": 0.12, "rise": 0.03, "lean": -0.12, "head": -0.5, "stance": 0.3, "twist": 0.12, "off_elbow": 0.0}, "out"],
		[1.0, {"off": -2.9, "off_yaw": -0.1, "arm": 0.2, "sq": 0.07, "rise": 0.02, "lean": -0.08, "head": -0.42, "stance": 0.3, "twist": 0.1, "off_elbow": 0.08}, "io"]],
	# Back past the hip, then flung forward and up; the arm stays out along the line.
	"tool_throw": [
		[0.3, {"off": 0.75, "twist": -0.4, "lean": -0.04, "sq": -0.12, "stance": 0.42, "head": -0.2, "arm": -0.2, "off_elbow": 1.35}, "io"],
		[0.48, {"off": -2.1, "twist": 0.34, "lean": 0.26, "sq": 0.06, "stance": 0.5, "head": -0.4, "arm": 0.55, "lunge": 0.08, "off_elbow": -0.1}, "out"],
		[1.0, {"off": -2.2, "twist": 0.26, "lean": 0.2, "sq": -0.08, "stance": 0.48, "head": -0.42, "arm": 0.45, "lunge": 0.05, "off_elbow": 0.0}, "io"]],
	# Drawn along behind the hand: body long, legs trailing.
	"tool_fly": [
		[0.12, {"off": -2.7, "arm": 0.7, "arm_yaw": -0.3, "lean": 0.62, "sq": 0.16, "stance": 0.5, "tuck": 1.0, "head": -0.6, "twist": 0.2, "off_elbow": 0.0}, "out"],
		[0.7, {"off": -2.8, "arm": 0.85, "arm_yaw": -0.35, "lean": 0.72, "sq": 0.18, "stance": 0.42, "tuck": 1.0, "head": -0.65, "twist": 0.22, "off_elbow": 0.0}, "io"],
		[1.0, {"off": -2.95, "arm": 0.5, "lean": 0.2, "sq": 0.12, "stance": 0.5, "tuck": 1.0, "head": -0.4, "twist": 0.1, "off_elbow": 0.15}, "in"]],
	# By one hand from the star, swinging out what the flight left.
	"tool_hang": [
		[0.22, {"off": -3.05, "arm": 0.35, "arm_yaw": -0.4, "lean": -0.3, "sq": 0.16, "stance": 0.55, "tuck": 0.8, "head": -0.1, "off_elbow": 0.0}, "out"],
		[0.6, {"off": -3.0, "arm": 0.15, "arm_yaw": -0.35, "lean": 0.16, "sq": 0.14, "stance": 0.3, "tuck": 0.6, "head": -0.35, "off_elbow": 0.35}, "io"],
		[1.0, {"off": -3.0, "arm": 0.2, "arm_yaw": -0.35, "lean": 0.05, "sq": 0.14, "stance": 0.34, "tuck": 0.6, "head": -0.3, "off_elbow": 0.2}, "io"]],
	# Let go: feet reaching for the ground.
	"tool_drop": [
		[0.3, {"off": -1.7, "arm": -0.5, "arm_yaw": -0.6, "off_yaw": 0.4, "lean": 0.14, "sq": 0.12, "stance": 0.3, "tuck": 0.5, "head": 0.25, "off_elbow": 0.6}, "out"],
		[1.0, {"off": -1.2, "arm": -0.7, "arm_yaw": -0.7, "off_yaw": 0.6, "lean": 0.1, "sq": 0.1, "stance": 0.4, "tuck": 0.25, "head": 0.3, "off_elbow": 0.8}, "io"]],
	"tool_land": [
		[0.16, {"sq": -0.42, "lean": 0.3, "stance": 0.6, "off": 0.4, "arm": 0.45, "arm_yaw": -0.5, "off_yaw": 0.5, "head": -0.1, "off_elbow": 0.7}, "out"],
		[0.5, {"sq": -0.24, "lean": 0.2, "stance": 0.55, "off": 0.25, "arm": 0.3, "head": -0.2, "off_elbow": 0.6}, "io"],
		[1.0, {"off_elbow": 0.4}, "io"]],
	# The line has it: heels in, and haul.
	"tool_yank": [
		[0.16, {"off": -1.5, "twist": 0.3, "lean": 0.16, "sq": -0.1, "stance": 0.55, "head": -0.05, "arm": 0.3, "off_elbow": 0.0}, "out"],
		[0.5, {"off": 0.6, "off_yaw": -0.4, "twist": -0.55, "lean": -0.2, "sq": -0.16, "stance": 0.6, "head": 0.0, "arm": -0.4, "lunge": -0.12, "off_elbow": 1.55}, "out"],
		[1.0, {"off": 0.1, "twist": -0.2, "lean": 0.05, "sq": -0.08, "stance": 0.42, "head": 0.0, "arm": -0.2, "off_elbow": 1.1}, "io"]],
	# The glass held out level, the body side on behind it.
	"tool_aim": [
		[0.08, {"off": -1.5, "off_yaw": 0.1, "twist": 0.28, "lean": 0.05, "sq": -0.07, "stance": 0.42, "head": 0.04, "arm": 0.3, "arm_yaw": -0.3, "off_elbow": 0.15}, "out"],
		[1.0, {"off": -1.52, "off_yaw": 0.1, "twist": 0.24, "lean": 0.08, "sq": -0.09, "stance": 0.42, "head": 0.06, "arm": 0.28, "arm_yaw": -0.3, "off_elbow": 0.2}, "io"]],
	# The boss finishers (step 586, BossFinish).
	# The Dance: the blade swept out and down beside it, chin up; it keeps its back to what it did.
	"fin_sheath": [
		[0.05, {"arm": -1.9, "arm_yaw": 0.5, "twist": 0.4, "lean": 0.1, "sq": -0.08, "stance": 0.4, "head": 0.1}, "out"],
		[0.12, {"arm": 0.55, "arm_yaw": -0.6, "off": 0.25, "off_yaw": -0.3, "twist": -0.2, "lean": 0.04, "sq": 0.02, "stance": 0.36, "head": 0.16}, "out"],
		[0.3, {"arm": 0.45, "arm_yaw": -0.55, "off": 0.2, "off_yaw": -0.3, "twist": -0.12, "lean": 0.0, "sq": 0.03, "stance": 0.32, "head": -0.06}, "io"],
		[1.0, {"arm": 0.42, "arm_yaw": -0.55, "off": 0.2, "off_yaw": -0.3, "twist": -0.1, "lean": -0.03, "sq": 0.04, "stance": 0.32, "head": -0.1}, "io"]],
	# The Mountain: one hand out (the blow stops there), the other fist already going back.
	"fin_catch": [
		[0.1, {"off": -1.6, "off_yaw": 0.1, "arm": 0.4, "twist": 0.35, "lean": 0.1, "sq": -0.08, "stance": 0.5, "head": -0.1, "off_elbow": 0.1}, "out"],
		[0.16, {"off": -1.5, "off_yaw": 0.1, "arm": 0.5, "twist": 0.3, "lean": 0.24, "sq": -0.2, "stance": 0.62, "head": -0.1, "lunge": -0.1, "off_elbow": 0.5}, "out"],
		[0.6, {"off": -1.5, "off_yaw": 0.1, "arm": 0.6, "twist": 0.35, "lean": 0.2, "sq": -0.14, "stance": 0.6, "head": -0.25, "lunge": -0.08, "off_elbow": 0.4}, "io"],
		[1.0, {"off": -0.9, "off_yaw": -0.6, "arm": 0.9, "twist": 0.55, "lean": 0.12, "sq": -0.12, "stance": 0.56, "head": -0.1, "off_elbow": 0.6}, "io"]],
	# The Candle: a hand held out with a flame in it, shut, and opened again for the name.
	"fin_snuff": [
		[0.03, {"arm": -0.7, "arm_yaw": -0.5, "blade": 0.87, "off": -1.35, "off_yaw": -0.1, "off_elbow": 0.9, "twist": 0.1, "stance": 0.32, "head": 0.1}, "out"],
		[0.07, {"arm": -0.7, "arm_yaw": -0.5, "blade": 0.87, "off": -1.4, "off_yaw": -0.1, "off_elbow": 0.8, "twist": 0.1, "stance": 0.32, "head": 0.12}, "io"],
		[0.1, {"arm": -0.7, "arm_yaw": -0.5, "blade": 0.87, "off": -0.8, "off_yaw": -0.2, "off_elbow": 1.5, "twist": -0.05, "sq": -0.05, "stance": 0.32, "head": 0.3}, "out"],
		[0.16, {"arm": -0.7, "arm_yaw": -0.5, "blade": 0.87, "off": -0.8, "off_yaw": -0.2, "off_elbow": 1.5, "twist": -0.05, "sq": -0.04, "stance": 0.32, "head": 0.28}, "io"],
		[0.26, {"arm": -0.7, "arm_yaw": -0.5, "blade": 0.87, "off": -1.2, "off_yaw": -0.3, "off_elbow": 1.0, "twist": 0.1, "sq": 0.02, "stance": 0.32, "head": 0.02}, "io"],
		[1.0, {"arm": -0.7, "arm_yaw": -0.5, "blade": 0.87, "off": -1.2, "off_yaw": -0.3, "off_elbow": 1.0, "twist": 0.1, "sq": 0.03, "stance": 0.32, "head": 0.0}, "io"]],
}
## The share of `evo_slam` at which the fists meet the ground (the film's cue and the sound share it).
const SLAM_AT := 0.38
