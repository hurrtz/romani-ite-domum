extends RefCounted

const Lens=preload("lens.gd")

const Way = preload("walkway.gd")
const G = preload("../core/grid.gd")
const Book = preload("../core/catalog.gd")
const Pen = preload("brush.gd")
const Outfit = preload("outfit.gd")
const Freight = preload("freight.gd")
const Quarry = preload("quarry.gd")
const Field = preload("../core/field_walk.gd")
# People who walk out over the land to work and are drawn from the
# common sheet of residents, with the tool they carry.
static var WORKERS := {"quarry":Pen.dressed("quarry",10),"farm":Pen.dressed("farm",7),"pier":Pen.dressed("pier",1)}
const TOOLS := {"quarry":"pick","farm":"sickle","pier":"rod"}
enum Stage { OUT, WORK, HOME }
const Fieldwork = Quarry.Fieldwork
# A shift on a field cuts this many bunches, or casts so many handfuls.
const BUNCHES := 2
const HANDFULS := 3
# When a fisher has cast the line, when a fish bites, and when the rod goes
# up, as shares of the work. The line leaves the rod at LET_GO of the cast.
const CAST := .42
const BITE := .66
const PULL := .74
const LET_GO := .5

const Load=preload("../core/loading.gd")
const Berths = preload("../core/berths.gd")
const Ships = preload("../core/ships.gd")

static func out(town,cell:int) -> bool:
	var b:Dictionary=town.s.sites[cell]
	return WORKERS.has(b.kind) and b.has(Field.TASK[b.kind]) and town.Assignments.ready(b)

# Only the walk or the work itself moves with the clock. Somebody who
# rests indoors is nowhere to be seen, and neither does the door move.
static func worker(town, cell: int, alpha: float) -> Dictionary:
	var s:Dictionary=town.s
	var b: Dictionary = s.sites[cell]
	var job:Dictionary=b[Field.TASK[b.kind]]
	var going:bool=not b.paused and town.connected(cell)
	var time:float=b.progress+(town.STEP*town.rate(b.kind)*alpha if going else 0.)
	var motion:=Field.motion(s,b.kind,job,time,Vector2.INF,Lens.turn)
	var role:int=WORKERS[b.kind]
	var good:=""
	var facing:=Vector2(motion.side,0)
	var pose:=Pen.Pose.STIR
	var frame:=0
	var cast:=0.
	var pull:=0.
	match motion.stage:
		Stage.WORK:
			match b.kind:
				"quarry":
					pose=Pen.Pose.STRIKE
					frame=Quarry.step(motion.fraction)
				"farm":
					if not job.sow:pose=Pen.Pose.STRIKE
					frame=floori(motion.fraction*HANDFULS*16.)%16 if job.sow else floori(motion.fraction*BUNCHES*24.)%24
				"pier":
					if job.has("water"):facing=Lens.pos(job.water)-motion.pos
					if job.has("water") and motion.fraction<Field.WADE:
						pose=Pen.Pose.LADEN
						frame=floori(motion.fraction*66.)%8
					else:
						var from:=Field.WADE if job.has("water") else 0.
						cast=clampf((motion.fraction-from)/(CAST-from),0.,1.)
						pull=clampf((motion.fraction-PULL)/(1.-PULL),0.,1.)
						frame=mini(15,floori(cast*16.)) if cast<1. else (24+mini(15,floori(pull*16.)) if pull>0. else 16+floori(motion.fraction*32.)%8)
		_:
			var ahead:=1. if motion.stage==Stage.OUT else -1.
			facing=(Way.along(motion.route,motion.walk+.015)-Way.along(motion.route,motion.walk-.015))*ahead
			var length:float=Way.span(motion.route)*(motion.walk if ahead>0. else 1.-motion.walk)
			frame=floori(length*8./Way.cycle(role))%8
			pose=Pen.Pose.LADEN
			if motion.stage==Stage.HOME:
				if b.kind=="quarry":good="stone"
				elif b.kind=="farm" and job.get("grain",false):good="grain"
				elif b.kind=="pier" and job.caught:good="fish"
				if not good:pose=Pen.Pose.WALK
	motion.merge({"cast":cast,"pull":pull,"visible":time>0.,"facing":facing.normalized(),"pose":pose,"frame":frame,"good":good,
		"kind":b.kind,"role":role,"job":job,"time":time})
	return motion

