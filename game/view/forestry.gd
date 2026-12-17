extends RefCounted

const G = preload("../core/grid.gd")
const Doors = preload("doors.gd")
const Wood = preload("../core/woodland.gd")
const Pen = preload("brush.gd")
const Trees = preload("../core/forester.gd")
const Crowns = preload("../art/crowns.gd")
const CHOP = preload("../art/felling_atlas.gd")
const STOCK = preload("../art/stockwood_atlas.gd")
const SLOTS := [Vector2(-12,-7),Vector2(-5,-3.5),Vector2(2,0),Vector2(-8.5,-10.5),Vector2(-1.5,-7),Vector2(-5,-14)]
const RACK := Vector2(32,-16)
const Grove = preload("grove.gd")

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
	var path_points := hike(b.harvest.trail,tree_pos,gate,16,8)
	var side := signf(tree_pos.x-path_points[-1].x)
	var p := path_points[-1]
	var direction := Vector2(side,0)
	var pose := Pen.Pose.IDLE
	var rate := 4.0
	var stroke := 0
	var log_start := Vector2.ZERO
	var log_end := Vector2.ZERO
	match phase:
		Wood.Phase.LEAVE:
			var walking := maxf(0,(time-.13)/(ends[0]-.13))
			p = along(path_points,walking)
			direction = (along(path_points,walking+0.03)-p).normalized()
			pose = Pen.Pose.WALK
			rate = 13
		Wood.Phase.FALL:
			rate = 8.0/.9
			p += Vector2(-4*side,2)*sin(fraction*PI)
		Wood.Phase.CUT, Wood.Phase.TRIM:
			pose = Pen.Pose.STRIKE
			var swings := (time-start)/Wood.swing(phase)
			stroke = floori(swings*24+.00001)%24
			if phase == Wood.Phase.TRIM:
				# Walk along the trunk. Set both feet before swinging,
				# then return to the near end to pick up the tow line.
				var pass_index:=clampi(floori(swings),0,Wood.STROKES-1)
				var reach: Array=[0.0,22.0,38.0,12.0]
				var along:=lerpf(reach[pass_index],reach[pass_index+1],smoothstep(.0,.49,fmod(swings,1)))
				along *= 1.0-smoothstep(2.78,3.0,swings)
				p += Vector2(side*along,along*.13-2.0*smoothstep(0,.22,swings)*(1-smoothstep(2.78,3,swings)))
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
		"pose":pose,"stroke":stroke, "frame":int((time-start)*rate)%8, "log_start":log_start, "log_end":log_end}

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
	if not local.intersects(Rect2(-80,-132,160,132)):
		return false
	for row in Crowns.BANDS[object[3]]:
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
	if s.stumps.has(cell):
		var phase: int = current.get("phase",0)
		if phase>=Trees.Phase.PLANT:return
		var buried := smoothstep(.26,.87,current.fraction) if phase==Trees.Phase.DIG else 0.0
		if buried<1.0:
			Grove.paint(on,stump,p,object[4]*(1-buried),on.season,on.frost)
		return
	if s.regrowth.has(cell) or current.is_empty() or current.phase < Wood.Phase.FALL:
		Grove.paint(on,form,p,height_scale(s,object),on.season,on.frost)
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
	if data.phase<Wood.Phase.HAUL:
		var step: int = data.stroke+(24 if data.phase==Wood.Phase.TRIM else 0)
		if data.phase==Wood.Phase.LEAVE:
			step=48+data.frame+(8 if v.y<0 else 0)
		elif data.phase==Wood.Phase.FALL:
			step=64+data.frame
		on.draw_set_transform(p.round(),0.0,Vector2(-1 if v.x<0 else 1,1))
		Pen.Frames.draw(on,CHOP,72*on.model.s.culture+step,Vector2.ZERO)
		on.draw_set_transform(Vector2.ZERO)
		return
	on.draw_line(p-Vector2(6,0),p+Vector2(7,0),Color("36233563"),4)
	if data.phase == Wood.Phase.HAUL:
		var palm: Vector2 = p.round()+Pen.Hands.TOW[data.frame]*Vector2(-1 if v.x<0 else 1,1)
		on.draw_line(palm,data.log_start,Color("eac373"),1.6)
	Pen.person(on,on.model.s.get("culture",0),6,face,data.pose,data.frame,p)
