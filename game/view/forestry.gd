extends RefCounted

const G = preload("../core/grid.gd")
const Doors = preload("doors.gd")
const Wood = preload("../core/woodland.gd")
const Pen = preload("brush.gd")
const Trees = preload("../core/forester.gd")
const Crowns = preload("../art/crowns.gd")
const STOCK = preload("../art/stockwood_atlas.gd")
const SLOTS := [Vector2(-12,-7),Vector2(-5,-3.5),Vector2(2,0),Vector2(-8.5,-10.5),Vector2(-1.5,-7),Vector2(-5,-14)]
const RACK := Vector2(32,-16)
const TREES = preload("../art/timber.png")

static func root(s: Dictionary, cell: int) -> Vector2:
	# Planting on an empty meadow has to use the same root as the adult tree.
	var key := posmod(hash(Vector2i(s.seed,cell)),325)
	return G.pos(cell)+Vector2(key%25-12,floori(key/25.0)-6)

static func hike(trail: Array, tree_pos: Vector2, gate: Vector2, reach: int, depth: int) -> PackedVector2Array:
	var home := G.pos(trail[0])
	var points := PackedVector2Array([home+gate])
	var side := signf(G.pos(trail[1]).x-home.x)
	if gate.x*side<0:
		points.append(home+Vector2(side*20,21))
	points.append(home+Vector2(side*43,9))
	for n in range(1,trail.size()-1):
		points.append(G.pos(trail[n]))
	var lean := signf(tree_pos.x - points[-1].x)
	points.append(tree_pos+Vector2(-reach*lean,depth))
	return points

static func along(points: PackedVector2Array, ratio: float) -> Vector2:
	var length := 0.0
	for i in range(1,points.size()):
		length += points[i-1].distance_to(points[i])
	var left := length*clampf(ratio,0,1)
	for i in range(1,points.size()):
		var span := points[i-1].distance_to(points[i])
		if span > 0 and left <= span:
			return points[i-1].lerp(points[i],left/span)
		left -= span
	return points[-1]

# Follow the changing slope of the trail without growing shorter at a bend.
# The same oblique projection is used to paint each orientation of the wood.
static func axis(angle: float) -> Vector2:
	return Vector2(45*cos(angle),22.5*sin(angle))

static func yaw(vector: Vector2) -> float:
	return atan2(vector.y*2.0,vector.x)

static func load_at(gate: Vector2, n: int) -> Vector2:
	return gate+SLOTS[clampi(n,0,SLOTS.size()-1)]

static func towed(points: PackedVector2Array, tree_pos: Vector2, side: float, ratio: float) -> Dictionary:
	var along_trail := 1.0-ratio
	var p := along(points,along_trail)
	var behind := along(points,along_trail+.09)
	var v := (along(points,along_trail-.025)-behind).normalized()
	if v.is_zero_approx():
		v=Vector2(-side,.15)
	var first := tree_pos+Vector2(2*side,-6)
	var start := first.lerp(p-v*13+Vector2(0,-3),smoothstep(0,.29,ratio))
	var angle := yaw(Vector2(side,.14))
	var last := along(points,along_trail+.36)-p
	if not last.is_zero_approx():
		angle=lerp_angle(angle,yaw(last),smoothstep(.05,.46,ratio))
	return {"pos":p,"facing":v,"start":start,"end":start+axis(angle)}

