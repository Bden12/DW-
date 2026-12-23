class_name DeepSections
extends RefCounted
## The hand-made pieces a trip down the Lantern Deep is put together from (step 408, GDD 20 Step B). DeepMap picks,
## mirrors and stacks them, south to north. Everything here is in a section's own map units: a cell is 1 wide, row 0 is
## the far north, (3.0, 2.0) is a corner and (3.5, 2.5) that cell's middle.
##   rows    '#' rock  . lampway  p flooded cavern  s side passage  d dark pocket  c a cracked seam's cell (a one-wide
##           passage running north into the cache)  k cache  L lampstead  A where you arrive
##   way     the beetle's road, south to north; the ways in and out are added by DeepMap
##   stop    where it halts for an ambush
##   marrow  (arrivals) where Marrow stands, his bench behind him: this side of the line, clear of the road
##   pools   standing water: [column, row, radius m]
##   pieces  what only a person would place: [piece, column, row, turn (deg), size]. No "frame" near a stop: its beam
##           hides what is north of it. Lamps, seams, moss, stores and rubble are placed by DeepMap's rules.
## The way in (last row) and out (first row) are two cells wide and those rows hold nothing else, so any two sections fit.

const ARRIVALS := [
	{"id": "foot", "rows": [
		"##..##",
		"##..##",
		"##AA##",
		"##AA##",
		"######"],
		"way": [Vector2(2.75, 2.6), Vector2(3.0, 1.7)], "door": Vector2(3.0, 3.85), "arrive": Vector2(3.35, 3.05), "line": 2.2, "marrow": Vector2(3.6, 2.5),
		"pools": [[2.5, 3.2, 1.1]], "pieces": [["frame", 3.0, 1.9, 0, 1.75], ["stores", 2.06, 2.8, 90, 1.0], ["lamp_bench", 3.94, 2.5, -90, 1.0]]},
	{"id": "landing", "rows": [
		"####..##",
		"##....##",
		"##AA####",
		"##AA####",
		"########"],
		"way": [Vector2(2.75, 2.6), Vector2(3.15, 1.8), Vector2(4.2, 1.35)], "door": Vector2(3.0, 3.85), "arrive": Vector2(3.35, 3.05), "line": 2.2, "marrow": Vector2(3.6, 2.6),
		"pools": [[5.4, 1.6, 1.4]], "pieces": [["stores", 2.06, 2.8, 90, 1.0], ["lamp_bench", 3.94, 2.6, -90, 1.0], ["cart", 5.5, 1.6, 70, 1.0]]},
	{"id": "store", "rows": [
		"###..###",
		"##....##",
		"##.AA.##",
		"###AA###",
		"########"],
		"way": [Vector2(3.75, 2.6), Vector2(4.0, 1.6)], "door": Vector2(4.0, 3.85), "arrive": Vector2(4.35, 3.05), "line": 2.2, "marrow": Vector2(5.55, 2.5),
		"pools": [[2.6, 1.6, 1.6]], "pieces": [["stores", 2.06, 1.6, 90, 1.0], ["lamp_bench", 5.94, 2.5, -90, 1.0], ["cart", 5.4, 1.5, 20, 1.0]]},
]

