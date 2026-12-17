extends RefCounted

const Rounds=preload("rounds.gd")
const Doors = preload("doors.gd")
const Way = preload("walkway.gd")
const March = preload("march.gd")
const G = preload("../core/grid.gd")
const Pen = preload("brush.gd")
const Guard = preload("../core/garrison.gd")
const Book = preload("../core/catalog.gd")

static func road(s: Dictionary, g: Dictionary, alpha: float) -> Vector2:
	var pos:=Doors.distance(g,alpha,s.paving)
	var first:int=g.path.front()
	var last:int=g.path.back()
	var start:=Doors.entry(s,first) if s.sites.has(first) else Vector2.ZERO
	var end:=Doors.entry(s,last) if s.sites.has(last) else Vector2.ZERO
	return Way.street(g.path,pos,start,end,3.8)

static func collect(on, objects: Array) -> void:
	var s: Dictionary = on.model.s
	for g in s.guards:
		if g.path.is_empty():
			continue
		var p:=road(s,g,on.fraction)
		var v:=(road(s,g,on.fraction+.01)-p).normalized()
		if on.visible_area.has_point(p):
			objects.append([p.y+2,"guard",p,g,v,-1])
	for cell in s.sites:
		var b: Dictionary = s.sites[cell]
		if not b.has("beds") or not b.ready or b.closing:
			continue
		var p := G.pos(cell)
		if on.visible_area.has_point(p):
			var here := Guard.roster(s,cell)
			if s.mission.get("post")==cell and s.mission.stage!="packing":
				here = here.filter(func(g): return g.id not in s.mission.crew)
			posts(on,objects,p,b,here)

static func soldier(on, p: Vector2, g: Dictionary, v: Vector2, drill := false, left := false, size := 1.0, step:=-1) -> void:
	var moving := not v.is_zero_approx()
	var pose := Pen.Pose.WALK if moving else (Pen.Pose.GREET if drill else Pen.Pose.IDLE)
	var id := Guard.identity(on.model.s,g)
	var frame := step if step>=0 else int(on.elapsed * (14.0 if moving else 4.0) + id) % 8
	var side := (1 if v.x<0 or left else 0) + (2 if v.y<0 else 0)
	on.draw_line(p-Vector2(7,0),p+Vector2(7,0),Color("32223577"),4)
	Pen.person(on,g.get("origin",on.model.s.culture),Pen.WATCH[id%Pen.WATCH.size()],side,pose,frame,p,size)
	var rank := Guard.rank(g)
	for i in rank:
		var bead := p+Vector2(3*i+1-1.5*rank,-44*size)
		on.draw_rect(Rect2(bead.round(),Vector2(2,3)),Color("6c351d"))
		on.draw_rect(Rect2(bead.round(),Vector2(1,2)),Color("fff0a0"))

# Upper sentries stand on the wall platforms. Keep a space at the gate
# for arriving guards and show all seven at a full citadel.
const POSTS = March.POSTS
const WALLS = Pen.Measurements.WALLS
const RAMPARTS = preload("../art/ramparts_atlas.gd")
const LEVELS := [2,3,6]

# Follow the two faces of the bastion. Leave a gap between adjacent
# beats and keep the sally port clear, including on the reflected slope.
static func front(kind:String,x:float) -> Vector2:
	var high:=47. if kind=="citadel" else 40.
	var corner:=-11. if kind=="citadel" else -6.
	return Vector2(x,high-.48*absf(x-corner))

static func patrol(kind:String,seat:int,t:float,_studying:bool,n:=0,facing:=1) -> Dictionary:
	var rest:=1.25+.17*seat
	if kind=="picket":
		return Rounds.between(Vector2(-24,17),Vector2(23,18),t,rest,8.)
	if kind=="post":
		var side:=1 if seat else -1
		return Rounds.between(Vector2(13*side,26),Vector2(32*side,17),t,rest)
	var axis:=Pen.direction(n,kind,facing)
	if seat in LEVELS:
		var mount: Vector3=WALLS[kind][n][LEVELS.find(seat)]
		var centre:=Vector2(mount.x,mount.y)*axis
		return {"point":centre,"walking":false,"left":(centre.x>0)!=(fposmod(t,7.3)>5.9),
			"frame":floori(t*4.)%8,"lip":int(mount.z)}
	var x:float={0:-23,1:7,4:-54,5:49}[seat]
	var span:=8. if seat>3 else 7.
	return Rounds.between(front(kind,x-span)*axis,front(kind,x+span)*axis,t,rest)

# On the way round a large keep, clear the gatehouse and go around
# the corner before taking up duty. A guard arriving from a back lane
# first follows the wall on that side.
static func approach(s:Dictionary,cell:int,station:Vector2) -> PackedVector2Array:
	var b:Dictionary=s.sites[cell]
	if not WALLS.has(b.kind):return Way.yard(s,cell,station)
	var gate:=Doors.entry(s,cell)
	var p:=G.pos(cell)
	var axis:=Pen.direction(s.culture,b.kind,b.facing)
	var path:=PackedVector2Array([p+gate])
	var x:=station.x*axis.x
	if b.facing<0:
		# The rear entrance is to the left of the central keep.
		var edge:=-83. if b.kind=="citadel" else -73.
		path.append(p+Vector2(edge,-9)*axis)
		path.append(p+Vector2(edge,11)*axis)
		if x>=-40.:path.append(p+front(b.kind,-40)*axis)
		if x>=0: path.append(p+front(b.kind,-9)*axis)
	else:
		path.append(p+Vector2(37,21)*axis)
		if x<16:path.append(p+front(b.kind,18)*axis)
		if x< -11:path.append(p+front(b.kind,-9)*axis)
	return path+PackedVector2Array([p+station])

