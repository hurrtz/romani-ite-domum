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
const STOCK = preload("../art/stockwood_atlas.gd")
const SLOTS := [Vector2(-7,0),Vector2(0,3.5),Vector2(7,7),Vector2(-3.5,-3.5),Vector2(3.5,0),Vector2(0,-7)]
const RACK := Vector2(32,16)
const Grove = preload("grove.gd")

static func root(s: Dictionary, cell: int) -> Vector2:
	return Field.root(s,cell,Lens.turn)

# Follow the changing slope of the trail without growing shorter at a bend.
# The same oblique projection is used to paint each orientation of the wood.
static func axis(angle: float) -> Vector2:
	return Vector2(45*cos(angle),22.5*sin(angle))

static func yaw(vector: Vector2) -> float:
	return atan2(vector.y*2.0,vector.x)

# Point the long end along the shoulder of this particular entrance.
# Higher courses sit above their supporting logs even behind a house.
static func load_at(gate: Vector2, n: int, face:Vector2) -> Vector2:
	n=clampi(n,0,SLOTS.size()-1)
	var slot:Vector2=SLOTS[n]
	var local:=Vector2(-27-slot.x,slot.y) if face.y>0 else Vector2(8+slot.x,18+slot.y)
	return gate+Vector2(local.x*face.x,local.y)

static func towed(points: PackedVector2Array, tree_pos: Vector2, side: float, ratio: float) -> Dictionary:
	var along_trail := 1.0-ratio
	var p := Way.along(points,along_trail)
	var behind := Way.along(points,along_trail+.09)
	var v := (Way.along(points,along_trail-.025)-behind).normalized()
	if v.is_zero_approx():
		v=Vector2(-side,.15)
	var first := tree_pos+Vector2(2*side,-6)
	var start := first.lerp(p-v*13+Vector2(0,-3),smoothstep(0,.29,ratio))
	var angle := yaw(Vector2(side,.14))
	var last := Way.along(points,along_trail+.36)-p
	if not last.is_zero_approx():
		angle=lerp_angle(angle,yaw(last),smoothstep(.05,.46,ratio))
	return {"pos":p,"facing":v,"start":start,"end":start+axis(angle)}

static func job(town, cell: int, tree_pos: Vector2, alpha: float) -> Dictionary:
	var b: Dictionary = town.s.sites[cell]
	var time: float = b.progress + (town.STEP*town.rate(b.kind)*alpha if town.producing(cell) else 0.0)
	var motion:=Field.motion(town.s,b.kind,b.harvest,time,tree_pos,Lens.turn)
	var ends:Array=motion.ends
	var phase:int=motion.stage
	var start:float=motion.start
	var fraction:float=motion.fraction
	var side:float=motion.side
	var path_points:PackedVector2Array=motion.get("tow",motion.route)
	var platform:=Doors.landing(town.s,cell)
	var p:Vector2=motion.pos
	var direction := Vector2(side,0)
	var pose := Pen.Pose.IDLE
	var rate := 4.0
	var stroke := 0
	var log_start := Vector2.ZERO
	var log_end := Vector2.ZERO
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
			var tilt := towed(path_points,tree_pos,side,1.-motion.walk)
			direction=tilt.facing
			pose = Pen.Pose.TOW
			rate = 9
			log_start=tilt.start
			log_end=tilt.end
		Wood.Phase.STORE:
			pose = Pen.Pose.STIR
			rate = 8
			var tilt := towed(path_points,tree_pos,side,1.0)
			var entry := yaw(tilt.end-tilt.start)
			var beam:=RACK*platform.sign()
			var dest := yaw(beam)
			if cos(dest-entry)<0:
				dest+=PI
			var rack := load_at(path_points[0],town.amount(cell,"log"),platform.sign())
			var stacked := smoothstep(0,.27,fraction)
			var centre: Vector2 = (tilt.start+tilt.end)*.5
			centre=centre.lerp(rack+beam*.5,stacked)
			centre.y-=sin(stacked*PI)*5
			var pivot := axis(lerp_angle(entry,dest,stacked))*.5
			log_start=centre-pivot
			log_end=centre+pivot
			direction=Vector2(signf(centre.x-p.x),0)
			if stacked>=1:
				direction=motion.route[0]-motion.route[1]
				pose=Pen.Pose.WALK
				rate=16
	return {"visible":time>=.12 and time<ends.back()-.12,"pos":p, "side":side, "direction":direction, "phase":phase, "fraction":fraction,
		"pose":pose,"stroke":stroke, "frame":int((time-start)*rate)%8, "log_start":log_start, "log_end":log_end}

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

static func trunk(on: Node2D, a: Vector2, b: Vector2, shadow := true) -> void:
	if shadow:
		on.draw_line(a+Vector2(0,4),b+Vector2(0,4),Color("33273565"),8)
	var frame := posmod(roundi(yaw(b-a)*64/PI),128)
	Pen.Frames.draw(on,STOCK,frame,(a+b)*.5)

static func stockpile(on: Node2D, gate: Vector2, count: int, face:Vector2) -> void:
	var beam:=RACK*face
	for offset in [.18,.82]:
		var a:=load_at(gate,0,face)+beam*float(offset)+Vector2(0,4)
		var b:=load_at(gate,2,face)+beam*float(offset)+Vector2(0,4)
		var edge:=(b-a).normalized()*4.
		on.draw_line(a-edge,b+edge,Color("3e2530"),5)
		on.draw_line(a-edge,b+edge,Color("bb7941"),2)
		for p in [a-edge,b+edge]:
			on.draw_line(p,p-Vector2(0,9),Color("342033"),3)
			on.draw_line(p-Vector2(1,0),p-Vector2(1,8),Color("d59853"),1)
	for n in mini(3,count):
		var shadow := load_at(gate,n,face)+Vector2(4,6)
		on.draw_line(shadow,shadow+beam,Color("261b3261"),9)
		on.draw_circle(shadow+beam,4.0,Color("261b3245"))
	for n in mini(SLOTS.size(),count):
		var a := load_at(gate,n,face)
		trunk(on,a,a+beam,false)

static func draw(on: Node2D, data: Dictionary) -> void:
	var p: Vector2 = data.pos
	var v: Vector2 = data.direction
	var face:=Pen.Face.of(v)
	if data.phase >= Wood.Phase.HAUL:
		trunk(on,data.log_start,data.log_end)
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
	if data.phase == Wood.Phase.HAUL:
		var palm: Vector2 = p.round()+Pen.palm(on.model.s.get("culture",0),6,face,data.frame,Pen.Hands.TOW)*Pen.Frames.scale(on)
		on.draw_line(palm,data.log_start,Color("eac373"),1.6)
	Pen.person(on,on.model.s.get("culture",0),6,face,data.pose,data.frame,p)
