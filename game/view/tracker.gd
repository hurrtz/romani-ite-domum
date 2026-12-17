extends RefCounted

const G = preload("../core/grid.gd")
const Hunt = preload("../core/hunter.gd")
const Fauna = preload("fauna.gd")
const Walk = preload("forestry.gd")
const Birds = preload("husbandry.gd")
const Pen = preload("brush.gd")
const HANDS = preload("../art/tracker_atlas.gd")
const Doors = preload("doors.gd")

static func job(town, cell: int, alpha: float) -> Dictionary:
	var b: Dictionary = town.s.sites[cell]
	var task: Dictionary = b.hunt
	var a: Dictionary = town.s.wildlife[task.animal]
	var trail: Array = task.trail
	var mark := Fauna.ground(a,a.cell)
	var side := signf(mark.x-G.pos(trail[-2]).x)
	var cover := mark+Vector2(42*side,-6)
	var kneel := mark+Vector2(24*side,7)
	var point := mark+Vector2(-39*side,5)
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
	match stage:
		Hunt.Phase.LEAVE,Hunt.Phase.HOME:
			var depart := stage==Hunt.Phase.LEAVE
			var path := Walk.hike(trail,mark,door if depart else store,0,0)
			path[-1] = point if depart else kneel
			var ratio := maxf(0,(elapsed-.16)/(ends[0]-.16)) if depart else 1.0-fraction
			worker = Walk.along(path,ratio)
			var heading := Walk.along(path,ratio+.02)-Walk.along(path,ratio-.02)
			if not depart:
				heading = -heading
			var face := int(heading.x<0)+2*int(heading.y<0)
			flip = false
			id = (0 if depart else 32)+8*face+int((elapsed-start)*12)%8
		Hunt.Phase.TRACK:
			id = 64+mini(23,int(fraction*24))
		Hunt.Phase.PURSUIT:
			id = int(fraction*16)%8
			worker = point.lerp(kneel,smoothstep(.16,1.0,fraction))
		Hunt.Phase.WRAP:
			id = 88+mini(31,int(fraction*32))
			worker = kneel
		Hunt.Phase.STORE:
			var putting_down := minf(1.0,fraction/.63)
			worker = G.pos(cell)+store.lerp(door,smoothstep(.62,.95,fraction))
			flip = false
			going_inside = fraction>.64
			id = 120+mini(23,int(putting_down*24))
	var flight: float = elapsed-ends[Hunt.Phase.TRACK]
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
	var layer := 114 if cell==on.focus else 0
	if not motion.animal.is_empty():
		var a: Dictionary = motion.animal
		objects.append([a.pos.y+layer,"wild",a.pos,motion.kind,a])
	if motion.leaves>0:
		objects.append([motion.cover.y+9+layer,"bush",motion.cover,motion])
	objects.append([motion.pos.y+3+layer,"hunt",motion.pos,motion,cell])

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
	var index: int = on.model.s.culture*144+motion.frame
	on.draw_set_transform(p.round(),0.0,Vector2(-1 if motion.flip else 1,1))
	Pen.Frames.draw(on,HANDS,index,Vector2.ZERO)
	on.draw_set_transform(Vector2.ZERO)
