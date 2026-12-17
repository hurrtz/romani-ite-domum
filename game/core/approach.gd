extends RefCounted

const G=preload("grid.gd")

# The four corners of a plot, just inside the boundary. A route from
# the back gate to a front workbench goes round the wall of the house.
const CORNERS:=[Vector2(0,29),Vector2(-58,0),Vector2(0,-29),Vector2(58,0)]

static func side_of(p: Vector2) -> int:
	return (0 if p.x>=0 else 1) if p.y>=0 else (3 if p.x>=0 else 2)

static func around(points: PackedVector2Array, centre: Vector2, first: int, last: int) -> void:
	var turn:=posmod(last-first,4)
	if not turn:return
	var clockwise:=turn==1
	if turn==2:
		# Walk along two edges, choosing the closer first corner.
		var a:=points[-1]-centre
		clockwise=a.distance_squared_to(CORNERS[first])<a.distance_squared_to(CORNERS[posmod(first-1,4)])
	while first!=last:
		points.append(centre+CORNERS[first if clockwise else posmod(first-1,4)])
		first=posmod(first+(1 if clockwise else -1),4)

static func span(points: PackedVector2Array) -> float:
	var length:=0.0
	for i in range(1,points.size()):
		length+=points[i-1].distance_to(points[i])
	return length

static func along(points: PackedVector2Array, ratio: float) -> Vector2:
	var left:=span(points)*clampf(ratio,0,1)
	for i in range(1,points.size()):
		var span:=points[i-1].distance_to(points[i])
		if span>0 and left<=span:
			return points[i-1].lerp(points[i],left/span)
		left-=span
	return points[-1]

static func through(centre:Vector2,direction:int,gate:Vector2,station:Vector2) -> PackedVector2Array:
	var points:=PackedVector2Array([centre+gate])
	if gate!=station:
		var side:=G.STEPS.find(direction)
		var end:=side_of(station)
		if side!=end:
			around(points,centre,side,end)
		points.append(centre+station)
	return points
