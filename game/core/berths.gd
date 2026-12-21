extends RefCounted

const G=preload("grid.gd")
const Approach=preload("approach.gd")

static func seaward(s:Dictionary, cell: int) -> Vector2:
	var direction := Vector2(1,0)
	var best := -1
	for step in G.STEPS:
		var distance := 0
		while distance < 5 and not s.land.has(cell+step*(distance+1)):
			distance += 1
		if distance > best:
			direction = G.pos(cell+step) - G.pos(cell)
			best = distance
	return direction

static func harbour(s:Dictionary) -> Dictionary:
	# Berths keep a stable order even if the player adds a neighbouring yard.
	# The fisher fishes from the shore as in Settlers II; his hut has no
	# berth of its own.
	var lanes := {}
	for cell in s.sites:
		var kind: String = s.sites[cell].kind
		if kind in JOBS:
			lanes[cell] = channel(s,cell,false,lanes)
	return lanes

static func clearance(s:Dictionary, origin: Vector2, dest: Vector2, small: bool, lanes: Dictionary) -> float:
	var scale := Vector2(1.0,1.65)
	var cost := 0.0
	for other in lanes:
		var lane: PackedVector2Array = lanes[other]
		var ends := Geometry2D.get_closest_points_between_segments(origin*scale,dest*scale,
			lane[0]*scale,(lane[0]+lane[1])*scale)
		var width := (45 if small else 78) + (45 if s.sites[other].kind == "pier" else 78)
		cost += maxf(0,width-ends[0].distance_to(ends[1]))*0.12
	return cost

# Sample water under the whole hull instead of using the grid's first empty
# neighbour. The beach extends past the last buildable cell.
static func channel(s:Dictionary,cell: int, small := false, lanes := {}) -> PackedVector2Array:
	var p := G.offset(cell)
	var best := -INF
	var result := PackedVector2Array()
	var side := G.unproject(Vector2(31 if small else 63,0))
	var size:=G.Options.chart(s)
	var shape:=G.Shores.profile(s.seed,s.options)
	var target := 0.95 if small else 3.6
	var preferred := seaward(s,cell).normalized()
	for i in 32:
		# Evenly spaced bearings on the ground, one edge long.
		var direction := G.lattice(Vector2.from_angle(i*TAU/32))
		var projected := G.project(direction)
		var berth := 0.0
		var distance := 0.0
		var reach := 0.0
		for k in range(3 if small else 6,35):
			distance = k*0.2
			var separation := (projected*distance).abs()
			if small:
				if separation.x < 62 and separation.y < 66:
					continue
			elif separation.x < 104 and separation.y < 124 and separation.x + separation.y < 155:
				continue
			var spot := p + direction*distance
			var level := maxf(G.elevation(spot,s.seed,size,shape),maxf(
				G.elevation(spot-side,s.seed,size,shape),G.elevation(spot+side,s.seed,size,shape)))
			if level < -0.22:
				if berth == 0.0:
					berth = distance
				reach = distance-berth
				if reach >= target:
					break
			elif berth > 0.0:
				break
		if berth == 0:
			continue
		var score := minf(target,reach)*4.0 - berth + projected.length()*0.004
		if small:
			score -= (projected*berth).length()*.028
			score -= (projected.normalized()-preferred).length()*2.5
		if not lanes.is_empty():
			var origin := G.pos(cell)+projected*berth
			score -= clearance(s,origin,origin+projected*reach,small,lanes)
		if score > best:
			best = score
			result = PackedVector2Array([G.pos(cell)+projected*berth,projected*reach])
	if result.is_empty():
		var out := seaward(s,cell)
		return PackedVector2Array([G.pos(cell)+out*2.0,out*3.0])
	return result

# The pier belongs to this plot. It does not create road sections, flag
# capacity or a second entrance. A crew must pass through the street door.
const JOBS := ["wharf","yard"]
const PLACES := {"wharf":[24,-32],"yard":[39,1,-37]}
static var _surveys := {}

# Both the hull and the workers use one survey. Only the terrain and the
# ordered list of coastal berths affect it. Never retain a settlement here.
static func survey(s:Dictionary,turn:=0) -> Dictionary:
	var key:=[turn,s.seed,G.Options.chart(s),s.options.get("landscape",0)]
	for cell in s.sites:
		var kind:String=s.sites[cell].kind
		if kind in JOBS:key.append(Vector2i(cell,JOBS.find(kind)))
	if _surveys.has(key):return _surveys[key]
	var lanes:=harbour(s)
	if turn:
		for lane in lanes.values():
			lane[0]=G.reorient(lane[0],turn)
			lane[1]=G.reorient(lane[1],turn)
	var docks:={}
	for cell in lanes:
		var kind:String=s.sites[cell].kind
		if kind in JOBS:docks[cell]=pier(cell,kind,lanes[cell],turn)
	if _surveys.size()>=8:_surveys.erase(_surveys.keys().front())
	_surveys[key]={"lanes":lanes,"docks":docks}
	return _surveys[key]

# In the side view a mast stands upright and a ship's rail recedes at
# 0.49 * tan(0.5). Leave a clear gangway around its stern, even on a
# beach where the channel runs directly towards the player.
static func pier(cell:int,kind:String,lane:PackedVector2Array,turn:=0) -> Dictionary:
	var direction:=Vector2(-1 if lane[1].x<0 else 1,-1 if lane[1].y<0 else 1)
	var along:=direction*Vector2(1,.49*tan(.5))
	var centre:=lane[0]+Vector2(0,19)
	var reach:=68. if kind=="yard" else 55.
	var stern:=centre-along*reach
	var home:=G.pos(cell,turn)
	var delta:=stern-home
	var radius:=absf(delta.x)+2.*absf(delta.y)
	var start:=home+delta*(minf(57.,radius*.74)/maxf(1.,radius))
	var places:=PackedVector2Array()
	for u in PLACES[kind]:
		places.append(centre+along*u)
	return {"planks":PackedVector2Array([start,stern,centre+along*(reach-13.)]),
		"places":places,"axis":along,"centre":centre,"berth":lane[0]}

static func path(s:Dictionary,cell:int,seat:int,gate:Vector2,turn:=0) -> PackedVector2Array:
	var jetty:Dictionary=survey(s,turn).docks[cell]
	var planks:PackedVector2Array=jetty.planks
	var home:=G.pos(cell,turn)
	var directions:=Approach.through(home,G.side(s.sites[cell].facing,turn),gate,planks[0]-home)
	directions.append(planks[1])
	directions.append(jetty.places[seat])
	return directions

# The final leg includes flag to threshold, a moment indoors and the
# length of the planked walk. The ordinary fractional position can be
# reversed midway or saved without a separate timer or a new save field.
static func ticks(s:Dictionary,p:Dictionary) -> float:
	var gate:=Approach.entry(s,p.site)
	return Approach.ticks(s,p.site,path(s,p.site,p.seat,gate))
