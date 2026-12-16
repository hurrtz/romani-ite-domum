extends RefCounted

const Pen = preload("brush.gd")
const Timber = preload("forestry.gd")
const Book = preload("../core/catalog.gd")
const STATIONS = preload("../art/stations.png")
const INK := Color("3c2631")
const WOOD := Color("81402a")
const SUN := Color("e4a654")
const LIGHT := Color("ffe6a5")
const METAL := Color("bfbab0")
const ROLE := {
	"saw":8, "brew":9, "tanner":8, "well":3, "ranch":7, "stable":10, "kiln":6, "mine":10,
	"foundry":22, "smith":22, "pan":7, "mint":10, "apiary":23, "pantry":21, "market":1, "inn":3,
	"loom":4, "mill":5, "oven":21, "wharf":1, "yard":10, "barracks":11
}

static func prop(on: Node2D, id: int, p: Vector2, scale := 1.0) -> void:
	var source := Rect2(id%8*80,floori(id/8.0)*64,80,64)
	on.draw_texture_rect_region(STATIONS,Rect2((p-Vector2(40,49)*scale).round(),Vector2(80,64)*scale),source)

static func hand(on: Node2D, role: int, p: Vector2, pose: int, t: float, left := false, cargo := "") -> void:
	var speed := 12.0 if pose == Pen.Pose.WALK else 8.0
	var f := int(t*speed) % 8
	on.draw_line(p-Vector2(6,0),p+Vector2(7,0),Color("34243974"),4)
	Pen.person(on,on.model.s.get("culture",0),role,1 if left else 0,pose,f,p)
	if cargo:
		Pen.cargo(on,cargo,p,Vector2.LEFT if left else Vector2.RIGHT,f)

static func cloud(on: Node2D, p: Vector2, t: float, color: Color, scatter := false) -> void:
	for i in 6:
		var age := fmod(t*(2.5 if scatter else 0.62)+i/6.0,1.0)
		var drift := Vector2(sin(i*12.7),-1)
		var pos := p+drift*Vector2(5,20)*age
		var size := 1.5+3.0*age
		if scatter:
			pos = p + Vector2((-13+i*5)*age,7*age-sin(PI*age)*9)
			size = 2
		on.draw_rect(Rect2(pos.round(),Vector2(size,size)),Color(color,(1-age)*color.a))

static func operate(on: Node2D, cell: int, base: Vector2) -> void:
	var sim = on.model
	var b: Dictionary = sim.s.sites[cell]
	var working: bool = b.progress > 0.0
	var active: bool = working and not b.paused and sim.connected(cell)
	var bonus: float = sim.rate(b.kind) if b.ready and Book.RECIPES.has(b.kind) else 1.0
	var t: float = b.progress + (on.fraction*sim.STEP*bonus if active else 0.0)
	var ratio := clampf(t/sim.work_seconds(b),0.0,1.0)
	if not b.ready:
		if working:
			var p := base+Vector2(22,16)
			hand(on,10,p,Pen.Pose.STRIKE,t,true)
			mallet(on,p,t,-1)
			if fmod(t,1.0)>0.5:
				cloud(on,p+Vector2(-13,-6),t,SUN,true)
		return
	var kind: String = b.kind
	if not ROLE.has(kind):
		return
	match kind:
		"saw": sawmill(on,base+Vector2(1,21),t,ratio,working)
		"brew": brewery(on,base+Vector2(4,20),t,ratio,working)
		"tanner": tannery(on,base+Vector2(10,17),t,ratio,working)
		"ranch","stable": animals(on,base+Vector2(6,11),t,ratio,working,kind)
		"kiln","mine","foundry","smith","pan","mint": metals(on,base,t,ratio,working,kind)
		_: trades(on,base,t,ratio,working,kind,b,cell)

