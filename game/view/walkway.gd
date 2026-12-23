extends "../core/approach.gd"

const Lens=preload("lens.gd")

const Doors=preload("doors.gd")
const March=preload("march.gd")

static func yard(s: Dictionary, cell: int, station: Vector2) -> PackedVector2Array:
	return through(Lens.pos(cell),Lens.side(s.sites[cell].facing),Doors.entry(s,cell),station)

# At a flag the three waiting places and the hitch run along a rail.
# Join the road over the first half plot rather than walking across grass.
static func approach(spot: Vector2, axis: Vector2, distance: float) -> Vector2:
	var across:=spot.slide(axis.normalized())
	return (spot-across*smoothstep(.02,.32,distance))*(1.-distance)

# One side of the street with rounded bends and no end place.
static func lane(path: Array, u: float, side: float) -> Vector2:
	var length:=path.size()-1
	u=clampf(u,0,length)
	var pose:=March.sample(path,u,.13)
	# Blend the two lane offsets over a full stride. Using the tangent
	# at a very tight bend can send the inside foot backwards.
	var across:=pose.y
	var i:=roundi(u)
	if i>0 and i<length and absf(u-i)<.36:
		var here:=Lens.pos(path[i])
		var before:=(here-Lens.pos(path[i-1])).normalized()
		var after:=(Lens.pos(path[i+1])-here).normalized()
		across=before.lerp(after,smoothstep(-.36,.36,u-i)).orthogonal()
	return pose.origin+across*side

static func link(path: Array, i: int) -> float:
	return Lens.pos(path[i]).distance_to(Lens.pos(path[i+1]))

const Holds=preload("../art/holds.gd")
const Dress=preload("../art/dress.gd")
const CYCLE:=38.
static func cycle(role:int) -> float:
	return Holds.STRIDES[Dress.BASE[role-24] if role>=24 else role]*FOLK_SIZE/2.

# Count whole links before the current one so a bend never resets a step.
static func beat(path:Array,u:float,backwards:=false,stride:=CYCLE) -> int:
	var distance:=0.
	for i in range(mini(ceili(u),path.size()-1)):
		distance+=G.span(path[i],path[i+1])*minf(1.,u-i)
	var frames:=distance*G.EDGE*8./stride
	return posmod(roundi(-frames if backwards else frames),8)

# The distance on the screen from the first plot of a street.
static func covered(path: Array, u: float) -> float:
	var total:=0.
	var i:=0
	while i+1<=u and i<path.size()-1:
		total+=link(path,i)
		i+=1
	if i<path.size()-1:
		total+=(u-i)*link(path,i)
	return total

# The same side of the street as a line of short pieces with the distance
# walked up to each, so that the inside of a sharp bend is walked as
# evenly as the outside. Roads change rarely; their lines are kept.
const PIECES:=16
static var curves:={}
static var curves_turn:=0
static func curve(path: Array, side: float) -> Array:
	if curves_turn!=Lens.turn or curves.size()>2000:
		curves.clear()
		curves_turn=Lens.turn
	var known:Array=curves.get([path,side],[])
	if known:return known
	var points:=PackedVector2Array([lane(path,0.,side)])
	var lengths:=PackedFloat32Array([0.])
	for i in range(1,PIECES*(path.size()-1)+1):
		var point:=lane(path,float(i)/PIECES,side)
		lengths.append(lengths[-1]+point.distance_to(points[-1]))
		points.append(point)
	known=[points,lengths]
	curves[[path.duplicate(),side]]=known
	return known

static func at(line: Array, distance: float) -> Vector2:
	var points:PackedVector2Array=line[0]
	var lengths:PackedFloat32Array=line[1]
	var i:=clampi(lengths.bsearch(distance),1,points.size()-1)
	var piece:=lengths[i]-lengths[i-1]
	return points[i-1].lerp(points[i],clampf((distance-lengths[i-1])/piece,0.,1.)) if piece>0. else points[i]

# As in Settlers II a building's plot lies behind its door. Whoever walks
# in or out is on the street for the part up to the sill and inside for
# the rest of the link. This is that rest, in pixels.
static func room(s: Dictionary, cell: int, road: int) -> float:
	var b: Dictionary=s.sites.get(cell,{})
	if b.is_empty() or not b.ready or b.closing:return 0.
	return minf(Doors.entry(s,cell).length(),.5*Lens.pos(cell).distance_to(Lens.pos(road)))

# The one link of a doorstep has its helper waiting halfway along it.
static func rooms(s: Dictionary, path: Array) -> Vector2:
	return Vector2.ZERO if path.size()<3 else Vector2(room(s,path[0],path[1]),room(s,path[-1],path[-2]))

static func inside(path: Array, u: float, hidden: Vector2) -> bool:
	if hidden==Vector2.ZERO:return false
	var c:=covered(path,u)
	return c<hidden.x or covered(path,path.size()-1)-c<hidden.y

# Allocate the whole step to the actual route from one pair of feet to
# the other, less what is walked behind a door at either end.
const TURN:=2.5
# At a flag everybody keeps to the road up to its paved place and only
# there turns to the pile.
const PLACE:=.8
static func steady(path: Array, u: float, start: Vector2, end: Vector2, side: float, hidden:=Vector2.ZERO, turns:=Vector2(TURN,TURN)) -> Vector2:
	var length:=path.size()-1
	u=clampf(u,0,length)
	var a:=Lens.pos(path[0])
	var b:=Lens.pos(path[-1])
	var total:=covered(path,length)
	var share:=clampf((covered(path,u)-hidden.x)/(total-hidden.x-hidden.y),0.,1.)
	if length==1:return (a+start).lerp(b+end,share)
	var out:=(Lens.pos(path[1])-a).normalized()
	var back:=(Lens.pos(path[-2])-b).normalized()
	var j0:=maxf(start.dot(out),0.)+turns.x*absf(start.dot(out.orthogonal())-side)
	var j1:=maxf(end.dot(back),0.)+turns.y*absf(end.dot(-back.orthogonal())-side)
	# Join the road on its first segment. A projected diagonal can be
	# half as long after turning. Reaching past the bend cuts the corner.
	j0=minf(j0,link(path,0)*.87)
	j1=minf(j1,link(path,length-1)*.87)
	var line:=curve(path,side)
	var whole:float=line[1][-1]
	var q0:=at(line,j0)
	var q1:=at(line,whole-j1)
	var seg0:=q0.distance_to(a+start)
	var seg1:=q1.distance_to(b+end)
	var own:=seg0+maxf(whole-j0-j1,0.)+seg1
	var w:=share*own
	if w<seg0:
		return (a+start).lerp(q0,w/seg0)
	if w>own-seg1:
		return q1.lerp(b+end,(w-own+seg1)/seg1) if seg1>0. else b+end
	return at(line,j0+w-seg0)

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
		var here:=Lens.pos(path[i])
		var before:=(here-Lens.pos(path[i-1])).normalized()
		var after:=(Lens.pos(path[i+1])-here).normalized()
		across=before.lerp(after,smoothstep(-.36,.36,u-i)).orthogonal()
	var point:=pose.origin+across*side*smoothstep(0,.63,minf(u,v))
	if u<1.:
		point+=approach(start,Lens.pos(path[1])-Lens.pos(path[0]),u) if rails.x else start*(1.-u)
	if v<1.:
		point+=approach(end,Lens.pos(path[-2])-Lens.pos(path[-1]),v) if rails.y else end*(1.-v)
	return point
