extends RefCounted

const Lens=preload("lens.gd")

const G = preload("../core/grid.gd")
const Field=preload("../core/field_walk.gd")
const Hunt = preload("../core/hunter.gd")
const Fauna = preload("fauna.gd")
const Way = preload("walkway.gd")
const Birds = preload("husbandry.gd")
const Pen = preload("brush.gd")
const Shrub=preload("understory.gd")
const HANDS = preload("../art/tracker_atlas.gd")
const Doors = preload("doors.gd")
const BUNDLE=preload("../art/held_catch_atlas.gd")
const FLIGHT=preload("../art/flight_atlas.gd")

static func shooting(t:float) -> int:
	if t<Hunt.RELEASE:
		var ratio:=inverse_lerp(Hunt.DRAW,Hunt.RELEASE,t)
		return HANDS.DRAW+mini(HANDS.RELEASE-1,floori(ratio*HANDS.RELEASE))
	var offset:=HANDS.DRAW+HANDS.RELEASE
	var since:=inverse_lerp(Hunt.RELEASE,Hunt.CHASE,t)
	return mini(HANDS.STAGES-1,offset+floori(since*(HANDS.STAGES-offset)))

static func arrow(point:Vector2,cover:Vector2,side:float,t:float,on:CanvasItem=null) -> Vector2:
	var first:=point+HANDS.TIP*Vector2(side,1)*Pen.Frames.size(on,HANDS)
	var end:=cover-Vector2(0,8)
	var along:=clampf(inverse_lerp(Hunt.RELEASE,Hunt.HIDDEN,t),0.,1.)
	return first.lerp(end,along)-Vector2(0,5.*sin(PI*along))

static func shoot(on,shot:Dictionary) -> void:
	var direction:=Vector2(shot.side,1)
	var tip:=arrow(shot.point,shot.cover,shot.side,shot.flight,on)
	var previous:=arrow(shot.point,shot.cover,shot.side,shot.flight-.018,on)
	Pen.Frames.transform(on,tip,((tip-previous)*shot.side).angle(),direction)
	Pen.Frames.draw(on,FLIGHT,0,Vector2.ZERO)
	Pen.Frames.transform(on,Vector2.ZERO)

# The four added views of both journeys follow the bow sequence.
static func walk_frame(face:int,step:int,depart:bool) -> int:
	return (144 if face>=Pen.Face.RIGHT else 0)+(0 if depart else 32)+8*face+step

static func job(town, cell: int, alpha: float) -> Dictionary:
	var b: Dictionary = town.s.sites[cell]
	var task: Dictionary = b.hunt
	var a: Dictionary = town.s.wildlife[task.animal] if task.animal<town.s.wildlife.size() else Hunt.Herd.born(town.s,task.trail.back(),0,0)
	var elapsed: float = b.progress
	if not b.paused and town.Assignments.ready(b) and town.connected(cell):
		elapsed += town.STEP*town.rate(b.kind)*alpha
	var motion:=Field.motion(town.s,b.kind,task,elapsed,Vector2.INF,Lens.turn)
	var ends:Array=motion.ends
	var stage:int=motion.stage
	var start:float=motion.start
	var fraction:float=motion.fraction
	var side:float=motion.side
	var mark:Vector2=motion.mark
	var point:Vector2=motion.point
	# The arrow flies to the animal itself (RttR nofHunter: shoot, then
	# walk to the felled animal and gut it there).
	var cover:=mark
	var flip:=side<0
	var worker:Vector2=motion.pos
	var door := Doors.entry(town.s,cell)
	var store := Doors.landing(town.s,cell)
	var going_inside := false
	var id := 0
	var flight:float=motion.flight
	match stage:
		Hunt.Phase.LEAVE,Hunt.Phase.HOME:
			var depart := stage==Hunt.Phase.LEAVE
			var path:PackedVector2Array=motion.route
			var ratio:float=motion.walk
			var heading := Way.along(path,ratio+.02)-Way.along(path,ratio-.02)
			if not depart:
				heading = -heading
			var face:=Pen.Face.of(heading)
			flip = false
			id = walk_frame(face,int((elapsed-start)*12)%8,depart)
		Hunt.Phase.TRACK:
			# Aiming starts the stage now, so reading the tracks may last no time.
			var read:float=clampf((elapsed-start)/maxf(ends[stage]+Hunt.DRAW-start,.001),0.,1.)
			id=64+mini(23,int(read*24)) if flight<Hunt.DRAW else shooting(flight)
		Hunt.Phase.PURSUIT:
			var path:PackedVector2Array=motion.route
			var ratio:float=motion.walk
			var heading := Way.along(path,ratio+.02)-Way.along(path,ratio-.02)
			var face:=Pen.Face.of(heading if heading.length()>.01 else Vector2(side,0))
			flip = false
			id = walk_frame(face,int((elapsed-start)*12)%8,true)
		Hunt.Phase.WRAP:
			id = 88+mini(31,int(fraction*32))
		Hunt.Phase.STORE:
			var putting_down := minf(1.0,fraction/.63)
			flip = false
			going_inside = fraction>.64
			id = 120+mini(23,int(putting_down*24))
	var animal := {}
	if stage<=Hunt.Phase.WRAP:
		# The hunted animal holds still with a paused hunter's clock.
		animal = Fauna.motion(a,town.s.tick+(0. if b.paused else alpha))
		if flight>=-.72 and flight<0:
			animal.pose = Fauna.Gait.ALERT
			animal.frame = int((flight+.72)*12)%16
		if flight>=0:
			# Shot: it lies where it stood until the hunter has gutted it.
			animal.pos = mark
			animal.dead = true
			animal.flip = side<0
	var leaves := 0.
	return {"visible":elapsed>=.16 and elapsed<ends.back()-.14,"going_inside":going_inside,"inside":Pen.Face.of(door-store),
		"pos":worker,"phase":stage,"fraction":fraction,"frame":id,"flip":flip,
		"mark":mark,"point":point,"cover":cover,"flight":flight,"leaves":leaves,
		"side":side,"animal":animal,"kind":a.kind,"cover_id":G.seed_key(task.trail.back()),"cover_cell":task.trail.back()}

