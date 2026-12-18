extends RefCounted

const G=preload("../core/grid.gd")
# Pose order is shared with the camera positions in artwork/models/game_cast.py.
enum { DOWN_RIGHT, DOWN_LEFT, UP_RIGHT, UP_LEFT, RIGHT, LEFT, DOWN, UP }
const AXES:=[Vector2(1,1),Vector2(-1,1),Vector2(1,-1),Vector2(-1,-1),
	Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN,Vector2.UP]
const LIMIT:=0.41421356237 # tan(π / 8)

# Choose in the plane of the island. A 45-degree diagonal in that
# plane is only 26.6 degrees on screen. Slopes lift the feet later.
static func of(screen:Vector2) -> int:
	var v:=screen/G.HALF
	if absf(v.y)<absf(v.x)*LIMIT:return LEFT if v.x<0 else RIGHT
	if absf(v.x)<absf(v.y)*LIMIT:return UP if v.y<0 else DOWN
	return diagonal(screen)

static func diagonal(v:Vector2) -> int:
	return int(v.x<0)+2*int(v.y<0)

static func vector(direction:int) -> Vector2:
	return AXES[direction]*G.HALF

static func rear(direction:int) -> bool:
	return direction in [UP_RIGHT,UP_LEFT,UP]
