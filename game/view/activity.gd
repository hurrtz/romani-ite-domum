extends RefCounted

const G = preload("../core/grid.gd")
const Book = preload("../core/catalog.gd")
const Pen = preload("brush.gd")
const WORKERS := {"quarry":10,"farm":7,"pier":1,"fold":4}

static func seaward(town, cell: int) -> Vector2:
	var direction := Vector2(1,0)
	var best := -1
	for step in G.STEPS:
		var distance := 0
		while distance < 5 and not town.s.land.has(cell+step*(distance+1)):
			distance += 1
		if distance > best:
			direction = G.pos(cell+step) - G.pos(cell)
			best = distance
	return direction

static func dock(cell: int, lane: PackedVector2Array, small: bool) -> PackedVector2Array:
	var home := G.pos(cell)
	var heading := (lane[0]-home).normalized()
	var offset := 16 if small else 40
	return PackedVector2Array([home + heading*23,lane[0]-heading*offset+Vector2(0,-8)])

# Routes for the gathering phase are local to the job. A finished load enters
# the workplace stock before an actual road carrier can take it elsewhere.
static func tour(town, cell: int, lane := PackedVector2Array()) -> PackedVector2Array:
	var home := G.pos(cell)
	var kind: String = town.s.sites[cell].kind
	var points := PackedVector2Array()
	if kind == "pier":
		if lane.is_empty():
			lane = channel(town,cell,true)
		return dock(cell,lane,true)
	elif kind == "fold":
		points.append(home + Vector2(-14,10))
		points.append(home + Vector2(18,9))
	elif kind == "farm":
		points.append(home + Vector2(2,15))
		for step in G.STEPS:
			if town.open_land.has(cell+step) and not town.s.roads.has(cell+step):
				points.append(G.pos(cell+step) + Vector2(0,12))
				break
	elif Book.RESOURCE.has(kind):
		var shortest := []
		for dest in G.near(cell,3.1):
			if town.s.land.get(dest) != Book.RESOURCE[kind]:
				continue
			var path := G.path(cell,dest,town.open_land)
			if not path.is_empty() and (shortest.is_empty() or path.size() < shortest.size()):
				shortest = path
		for n in shortest:
			points.append(G.pos(n))
		if points.size() > 1:
			var diff := points[1]-home
			points[0] = home + Vector2(signf(diff.x)*21,signf(diff.y)*12)
			var toward := (points[-2]-points[-1]).normalized()
			points[-1] += Vector2(toward.x*19,12)
	if points.size() < 2:
		points = PackedVector2Array([home+Vector2(-12,10),home+Vector2(12,21)])
	return points

static func worker(town, cell: int, path: PackedVector2Array, alpha: float) -> Array:
	var site: Dictionary = town.s.sites[cell]
	var phase: float = (site.progress + town.STEP * town.rate(site.kind) * alpha) / town.work_seconds(site)
	var amount := clampf(minf(phase,1.0-phase)*(10.0 if site.kind=="pier" else 3.2),0.0,1.0)
	var pos := amount * (path.size()-1)
	var j := mini(floori(pos),path.size()-2)
	var point := path[j].lerp(path[j+1],pos-j)
	var direction := (path[j+1]-path[j]).normalized()
	if phase > 0.68:
		direction *= -1.0
	return [point.y+2,"work",point,site.kind,direction,phase]

static func embarked(phase: float) -> bool:
	# Round at animation boundaries so the pier and boat always agree.
	var hundredths := snappedf(phase*100.0,0.0001)
	return hundredths>10.0 and hundredths<90.0

static func draw_worker(on: Node2D, obj: Array, t: float) -> void:
	var p: Vector2 = obj[2]
	var kind: String = obj[3]
	var v: Vector2 = obj[4]
	var phase: float = obj[5]
	if kind=="pier" and embarked(phase):
		return
	var busy := phase >= 0.3125 and phase <= 0.6875
	var side := signf(v.x)
	var angle := (1 if v.x<0 else 0) + (2 if v.y<0 and not busy else 0)
	var frame := int(t * (6 if busy else 12)) % 8
	on.draw_line(p-Vector2(5,0),p+Vector2(5,0),Color("2d242567"),3)
	var pose := Pen.Pose.WALK
	if busy:
		pose = Pen.Pose.STRIKE if kind == "quarry" else Pen.Pose.STIR
	elif phase > 0.6875:
		pose = Pen.Pose.LADEN
	Pen.person(on,on.model.s.get("culture",0),WORKERS[kind],angle,pose,frame,p)
	if phase>0.6875:
		Pen.cargo(on,Book.RECIPES[kind].out,p,v,frame)
	elif busy:
		var hand := p+Vector2(4*side,-11)
		var tint := Color("e1e3cc") if kind in ["quarry","fold"] else Color("f4c664")
		for i in 4:
			var age := fmod(t*1.3+i*0.25,1.0)
			var debris := Vector2(side*(8.0+age*7),2.0+age*9.0-sin(age*PI)*7.0)
			on.draw_rect(Rect2((hand+debris).round(),Vector2(2,2)),Color(tint,1.0-age))