static func draw_worker(on: Node2D, act: Dictionary) -> void:
	if not act.visible:return
	var p:Vector2=act.pos
	var n:int=on.model.s.culture
	var role:int=act.role
	var v:Vector2=act.facing
	on.draw_line(p-Vector2(4,0),p+Vector2(5,0),Color("36233563"),3)
	if act.stage==Stage.WORK and act.pose!=Pen.Pose.LADEN:
		match act.kind:
			"quarry":Quarry.draw(on,act)
			"farm":Quarry.scene(on,p,side_of(act),n,(Fieldwork.REAP if act.pose==Pen.Pose.STRIKE else Fieldwork.SOW)+act.frame)
			"pier":angle(on,act)
		return
	var dir:=Pen.Face.of(v)
	if act.good:
		Freight.bring(on,n,role,act.good,p,dir,act.frame)
		return
	Pen.person(on,n,role,dir,act.pose,act.frame,p)
	if act.pose==Pen.Pose.LADEN:Outfit.carry(on,n,role,dir,act.frame,TOOLS[act.kind],p)

static func side_of(act:Dictionary) -> int:
	return -1 if act.facing.x<0. else 1

# The rod, the line and the float. The line flies out with the cast and
# lies where the fisher chose. A bite pulls the float under, and the fish
# comes up out of the water as the rod is raised.
static func angle(on,act:Dictionary) -> void:
	var side:=side_of(act)
	var rear:bool=Pen.Face.rear(Pen.Face.of(act.facing))
	var frame:int=act.frame
	Quarry.scene(on,act.pos,side,on.model.s.culture,(Fieldwork.ANGLE_REAR if rear else Fieldwork.ANGLE)+frame)
	if not act.job.has("water"):return
	var track:Array=Fieldwork.ROD_REAR if rear else Fieldwork.ROD
	var tip:Vector2=act.pos.round()+track[frame]*Vector2(side,1)*Pen.Frames.scale(on)
	var bite:bool=act.job.caught and act.fraction>BITE
	var float_at:Vector2=act.pos.lerp(Lens.pos(act.job.water),.55)
	var out:float=smoothstep(LET_GO,1.,act.cast)
	var up:float=smoothstep(.25,1.,act.pull) if act.job.caught else act.pull
	var end:=(tip+Vector2(0,5)).lerp(float_at,out*(1.-up))
	end.y-=9.*sin(PI*out)*float(act.cast<1.)
	on.draw_line(tip,end,Color("f4ecd8b0"),1.)
	if up>0. and act.job.caught:Pen.parcel(on,"fish",end)
	elif act.cast>LET_GO:
		var bob:=sin(act.time*7.)+(2. if bite else 0.)
		on.draw_rect(Rect2((end+Vector2(-1,bob)).round(),Vector2(2,2)),Color("c8433a"))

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
	var b: Dictionary = town.s.sites[cell]
	var slip: Array = Ships.on_slip(town,b,worked(town,cell,elapsed))
	var stage: int = slip[0]
	var progress: float = slip[1]
	var age := 0.
	if town.s.has("launch_tick") and b.stage>=Book.STAGES.size():
		age=maxf(0.,elapsed-town.s.launch_tick*town.STEP)
		if age<22.:
			stage=b.stage
			progress=minf(1.,age/UNFURL)
		else:age=0.
	if stage<=0 and progress<=0.:
		return []
	if stage<0:
		if route.is_empty():route=channel(town,cell)
		return [route[0].y,"skylark",route[0],-1,route[1],1.,0.,progress,[]]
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