const GALLERIES := [
	{"id": "bend", "rows": [
		"#####..#",
		"###....#",
		"##.....#",
		"##....##",
		"##..####"],
		"way": [Vector2(3.1, 3.7), Vector2(4.1, 2.5), Vector2(5.4, 1.5)], "stop": Vector2(4.1, 2.5),
		"pools": [[3.4, 1.9, 1.8]], "pieces": [["cart_wreck", 5.3, 2.7, 200, 1.0]]},
	{"id": "switchback", "rows": [
		"##..######",
		"##....####",
		"##......##",
		"####....##",
		"######..##"],
		"way": [Vector2(6.8, 3.6), Vector2(5.6, 2.6), Vector2(4.0, 1.8), Vector2(3.1, 1.0)], "stop": Vector2(5.4, 2.5),
		"pools": [[7.2, 2.6, 1.7], [3.0, 2.4, 1.5]], "pieces": [["cart", 6.9, 2.5, 30, 1.0]]},
	{"id": "island", "rows": [
		"####..####",
		"##......##",
		"##..##..##",
		"##......##",
		"##......##",
		"####..####"],
		"way": [Vector2(4.7, 4.9), Vector2(3.6, 4.0), Vector2(3.0, 2.9), Vector2(3.2, 1.9), Vector2(4.4, 1.2)], "stop": Vector2(3.8, 4.1),
		"pools": [[7.2, 1.7, 2.2], [6.6, 4.4, 1.5]], "pieces": [["cart_wreck", 6.4, 3.6, 130, 1.0], ["ribs", 7.0, 2.4, 70, 1.0]]},
	{"id": "timbered", "rows": [
		"##..######",
		"##...#####",
		"##......##",
		"###.....##",
		"####...###",
		"#####..###"],
		"way": [Vector2(5.8, 5.0), Vector2(5.4, 3.8), Vector2(4.6, 2.7), Vector2(3.4, 1.8)], "stop": Vector2(4.9, 3.0),
		"pools": [[7.2, 2.5, 1.8]], "pieces": [["hoist", 6.9, 2.6, -20, 0.9]]},
]

## Bad ground (step 460): a passage two cells wide with hazards laid right across the beetle's road, one band to each of `bands` (its middle).
## Only a hazard cave has one, after its first stop. The road runs straight north through a band, bands lie 1.4 cells or more apart, and the
## first is 1.4 cells in: the frame that marks the way in stands before it. test_step460 checks each can be crossed in the lamp's light.
const GAUNTLETS := [
	{"id": "throat", "rows": [
		"##..##",
		"##..##",
		"##..##",
		"##..##",
		"##..##",
		"##..##",
		"##..##",
		"##..##",
		"##..##"],
		"way": [Vector2(3.0, 7.4), Vector2(3.0, 4.4), Vector2(3.0, 1.4)], "pools": [], "pieces": [],
		"bands": [Vector2(3.0, 7.4), Vector2(3.0, 5.9), Vector2(3.0, 4.4), Vector2(3.0, 2.9), Vector2(3.0, 1.4)]},
	{"id": "dogleg", "rows": [
		"####..##",
		"####..##",
		"####..##",
		"##....##",
		"##....##",
		"##..####",
		"##..####",
		"##..####",
		"##..####"],
		"way": [Vector2(3.0, 7.5), Vector2(3.0, 5.4), Vector2(3.4, 4.4), Vector2(4.6, 3.6), Vector2(5.0, 2.7), Vector2(5.0, 1.0)], "pools": [], "pieces": [],
		"bands": [Vector2(3.0, 7.5), Vector2(3.0, 6.0), Vector2(5.0, 2.4), Vector2(5.0, 1.0)]},
	{"id": "chicane", "rows": [
		"##..####",
		"##..####",
		"##..####",
		"##....##",
		"##....##",
		"####..##",
		"####..##",
		"##....##",
		"##....##",
		"##..####",
		"##..####",
		"##..####",
		"##..####"],
		"way": [Vector2(3.0, 11.5), Vector2(3.0, 9.6), Vector2(3.4, 8.4), Vector2(4.6, 7.6), Vector2(5.0, 6.7), Vector2(5.0, 5.3), Vector2(4.6, 4.4),
			Vector2(3.4, 3.6), Vector2(3.0, 2.7), Vector2(3.0, 1.0)], "pools": [], "pieces": [],
		"bands": [Vector2(3.0, 11.5), Vector2(3.0, 10.0), Vector2(5.0, 6.0), Vector2(3.0, 2.4), Vector2(3.0, 1.0)]},
]

