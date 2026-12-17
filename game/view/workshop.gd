extends "bench.gd"

const Harvest = preload("harvest.gd")
const Porches = preload("porches.gd")
const Craft = preload("craft.gd")
const Colleagues = preload("colleagues.gd")
const ROLE := {
	"reedbed":7,
	"papermill":5,
	"inkworks":9,
	"printer":1,
	"bindery":8,
	"dyeplot":7,
	"dyer":4,
	"tailor":16,
	"loft":4,
	"copperpit":10,
	"smeltery":22,
	"compassmaker":8,
	"chartroom":1,
	"pastryshop":21,
	"pavilion":3,
	"stall":3,"quartermaster":10,"factor":1,
	"sandpit":6,"olive":7,"oil":9,
	"curer":21,"saddler":8,
	"glassworks":22,"fitter":22,
	"joiner":8,"cooper":8,
	"saw":8, "brew":9, "tanner":8, "well":3, "ranch":7, "stable":10, "kiln":6, "mine":10,
	"foundry":22, "smith":22, "pan":7, "mint":10, "apiary":23, "pantry":21, "market":1, "inn":3,
	"loom":4, "mill":5, "oven":21, "wharf":1, "yard":10, "barracks":11
}

static func illustrated(kind: String) -> bool:
	return ROLE.has(kind) or kind in Harvest.JOBS or kind in Book.HOMES or kind=="store"

static func operate(on: Node2D, cell: int, base: Vector2) -> void:
	var sim = on.model
	var b: Dictionary = sim.s.sites[cell]
	if b.kind in Book.HOMES:
		Porches.supper(on,cell,b,base)
		return
	if b.kind=="store":
		Porches.store(on,cell,b,base)
		return
	var working: bool = b.progress>0.0 and sim.Assignments.ready(b)
	var active: bool = working and not b.paused and sim.connected(cell)
	var bonus: float = sim.rate(b.kind) if b.ready and Book.RECIPES.has(b.kind) else 1.0
	var t: float = (b.progress + (on.fraction*sim.STEP*bonus if active else 0.0)) if working else 0.
	var ratio := clampf(t/sim.work_seconds(b),0.0,1.0)
	var kind: String = b.kind
	if not working and not b.closing and b.has("crew") and (kind in sim.Trades.JOBS or kind in Craft.YARDS):
		Colleagues.open(on,b,base,ROLE.get(kind,21))
	elif working:
		Colleagues.work(on,b,base,t,ratio,cell)
		if kind=="smith":
			hand(on,10,base+Vector2(26,20),Pen.Pose.STRIKE,t+.5,true)
			mallet(on,base+Vector2(26,20),t+.5,-1)
		elif kind=="yard":
			mallet(on,base+Vector2(43,15),t+.46,-1)
	if kind in Harvest.JOBS:
		Harvest.operate(on,kind,base,t,ratio)
		return
	if not ROLE.has(kind):
		return
	if Craft.YARDS.has(kind):
		Craft.draw(on,kind,base,ratio)
		if kind=="stall" and ratio>0 and b.sale.good:
			var axle:Vector2=Craft.YARDS.stall.AXLES[Craft.source(kind,0,ratio)]
			for dx in [-6,6]:
				Pen.icon(on,b.sale.good,base+axle+Vector2(1+dx,1),12)
		if kind=="factor" and b.order>=0 and ratio>0 and ratio<.71:
			var parts: Array = Book.COMMISSIONS[b.order].cargo.keys()
			var loading := ratio/.71*parts.size()
			var parcel: String = parts[mini(parts.size()-1,floori(loading))]
			var rise := 3.0*absf(sin(loading*PI))
			Pen.icon(on,parcel,base+Vector2(-11,-9-rise),15)
		return
	match kind:
		"ranch","stable": animals(on,base+Vector2(6,11),t,ratio,working,kind)
		"kiln","mine","foundry","smith","pan","mint": metals(on,base,t,ratio,working,kind)
		_: trades(on,base,t,ratio,working,kind,b,cell)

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
	var grip: Vector2 = p.round()+Pen.Hands.STRIKE[f]*Vector2(side,1)
	var point := grip + Vector2(side*([6,3,-2,4,7,7,8,7][f]),[-7,-9,-10,-9,-5,-4,-4,-5][f])
	on.draw_line(grip,point,WOOD,3)
	on.draw_line(grip,point,SUN,1)
	on.draw_rect(Rect2(point-Vector2(4,3),Vector2(8,6)),INK)
	on.draw_rect(Rect2(point-Vector2(3,2),Vector2(6,4)),Color("625869"))
	on.draw_line(point+Vector2(-3,-2),point+Vector2(2,-2),METAL,1.0)
	on.draw_rect(Rect2(point+Vector2(1 if side>0 else -3,-2),Vector2(2,4)),Color("97909b"))
	on.draw_rect(Rect2(point+Vector2(1 if side>0 else -3,-2),Vector2(2,1)),Color("ffe8a6"))
	on.draw_rect(Rect2(point-Vector2.ONE,Vector2(1,2)),WOOD)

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
		"dyeplot","dyer","tailor","loft","copperpit","smeltery","compassmaker","chartroom","pastryshop","pavilion":
			prop(on,23,front,0.82)
			if not busy:return
			var cargo: Dictionary=on.model.needs(b)
			var part: String=cargo.keys()[0] if cargo else ""
			if phase>.67 and kind in Book.RECIPES:part=Book.RECIPES[kind].out
			if part:Pen.icon(on,part,front-Vector2(2,14),16)
			var stride:=Vector2(4*sin(phase*TAU),0)
			hand(on,role,front-Vector2(19,0)+stride,Pen.Pose.STIR,t)
			for other in Colleagues.ROLES.get(kind,[]):
				hand(on,other,front+Vector2(17,1)-stride,Pen.Pose.GREET if kind=="pavilion" else Pen.Pose.STIR,t+.35,true)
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
