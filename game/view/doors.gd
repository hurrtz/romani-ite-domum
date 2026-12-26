extends RefCounted

const Lens=preload("lens.gd")

const Approach = preload("../core/approach.gd")
const Pen = preload("brush.gd")
const G = preload("../core/grid.gd")
const Book = preload("../core/catalog.gd")
const Party = preload("../core/expedition.gd")
const Haul = preload("hauling.gd")
const Step = preload("../core/doorstep.gd")
const Field = preload("../core/field_walk.gd")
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

# s is the town the building belongs to, the one that is drawn if not given.
static func open_gate(on, cell: int, level: float, s:Dictionary=on.model.s) -> void:
	if level<=0.:return
	var b: Dictionary=s.sites.get(cell,{})
	if b.is_empty() or not b.ready or not list(Pen.style(s,b),b.kind): return
	var key:=Vector2i(cell,place(Pen.style(s,b),b.kind).z)
	on.arrivals[key]=maxf(level,on.arrivals.get(key,0.0))

static func approach(nearby: Dictionary, town, person: Dictionary, _point: Vector2, alpha: float) -> void:
	var path:=Haul.track(person)
	var u:=Haul.along(person,alpha)*(path.size()-1)
	for i in [0,-1]:
		var d:=u if i==0 else path.size()-1-u
		if d>=.97:continue
		var cell:int=path[i]
		var b:Dictionary=town.s.sites.get(cell,{})
		if not b or not b.ready or b.closing: continue
		var level:=1.-smoothstep(.45,.97,d)
		for door in list(Pen.style(town.s,b),b.kind):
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

# The armies of a town in the field.
static func marches(s: Dictionary) -> Array:
	return s.get("marches",[])

# A moving guard uses the first and last edges. A party can be several
# files long, so leave more room before closing the gate behind them.
static func sentries(s: Dictionary, cell: int, alpha: float) -> float:
	var level := 0.0
	for g in s.guards:
		if g.has("dead"):continue
		if g.station==cell and g.has("arrived"):
			var age:float=s.tick-g.arrived+alpha
			level=maxf(level,smoothstep(1.7,3.,age)-smoothstep(4.,6.,age))
		if g.path.is_empty() or (g.path.front()!=cell and g.path.back()!=cell):
			continue
		var d := G.walk(s,g.path,g.position,alpha*G.PACE)
		if g.path.back()==cell:
			d=g.path.size()-1-d
		level=maxf(level,smoothstep(0,.16,d)-smoothstep(.59,.96,d))
	var parties:Array=marches(s).filter(func(m):return m.columns.has(cell))
	if Party.Watch.origins(s.mission).has(cell):parties.append(s.mission)
	for party in parties:
		if party.stage not in ["out","back"] or party.has("rally"):continue
		var d:=Party.distance(Party.column(party,cell),alpha)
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
	elif sim.Assignments.ready(b):
		var step:float=0. if b.paused or not sim.connected(cell) else alpha
		if b.has("errand"):
			if Step.from_door(sim.s,cell) and not Step.waiting(b):
				var motion:=Step.motion(sim.s,cell,alpha,Lens.turn)
				level=ajar(motion.door)
				if motion.heading>0. and not motion.down:level*=swing(motion.walk*b.errand.span)
		elif Field.TASK.has(b.kind):
			if b.has(Field.TASK[b.kind]):
				var gone:float=(b.progress+step*sim.STEP*sim.pace(cell))*sim.HZ
				level=ajar(gone*Approach.DISTANCE_PER_TICK)*swing(gone)
			else:
				# Nobody passes a resting worker's door once it has closed.
				var since:float=sim.s.tick+alpha+sim.Trails.ticks(sim.Trails.REST_GF[b.kind])
				if b.has("rest_until"):level=1.-swing(since-b.rest_until)
	return level

# A door swings open or shut within half a tick of someone's passing.
static func swing(ticks:float) -> float:
	return smoothstep(0.,.5,ticks)

# How far a door stands open for somebody this far from its sill.
static func ajar(distance:float) -> float:
	return 1.-smoothstep(16.,48.,distance)

static func draw(on, cell: int, p: Vector2, kind: String) -> void:
	var site:Dictionary=on.model.s.sites[cell]
	if Lens.side(site.facing)<0:return
	var walls:=Pen.style(on.model.s,site)
	for gate in list(walls,kind):
		var level := visit(on.model,cell,on.fraction,gate)
		level = maxf(level,on.arrivals.get(Vector2i(cell,gate.z),0.0))
		var frame := roundi(level*8)
		if frame>0:
			var point := p+Vector2(gate.x,gate.y)
			var flip:=Pen.reflected(walls,kind,Lens.side(site.facing))
			if flip:Pen.reflect(on,p)
			Pen.Frames.draw(on,Leaves,gate.z*8+frame-1,point)
			if flip:Pen.Frames.transform(on,Vector2.ZERO)