const CAVERNS := [
	{"id": "flooded", "rows": [
		"#########..##",
		"###ppp###..##",
		"##pppp#p...##",
		"##ppppppp..##",
		"###pppp...###",
		"#######...###",
		"#######..####"],
		"way": [Vector2(8.4, 5.1), Vector2(9.2, 3.7), Vector2(9.9, 2.4), Vector2(10.0, 1.2)], "stop": Vector2(9.0, 4.0),
		"pools": [[4.1, 3.1, 5.6], [6.1, 4.1, 3.4], [5.0, 1.9, 2.6], [7.5, 2.9, 3.1], [7.9, 3.9, 1.9]],
		"pieces": [["hoist", 4.4, 2.7, 24, 1.25], ["cart", 10.65, 2.6, 8, 1.0], ["planks", 7.0, 3.75, 82, 1.2], ["planks", 6.0, 3.5, 66, 1.2],
			["column", 5.5, 3.1, 20, 1.15], ["ribs", 3.6, 4.0, 120, 1.5]]},
	{"id": "pillars", "rows": [
		"#####..#####",
		"##........##",
		"##..#..#..##",
		"##........##",
		"##..#..#..##",
		"##........##",
		"#####..#####"],
		"way": [Vector2(5.9, 5.5), Vector2(5.8, 4.2), Vector2(6.2, 2.7), Vector2(6.0, 1.3)], "stop": Vector2(5.9, 3.7),
		"pools": [[8.9, 1.6, 2.6], [3.0, 5.2, 2.4], [9.2, 4.2, 1.6]],
		"pieces": [["column", 3.2, 2.4, 15, 1.1], ["column", 8.9, 3.7, 60, 1.2], ["ribs", 3.0, 3.6, 110, 1.2], ["cart_wreck", 8.6, 5.4, 160, 1.0]]},
	{"id": "fallen", "rows": [
		"##..########",
		"##......####",
		"###......###",
		"###.......##",
		"##.......###",
		"##....######",
		"####..######"],
		"way": [Vector2(5.0, 5.4), Vector2(5.8, 4.2), Vector2(5.6, 2.9), Vector2(4.3, 1.8), Vector2(3.2, 1.1)], "stop": Vector2(5.8, 3.8),
		"pools": [[8.6, 3.5, 2.4], [3.2, 4.8, 2.0], [6.9, 1.6, 1.6]],
		"pieces": [["ribs", 8.3, 3.0, 40, 1.5], ["column", 4.0, 3.4, 0, 1.1], ["cart", 3.0, 5.3, 100, 1.0], ["column", 7.6, 4.3, 30, 0.9]]},
	{"id": "causeway", "rows": [
		"######..####",
		"##pp....pp##",
		"##pppp..pp##",
		"##ppp..ppp##",
		"##pp..pppp##",
		"###p....p###",
		"####..######"],
		"way": [Vector2(5.1, 5.3), Vector2(5.2, 4.3), Vector2(6.0, 3.2), Vector2(6.9, 2.1), Vector2(7.0, 1.2)], "stop": Vector2(6.0, 3.2),
		"pools": [[3.2, 2.4, 4.6], [9.0, 3.6, 4.8], [9.0, 1.7, 3.0], [3.1, 4.4, 2.8]],
		"pieces": [["planks", 4.2, 3.4, 80, 1.2], ["planks", 7.9, 3.0, 96, 1.2], ["column", 3.2, 1.9, 25, 1.15], ["ribs", 8.9, 4.2, 200, 1.4],
			["column", 9.2, 2.6, 70, 1.0]]},
]

const WORKINGS := [
	{"id": "cache", "rows": [
		"###..##########",
		"###..##kkk#####",
		"##...##kkk#####",
		"##..####c######",
		"##..####s###dd#",
		"##..ssssssssdd#",
		"##...#######d##",
		"###..##########"],
		"way": [Vector2(3.4, 6.2), Vector2(3.0, 4.8), Vector2(3.1, 3.2), Vector2(3.8, 1.8)],
		"pools": [[2.8, 2.5, 1.5], [12.8, 5.2, 1.7], [8.4, 5.5, 1.3]], "pieces": [["ribs", 8.2, 1.9, 70, 1.1]]},
	{"id": "loop", "rows": [
		"####..#######",
		"####..sssd###",
		"####..##sdd##",
		"###...##ssd##",
		"###..ssss####",
		"###..########"],
		"way": [Vector2(4.1, 4.2), Vector2(4.5, 3.0), Vector2(5.0, 1.8)],
		"pools": [[9.8, 2.4, 1.8], [3.8, 3.6, 1.3]], "pieces": [["ribs", 9.6, 2.9, 40, 1.0]]},
	{"id": "vault", "rows": [
		"######..###",
		"#kkk##..###",
		"#kkk##..###",
		"##c##...###",
		"##sssss.###",
		"##ddd...###",
		"#####..####"],
		"way": [Vector2(6.1, 5.4), Vector2(6.6, 4.3), Vector2(6.9, 3.0), Vector2(7.0, 1.4)],
		"pools": [[3.0, 5.3, 1.7], [5.9, 3.5, 1.2]], "pieces": [["ribs", 1.9, 1.9, 110, 1.0]]},
	{"id": "twin", "rows": [
		"#######..#######",
		"###dd##..#######",
		"##dddsss.###dd##",
		"###dd##..ssssdd#",
		"#######..###dd##",
		"#######..#######"],
		"way": [Vector2(8.1, 4.2), Vector2(8.0, 2.8), Vector2(7.95, 1.4)],
		"pools": [[3.4, 2.6, 2.0], [13.2, 3.5, 1.7]], "pieces": [["column", 3.5, 2.5, 0, 1.0], ["frame", 8.0, 1.2, 0, 1.75]]},
]

