extends RefCounted

const G = preload("../core/grid.gd")
const Hunt = preload("../core/hunter.gd")
const Fauna = preload("fauna.gd")
const Way = preload("walkway.gd")
const Birds = preload("husbandry.gd")
const Pen = preload("brush.gd")
const HANDS = preload("../art/tracker_atlas.gd")
const Doors = preload("doors.gd")
const FLIGHT=preload("../art/flight_atlas.gd")

static func shooting(t:float) -> int:
	if t<Hunt.RELEASE:
		var ratio:=inverse_lerp(Hunt.DRAW,Hunt.RELEASE,t)
		return HANDS.DRAW+mini(HANDS.RELEASE-1,floori(ratio*HANDS.RELEASE))
	var offset:=HANDS.DRAW+HANDS.RELEASE
	var since:=inverse_lerp(Hunt.RELEASE,Hunt.CHASE,t)
	return mini(HANDS.STAGES-1,offset+floori(since*(HANDS.STAGES-offset)))

static func arrow(point:Vector2,cover:Vector2,side:float,t:float) -> Vector2:
	var first:=point+HANDS.TIP*Vector2(side,1)
	var end:=cover-Vector2(0,8)
	var along:=clampf(inverse_lerp(Hunt.RELEASE,Hunt.HIDDEN,t),0.,1.)
	return first.lerp(end,along)-Vector2(0,5.*sin(PI*along))

static func shoot(on,shot:Dictionary) -> void:
	var direction:=Vector2(shot.side,1)
	var tip:=arrow(shot.point,shot.cover,shot.side,shot.flight)
	var previous:=arrow(shot.point,shot.cover,shot.side,shot.flight-.018)
	on.draw_set_transform(tip,((tip-previous)*shot.side).angle(),direction)
	Pen.Frames.draw(on,FLIGHT,0,Vector2.ZERO)
	on.draw_set_transform(Vector2.ZERO)

static func job(town, cell: int, alpha: float) -> Dictionary:
	var b: Dictionary = town.s.sites[cell]
	var task: Dictionary = b.hunt
	var a: Dictionary = town.s.wildlife[task.animal]
	var trail: Array = task.trail
	var mark := Hunt.Herd.ground(a,a.cell)
	var side := Hunt.direction(task)
	var cover := mark+Vector2(42*side,-6)
	var kneel := mark+Vector2(24*side,7)
	var point := Hunt.stand(town.s,task)
	var elapsed: float = b.progress
	if not b.paused and town.connected(cell):
		elapsed += town.STEP*town.rate(b.kind)*alpha
	var ends := Hunt.times(task)
	var stage := Hunt.phase(task,elapsed)
	var start: float = ends[stage-1] if stage else 0.0
	var fraction := clampf((elapsed-start)/(ends[stage]-start),0,1)
	var flip := side<0
	var worker := point
	var door := Doors.entry(town.s,cell)
	var store := Doors.landing(town.s,cell)
	var going_inside := false
	var id := 0
	var flight:float=elapsed-ends[Hunt.Phase.TRACK]
	match stage:
		Hunt.Phase.LEAVE,Hunt.Phase.HOME:
			var depart := stage==Hunt.Phase.LEAVE
			var path:=Way.trail(town.s,trail,door if depart else store,point if depart else kneel)
			var ratio := maxf(0,(elapsed-.16)/(ends[0]-.16)) if depart else 1.0-fraction
			worker = Way.along(path,ratio)
			var heading := Way.along(path,ratio+.02)-Way.along(path,ratio-.02)
			if not depart:
				heading = -heading
			var face := int(heading.x<0)+2*int(heading.y<0)
			flip = false
			id = (0 if depart else 32)+8*face+int((elapsed-start)*12)%8
		Hunt.Phase.TRACK:
			var read:float=(elapsed-start)/(ends[stage]+Hunt.DRAW-start)
			id=64+mini(23,int(read*24)) if flight<Hunt.DRAW else shooting(flight)
		Hunt.Phase.PURSUIT:
			if flight<Hunt.CHASE:id=shooting(flight)
			else:
				var dash:=smoothstep(Hunt.CHASE,1.3,flight)
				id=floori(16*dash)%8
				worker=point.lerp(kneel,dash)
		Hunt.Phase.WRAP:
			id = 88+mini(31,int(fraction*32))
			worker = kneel
		Hunt.Phase.STORE:
			var putting_down := minf(1.0,fraction/.63)
			worker = G.pos(cell)+store.lerp(door,smoothstep(.62,.95,fraction))
			flip = false
			going_inside = fraction>.64
			id = 120+mini(23,int(putting_down*24))
	var animal := {}
	if flight<1.17:
		animal = Fauna.motion(a,a.arrived+elapsed*10)
		if flight>=-.72:
			animal.pose = Fauna.Gait.ALERT
			animal.frame = int((flight+.72)*12)%16
		if flight>=0:
			animal.pos = mark.lerp(cover,smoothstep(0,1.05,flight))
			animal.flip = side<0
			animal.pose = Fauna.Gait.RUN
			animal.frame = int(flight*29)%16
			animal.opacity = 1.0-smoothstep(.64,1.17,flight)
	var leaves := smoothstep(0,.66,elapsed)*(1-smoothstep(4,5,flight))
	return {"visible":elapsed>=.16 and elapsed<ends.back()-.14,"going_inside":going_inside,"inside":int(store.x>door.x)+2*int(store.y>door.y),
		"pos":worker,"phase":stage,"fraction":fraction,"frame":id,"flip":flip,
		"mark":mark,"point":point,"cover":cover,"flight":flight,"leaves":leaves,
		"side":side,"animal":animal,"kind":a.kind}

static func collect(on: Node2D, objects: Array, cell: int) -> void:
	var motion := job(on.model,cell,on.fraction)
	if not motion.animal.is_empty():
		var a: Dictionary = motion.animal
		objects.append([a.pos.y,"wild",a.pos,motion.kind,a])
	if motion.flight>=Hunt.RELEASE and motion.flight<Hunt.HIDDEN:
		objects.append([motion.cover.y+7,"arrow",motion.point,motion])
	if motion.leaves>0:
		objects.append([motion.cover.y+9,"bush",motion.cover,motion])
	objects.append([motion.pos.y+3,"hunt",motion.pos,motion,cell])

static func brush(on: Node2D, motion: Dictionary) -> void:
	var p: Vector2 = motion.cover
	var t: float = motion.flight
	var shake := sin(31*t)*smoothstep(.45,.83,t)*(1-smoothstep(1.13,2.1,t))
	var tint := Color(1,1,1,motion.leaves)
	Pen.winter(on,23,p+Vector2(shake*3,3),1.42,tint)
	Pen.winter(on,23,p+Vector2(12-shake*3,6),.84,tint)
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
	on.draw_set_transform(p.round(),0.0,Vector2(-1 if motion.flip else 1,1))
	Pen.Frames.draw(on,HANDS,index,Vector2.ZERO)
	on.draw_set_transform(Vector2.ZERO)
