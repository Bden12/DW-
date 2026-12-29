class_name SignalPalette
## Every colour that carries a gameplay meaning, in one place (GDD 16, art README): danger, safe,
## HP, gains and losses, rarity, the compass. Four modes (GameSettings "colorblind"): Off keeps the
## shipped look; Protanopia and Deuteranopia swap red/green for orange/blue; Tritanopia keeps red
## against cyan and avoids blue/green and yellow/violet pairs. Colour is never the only cue (pips on
## loot, stripes on telegraphs, numbers on bars); this just makes the colour itself safe too.
## Read it through `get_color(key)` or the UiStyle helpers; Off returns the old constants exactly.

enum Mode { OFF, PROTAN, DEUTAN, TRITAN }
const MODE_NAMES := ["Off", "Protanopia", "Deuteranopia", "Tritanopia"]

const KEYS := ["danger", "telegraph", "buff", "safe", "hp_ok", "hp_low", "gain", "loss", "north", "hurt", "dot", "lane", "plate"]

# Protanopia and deuteranopia share one set: orange against blue, lightness doing the rest.
const _RG := {
	"danger": Color(1.0, 0.55, 0.1), "telegraph": Color(1.0, 0.55, 0.0), "buff": Color(0.2, 0.5, 1.0),
	"safe": Color(0.35, 0.7, 1.0), "hp_ok": Color(0.4, 0.78, 1.0), "hp_low": Color(1.0, 0.95, 0.45),
	"gain": Color(0.4, 0.75, 1.0), "loss": Color(1.0, 0.6, 0.15), "north": Color(1.0, 0.82, 0.4),
	"hurt": Color(1.0, 0.6, 0.2), "dot": Color(1.0, 0.85, 0.3), "lane": Color(1.0, 0.55, 0.0), "plate": Color(1.0, 0.5, 0.0),
}
const _TABLE := {
	Mode.OFF: {
		"danger": Color(1.0, 0.38, 0.32), "telegraph": Color(1.0, 0.08, 0.05), "buff": Color(0.35, 0.55, 1.0),
		"safe": Color(0.45, 0.9, 1.0), "hp_ok": Color(0.4, 0.88, 0.5), "hp_low": Color(1.0, 0.72, 0.25),
		"gain": Color(0.45, 0.95, 0.55), "loss": Color(1.0, 0.55, 0.45), "north": Color(1.0, 0.82, 0.4),
		"hurt": Color(1.0, 0.4, 0.4), "dot": Color(1.0, 0.55, 0.2), "lane": Color(1.0, 0.25, 0.15), "plate": Color(0.9, 0.12, 0.1),
	},
	Mode.PROTAN: _RG,
	Mode.DEUTAN: _RG,
	Mode.TRITAN: {
		"danger": Color(1.0, 0.38, 0.32), "telegraph": Color(1.0, 0.08, 0.05), "buff": Color(0.2, 0.95, 0.95),
		"safe": Color(0.3, 0.95, 0.95), "hp_ok": Color(0.45, 0.9, 0.5), "hp_low": Color(1.0, 0.75, 0.3),
		"gain": Color(0.4, 0.95, 0.9), "loss": Color(1.0, 0.5, 0.4), "north": Color(1.0, 0.82, 0.4),
		"hurt": Color(1.0, 0.4, 0.4), "dot": Color(1.0, 0.6, 0.25), "lane": Color(1.0, 0.25, 0.15), "plate": Color(0.95, 0.15, 0.15),
	},
}
## Rarity, Common to Mythic (loot also shows 1-5 pips). Off is LootFactory.RARITY_COLORS.
const _RARITY := {
	Mode.OFF: [Color(0.92, 0.92, 0.92), Color(0.35, 0.6, 1.0), Color(0.7, 0.35, 1.0), Color(1.0, 0.6, 0.15), Color(1.0, 0.2, 0.2)],
	Mode.PROTAN: [Color(0.92, 0.92, 0.92), Color(0.3, 0.6, 1.0), Color(1.0, 0.92, 0.3), Color(1.0, 0.55, 0.1), Color(1.0, 0.4, 0.75)],
	Mode.DEUTAN: [Color(0.92, 0.92, 0.92), Color(0.3, 0.6, 1.0), Color(1.0, 0.92, 0.3), Color(1.0, 0.55, 0.1), Color(1.0, 0.4, 0.75)],
	Mode.TRITAN: [Color(0.92, 0.92, 0.92), Color(0.4, 0.9, 0.5), Color(1.0, 0.55, 0.8), Color(1.0, 0.55, 0.15), Color(1.0, 0.25, 0.25)],
}