static func collect(on: Node2D, objects: Array, cell: int) -> void:
	var motion := job(on.model,cell,on.fraction)
	var b:Dictionary=on.model.s.sites[cell]
	var working:bool=on.model.Assignments.ready(b)
	if not working:
		# A paused shot cannot leave a bird or an arrow in mid-air.
		# Before the chase the animal grazes. Afterwards it is in cover.
		if motion.flight<0. and b.hunt.animal<on.model.s.wildlife.size():
			motion.animal=Fauna.motion(on.model.s.wildlife[b.hunt.animal],on.model.s.tick+on.fraction)
		elif motion.phase>Hunt.Phase.WRAP:motion.animal={}
	if not motion.animal.is_empty():
		var a: Dictionary = motion.animal
		objects.append([a.pos.y,"wild",a.pos,motion.kind,a])
	if working and motion.flight>=Hunt.RELEASE and motion.flight<Hunt.HIDDEN:
		objects.append([motion.cover.y+7,"arrow",motion.point,motion])
	if motion.leaves>0:
		if not working:motion.flight=-1.
		objects.append([motion.cover.y+9,"bush",motion.cover,motion])
	if working:
		objects.append([motion.pos.y+3,"hunt",motion.pos,motion,cell])
	elif motion.phase>=Hunt.Phase.WRAP:
		var place:Vector2=motion.pos
		var stage:=31
		if motion.phase==Hunt.Phase.WRAP:
			place.x+=14*motion.side*Pen.Frames.size(on,HANDS)
			stage=motion.frame-88
		objects.append([place.y+1,"catch",place,stage,motion.flip])

static func bundle(on:Node2D,item:Array) -> void:
	Pen.Frames.transform(on,item[2].round(),0.,Vector2(-1 if item[4] else 1,1))
	Pen.Frames.draw(on,BUNDLE,item[3],Vector2.ZERO)
	Pen.Frames.transform(on,Vector2.ZERO)

static func brush(on: Node2D, motion: Dictionary) -> void:
	var p: Vector2 = motion.cover
	var t: float = motion.flight
	var shake := sin(31*t)*smoothstep(.45,.83,t)*(1-smoothstep(1.13,2.1,t))
	var seed_value:=posmod(motion.cover_id,4093)
	for i in 2:
		var id:=Shrub.local(on.model.s,motion.cover_cell,seed_value+i*11,false,true)
		var offset:=Vector2(shake*3,3) if not i else Vector2(12-shake*3,6)
		Shrub.draw(on,p+offset,id,1.04 if not i else .75,on.season,on.frost,motion.leaves)
	if t<=.52 or t>=2.6:
		return
	for i in 3:
		var age := t-.53-i*.12
		if age<=0:
			continue
		var place := p+Vector2((27+i*15)*age*motion.side+i*2,-10-age*(61-i*12)-sin(age*6)*4)
		var light := Color(.82,.67,.5,1.0-smoothstep(.78,1.8,age))
		Birds.animal(on,6,int(age*14)%8,place,.41,motion.side<0,light)

static func draw(on: Node2D, motion: Dictionary) -> void:
	if not motion.visible:
		return
	var p: Vector2 = motion.pos
	if motion.going_inside:
		Pen.person(on,on.model.s.culture,15,motion.inside,Pen.Pose.WALK,int(motion.fraction*21)%8,p)
		return
	if motion.phase==Hunt.Phase.TRACK or motion.phase==Hunt.Phase.PURSUIT:
		for i in 6:
			var at: Vector2 = motion.point+Vector2((10+i*4)*motion.side,-3+2*(i%2))
			on.draw_line(at,at+Vector2(motion.side,-1),Color("59351e"),2)
			on.draw_line(at+Vector2(0,2),at+Vector2(motion.side,2),Color("efc367"),1)
	var index: int = on.model.s.culture*HANDS.STAGES+motion.frame
	Pen.Frames.transform(on,p.round(),0.0,Vector2(-1 if motion.flip else 1,1))
	Pen.Frames.draw(on,HANDS,index,Vector2.ZERO)
	Pen.Frames.transform(on,Vector2.ZERO)
