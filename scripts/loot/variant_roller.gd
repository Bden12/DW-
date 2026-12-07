class_name VariantRoller
## Rolls Normal / Rare / Elite / Super Elite for each spawn (GDD 08).


## Returns [rare, elite, super_elite] chances for a mode and Overload level.
static func odds(mode: Enums.Mode, overload: int = 0) -> Array:
	var base: Array = Tuning.VARIANT_ODDS[mode]
	var elite := minf(base[1] + Tuning.VARIANT_OVERLOAD_ELITE * overload, Tuning.VARIANT_CAP_ELITE)
	var super_e := minf(base[2] + Tuning.VARIANT_OVERLOAD_SUPER * overload, Tuning.VARIANT_CAP_SUPER)
	return [base[0], elite, super_e]


static func roll(rng: RandomNumberGenerator, mode: Enums.Mode, overload: int = 0) -> Enums.Variant:
	var o := odds(mode, overload)
	var r := rng.randf()
	if r < o[2]:
		return Enums.Variant.SUPER_ELITE
	r -= o[2]
	if r < o[1]:
		return Enums.Variant.ELITE
	r -= o[1]
	if r < o[0]:
		return Enums.Variant.RARE
	return Enums.Variant.NORMAL


static func mults(variant: Enums.Variant) -> Dictionary:
	return Tuning.VARIANT_MULTS[variant]


static func drop_key(variant: Enums.Variant) -> String:
	return ["normal", "rare", "elite", "super_elite"][variant]
