class_name SiegeLane
extends RefCounted
## One root-lane of the Gate Siege (GDD 19): a polyline from a Rotbloom maw to the Wardheart, read
## from the field's text map. The maw is the `M` cell; the lane's cells carry its digit ('1'-'4')
## and are taken nearest-first from the maw (a gap of one cell is allowed, where the lane crosses
## the track). The Wardheart ends the line.

## The most cells a lane may skip between two of its digits (the track it crosses).
const MAX_GAP := 2

var id := 1
var points: Array[Vector3] = []
var length := 0.0


static func build(layout: TileLayout, digit: String, maw: Vector2i, heart: Vector3) -> SiegeLane:
	var lane := SiegeLane.new()
	lane.id = int(digit)
	var left := layout.find(digit)
	var at := maw
	lane.points.append(layout.center_v(maw))
	while not left.is_empty():
		var best := -1
		var best_d := INF
		for i in left.size():
			var d := maxi(absi(left[i].x - at.x), absi(left[i].y - at.y))
			if d <= MAX_GAP and d < best_d:
				best_d = d
				best = i
		if best < 0:
			break
		at = left[best]
		left.remove_at(best)
		lane.points.append(layout.center_v(at))
	lane.points.append(Vector3(heart.x, lane.points[0].y, heart.z))
	for i in range(1, lane.points.size()):
		lane.length += Vector2(lane.points[i].x - lane.points[i - 1].x, lane.points[i].z - lane.points[i - 1].z).length()
	return lane


## The index of the lane point closest to `p` (see `rejoin_index`).
func nearest_index(p: Vector3) -> int:
	var best := 0
	var best_d := INF
	for i in points.size():
		var d := Vector2(points[i].x - p.x, points[i].z - p.z).length()
		if d < best_d:
			best_d = d
			best = i
	return best


## Where a walker at `p` takes the lane up again after a hit or a fight: the nearest point, or the next one when it already
## stands past that. Never a point behind it: it would turn round, meet the walker after it head on, and jam the lane (step 437).
func rejoin_index(p: Vector3) -> int:
	var i := nearest_index(p)
	if i < points.size() - 1:
		var on := points[i + 1] - points[i]
		var past := p - points[i]
		if past.x * on.x + past.z * on.z > 0.0:
			return i + 1
	return i


## The point `dist` metres along the lane.
func point_at(dist: float) -> Vector3:
	var left := maxf(dist, 0.0)
	for i in range(1, points.size()):
		var seg := Vector2(points[i].x - points[i - 1].x, points[i].z - points[i - 1].z).length()
		if left <= seg and seg > 0.0:
			return points[i - 1].lerp(points[i], left / seg)
		left -= seg
	return points[points.size() - 1]