const STEADS := [
	{"id": "round", "rows": [
		"#######",
		"#LLLLL#",
		"#LLLLL#",
		"#LLLLL#",
		"#LLLLL#",
		"#LLLLL#",
		"##LLL##",
		"###..##"],
		"way": [Vector2(3.8, 6.9), Vector2(3.5, 5.2)], "stead": Vector2(3.5, 3.7), "chest": Vector2(2.4, 4.6), "portal": Vector2(4.7, 4.7),
		"pools": [[1.8, 2.0, 2.0]], "pieces": [["half_frame", 2.12, 6.1, 90, 1.5], ["half_frame", 4.88, 6.1, -90, 1.5],
			["column", 1.7, 2.3, 0, 1.0], ["column", 5.4, 2.3, 40, 1.0], ["cart", 2.6, 6.55, -30, 1.0]]},
	{"id": "wide", "rows": [
		"#########",
		"###LLL###",
		"##LLLLL##",
		"#LLLLLLL#",
		"#LLLLLLL#",
		"##LLLLL##",
		"###LLL###",
		"###..####"],
		"way": [Vector2(4.2, 6.6), Vector2(4.5, 5.3)], "stead": Vector2(4.5, 3.8), "chest": Vector2(3.4, 4.7), "portal": Vector2(5.7, 4.8),
		"pools": [[1.9, 3.9, 2.2], [7.0, 3.4, 1.6]], "pieces": [["column", 2.2, 3.2, 10, 1.1], ["column", 6.9, 4.4, 50, 1.0], ["ribs", 6.6, 2.7, 200, 1.1]]},
	{"id": "drowned", "rows": [
		"##########",
		"##LLLLL###",
		"#pLLLLLp##",
		"#pLLLLLpp#",
		"#pLLLLLpp#",
		"##LLLLL###",
		"####..####"],
		"way": [Vector2(4.9, 5.6), Vector2(4.6, 4.7)], "stead": Vector2(4.5, 3.4), "chest": Vector2(3.4, 4.3), "portal": Vector2(5.7, 4.4),
		"pools": [[1.4, 3.5, 3.0], [8.0, 3.9, 3.4], [2.6, 1.7, 1.7]], "pieces": [["column", 7.4, 2.6, 30, 1.0], ["column", 1.8, 4.6, 0, 0.9], ["planks", 7.3, 3.9, 90, 1.1]]},
]

## Where a colossus lies (step 474), in a lampstead's place: a hall seven cells by six, square, because the fight's walls are a rectangle; a doorway
## one cell wide that bars close. The lampstead stands by it, out of the fight's way. `lair`: the hall's middle.
const LAIR := {"id": "lair", "rows": [
	"#########",
	"#LLLLLLL#",
	"#LLLLLLL#",
	"#LLLLLLL#",
	"#LLLLLLL#",
	"#LLLLLLL#",
	"#LLLLLLL#",
	"####.####",
	"####..###"],
	"way": [Vector2(4.65, 8.2), Vector2(4.5, 7.6), Vector2(4.3, 6.8), Vector2(3.4, 6.45)], "stead": Vector2(2.3, 6.3), "lair": Vector2(4.5, 4.0),
	"chest": Vector2(3.4, 3.4), "portal": Vector2(5.6, 3.4), "pools": [], "pieces": []}