## The colours a loot filter rule can give a drop (step 588). The player picks one by name, so each stays what its name
## says in every mode; the drop's ◆ is the cue besides colour. No red: red means danger. Only ever append (settings
## store the number).
const FILTER_NAMES := ["Gold", "Orange", "Lime", "Green", "Mint", "Aqua", "Blue", "Violet", "Magenta", "Pink", "White", "Grey"]
const FILTER_COLORS := [Color(1.0, 0.84, 0.2), Color(1.0, 0.55, 0.1), Color(0.72, 1.0, 0.2), Color(0.2, 0.85, 0.3),
	Color(0.55, 1.0, 0.8), Color(0.2, 0.9, 1.0), Color(0.3, 0.5, 1.0), Color(0.6, 0.35, 1.0), Color(1.0, 0.25, 0.85),
	Color(1.0, 0.65, 0.8), Color(1.0, 1.0, 1.0), Color(0.5, 0.53, 0.58)]


static func mode() -> int:
	return clampi(int(GameSettings.get_value("colorblind")), 0, 3)


static func active() -> bool:
	return mode() != Mode.OFF


static func color_in(m: int, key: String) -> Color:
	return _TABLE[m][key]


static func rarity_in(m: int, r: int) -> Color:
	var list: Array = _RARITY[m]
	return list[clampi(r, 0, list.size() - 1)]


static func get_color(key: String) -> Color:
	return color_in(mode(), key)


static func rarity(r: int) -> Color:
	return rarity_in(mode(), r)


static func filter_color(i: int) -> Color:
	return FILTER_COLORS[clampi(i, 0, FILTER_COLORS.size() - 1)]


## A shipped danger colour (a telegraph's red, a lane's red) mapped to this mode's, keeping its alpha;
## anything else as is.
static func map_signal(c: Color) -> Color:
	if mode() == Mode.OFF:
		return c
	var rgb := Color(c, 1.0)
	for key in ["telegraph", "danger", "lane", "buff"]:
		if rgb.is_equal_approx(color_in(Mode.OFF, key)):
			return Color(get_color(key), c.a)
	return c


## `c` as shipped, or the palette's `key` colour in a colour-safe mode (for a literal red in a warning).
static func signal_or(c: Color, key: String) -> Color:
	return get_color(key) if active() else c


## A player's round: in a colour-safe mode a red or green round moves to the friendly blue-white,
## so it can't be mistaken for a danger telegraph.
static func shot(c: Color) -> Color:
	if mode() == Mode.OFF:
		return c
	var h := c.h
	var reddish := (h < 0.08 or h > 0.92) and c.s > 0.4
	var greenish := h > 0.22 and h < 0.45 and c.s > 0.4
	if (reddish or greenish) and mode() != Mode.TRITAN:
		return Color.from_hsv(0.57, 0.5, maxf(c.v, 0.9))
	if reddish and mode() == Mode.TRITAN:
		return Color.from_hsv(0.12, 0.55, maxf(c.v, 0.9))
	return c


## Diagonal stripes on a telegraph's fill (1.0) when a colour-safe mode is on: the shape cue.
static func stripes() -> float:
	return 1.0 if active() else 0.0
