class_name OrreryCitadel
extends DungeonBase
## Region 4's Orrery Citadel (PLAN-region4 row R4-21, step 333): three wings echoing the sanctums, then the orrery's
## door and an EMPTY arena (R4-22, the Zenith Sovereign, builds the fight on it).
## The arena contract (GDD 09 "The Orrery Citadel"): the room `O` is a square, its centre is ARENA_CENTER_CELL's
## room_center("O") (`arena_center()`); everything is measured from that point.
const ARENA_RADIUS := 30.0        # walkable floor disc (the room is a 13x13-cell square, so the radius touches its walls)
const DAIS_RADIUS := 7.0          # the central dais
const RING_RADII := [12.0, 17.0, 22.0]   # Sun (gold), Moon (silver), Star (white), centre of each ring's band; bands are 3 m wide
const RING_WIDTH := 3.0
const ISLE_EDGE := 26.0           # phase 3: floating isles stand between this radius and ARENA_RADIUS; the cloud sea lies beyond