static func sawmill(on: Node2D, p: Vector2, t: float, phase: float, busy: bool) -> void:
	prop(on,0,p,0.93)
	if busy:
		var slide := smoothstep(0.18,0.77,phase)
		var lift := smoothstep(0.0,0.18,phase)
		var a := p+Vector2(-39+slide*32,-9-lift*7)
		var blade := p+Vector2(-3,-16)
		if phase < 0.77:
			Timber.trunk(on,a,a+Vector2(32*(1-slide),-2),0.82)
		if phase >= 0.2:
			var finish := smoothstep(0.76,0.94,phase)
			var start := blade + Vector2(9,8)*finish
			for i in 2:
				var pos := start + Vector2(0,4*i)
				var end := pos + Vector2(30,-3)*slide
				on.draw_line(pos,end,INK,5)
				on.draw_line(pos-Vector2.DOWN,end-Vector2.DOWN,SUN,3)
				on.draw_line(pos-Vector2.DOWN*2,end-Vector2.DOWN*2,LIGHT)
		var operator := p + Vector2(lerpf(-42,-17,lift*0.54+slide*0.46),3)
		hand(on,8,operator,Pen.Pose.STIR,t)
		if phase > 0.18 and phase < 0.77:
			cloud(on,blade,t,Color("ffcc67"),true)
	var stroke := sin(t*17)*3.0 if phase>0.18 and phase<0.77 else 0.0
	prop(on,1,p+Vector2(-5,stroke-1),0.93)
	if busy and phase>0.85:
		prop(on,2,p+Vector2(19,-4),0.76)

static func brewery(on: Node2D, p: Vector2, t: float, phase: float, busy: bool) -> void:
	if busy:
		var pour := phase < 0.19
		var serve := phase > 0.87
		var item := ("grain" if phase<0.1 else "water") if pour else ("ale" if serve else "")
		var worker := p+Vector2(-23-absf(phase-0.5)*6,3)
		hand(on,9,worker,Pen.Pose.LADEN if item else Pen.Pose.STIR,t,serve,item)
	prop(on,3,p,0.9)
	if not busy:
		return
	var top := p+Vector2(0,-21)
	if phase < 0.19:
		for i in 7:
			var a := fmod(t*1.6+i/7.0,1.0)
			var q := top+Vector2(-20+17*a,5*(1-a)-sin(a*PI)*7+i%2)
			on.draw_rect(Rect2(q.round(),Vector2(2,2)),Color("f9d56a") if phase<0.1 else Color("85e8ec"))
	elif phase <= 0.87:
		var dir := t*TAU
		var paddle := top+Vector2(sin(dir)*8,cos(dir)*2)
		var grip := top+Vector2(-19+sin(dir)*3,-5)
		on.draw_line(grip,paddle,INK,4)
		on.draw_line(grip-Vector2.DOWN,paddle-Vector2.DOWN,SUN,2)
		for i in 8:
			var point := top + Vector2(sin(i*.97+dir)*10,cos(dir+i*.97)*3)
			on.draw_circle(point.round(),1.4,LIGHT)
		cloud(on,top,t,Color("fff0d69f"))

static func tannery(on: Node2D, p: Vector2, t: float, phase: float, busy: bool) -> void:
	prop(on,4,p)
	if not busy:
		return
	var worker := p+Vector2(-15+sin(phase*PI)*8,6)
	if phase < 0.18:
		hand(on,8,worker,Pen.Pose.LADEN,t,false,"hide")
	elif phase < 0.87:
		prop(on,5+mini(2,int(phase*3.4)),p)
		hand(on,8,worker,Pen.Pose.STIR,t)
		var v := p+Vector2(3+sin(t*3)*6,-16+cos(t*6)*4)
		on.draw_line(v-Vector2(4,0),v+Vector2(5,1),INK,4)
		on.draw_line(v-Vector2(4,1),v+Vector2(5,0),METAL,2)
	else:
		hand(on,8,worker,Pen.Pose.LADEN,t,true,"leather")

