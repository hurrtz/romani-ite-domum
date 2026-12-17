extends RefCounted

const Pen = preload("brush.gd")
const G = preload("../core/grid.gd")
const Book = preload("../core/catalog.gd")
const March = preload("march.gd")
const Haul = preload("hauling.gd")
const Leaves = preload("../art/doors_atlas.gd")
const Sills = Pen.Measurements.DOORS

# Each visible gate has its own row of leaves. Reuse its measured
# threshold for the approaching porter, the outdoor job and the household.
static func list(culture: int, kind: String) -> Array:
	return Sills.get(Pen.key(culture,kind),[])

static func place(culture: int, kind: String, seat := 0) -> Vector3i:
	var doors := list(culture,kind)
	assert(not doors.is_empty())
	if doors.size()==1:
		return doors.front()
	return doors.back() if seat==0 else doors.front()

static func threshold(culture: int, kind: String, seat := 0) -> Vector2:
	var gate := place(culture,kind,seat)
	return Vector2(gate.x,gate.y)

static func approach(nearby: Dictionary, town, person: Dictionary, point: Vector2, alpha: float) -> void:
	var path:=Haul.track(person)
	var u:=Haul.along(person,alpha)*(path.size()-1)
	for i in [0,-1]:
		var d:=u if i==0 else path.size()-1-u
		if d>=.55:continue
		var cell:int=path[i]
		var b:Dictionary=town.s.sites.get(cell,{})
		if not b or not b.ready or b.closing: continue
		var level:=1.-smoothstep(.06,.55,d)
		for door in list(town.s.culture,b.kind):
			var spot:=G.pos(cell)+Vector2(door.x,door.y)
			if spot.distance_squared_to(point)<37*37:
				var key:=Vector2i(cell,door.z)
				nearby[key]=maxf(level,nearby.get(key,0.0))

static func outdoors(sim, b: Dictionary, i: int, alpha: float) -> float:
	var until: int = sim.next_meal(b,i)
	if until<=sim.s.tick or b.paused or b.closing:
		return -1.0
	var idle:=0
	for id in b.get("family",[]):
		if sim.s.people[id].phase=="idle":
			idle+=1
	if idle<=i: return -1.0
	return (sim.s.tick+alpha+sim.SUPPER-until)*sim.STEP

static func goes_inside(cell: int, i: int) -> float:
	return 19.0+posmod(cell+5*i,13)

static func crossing(t: float) -> float:
	return smoothstep(0,.27,t)-smoothstep(.58,1.02,t)

static func distance(guard: Dictionary, alpha: float, surface: Dictionary) -> float:
	var i:=floori(guard.position)
	var cost:=G.time_cost(guard.path[i],guard.path[i+1],surface)
	return guard.position+alpha/cost

# A moving guard uses the first and last edges. A party can be several
# files long, so leave more room before closing the gate behind them.
static func sentries(s: Dictionary, cell: int, alpha: float) -> float:
	var level := 0.0
	for g in s.guards:
		if g.path.is_empty() or (g.path.front()!=cell and g.path.back()!=cell):
			continue
		var d := distance(g,alpha,s.paving)
		if g.path.back()==cell:
			d=g.path.size()-1-d
		level=maxf(level,smoothstep(0,.16,d)-smoothstep(.59,.96,d))
	var mission: Dictionary=s.mission
	if mission.get("post")==cell and mission.stage in ["out","back"]:
		var d:=March.distance(mission,alpha)
		level=maxf(level,smoothstep(0,.14,d)-smoothstep(.95,1.58,d))
	return level

static func visit(sim, cell: int, alpha: float, door: Vector3i) -> float:
	var b: Dictionary = sim.s.sites[cell]
	if b.closing or not b.ready:
		return 0.0
	var level := 0.0
	if b.kind in Book.GARRISONS or b.kind=="hall":
		return sentries(sim.s,cell,alpha)
	if b.kind in Book.HOMES:
		for i in Book.HOMES[b.kind]:
			if place(sim.s.culture,b.kind,i)!=door:
				continue
			var t := outdoors(sim,b,i,alpha)
			level=maxf(level,crossing(t))
			level=maxf(level,crossing(goes_inside(cell,i)-t))
	elif b.has("hunt") or b.has("tending") or b.has("harvest"):
		var t: float = b.progress
		if not b.paused and sim.connected(cell):
			t += alpha*sim.STEP*sim.rate(b.kind)
		var remaining: float = sim.work_seconds(b)-t
		if b.has("harvest"):
			return maxf(crossing(t*1.6),crossing(remaining*1.45))
		return maxf(crossing(t),crossing(remaining))
	return level

static func draw(on, cell: int, p: Vector2, kind: String) -> void:
	for gate in list(on.model.s.culture,kind):
		var level := visit(on.model,cell,on.fraction,gate)
		level = maxf(level,on.arrivals.get(Vector2i(cell,gate.z),0.0))
		var frame := roundi(level*8)
		if frame>0:
			var point := p+Vector2(gate.x,gate.y)
			Pen.Frames.draw(on,Leaves,gate.z*8+frame-1,point)
