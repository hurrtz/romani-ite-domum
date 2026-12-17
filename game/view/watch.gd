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

static func patrol(kind:String,seat:int,t:float,studying:bool) -> Dictionary:
	var centre:Vector2=POSTS[kind][seat]
	var rest:=.62 if studying else 1.25+.17*seat
	if kind=="picket":
		return Rounds.between(Vector2(-24,13),Vector2(23,14),t,rest,8.)
	if seat in [2,3,6]:
		# On the upper walls look out, occasionally turning inland.
		return {"point":centre,"walking":false,"left":(centre.x>0)!=(fposmod(t,7.3)>5.9),"frame":floori(t*4.)%8}
	var span:=Vector2(9,3 if centre.x<0 else -3)
	if kind=="citadel":span*=.94
	return Rounds.between(centre-span,centre+span,t,rest)

# A guard counts for the border on arrival, ducks inside, then comes
# out on the correct side to join the round. The upper watch uses the
# stairs inside the tower. Older saves already have everyone on duty.
static func duty(town,g:Dictionary,seat:int,alpha:float,studying:bool) -> Dictionary:
	var s: Dictionary=town.s
	var kind:String=s.sites[g.station].kind
	if not g.has("arrived"):
		return patrol(kind,seat,(s.tick+alpha)*town.STEP+g.id*.93+g.station*.17,studying)
	var age:float=s.tick+alpha-g.arrived
	if seat in [2,3,6]:
		return {} if age<6. else patrol(kind,seat,(age-6.)*town.STEP,studying)
	if age<3.:return {}
	var steps:=Way.yard(s,g.station,patrol(kind,seat,0.,studying).point)
	var distance:=Way.span(steps)
	var walked:float=Rounds.PACE*(age-3.)*town.STEP
	if walked>=distance:return patrol(kind,seat,(walked-distance)/Rounds.PACE,studying)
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
	for post in posted:
		var seat:int=post[1]
		var stance:Dictionary=post[3]
		var pos:Vector2=p+stance.point
		var walk:=Vector2.ZERO
		if stance.walking:walk=Vector2.LEFT if stance.left else Vector2.RIGHT
		soldier(on,pos,post[0],walk,post[2],stance.left,.81 if seat in [2,3,6] else 1.0,stance.frame)
		if seat in [2,3,6]:
			# Capstone under each raised guard.
			var dir := signf(p.x-pos.x)
			var a := pos+Vector2(-7,1-dir*3)
			var z := pos+Vector2(7,1+dir*3)
			on.draw_line(a,z,Color("48303c"),4)
			on.draw_line(a-Vector2.DOWN,z-Vector2.DOWN,Color("f6ddaf"),2)
	var capacity: int = Book.GARRISONS[b.kind].capacity
	for i in capacity:
		var point := p+Vector2((i-(capacity-1)*0.5)*5,29)
		on.draw_rect(Rect2(point-Vector2(2,2),Vector2(5,5)),Color("503932"))
		on.draw_rect(Rect2(point-Vector2.ONE,Vector2(3,3)),Color("ffdc71") if i<count else Color("8d8670"))