static func harbour(town) -> Dictionary:
	# Berths keep a stable order even if the player adds a neighbouring yard.
	var lanes := {}
	for cell in town.s.sites:
		var kind: String = town.s.sites[cell].kind
		if kind in ["pier","wharf","yard"]:
			lanes[cell] = channel(town,cell,kind == "pier",lanes)
	return lanes

static func clearance(town, origin: Vector2, dest: Vector2, small: bool, lanes: Dictionary) -> float:
	var scale := Vector2(1.0,1.65)
	var cost := 0.0
	for other in lanes:
		var lane: PackedVector2Array = lanes[other]
		var ends := Geometry2D.get_closest_points_between_segments(origin*scale,dest*scale,
			lane[0]*scale,(lane[0]+lane[1])*scale)
		var width := (45 if small else 78) + (45 if town.s.sites[other].kind == "pier" else 78)
		cost += maxf(0,width-ends[0].distance_to(ends[1]))*0.12
	return cost

# Sample water under the whole hull instead of using the grid's first empty
# neighbour. The beach extends past the last buildable cell.
static func channel(town,cell: int, small := false, lanes := {}) -> PackedVector2Array:
	var p := G.offset(cell)
	var best := -INF
	var result := PackedVector2Array()
	var side := G.unproject(Vector2(31 if small else 63,0))
	var target := 0.95 if small else 3.6
	var preferred := seaward(town,cell).normalized()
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
			var level := maxf(G.elevation(spot,town.s.seed),maxf(
				G.elevation(spot-side,town.s.seed),G.elevation(spot+side,town.s.seed)))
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
			score -= clearance(town,origin,origin+projected*reach,small,lanes)
		if score > best:
			best = score
			result = PackedVector2Array([G.pos(cell)+projected*berth,projected*reach])
	if result.is_empty():
		var out := seaward(town,cell)
		return PackedVector2Array([G.pos(cell)+out*2.0,out*3.0])
	return result

static func cargo(town, cell: int, since: float) -> Array:
	if since >= 0.0 and since < 5.0 and town.s.orders>0:
		return Book.ORDERS[(town.s.orders-1)%Book.ORDERS.size()].cargo.keys()
	if since < 8.0 or not town.s.sites.has(cell):
		return []
	var b: Dictionary = town.s.sites[cell]
	var current: Array = town.order().cargo.keys()
	var units := clampi(floori(current.size()*b.progress/town.work_seconds(b)+0.47),0,current.size())
	return current.slice(0,units)

static func sailing(town, cell: int, elapsed: float, route := PackedVector2Array()) -> Array:
	if route.is_empty():
		route = channel(town,cell)
	var out := route[1]
	var since: float = elapsed-town.s.get("last_sailing",-300)*town.STEP
	var sail := clampf(minf(since,10.0-since)*0.20,0.0,1.0)
	var point := route[0] + out * (0.8*sail)
	point += Vector2(3.0*cos(elapsed),sin(elapsed*1.4)*2.0)
	var worked: float = town.s.sites.get(cell,{}).get("progress",0.0)
	var moored: bool = worked > 0.0 and worked < 9.6 and since>=9.6
	return [point.y,"boat",point,1.0-smoothstep(0.65,1.0,sail),out.normalized(),sail,since>5.0 and since<10.0,moored,cargo(town,cell,since)]

static func skylark(town, cell: int, elapsed: float, route := PackedVector2Array()) -> Array:
	var stage: int = town.s.sites[cell].stage
	var age := maxf(0.0,elapsed-town.s.get("launch_tick",town.s.tick)*town.STEP) if town.s.has("launch_tick") else 0.0
	if stage == 0 or age >= 22.0:
		return []
	if route.is_empty():
		route = channel(town,cell)
	var out := route[1]
	var travel := smoothstep(0.0,25.0,age)
	var point := route[0] + out * travel
	point += Vector2(roundf(2.0*sin(elapsed)),roundf(1.7*cos(elapsed*1.6)))
	return [point.y,"skylark",point,stage,out,1.0-smoothstep(14.0,22.0,age),travel]
