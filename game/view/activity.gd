extends RefCounted

const Lens=preload("lens.gd")

const Way = preload("walkway.gd")
const G = preload("../core/grid.gd")
const Book = preload("../core/catalog.gd")
const Pen = preload("brush.gd")
const Outfit = preload("outfit.gd")
const Quarry = preload("quarry.gd")
const Field = preload("../core/field_walk.gd")
# People who walk out over the land to work and are drawn from the
# common sheet of residents, with the tool they carry.
const WORKERS := {"quarry":10,"farm":7,"pier":1}
const TOOLS := {"quarry":"pick","farm":"sickle","pier":"rod"}
enum Stage { OUT, WORK, HOME }
# Where the hands are in the eight poses of somebody working with both
# arms held out, measured from the feet of the residents' own sheet.
const REACH := [Vector2(9.5,-8),Vector2(9,-8),Vector2(15,-11.5),Vector2(13,-14),Vector2(9,-14.5),Vector2(8.5,-15),Vector2(6.5,-15),Vector2(7.5,-12)]

const Load=preload("../core/loading.gd")
const Berths = preload("../core/berths.gd")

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
	match motion.stage:
		Stage.WORK:
			if b.kind=="quarry" or b.kind=="farm" and not job.sow:
				pose=Pen.Pose.STRIKE
				frame=floori(motion.fraction*Quarry.Granite.STROKES*8.)%8
			else:
				if b.kind=="pier" and job.has("water"):
					facing=Lens.pos(job.water)-motion.pos
					if motion.fraction<Field.WADE:pose=Pen.Pose.LADEN
				frame=floori(motion.fraction*24.)%8 if b.kind=="farm" else (floori(motion.fraction*66.)%8 if pose==Pen.Pose.LADEN else 5)
		_:
			var ahead:=1. if motion.stage==Stage.OUT else -1.
			facing=(Way.along(motion.route,motion.walk+.015)-Way.along(motion.route,motion.walk-.015))*ahead
			var length:float=Way.span(motion.route)*(motion.walk if ahead>0. else 1.-motion.walk)
			frame=floori(length*8./Way.cycle(s.culture,role))%8
			pose=Pen.Pose.LADEN
			if motion.stage==Stage.HOME:
				if b.kind=="quarry":good="stone"
				elif b.kind=="farm" and job.get("grain",false):good="grain"
				elif b.kind=="pier" and job.caught:good="fish"
				if not good:pose=Pen.Pose.WALK
	motion.merge({"visible":time>0.,"facing":facing.normalized(),"pose":pose,"frame":frame,"good":good,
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
			"farm":harvest(on,act) if act.pose==Pen.Pose.STRIKE else sow(on,act)
			"pier":angle(on,act)
		return
	var dir:=Pen.Face.of(v)
	Pen.person(on,n,role,dir,act.pose,act.frame,p)
	if act.good:Pen.cargo(on,n,act.good,p,v,act.frame,role)
	elif act.pose==Pen.Pose.LADEN:Outfit.carry(on,n,role,dir,act.frame,TOOLS[act.kind],p)

static func hand(on,act:Dictionary,side:int,track:=REACH) -> Vector2:
	return act.pos.round()+track[act.frame]*Vector2(side,1)*Pen.Frames.scale(on)

static func sow(on,act:Dictionary) -> void:
	var side:=-1 if act.facing.x<0. else 1
	Pen.person(on,on.model.s.culture,act.role,int(side<0),Pen.Pose.STIR,act.frame,act.pos)
	var from:=hand(on,act,side)
	for i in 7:
		var age:=fposmod(act.fraction*3.+i*.143,1.)
		var seed:=from+Vector2(side*age*(9.+i%3*3.),-5.*sin(PI*age)+age*13.)
		on.draw_rect(Rect2(seed.round(),Vector2(1,1)),Color("f5d680"))

static func harvest(on,act:Dictionary) -> void:
	var side:=-1 if act.facing.x<0. else 1
	Pen.person(on,on.model.s.culture,act.role,int(side<0),Pen.Pose.STRIKE,act.frame,act.pos)
	var grip:=hand(on,act,side,Pen.Hands.STRIKE)
	Pen.tool(on,"sickle",grip+Vector2(side*4,-3)*Pen.Frames.scale(on),16.*Pen.Frames.scale(on),side<0)
	var age:=fposmod(act.fraction*Quarry.Granite.STROKES,1.)-Quarry.Granite.IMPACT
	if age<0.:return
	for i in 5:
		var straw:Vector2=act.pos+Vector2(side*(9.+i*2.),-3.-9.*sin(PI*minf(1.,age*2.))+i%2*2.)
		on.draw_line(straw,straw+Vector2(side*2.,-1.),Color("f5b534"),1.)

# The line hangs in the water the fisher chose. A bite pulls it down
# shortly before the end, and the fish comes up out of the water.
static func angle(on,act:Dictionary) -> void:
	var v:Vector2=act.facing
	var side:=-1 if v.x<0. else 1
	var n:int=on.model.s.culture
	var dir:=Pen.Face.of(v)
	if Pen.Face.rear(dir):rod(on,act,side)
	Pen.person(on,n,act.role,int(side<0) if not Pen.Face.rear(dir) else dir,Pen.Pose.STIR,act.frame,act.pos)
	if not Pen.Face.rear(dir):rod(on,act,side)

static func rod(on,act:Dictionary,side:int) -> void:
	var grip:=hand(on,act,side)
	var bite:bool=act.job.caught and act.fraction>.72
	var tip:=grip+Vector2(side*11,-13.+(3. if bite else 0.))
	on.draw_line(grip-Vector2(side*3,-2),tip,Color("34202b"),2.)
	on.draw_line(grip-Vector2(side*3,-2),tip,Color("d49651"),1.)
	if not act.job.has("water"):return
	var float_at:Vector2=act.pos.lerp(Lens.pos(act.job.water),.55)
	var up:=smoothstep(.84,1.,act.fraction) if bite else 0.
	var end:=float_at.lerp(tip+Vector2(0,9),up)
	on.draw_line(tip,end,Color("f4ecd8b0"),1.)
	if up>0.:Pen.parcel(on,"fish",end)
	else:
		var bob:=sin(act.time*7.)*1.
		on.draw_rect(Rect2((end+Vector2(-1,bob+(2. if bite else 0.))).round(),Vector2(2,2)),Color("c8433a"))

static func embarked(phase: float) -> bool:
	# Round at animation boundaries so the pier and boat always agree.
	var hundredths := snappedf(phase*100.0,0.0001)
	return hundredths>10.0 and hundredths<90.0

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