static func job(town, cell: int, tree_pos: Vector2, alpha: float) -> Dictionary:
	var b: Dictionary = town.s.sites[cell]
	var time: float = b.progress + (town.STEP*town.rate(b.kind)*alpha if town.producing(cell) else 0.0)
	var ends := Wood.times(b.harvest)
	var phase := Wood.phase(b.harvest,time)
	var start: float = ends[phase-1] if phase else 0.0
	var fraction := clampf((time-start)/(ends[phase]-start),0,1)
	var sill := Doors.threshold(town.s.culture,"lodge")
	var gate := sill if phase==Wood.Phase.LEAVE else Wood.GATE
	var path_points := hike(b.harvest.trail,tree_pos,gate,11,8)
	var side := signf(tree_pos.x-path_points[-1].x)
	var p := path_points[-1]
	var direction := Vector2(side,0)
	var pose := Pen.Pose.IDLE
	var rate := 4.0
	var log_start := Vector2.ZERO
	var log_end := Vector2.ZERO
	match phase:
		Wood.Phase.LEAVE:
			var walking := maxf(0,(time-.13)/(ends[0]-.13))
			p = along(path_points,walking)
			direction = (along(path_points,walking+0.03)-p).normalized()
			pose = Pen.Pose.WALK
			rate = 13
		Wood.Phase.CUT:
			pose = Pen.Pose.STRIKE
			rate = 10
		Wood.Phase.FALL:
			p += Vector2(-4*side,2)*sin(fraction*PI)
		Wood.Phase.TRIM:
			p += Vector2(32*side,6)*sin(fraction*PI)
			pose = Pen.Pose.STRIKE
			rate = 12
		Wood.Phase.HAUL:
			var tilt := towed(path_points,tree_pos,side,fraction)
			p=tilt.pos
			direction=tilt.facing
			pose = Pen.Pose.TOW
			rate = 9
			log_start=tilt.start
			log_end=tilt.end
		Wood.Phase.STORE:
			p = path_points[0]
			pose = Pen.Pose.STIR
			rate = 8
			var tilt := towed(path_points,tree_pos,side,1.0)
			var entry := yaw(tilt.end-tilt.start)
			var dest := yaw(RACK)
			if cos(dest-entry)<0:
				dest+=PI
			var rack := load_at(p,town.amount(cell,"log"))
			var stacked := smoothstep(0,.27,fraction)
			var centre: Vector2 = (tilt.start+tilt.end)*.5
			centre=centre.lerp(rack+RACK*.5,stacked)
			centre.y-=sin(stacked*PI)*5
			var pivot := axis(lerp_angle(entry,dest,stacked))*.5
			log_start=centre-pivot
			log_end=centre+pivot
			direction=Vector2(signf(centre.x-p.x),0)
			if stacked>=1:
				var waypoint:=G.pos(cell)+Vector2(1,23)
				var porch:=G.pos(cell)+sill
				var steps:=PackedVector2Array([p,waypoint,porch])
				var ratio:=minf(1.0,(fraction-.27)/.58)
				p=along(steps,ratio)
				direction=along(steps,ratio+.02)-along(steps,ratio-.02)
				pose=Pen.Pose.WALK
				rate=16
	return {"visible":time>=.12 and time<ends.back()-.12,"pos":p, "side":side, "direction":direction, "phase":phase, "fraction":fraction,
		"pose":pose, "frame":int((time-start)*rate)%8, "log_start":log_start, "log_end":log_end}

static func stump(on: Node2D, p: Vector2) -> void:
	on.draw_line(p-Vector2(7,0),p+Vector2(10,0),Color("25392b88"),5)
	on.draw_rect(Rect2(p.x-5,p.y-7,10,8),Color("452a2a"))
	for i in [-4,-1,2]:
		on.draw_rect(Rect2(p.x+i,p.y-5,2,6),Color("996039"))
	for side in [-1,1]:
		on.draw_line(p+Vector2(3*side,-4),p+Vector2(8*side,1),Color("5f352a"),2)
	on.draw_line(p+Vector2(-5,-6),p+Vector2(5,-6),Color("ffcf77"),4)
	on.draw_line(p+Vector2(-3,-8),p+Vector2(3,-8),Color("ede69f"),1)
	on.draw_line(p+Vector2(-3,-6),p+Vector2(3,-6),Color("b56b38"),1)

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
	var local := Rect2((area.position-p.round())/scale,area.size/scale)
	if not local.intersects(Rect2(-64,-128,128,128)):
		return false
	for row in Crowns.BANDS[object[3]]:
		if local.intersects(row):
			return true
	return false

