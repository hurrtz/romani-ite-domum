extends RefCounted

const Doors = preload("doors.gd")
const March = preload("march.gd")
const G = preload("../core/grid.gd")
const Pen = preload("brush.gd")
const Guard = preload("../core/garrison.gd")
const Book = preload("../core/catalog.gd")

static func road(s: Dictionary, g: Dictionary, alpha: float) -> Vector2:
	var pos:=Doors.distance(g,alpha,s.paving)
	var pose:=March.sample(g.path,pos)
	var point:=pose.origin+pose.y*7.0
	var first:=pos<1
	var d:float=pos if first else g.path.size()-1-pos
	if d>=1:
		return point
	var to:int=g.path.front() if first else g.path.back()
	if not s.sites.has(to):
		return point
	var kind: String=s.sites[to].kind
	if not Doors.list(s.culture,kind):
		return point
	var near:int=g.path[1] if first else g.path[-2]
	var sill:=G.pos(to)+Doors.threshold(s.culture,kind)
	var corner:=G.pos(near)-G.pos(to)
	point=point.lerp(sill,1.0-smoothstep(0,1,d))
	if corner.y<0:
		point+=Vector2(signf(corner.x)*34,16)*sin(d*PI)
	return point

static func collect(on, objects: Array) -> void:
	var s: Dictionary = on.model.s
	for g in s.guards:
		if g.path.is_empty():
			continue
		var p:=road(s,g,on.fraction)
		var v:=(road(s,g,on.fraction+.01)-p).normalized()
		if on.visible_area.has_point(p):
			objects.append([p.y+2,"guard",p,g,v])
	for cell in s.sites:
		var b: Dictionary = s.sites[cell]
		if not b.has("beds") or not b.ready or b.closing:
			continue
		var p := G.pos(cell)
		if on.visible_area.has_point(p):
			var here := Guard.roster(s,cell)
			if s.mission.get("post")==cell and s.mission.stage!="packing":
				here = here.filter(func(g): return g.id not in s.mission.crew)
			objects.append([p.y+(130 if on.focus==cell else 17),"watch",p,b,here])

static func soldier(on, p: Vector2, g: Dictionary, v: Vector2, drill := false, left := false, size := 1.0) -> void:
	var moving := not v.is_zero_approx()
	var pose := Pen.Pose.WALK if moving else (Pen.Pose.GREET if drill else Pen.Pose.IDLE)
	var id := Guard.identity(on.model.s,g)
	var frame := int(on.elapsed * (14.0 if moving else 4.0) + id) % 8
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

static func yard(on, p: Vector2, b: Dictionary, guards: Array) -> void:
	if guards.is_empty():
		Pen.icon(on,"shield",p+Vector2(0,-46),18)
		return
	var f := int(on.elapsed*7)%8
	var small: bool = b.kind=="post"
	var cell: int = guards.front().station
	var mast := p+(Vector2(25,11) if small else Vector2(53,6))
	if not small and on.model.s.roads.has(cell+1):
		mast = p+Vector2(-67,5)
	if b.kind!="picket":
		Pen.mover(on,Pen.FLAGS,on.model.s.culture,f,mast,1.08)
	var teaching: bool = b.train and on.model.available(cell,"coin")>0 and cell!=on.model.s.mission.get("post")
	if teaching:
		var pupil := Guard.pupil(on.model.s,cell)
		if not pupil.is_empty():
			guards.erase(pupil)
			guards.push_front(pupil)
		else:
			teaching = false
	var slots: Array = POSTS[b.kind]
	for i in range(guards.size()-1,-1,-1):
		var pos: Vector2 = p+slots[i]
		var studying := teaching and i==0
		var clock: float = b.drill*1.7 if studying else on.elapsed*.47+i*.7
		var patrol: bool = b.kind=="picket" or studying or (i>=4 and i<6)
		var walk := Vector2.ZERO
		if patrol and absf(sin(clock)) < .86:
			walk = Vector2.RIGHT if cos(clock)>0 else Vector2.LEFT
		if patrol:
			pos += Vector2(6.5,2.5*signf(p.x-pos.x))*clampf(sin(clock),-.86,.86)
		soldier(on,pos,guards[i],walk,studying,walk==Vector2.ZERO and pos.x>p.x,.81 if i in [2,3,6] else 1.0)
		if i in [2,3,6]:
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
		on.draw_rect(Rect2(point-Vector2.ONE,Vector2(3,3)),Color("ffdc71") if i<guards.size() else Color("8d8670"))
