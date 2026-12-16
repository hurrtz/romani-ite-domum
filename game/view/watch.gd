extends RefCounted

const G = preload("../core/grid.gd")
const Pen = preload("brush.gd")
const Guard = preload("../core/garrison.gd")
const Book = preload("../core/catalog.gd")

static func collect(on, objects: Array) -> void:
	var s: Dictionary = on.model.s
	for g in s.guards:
		if g.path.is_empty():
			continue
		var i := floori(g.position)
		var a := G.pos(g.path[i])
		var b := G.pos(g.path[i+1])
		var v := (b-a).normalized()
		var t: float = clampf(g.position-i+on.fraction/G.time_cost(g.path[i],g.path[i+1],s.paving),0,1)
		var p := a.lerp(b,t)+v.orthogonal()*7.0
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
			objects.append([p.y+17,"watch",p,b,here])

static func soldier(on, p: Vector2, g: Dictionary, v: Vector2, drill := false) -> void:
	var moving := not v.is_zero_approx()
	var pose := Pen.Pose.WALK if moving else (Pen.Pose.GREET if drill else Pen.Pose.IDLE)
	var id := Guard.identity(on.model.s,g)
	var frame := int(on.elapsed * (14.0 if moving else 4.0) + id) % 8
	var side := (1 if v.x<0 else 0) + (2 if v.y<0 else 0)
	on.draw_line(p-Vector2(7,0),p+Vector2(7,0),Color("32223577"),4)
	Pen.person(on,g.get("origin",on.model.s.culture),Pen.WATCH[id%Pen.WATCH.size()],side,pose,frame,p)
	var rank := Guard.rank(g)
	for i in rank:
		var bead := p+Vector2(3*i+1-1.5*rank,-40)
		on.draw_rect(Rect2(bead.round(),Vector2(2,3)),Color("6c351d"))
		on.draw_rect(Rect2(bead.round(),Vector2(1,2)),Color("fff0a0"))

static func yard(on, p: Vector2, b: Dictionary, guards: Array) -> void:
	if guards.is_empty():
		Pen.icon(on,"shield",p+Vector2(0,-46),18)
		return
	var f := int(on.elapsed*7)%8
	Pen.mover(on,Pen.FLAGS,on.model.s.culture,f,p+Vector2(28,13),1.22)
	var n := mini(guards.size(),3)
	var training: bool = b.train and b.stock.get("coin",0) > 0
	for i in n:
		var pos := p+Vector2(-7+(i-(n-1)*0.5)*16,22-absf(i-(n-1)*0.5)*5)
		var a: float = fmod(on.elapsed*0.9+i,TAU)
		if training and sin(a) < 0:
			pos += Vector2(cos(a)*6,2)
			soldier(on,pos,guards[i],Vector2.RIGHT)
		else:
			soldier(on,pos,guards[i],Vector2.ZERO,training)
	var capacity: int = Book.GARRISONS[b.kind].capacity
	for i in capacity:
		var point := p+Vector2((i-(capacity-1)*0.5)*5,29)
		on.draw_rect(Rect2(point-Vector2(2,2),Vector2(5,5)),Color("503932"))
		on.draw_rect(Rect2(point-Vector2.ONE,Vector2(3,3)),Color("ffdc71") if i<guards.size() else Color("8d8670"))