static func animals(on: Node2D, p: Vector2, t: float, phase: float, busy: bool, kind: String) -> void:
	var point := p+Vector2(sin(t*0.82)*9,cos(t*0.82)*2)
	var f := int(t*6)%8
	if kind == "ranch":
		prop(on,8+f,point,0.92)
	else:
		Pen.mover(on,Pen.MULES,1 if cos(t*0.82)<0 else 0,f,point,0.77)
	if busy:
		var who := point+Vector2(-22,4)
		hand(on,ROLE[kind],who,Pen.Pose.STIR if phase>0.3 else Pen.Pose.LADEN,t,false,"grain" if phase<=0.3 else "")

static func mallet(on: Node2D, p: Vector2, t: float, side: int) -> void:
	var f := int(t*8)%8
	var grip := p+Vector2(side*[4,3,1,4,8,9,7,6][f],[-17,-22,-24,-18,-11,-9,-11,-13][f])
	var point := grip + Vector2(side*([6,3,-2,4,7,7,8,7][f]),[-7,-9,-10,-9,-5,-4,-4,-5][f])
	on.draw_line(grip,point,WOOD,3)
	on.draw_line(grip,point,SUN,1)
	on.draw_rect(Rect2(point-Vector2(4,3),Vector2(8,6)),INK)
	on.draw_rect(Rect2(point-Vector2(3,2),Vector2(6,4)),METAL)

static func metals(on: Node2D, p: Vector2, t: float, phase: float, busy: bool, kind: String) -> void:
	var bench := p+Vector2(9,19)
	var role: int = ROLE[kind]
	match kind:
		"smith":
			prop(on,19,bench)
			if busy:
				var pos := bench+Vector2(-16,1)
				hand(on,role,pos,Pen.Pose.STRIKE,t)
				on.draw_line(bench+Vector2(-9,-18),bench+Vector2(4,-18),Color("ff9420"),3)
				mallet(on,pos,t,1)
				if fmod(t,1.0)>0.51:
					cloud(on,bench+Vector2(-5,-17),t,Color("ffe53b"),true)
		"mine":
			var cart := p + Vector2(-14,1) + Vector2(26,13)*sin(phase*PI)
			if busy:
				hand(on,role,cart+Vector2(-18,1),Pen.Pose.STIR,t)
			prop(on,16,cart,0.83)
			if phase>0.1 and phase<0.7:
				prop(on,17,cart,0.83)
		"mint":
			prop(on,20,bench,0.82)
			if busy:
				hand(on,role,bench+Vector2(-18,1),Pen.Pose.STIR,t)
				var press := bench+Vector2(0,-11+4*sin(t*5))
				on.draw_rect(Rect2(press-Vector2(7,3),Vector2(14,5)),INK)
				on.draw_rect(Rect2(press-Vector2(6,2),Vector2(12,2)),SUN)
				if phase>0.45:
					Pen.icon(on,"coin",bench+Vector2(13,-6),16)
		"kiln","foundry":
			if not busy:
				return
			var turn := phase>0.82
			var item: String = Book.RECIPES[kind].out if turn else ("log" if kind=="kiln" else "ore")
			var carrying := phase<0.28 or turn
			var at := p+Vector2(-14+14*sin(phase*PI),12)
			hand(on,role,at,Pen.Pose.LADEN if carrying else Pen.Pose.STIR,t,turn,item if carrying else "")
			if not carrying:
				cloud(on,p+Vector2(16,-4),t,Color("ffa235"),true)
				on.draw_circle(p+Vector2(16,-3),9+sin(t*12),Color("ff952258"))
				if kind == "foundry":
					on.draw_line(p+Vector2(16,-2),p+Vector2(10,9),Color("ff7c15"),4)
					on.draw_line(p+Vector2(15,-2),p+Vector2(10,9),Color("ffed78"),1.5)
		"pan":
			if busy:
				hand(on,role,bench-Vector2(15,0),Pen.Pose.STIR,t)
				var pan := bench+Vector2(-4+3*sin(t*9),-10)
				on.draw_line(pan-Vector2(7,0),pan+Vector2(7,0),INK,6)
				on.draw_line(pan-Vector2(6,1),pan+Vector2(6,-1),Color("71cae7"),3)
				if phase>0.25:
					cloud(on,pan,t,Color("fff367"),true)

