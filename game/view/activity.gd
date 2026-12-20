extends RefCounted

const Lens=preload("lens.gd")

const Way = preload("walkway.gd")
const G = preload("../core/grid.gd")
const Book = preload("../core/catalog.gd")
const Pen = preload("brush.gd")
const Quarry = preload("quarry.gd")
const WORKERS := {"quarry":10,"pier":1}

const Load=preload("../core/loading.gd")
const Berths = preload("../core/berths.gd")

static func dock(cell: int, lane: PackedVector2Array, small: bool) -> PackedVector2Array:
	var home := Lens.pos(cell)
	var heading := (lane[0]-home).normalized()
	var offset := 16 if small else 40
	return PackedVector2Array([home + heading*23,lane[0]-heading*offset+Vector2(0,-8)])

# Routes for the gathering phase are local to the job. A finished load enters
# the workplace stock before an actual road carrier can take it elsewhere.
static func tour(town, cell: int, lane := PackedVector2Array()) -> PackedVector2Array:
	var home := Lens.pos(cell)
	var kind: String = town.s.sites[cell].kind
	if kind=="pier":
		if lane.is_empty():lane=channel(town,cell,true)
		var planks:=dock(cell,lane,true)
		var path:=Way.yard(town.s,cell,planks[0]-home)
		path.append(planks[1])
		return path
	if kind=="quarry":
		var trail:Array=town.Granite.path(town,cell)
		if trail:return town.Granite.route(town.s,trail,Lens.turn)
	return Way.yard(town.s,cell,Vector2(12,21))

static func worker(town, cell: int, path: PackedVector2Array, alpha: float) -> Array:
	var site: Dictionary = town.s.sites[cell]
	if site.kind=="quarry":
		var action:=Quarry.job(town,cell,path,alpha)
		return [action.pos.y+2,"work",action.pos,site.kind,action.facing,action.phase,action]
	var extra: float = town.STEP*town.rate(site.kind)*alpha if town.producing(cell) else 0
	var phase: float = (site.progress+extra)/town.work_seconds(site)
	var amount:=smoothstep(0.,.1,minf(phase,1.-phase))
	var point:=Way.along(path,amount)
	var direction:=(Way.along(path,amount+.01)-Way.along(path,amount-.01)).normalized()
	if phase > 0.68:
		direction *= -1.0
	return [point.y+2,"work",point,site.kind,direction,phase,site.progress+extra]

static func embarked(phase: float) -> bool:
	# Round at animation boundaries so the pier and boat always agree.
	var hundredths := snappedf(phase*100.0,0.0001)
	return hundredths>10.0 and hundredths<90.0

static func visible(obj: Array) -> bool:
	return obj[6].visible if obj[3]=="quarry" else not embarked(obj[5])

static func draw_worker(on: Node2D, obj: Array, _elapsed: float) -> void:
	if obj[3]=="quarry":
		Quarry.draw(on,obj[6])
		return
	if embarked(obj[5]):return
	var p:Vector2=obj[2]
	var v:Vector2=obj[4]
	var angle:=Pen.Face.of(v)
	var frame:=int(obj[6]*12)%8
	var loaded:bool=obj[5]>.5
	on.draw_line(p-Vector2(4,0),p+Vector2(4,0),Color("2d242567"),3)
	Pen.person(on,on.model.s.culture,WORKERS.pier,angle,Pen.Pose.LADEN if loaded else Pen.Pose.WALK,frame,p)
	if loaded:
		Pen.cargo(on,on.model.s.culture,Book.RECIPES.pier.out,p,v,frame,WORKERS.pier)

static func harbour(town) -> Dictionary:
	return Berths.survey(town.s,Lens.turn).lanes

static func channel(town, cell:int, small:=false) -> PackedVector2Array:
	var route:=Berths.channel(town.s,cell,small)
	return PackedVector2Array([Lens.from_map(route[0]),Lens.from_map(route[1])])

# The quay and yard each make a single timed shipment. Both jobs use
# the unmodified work clock and keep their progress between crews.
static func worked(town,cell:int,elapsed:float) -> float:
	var b:Dictionary=town.s.sites[cell]
	if b.progress<=0. or b.paused or b.closing or not town.Assignments.ready(b) or not town.connected(cell) or not town.missing(cell).is_empty():
		return b.progress
	return b.progress+clampf(elapsed-town.s.tick*town.STEP,0.,town.STEP)

static func cargo(town,cell:int,since:float,phase:float) -> Array:
	if since>=0. and since<5. and town.s.orders>0:
		return Book.ORDERS[(town.s.orders-1)%Book.ORDERS.size()].cargo.keys()
	if since<8. or not town.s.sites.has(cell):return []
	return Load.stowed(phase,town.order().cargo.keys())

static func sailing(town, cell: int, elapsed: float, route := PackedVector2Array()) -> Array:
	if route.is_empty():
		route = channel(town,cell)
	var out := route[1]
	var since: float = elapsed-town.s.get("last_sailing",-300)*town.STEP
	var phase:=0.
	if town.s.sites.has(cell):
		phase=clampf(worked(town,cell,elapsed)/town.work_seconds(town.s.sites[cell]),0.,1.)
	# Make room for a second order even when all supplies have already
	# reached the store. A ship has to be alongside before the first lift.
	since=maxf(since,10.*phase/Load.ARRIVE)
	var sail := clampf(minf(since,10.0-since)*0.20,0.0,1.0)
	var point := route[0] + out * (0.8*sail)
	point += Vector2(3.0*cos(elapsed),sin(elapsed*1.4)*2.0)
	var moored:=phase>0. and phase<.96 and since>=9.6
	return [point.y,"boat",point,1.0-smoothstep(0.65,1.0,sail),out.normalized(),sail,since>5.0 and since<10.0,moored,cargo(town,cell,since,phase)]

const UNFURL:=2.4

static func skylark(town, cell: int, elapsed: float, route := PackedVector2Array()) -> Array:
	var stage: int = town.s.sites[cell].stage
	var age := maxf(0.0,elapsed-town.s.get("launch_tick",town.s.tick)*town.STEP) if town.s.has("launch_tick") else 0.0
	var progress:=clampf(worked(town,cell,elapsed)/town.work_seconds(town.s.sites[cell]),0.,1.)
	if town.s.sites[cell].has("skiff_for"):
		if progress<=0.:return []
		if route.is_empty():route=channel(town,cell)
		return [route[0].y,"skylark",route[0],-1,route[1],1.,0.,progress,[]]
	if stage>=Book.STAGES.size():progress=minf(1.,age/UNFURL)
	if (stage==0 and progress<=0.) or age>=22.:
		return []
	if route.is_empty():
		route = channel(town,cell)
	var out := route[1]
	var travel := smoothstep(0.0,25.0,age)
	var point := route[0] + out * travel
	# Leave the keel on its stocks until the planking is watertight.
	var afloat:=smoothstep(.85,1.,progress) if stage==0 else 1.
	point+=Vector2(roundf(1.3*sin(elapsed)*afloat),roundf(1.25*cos(elapsed*1.6)*afloat))
	var supplies:Array=[]
	if stage==2:supplies=Load.stowed(progress,Book.STAGES[2].needs.keys())
	if stage==3:supplies=Book.STAGES[2].needs.keys()
	return [point.y,"skylark",point,stage,out,1.0-smoothstep(14.0,22.0,age),travel,progress,supplies]
