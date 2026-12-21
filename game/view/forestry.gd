extends RefCounted

const Lens=preload("lens.gd")

const G = preload("../core/grid.gd")
const Way = preload("walkway.gd")
const Doors = preload("doors.gd")
const Field=preload("../core/field_walk.gd")
const Wood = preload("../core/woodland.gd")
const Pen = preload("brush.gd")
const Crowns = preload("../art/crowns.gd")
const CHOP = preload("../art/felling_atlas.gd")
const SLOTS:=[Vector2(-12,0),Vector2(0,4),Vector2(12,8),Vector2(-12,-10),Vector2(0,-6),Vector2(12,-2)]
const SET_DOWN:=.27
const Grove = preload("grove.gd")

static func root(s: Dictionary, cell: int) -> Vector2:
	return Field.root(s,cell,Lens.turn)

# Use a circular rack. A collection during the walk only frees the
# oldest slot. The next delivery has one destination for its whole trip.
static func load_at(gate:Vector2,n:int,face:Vector2) -> Vector2:
	var offset:=Vector2(-22,5) if face.y>0 else Vector2(18,16)
	return gate+(offset+SLOTS[posmod(n,SLOTS.size())])*Vector2(face.x,1)

static func stocked(output:int,count:int,index:int) -> bool:
	return posmod(output-1-index,SLOTS.size())<count

static func job(town, cell: int, tree_pos: Vector2, alpha: float) -> Dictionary:
	var b: Dictionary = town.s.sites[cell]
	var time: float = b.progress + (town.STEP*town.rate(b.kind)*alpha if town.producing(cell) else 0.0)
	var motion:=Field.motion(town.s,b.kind,b.harvest,time,tree_pos,Lens.turn)
	var ends:Array=motion.ends
	var phase:int=motion.stage
	var start:float=motion.start
	var fraction:float=motion.fraction
	var side:float=motion.side
	var path_points:PackedVector2Array=motion.route
	var platform:=Doors.landing(town.s,cell)
	var p:Vector2=motion.pos
	var direction := Vector2(side,0)
	var pose := Pen.Pose.IDLE
	var rate := 4.0
	var stroke := 0
	var handoff:=Vector3.ZERO
	var frame:=-1
	match phase:
		Wood.Phase.LEAVE:
			var walking:float=motion.walk
			direction = (Way.along(path_points,walking+0.03)-p).normalized()
			pose = Pen.Pose.WALK
			rate = 13
		Wood.Phase.FALL:
			rate = 8.0/.9
		Wood.Phase.CUT, Wood.Phase.TRIM:
			pose = Pen.Pose.STRIKE
			var swings := (time-start)/Wood.swing(phase)
			stroke = floori(swings*24+.00001)%24
		Wood.Phase.HAUL:
			var u:float=motion.walk
			direction=(Way.along(path_points,u-.02)-Way.along(path_points,u+.02)).normalized()
			pose=Pen.Pose.LADEN
			frame=floori((1.-u)*Way.span(path_points)*8./Way.cycle(town.s.culture,6))%8
		Wood.Phase.STORE:
			# Settlers II: the log goes down at the building's flag.
			var rack:=Lens.pos(town.front(cell))+Vector2(-6,4)
			handoff=Vector3(rack.x,rack.y,smoothstep(0.,SET_DOWN,fraction))
			if fraction<SET_DOWN:
				direction=(rack-p).normalized()
				pose=Pen.Pose.LADEN
				frame=0
			else:
				direction=path_points[0]-path_points[-1]
				pose=Pen.Pose.WALK
				frame=floori((1.-motion.walk)*Way.span(path_points)*8./Way.cycle(town.s.culture,6))%8
	if frame<0:frame=int((time-start)*rate)%8
	return {"visible":time>=.12 and time<ends.back()-.12,"pos":p, "side":side, "direction":direction, "phase":phase, "fraction":fraction,
		"pose":pose,"stroke":stroke,"frame":frame,"handoff":handoff}

# The dates stay in the simulation. These three developing crowns share
# the seed and roots of the adult, each at a measured fraction of its height.
static func growth(s:Dictionary,cell:int) -> int:
	if not s.regrowth.has(cell):return -1
	var age:float=float(s.tick-s.regrowth[cell])/Wood.REGROW
	if age<.30:return 0
	if age<.53:return 1
	return 2 if age<.78 else -1

static func standing(on:Node2D,object:Array,tint:=Color.WHITE) -> void:
	var s:Dictionary=on.model.s
	var form:int=object[3]
	var stage:=growth(s,object[5])
	var size:=height_scale(s,object)
	if stage<0:
		Grove.paint(on,form,object[2],size,on.season,on.frost,tint)
	else:
		var frame:=form+stage*Grove.MODELS
		var factor:float=size/Crowns.HEIGHTS[stage]
		if on.frost<1.:Pen.Frames.draw(on,Grove.YOUNG,frame,object[2],factor,Grove.colour(form,on.season)*tint)
		if on.frost>0.:Pen.Frames.draw(on,Grove.YOUNG,frame+Crowns.YOUNG.size(),object[2],factor,tint*Color(1,1,1,on.frost))

static func height_scale(s: Dictionary, object: Array) -> float:
	var cell: int = object[5]
	if not s.regrowth.has(cell):
		return object[4]
	var age := float(s.tick-s.regrowth[cell])/Wood.REGROW
	return lerpf(.18,object[4],smoothstep(.05,1,age))

