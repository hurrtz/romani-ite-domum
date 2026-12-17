extends RefCounted

const G=preload("../core/grid.gd")
const Doors=preload("doors.gd")
const March=preload("march.gd")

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

static func yard(s: Dictionary, cell: int, station: Vector2) -> PackedVector2Array:
	var centre:=G.pos(cell)
	var direction: int=s.sites[cell].facing
	var gate:=Doors.entry(s,cell)
	var points:=PackedVector2Array([centre+gate])
	if gate!=station:
		var side:=G.STEPS.find(direction)
		var end:=side_of(station)
		if side!=end:
			around(points,centre,side,end)
		points.append(centre+station)
	return points

# Leave via the assigned flag side even when the nearest tree or
# outcrop is behind the workshop. Continue round the edge of the yard.
static func trail(s:Dictionary, path:Array, start:Vector2, target:Vector2) -> PackedVector2Array:
	var home:=G.pos(path[0])
	var gate:=Doors.landing(s,path[0])
	var steps:=PackedVector2Array([home+start])
	if start!=gate:steps.append(home+gate)
	around(steps,home,G.STEPS.find(s.sites[path[0]].facing),G.STEPS.find(path[1]-path[0]))
	for i in range(1,path.size()-1):
		steps.append(G.pos(path[i]))
	steps.append(target)
	return steps

# At a flag the three waiting places and the hitch run along a rail.
# Join the road over the first half plot rather than walking across grass.
static func approach(spot: Vector2, axis: Vector2, distance: float) -> Vector2:
	var across:=spot.slide(axis.normalized())
	return (spot-across*smoothstep(.02,.32,distance))*(1.-distance)

# Round no more than a short step at each junction. Lateral passing room
# tapers to zero at either end, so the feet converge on the actual sill.
static func street(path: Array, u: float, start: Vector2, end: Vector2, side: float, rails:=Vector2i.ZERO) -> Vector2:
	var length:=path.size()-1
	u=clampf(u,0,length)
	var v:=length-u
	var pose:=March.sample(path,u,.13)
	# Blend the two lane offsets over a full stride. Using the tangent
	# at a very tight bend can send the inside foot backwards.
	var across:=pose.y
	var i:=roundi(u)
	if i>0 and i<length and absf(u-i)<.36:
		var here:=G.pos(path[i])
		var before:=(here-G.pos(path[i-1])).normalized()
		var after:=(G.pos(path[i+1])-here).normalized()
		across=before.lerp(after,smoothstep(-.36,.36,u-i)).orthogonal()
	var point:=pose.origin+across*side*smoothstep(0,.63,minf(u,v))
	if u<1.:
		point+=approach(start,G.pos(path[1])-G.pos(path[0]),u) if rails.x else start*(1.-u)
	if v<1.:
		point+=approach(end,G.pos(path[-2])-G.pos(path[-1]),v) if rails.y else end*(1.-v)
	return point
