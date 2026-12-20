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
const CYCLE:=38.
static func cycle(culture:int,role:int) -> float:
	if Holds.LOOKS[culture]!=0:return CYCLE
	return Holds.AURELIA_STRIDES[role]*FOLK_SIZE/2.

# Count whole links before the current one so a bend never resets a step.
static func beat(path:Array,u:float,backwards:=false,stride:=CYCLE) -> int:
	var distance:=0.
	for i in range(mini(ceili(u),path.size()-1)):
		distance+=G.span(path[i],path[i+1])*minf(1.,u-i)
	var frames:=distance*G.HALF.x*sqrt(2.)*8./stride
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

# Move a position along the street by a distance on the screen.
static func advance(path: Array, u: float, distance: float) -> float:
	var length:=path.size()-1
	while distance>0. and u<length:
		var i:=mini(floori(u),length-1)
		var room:=(i+1.-u)*link(path,i)
		if distance<room:
			return u+distance/link(path,i)
		distance-=room
		u=i+1.
	while distance<0. and u>0.:
		var i:=maxi(ceili(u)-1,0)
		var room:=(u-i)*link(path,i)
		if -distance<room:
			return u+distance/link(path,i)
		distance+=room
		u=float(i)
	return u

# Allocate the whole step to the actual route from one pair of feet to
# the other. A short approach ends at the sill on the last tick.
const TURN:=2.5
static func steady(path: Array, u: float, start: Vector2, end: Vector2, side: float) -> Vector2:
	var length:=path.size()-1
	u=clampf(u,0,length)
	var a:=Lens.pos(path[0])
	var b:=Lens.pos(path[-1])
	if length==1:return (a+start).lerp(b+end,u)
	var out:=(Lens.pos(path[1])-a).normalized()
	var back:=(Lens.pos(path[-2])-b).normalized()
	var j0:=maxf(start.dot(out),0.)+TURN*absf(start.dot(out.orthogonal())-side)
	var j1:=maxf(end.dot(back),0.)+TURN*absf(end.dot(-back.orthogonal())-side)
	# Join the road on its first segment. A projected diagonal can be
	# half as long after turning. Reaching past the bend cuts the corner.
	j0=minf(j0,link(path,0)*.87)
	j1=minf(j1,link(path,length-1)*.87)
	var total:=covered(path,length)
	var q0:=lane(path,advance(path,0.,j0),side)
	var q1:=lane(path,advance(path,length,-j1),side)
	var seg0:=q0.distance_to(a+start)
	var seg1:=q1.distance_to(b+end)
	var own:=seg0+(total-j0-j1)+seg1
	var w:=covered(path,u)*own/total
	if w<seg0:
		return (a+start).lerp(q0,w/seg0)
	if w>own-seg1:
		return q1.lerp(b+end,(w-own+seg1)/seg1) if seg1>0. else b+end
	return lane(path,advance(path,0.,j0+w-seg0),side)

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