static func tree(on: Node2D, object: Array, current: Dictionary) -> void:
	var p: Vector2 = object[2]
	var cell: int = object[5]
	var s: Dictionary = on.model.s
	if s.stumps.has(cell):
		var phase: int = current.get("phase",0)
		var buried := 0.0
		if phase>=Trees.Phase.PLANT:
			return
		if phase==Trees.Phase.DIG:
			buried = smoothstep(.26,.87,current.fraction)
		if buried<1:
			on.draw_set_transform(p.round(),0,Vector2.ONE*(1-buried))
			stump(on,Vector2.ZERO)
			on.draw_set_transform(Vector2.ZERO)
		return
	if s.regrowth.has(cell):
		Pen.winter(on,Pen.NATURE,object[3],p,height_scale(s,object))
		return
	if current.is_empty() or current.phase < Wood.Phase.FALL:
		Pen.winter(on,Pen.NATURE,object[3],p,object[4])
		return
	stump(on,p)
	if current.phase > Wood.Phase.TRIM:
		return
	var f := mini(int(current.fraction*10),9) if current.phase == Wood.Phase.FALL else 10+mini(int(current.fraction*6),5)
	var scale: float = object[4]
	on.draw_set_transform(p.round(),0.0,Vector2(scale*current.side,scale))
	var target := Rect2(-60,-133,208,192)
	var source := Rect2(f*208,object[3]*192,208,192)
	if on.frost < 1:
		on.draw_texture_rect_region(TREES,target,source)
	if on.frost > 0:
		source.position.y += 6*192
		on.draw_texture_rect_region(TREES,target,source,Color(1,1,1,on.frost))
	on.draw_set_transform(Vector2.ZERO)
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

static func stockpile(on: Node2D, gate: Vector2, count: int) -> void:
	for n in mini(3,count):
		var shadow := load_at(gate,n)+Vector2(4,6)
		on.draw_line(shadow,shadow+RACK,Color("261b3261"),9)
		on.draw_circle(shadow+RACK,4.0,Color("261b3245"))
	for n in mini(SLOTS.size(),count):
		var a := load_at(gate,n)
		trunk(on,a,a+RACK,false)

static func draw(on: Node2D, data: Dictionary) -> void:
	var p: Vector2 = data.pos
	var v: Vector2 = data.direction
	var face := (1 if v.x<0 else 0) + (2 if v.y<0 else 0)
	if data.phase >= Wood.Phase.HAUL:
		trunk(on,data.log_start,data.log_end)
	if not data.visible:
		return
	on.draw_line(p-Vector2(6,0),p+Vector2(7,0),Color("36233563"),4)
	if data.phase == Wood.Phase.HAUL:
		var palm: Vector2 = p.round()+Pen.Hands.TOW[data.frame]*Vector2(-1 if v.x<0 else 1,1)
		on.draw_line(palm,data.log_start,Color("eac373"),1.6)
	Pen.person(on,on.model.s.get("culture",0),6,face,data.pose,data.frame,p)
	if data.pose == Pen.Pose.STRIKE:
		var frame: int = data.frame
		var side: float = data.side
		var home: Vector2 = p.round()+Pen.Hands.STRIKE[frame]*Vector2(side,1)
		var head := home + Vector2(side*([7,3,-4,4,9,8,9,8][frame]),[-9,-10,-10,-8,-1,3,1,-1][frame])
		on.draw_line(home,head,Color("4c2b2c"),3)
		on.draw_line(home,head,Color("d7924f"),1)
		on.draw_rect(Rect2(head-Vector2(3,3),Vector2(6,6)),Color("363242"))
		on.draw_rect(Rect2(head-Vector2(2,2),Vector2(4,4)),Color("9da9b0"))
		on.draw_line(head+Vector2(-2,2),head+Vector2(2,2),Color("ebefda"),1)
		if frame in [5,6,7]:
			for i in 4:
				var pos := head+Vector2(side*(i*2-frame),i*i*0.5-(frame-4)*3)
				on.draw_rect(Rect2(pos.round(),Vector2(2,2)),Color("fbce66"))
