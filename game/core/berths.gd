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
	var lanes := {}
	for cell in s.sites:
		var kind: String = s.sites[cell].kind
		if kind in ["pier","wharf","yard"]:
			lanes[cell] = channel(s,cell,kind == "pier",lanes)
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
	var size: int = s.options["size"]
	var shape:=G.Shores.profile(s.seed,s.options)
	var target := 0.95 if small else 3.6
	var preferred := seaward(s,cell).normalized()
	for i in 32:
		var direction := Vector2.from_angle(i*TAU/32)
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