# A guard counts for the border on arrival, ducks inside, then comes
# out on the correct side to join the round. The upper watch uses the
# stairs inside the tower. Older saves already have everyone on duty.
static func duty(town,g:Dictionary,seat:int,alpha:float,studying:bool) -> Dictionary:
	var s: Dictionary=town.s
	var kind:String=s.sites[g.station].kind
	var facing:int=s.sites[g.station].facing
	if not g.has("arrived"):
		return patrol(kind,seat,(s.tick+alpha)*town.STEP+g.id*.93+g.station*.17,studying,s.culture,facing)
	var age:float=s.tick+alpha-g.arrived
	if seat in LEVELS:
		return {} if age<6. else patrol(kind,seat,(age-6.)*town.STEP,studying,s.culture,facing)
	if age<3.:return {}
	var steps:=approach(s,g.station,patrol(kind,seat,0.,studying,s.culture,facing).point)
	var distance:=Way.span(steps)
	var walked:float=Rounds.PACE*(age-3.)*town.STEP
	if walked>=distance:return patrol(kind,seat,(walked-distance)/Rounds.PACE,studying,s.culture,facing)
	var point:=Way.along(steps,walked/distance)
	var toward:=Way.along(steps,(walked+1.)/distance)-point
	return {"point":point-G.pos(g.station),"walking":true,"left":toward.x<0,
		"toward":toward,"frame":floori(walked*8./Rounds.STRIDE)%8}

static func posts(on,objects:Array,p:Vector2,b:Dictionary,guards:Array) -> void:
	var layer:=p.y+(130 if guards and on.focus==guards[0].station else 17)
	var posted:=[]
	objects.append([layer,"watch",p,b,posted,guards.size()])
	if guards.is_empty():return
	var cell: int = guards.front().station
	var teaching: bool = b.train and on.model.available(cell,"coin")>0 and cell!=on.model.s.mission.get("post")
	if teaching:
		var pupil := Guard.pupil(on.model.s,cell)
		if not pupil.is_empty():
			guards.erase(pupil)
			guards.push_front(pupil)
		else:
			teaching = false
	# Keep the sentry on their own wall while the others go down to
	# the courtyard. The empty posts are reserved for the return.
	var remaining := Guard.roster(on.model.s,cell) if on.model.s.mission.get("post")==cell else guards
	for i in range(guards.size()-1,-1,-1):
		var seat:=remaining.find(guards[i])
		var studying := teaching and i==0
		var stance:=duty(on.model,guards[i],seat,on.fraction,studying)
		if stance.is_empty():continue
		# Draw the walk round a rear wall at street depth. Only a
		# sentry already on the battlements can stand above a roof.
		if stance.has("toward"):
			var foot:Vector2=p+stance.point
			objects.append([foot.y+.01,"guard",foot,guards[i],stance.toward,stance.frame])
		else:
			posted.append([guards[i],seat,studying,stance])

static func yard(on,p:Vector2,b:Dictionary,posted:Array,count:int) -> void:
	if count==0:
		Pen.icon(on,"shield",p+Vector2(0,-46),18)
		return
	posted.sort_custom(func(a,z):return a[3].point.y<z[3].point.y)
	for post in posted:
		var seat:int=post[1]
		var stance:Dictionary=post[3]
		var pos:Vector2=p+stance.point
		var walk:=Vector2.ZERO
		if stance.walking:walk=Vector2.LEFT if stance.left else Vector2.RIGHT
		soldier(on,pos,post[0],walk,post[2],stance.left,.81 if seat in LEVELS else 1.0,stance.frame)
		if stance.has("lip"):
			# Restore the crenellations in front of the boots. Both seasons
			# came from this wall. Reflect the stone but keep the guard's face.
			var flip:=Pen.reflected(on.model.s.culture,b.kind,b.facing)
			if flip:Pen.reflect(on,pos)
			if on.frost<1.:Pen.Frames.draw(on,RAMPARTS,stance.lip*2,pos)
			if on.frost>0.:Pen.Frames.draw(on,RAMPARTS,stance.lip*2+1,pos,1.,Color(1,1,1,on.frost))
			if flip:on.draw_set_transform(Vector2.ZERO)
	var capacity: int=Book.GARRISONS[b.kind].capacity
	var placard:=p+Vector2(0,51 if b.kind=="citadel" else (44 if b.kind=="fort" else 30))
	var half:int=capacity*3+2
	on.draw_rect(Rect2(placard-Vector2(half,3),Vector2(2*half,7)),Color("35202d"))
	on.draw_rect(Rect2(placard-Vector2(half-1,2),Vector2(2*half-2,5)),Color("86422a"))
	on.draw_line(placard+Vector2(1-half,-2),placard+Vector2(half-1,-2),Color("cc8640"),1.)
	for i in capacity:
		var spot:=placard+Vector2(6*i+3-3*capacity,0)
		on.draw_rect(Rect2(spot-Vector2(2,2),Vector2(4,4)),Color("381f28"))
		if i<count:
			on.draw_rect(Rect2(spot-Vector2(1,1),Vector2(2,2)),Color("f3bb4e"))
			on.draw_rect(Rect2(spot-Vector2(1,1),Vector2.ONE),Color("fff2ac"))