static func trades(on: Node2D, p: Vector2, t: float, phase: float, busy: bool, kind: String, b: Dictionary, cell: int) -> void:
	var role: int = ROLE[kind]
	var front := p+Vector2(11,19)
	match kind:
		"loom":
			prop(on,21,front,0.92)
			if busy:
				var reach := int(16*phase)
				for i in reach:
					var v := front+Vector2(-11,-6-i)
					on.draw_line(v,v+Vector2(22,0),Color("458ea4") if i%4 else LIGHT)
				var shuttle := front+Vector2(9*sin(t*9),-8-reach)
				hand(on,role,front-Vector2(17,0),Pen.Pose.STIR,t)
				on.draw_rect(Rect2(shuttle,Vector2(8,3)),SUN)
		"well":
			var rope := p+Vector2(-6,-37)
			var bucket := p+Vector2(-6,-16-10*sin(phase*PI))
			on.draw_line(rope,bucket,WOOD,2)
			prop(on,18,bucket,0.7)
			if busy:
				hand(on,role,p+Vector2(13,10),Pen.Pose.STIR,t,true)
				if phase > 0.62:
					cloud(on,p+Vector2(10,2),t,Color("94eeee"),true)
		"oven":
			prop(on,22,front)
			if busy:
				var pos := front+Vector2(-23,1)
				hand(on,role,pos,Pen.Pose.STIR,t)
				var end := front + Vector2(-7+sin(t*3)*6,-8)
				on.draw_line(pos+Vector2(2,-13),end,WOOD,3)
				on.draw_line(pos+Vector2(2,-14),end,SUN,1)
				if phase>0.35:
					Pen.icon(on,"bread",end+Vector2(0,-2),13)
				cloud(on,front-Vector2(0,14),t,Color("fff2e491"))
		"wharf":
			var path: PackedVector2Array = on.tours[cell]
			var cargo: Array = on.model.needs(b).keys()
			if busy and not cargo.is_empty():
				var step := phase*cargo.size()
				var part: String = cargo[mini(int(step),cargo.size()-1)]
				var fraction := fmod(step,1.0)
				var amount := smoothstep(0,0.50,fraction)-smoothstep(0.55,1,fraction)
				var position := path[0].lerp(path[1],amount*0.81)
				var deliver := fraction<0.53
				var left := (path[1].x<path[0].x)==deliver
				hand(on,role,position,Pen.Pose.LADEN if deliver else Pen.Pose.WALK,t,left,part if deliver else "")
		"mill","pantry","market","inn","yard","barracks":
			if kind in ["pantry","inn","market"]:
				prop(on,23,front,0.74)
			if not busy:
				return
			var goods: Dictionary = on.model.needs(b)
			var part := ""
			if not goods.is_empty():
				var list := goods.keys()
				part = list[mini(list.size()-1,int(phase*list.size()))]
			var offset := 19.0*sin(phase*PI*2)
			var walk := front+Vector2(offset-12,3-offset*0.21)
			if kind == "yard":
				hand(on,role,front,Pen.Pose.STRIKE,t)
				mallet(on,front,t,1)
			elif kind == "barracks":
				hand(on,role,walk,Pen.Pose.WALK,t,phase>0.3 and phase<0.7)
			elif kind in ["inn","market"]:
				hand(on,role,front-Vector2(17,0),Pen.Pose.STIR,t)
				if part:
					Pen.icon(on,part,front-Vector2(1,14),15)
			else:
				if phase > 0.75 and Book.RECIPES.has(kind):
					part = Book.RECIPES[kind].out
				hand(on,role,walk,Pen.Pose.LADEN,t,phase>0.25 and phase<0.75,part)
		"apiary":
			if busy:
				hand(on,role,front-Vector2(21,0),Pen.Pose.STIR,t)
				for i in 12:
					var bee := p+Vector2(29*cos(t*1.6+i*30),-6+9*sin(t*3+2*i))
					on.draw_rect(Rect2(bee.round(),Vector2(3,2)),INK)
					on.draw_rect(Rect2(bee.round(),Vector2(2,1)),LIGHT)