static func screens(s: Dictionary, object: Array, area: Rect2, depth: float) -> bool:
	var p: Vector2 = object[2]
	if p.y<=depth or s.stumps.has(object[5]):
		return false
	var scale := height_scale(s,object)
	var stage:=growth(s,object[5])
	var bands:Array=Crowns.BANDS[object[3]]
	if stage>=0:
		bands=Crowns.YOUNG[object[3]+stage*Grove.MODELS]
		scale/=Crowns.HEIGHTS[stage]
	var local := Rect2((area.position-p.round())/scale,area.size/scale)
	if not local.intersects(Rect2(-80,-132,160,132)):
		return false
	for row in bands:
		if local.intersects(row):
			return true
	return false

static func falling_frame(current: Dictionary) -> int:
	if current.phase==Wood.Phase.FALL:
		return mini(int(current.fraction*10),9)
	# Each strike frees a group of branches before they drop away.
	var swings: float = current.fraction*Wood.STROKES
	var hits := clampi(floori(swings-Wood.IMPACT+.00001)+1,0,Wood.STROKES)
	if hits==0:return 9
	var settled:=int(swings>hits-1+Wood.IMPACT+.202)
	return 8+hits*2+settled

static func tree(on: Node2D, object: Array, current: Dictionary) -> void:
	var p: Vector2 = object[2]
	var cell: int = object[5]
	var s: Dictionary = on.model.s
	var form: int = object[3]
	var stump := form+Grove.MODELS
	if s.regrowth.has(cell) or current.is_empty() or current.phase < Wood.Phase.FALL:
		standing(on,object)
		return
	Grove.paint(on,stump,p,object[4],on.season,on.frost)
	if current.phase > Wood.Phase.TRIM:return
	var f := falling_frame(current)
	Grove.falling(on,form,p,object[4],on.season,on.frost,current.side,f)
	if f >= 6:
		for i in 12:
			var t := fmod(current.fraction+i*0.17,1.0)
			var leaf := p+Vector2(current.side*(20+i*4+t*9),2-14*sin(t*PI)+i%4)
			on.draw_rect(Rect2(leaf.round(),Vector2(3,2)),Color("edf7ec" if on.frost>.44 else ("92b735" if i%2 else "edd758"),1.0-t))

# A pair of skids with crosspieces leaves the timber clear of wet soil.
static func stockpile(on:Node2D,gate:Vector2,count:int,face:Vector2,output:int) -> void:
	var a:=(load_at(gate,0,face)+Vector2(0,6)).round()
	var b:=(load_at(gate,2,face)+Vector2(0,6)).round()
	var along:=Vector2(6.*face.x,2.)
	var across:=Vector2(-5.*face.x,3.)
	var ink:=Color("34202b")
	for end in [a-along,b+along]:
		var post:Vector2=end+across
		on.draw_line(post+Vector2(0,4),end-across+Vector2(0,4),Color("2d182d5c"),5)
		on.draw_line(post,end-across,ink,4)
		on.draw_line(post,end-across,Color("996039"),2)
	for side in [-1,1]:
		var offset:=across*float(side)
		var left:=a-along+offset
		var right:=b+along+offset
		on.draw_line(left,right,ink,4)
		on.draw_line(left,right,Color("904e2a"),2)
		on.draw_line(left+Vector2.UP,right+Vector2.UP,Color("df9a4f"))
		for point in [left,right]:
			var foot:Vector2=point
			on.draw_rect(Rect2(foot-Vector2(2,8),Vector2(4,11)),ink)
			on.draw_rect(Rect2(foot-Vector2(1,7),Vector2(2,9)),Color("a56535"))
			on.draw_rect(Rect2(foot-Vector2(1,7),Vector2(2,2)),Color("f0bc72"))
			on.draw_rect(Rect2(foot-Vector2(1,3),Vector2.ONE),ink)
	for index in [3,4,5,0,1,2]:
		if stocked(output,count,index):Pen.parcel(on,"log",load_at(gate,index,face))

static func draw(on: Node2D, data: Dictionary) -> void:
	var p: Vector2 = data.pos
	var v: Vector2 = data.direction
	var face:=Pen.Face.of(v)
	if data.handoff.z==1.:
		Pen.parcel(on,"log",Vector2(data.handoff.x,data.handoff.y))
	if not data.visible:
		return
	if data.phase==Wood.Phase.LEAVE and face>=Pen.Face.RIGHT:
		var n:int=on.model.s.culture
		Pen.person(on,n,6,face,Pen.Pose.LADEN,data.frame,p)
		preload("outfit.gd").carry(on,n,6,face,data.frame,"axe",p)
		return
	if data.phase<Wood.Phase.HAUL:
		var step: int = data.stroke+(24 if data.phase==Wood.Phase.TRIM else 0)
		if data.phase==Wood.Phase.LEAVE:
			step=48+data.frame+(8 if v.y<0 else 0)
		elif data.phase==Wood.Phase.FALL:
			step=64+data.frame
		Pen.Frames.transform(on,p.round(),0.0,Vector2(-1 if v.x<0 else 1,1))
		Pen.Frames.draw(on,CHOP,72*on.model.s.culture+step,Vector2.ZERO)
		Pen.Frames.transform(on,Vector2.ZERO)
		return
	on.draw_line(p-Vector2(4,0),p+Vector2(5,0),Color("36233563"),3)
	var culture:int=on.model.s.culture
	Pen.person(on,culture,6,face,data.pose,data.frame,p)
	if data.pose==Pen.Pose.LADEN:
		Pen.cargo(on,culture,"log",p,v,data.frame,6,data.handoff)
