extends "bench.gd"

const Staff = preload("../core/crews.gd")
const Brigade = preload("brigade.gd")
const Craft = preload("craft.gd")
const Doors = preload("doors.gd")
const G = preload("../core/grid.gd")
const TOOLS = preload("../art/helpers_atlas.gd")
const ROLES := {
	"stall":[13],"quartermaster":[14],"factor":[15],
	"sandpit":[10],"olive":[4],"oil":[15],
	"glassworks":[9],"fitter":[6],
	"joiner":[10],"cooper":[12],
	"saw":[10],"brew":[6],"tanner":[12],"foundry":[6],"smith":[10],
	"mill":[12],"loom":[16],"market":[15],"inn":[9],"wharf":[14],
	"yard":[8,14],"kitchen":[9],"barracks":[19,18]
}

static func waiting(kind: String, role: int, seat: int) -> Vector2:
	if Craft.YARDS.has(kind):
		var feet: Array = Craft.YARDS[kind].CAST[role]
		return feet[1]+Vector2(1,20)
	if not seat:
		return Vector2(-40,11) if kind!="inn" else Vector2(26,17)
	if kind=="barracks" and seat==2: return Vector2(3,25)
	if kind=="yard" and seat==2:
		return Vector2(-16,26)
	return Vector2(34,17) if kind!="inn" else Vector2(-38,5)

static func approach(s: Dictionary, b: Dictionary, i: int, alpha: float) -> Dictionary:
	var u := Staff.position(s,b,i,alpha)
	var path: Array = b.hiring.route
	var role: int = ROLES[b.kind][i]
	var sill := Doors.threshold(s.culture,"hall")
	var end := waiting(b.kind,role,i+1)
	var pos := Brigade.route(path,u,sill,end)
	var delta := Brigade.route(path,u+.024,sill,end)-Brigade.route(path,u-.024,sill,end)
	return {"pos":pos,"direction":Brigade.facing(delta),"u":u,"frame":floori(u*12)%8,
		"role":role,"there":u>=path.size()-1}

static func collect(on, items: Array, cell: int, b: Dictionary) -> void:
	for i in b.hiring.positions.size():
		var walk := approach(on.model.s,b,i,on.fraction)
		if walk.u<=0 or walk.there:
			continue
		if walk.u<.96:
			var gate:=Doors.place(on.model.s.culture,"hall")
			var key:=Vector2i(G.HOME,gate.z)
			on.arrivals[key]=maxf(1.0-smoothstep(.35,.96,walk.u),on.arrivals.get(key,0.0))
		var pos: Vector2 = walk.pos
		if on.visible_area.has_point(pos):
			var front: bool = on.focus==cell and walk.u>b.hiring.route.size()-2.35
			items.append([pos.y+(139.0 if front else 3.0),"hire",pos,walk,cell,b.paused])

static func walk(on, obj: Array) -> void:
	var data: Dictionary = obj[3]
	var pos: Vector2 = obj[2]
	on.draw_line(pos-Vector2(7,0),pos+Vector2(7,0),Color("35243370"),4)
	Pen.person(on,on.model.s.culture,data.role,data.direction,Pen.Pose.IDLE if obj[5] else Pen.Pose.WALK,data.frame,pos)
	if on.focus==obj[4] and on.show_marker and on.staff.selected.x<0:
		Pen.icon(on,"person",pos-Vector2(0,47),13)

static func station(on, p: Vector2, id: int, phase: float, left := true) -> void:
	var foot := p+Vector2(-6 if left else 6,2) if id==1 else p
	on.staff.place([6,16,15,9,14,9][id],foot)
	var index: int = (on.model.s.culture*6+id)*16+int(phase*16)%16
	on.draw_set_transform(p.round(),0.0,Vector2(-1 if left else 1,1))
	Pen.Frames.draw(on,TOOLS,index,Vector2.ZERO)
	on.draw_set_transform(Vector2.ZERO)

static func open(on, b: Dictionary, p: Vector2, lead: int) -> void:
	for i in b.crew.size():
		if not b.get("present",0)&(1<<i): continue
		var role: int = ROLES[b.kind][i-1] if i else lead
		var pos := waiting(b.kind,role,i)
		var t: float = on.elapsed+.57*role if not b.paused else 0
		var greet: bool = t>0 and not on.model.Assignments.ready(b) and not i and fmod(t,5.0)<.91
		hand(on,role,p+pos,Pen.Pose.GREET if greet else Pen.Pose.IDLE,t*.4,pos.x>0)

static func work(on, b: Dictionary, p: Vector2, t: float, ratio: float, cell: int) -> void:
	match b.kind:
		"foundry":
			station(on,p+Vector2(39,14),0,t*.84)
		"loom":
			station(on,p+Vector2(42,19),1,t*.93)
		"mill":
			var out := ratio>.63
			var stride := sin(ratio*TAU)
			hand(on,12,p+Vector2(33+stride*9,13+stride*4),Pen.Pose.LADEN,t,not out,"flour" if out else "grain")
		"market":
			station(on,p+Vector2(32,19),2,t*.49)
		"inn":
			var u := smoothstep(.1,.45,ratio)-smoothstep(.59,.98,ratio)
			var pos := p+Vector2(-38+u*7,5+u*17)
			if b.get("banquet",false):
				hand(on,9,pos,Pen.Pose.LADEN,t,ratio>.57,"meal" if ratio<.58 else "cider")
			else:
				station(on,pos,3,t*.7,ratio>.57)
		"wharf":
			var mooring: PackedVector2Array = on.tours[cell]
			var dock := mooring[0].lerp(mooring[1],.76)
			var left := mooring[1].x<mooring[0].x
			station(on,dock+Vector2(16 if left else -16,5),4,t*.54,left)
		"yard":
			station(on,p+Vector2(-39,12),4,t*.57,false)
			hand(on,8,p+Vector2(43,15),Pen.Pose.STRIKE,t+.46,true)
		"kitchen":
			station(on,p+Vector2(44,14),5,t*.91)
		"barracks":
			var phase:=sin(t*1.65)
			hand(on,18,p+Vector2(phase*14,26+phase*6),Pen.Pose.WALK,t,cos(t*1.65)<0)
			var pos := p+Vector2(40,18)
			hand(on,19,pos,Pen.Pose.GREET,t*.51,true)
			Pen.mover(on,Pen.FLAGS,on.model.s.culture,int(t*8)%8,pos-Vector2(11,10))
