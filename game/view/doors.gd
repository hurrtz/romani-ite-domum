extends RefCounted

const Lens=preload("lens.gd")

const Approach = preload("../core/approach.gd")
const Pen = preload("brush.gd")
const G = preload("../core/grid.gd")
const Book = preload("../core/catalog.gd")
const Party = preload("../core/expedition.gd")
const Haul = preload("hauling.gd")
const Leaves = preload("../art/doors_atlas.gd")
const Sills = Pen.Measurements.DOORS

# Each visible gate has its own row of leaves. Reuse its measured
# threshold for the approaching porter, the outdoor job and the household.
static func list(culture: int, kind: String) -> Array:
	return Sills.get(Pen.key(culture,kind),[])

static func place(culture: int, kind: String) -> Vector3i:
	var doors := list(culture,kind)
	assert(doors.size()==1)
	return doors.front()

# One entrance even on a terrace. A rear sill sits behind the elevation.
# A shed without a door still has a specific opening into its work yard.
static func entry(s: Dictionary, cell: int) -> Vector2:
	return Approach.entry(s,cell,Lens.turn)

# Resource workers unload on the edge of this plot, beside the flag.
static func landing(s: Dictionary, cell: int) -> Vector2:
	return Approach.landing(s,cell,Lens.turn)

static func open_gate(on, cell: int, level: float) -> void:
	if level<=0.:return
	var s: Dictionary=on.model.s
	var b: Dictionary=s.sites.get(cell,{})
	if b.is_empty() or not b.ready or not list(s.culture,b.kind): return
	var key:=Vector2i(cell,place(s.culture,b.kind).z)
	on.arrivals[key]=maxf(level,on.arrivals.get(key,0.0))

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
			var spot:=Lens.pos(cell)+entry(town.s,cell)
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

# One idle household member can take the first seat with sewing or a
# book between deliveries. Keep the table free for a real supper.
static func leisure(sim,cell:int,b:Dictionary,alpha:float) -> float:
	var deadline:int=sim.next_meal(b,0)
	if deadline>sim.s.tick or b.paused or b.closing:return -1.
	var since:int=sim.s.tick
	for id in b.get("family",[]):
		var member:Dictionary=sim.s.people[id]
		if member.phase=="idle":since=mini(since,member.since)
	var elapsed:float=(sim.s.tick+alpha-maxi(deadline,since))*sim.STEP
	return fmod(elapsed,goes_inside(cell,0)+2.5)-1.5

static func crossing(t: float) -> float:
	return smoothstep(0,.27,t)-smoothstep(.58,1.02,t)

# A moving guard uses the first and last edges. A party can be several
# files long, so leave more room before closing the gate behind them.
static func sentries(s: Dictionary, cell: int, alpha: float) -> float:
	var level := 0.0
	for g in s.guards:
		if g.station==cell and g.has("arrived"):
			var age:float=s.tick-g.arrived+alpha
			level=maxf(level,smoothstep(1.7,3.,age)-smoothstep(4.,6.,age))
		if g.path.is_empty() or (g.path.front()!=cell and g.path.back()!=cell):
			continue
		var d := G.walk(s,g.path,g.position,alpha)
		if g.path.back()==cell:
			d=g.path.size()-1-d
		level=maxf(level,smoothstep(0,.16,d)-smoothstep(.59,.96,d))
	var mission: Dictionary=s.mission
	if Party.Watch.committed(s,cell) and mission.stage in ["out","back"] and not mission.has("rally"):
		var d:=Party.distance(Party.column(mission,cell),alpha)
		level=maxf(level,smoothstep(0,.14,d)-smoothstep(.95,1.58,d))
	return level

static func visit(sim, cell: int, alpha: float, _door: Vector3i) -> float:
	var b: Dictionary = sim.s.sites[cell]
	if b.closing or not b.ready:
		return 0.0
	var level := 0.0
	if b.kind in Book.GARRISONS or b.kind in ["hall","barracks"]:
		return sentries(sim.s,cell,alpha)
	if b.kind in Book.HOMES:
		for i in Book.HOMES[b.kind]:
			var t := outdoors(sim,b,i,alpha)
			if i==0 and t<0:t=leisure(sim,cell,b,alpha)
			level=maxf(level,crossing(t))
			level=maxf(level,crossing(goes_inside(cell,i)-t))
	elif sim.Assignments.ready(b) and (b.has("hunt") or b.has("tending") or b.has("harvest") or (b.kind in ["farm","quarry"] and (b.progress>0 or sim.producing(cell)))):
		var t: float = b.progress
		if not b.paused and sim.connected(cell):
			t += alpha*sim.STEP*sim.rate(b.kind)
		var remaining: float = sim.work_seconds(b)-t
		if b.has("harvest"):
			return maxf(crossing(t*1.6),crossing(remaining*1.45))
		return maxf(crossing(t),crossing(remaining))
	return level

static func draw(on, cell: int, p: Vector2, kind: String) -> void:
	var site:Dictionary=on.model.s.sites[cell]
	if Lens.side(site.facing)<0:return
	for gate in list(on.model.s.culture,kind):
		var level := visit(on.model,cell,on.fraction,gate)
		level = maxf(level,on.arrivals.get(Vector2i(cell,gate.z),0.0))
		var frame := roundi(level*8)
		if frame>0:
			var point := p+Vector2(gate.x,gate.y)
			var flip:=Pen.reflected(on.model.s.culture,kind,Lens.side(site.facing))
			if flip:Pen.reflect(on,p)
			Pen.Frames.draw(on,Leaves,gate.z*8+frame-1,point)
			if flip:Pen.Frames.transform(on,Vector2.ZERO)
