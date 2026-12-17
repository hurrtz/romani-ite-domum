extends "bench.gd"

const Staff = preload("../core/crews.gd")
const March = preload("march.gd")
const TOOLS = preload("../art/helpers.png")
const ROLES := {
	"quartermaster":[14],"factor":[15],
	"sandpit":[10],"olive":[4],"oil":[15],
	"glassworks":[9],"fitter":[6],
	"joiner":[10],"cooper":[12],
	"saw":[10],"brew":[6],"tanner":[12],"foundry":[6],"smith":[10],
	"mill":[12],"loom":[16],"market":[15],"inn":[9],"wharf":[14],
	"yard":[8,14],"kitchen":[9],"barracks":[19]
}

# The road and arrival clock belong to the simulation. Keep the two
# shipyard workers in order through corners, including on stone streets.
static func collect(on, items: Array, cell: int, b: Dictionary) -> void:
	var h: Dictionary = b.hiring
	for i in h.positions.size():
		var u := Staff.position(on.model.s,b,i,on.fraction)
		if u<0 or u>=h.route.size()-1:
			continue
		var loc := March.sample(h.route,u)
		var pos := loc.origin-loc.y*10.0
		if on.visible_area.has_point(pos):
			items.append([pos.y+3.0,"hire",pos,ROLES[b.kind][i],loc.x,cell,b.paused])

static func walk(on, obj: Array) -> void:
	var v: Vector2 = obj[4]
	var dir := (1 if v.x<0 else 0)+(2 if v.y<0 else 0)
	var pos: Vector2 = obj[2]
	var f := 0 if obj[6] else int(on.elapsed*13.0)%8
	on.draw_line(pos-Vector2(7,0),pos+Vector2(7,0),Color("35243370"),4)
	Pen.person(on,on.model.s.culture,obj[3],dir,Pen.Pose.IDLE if obj[6] else Pen.Pose.WALK,f,pos)
	if on.focus==obj[5]:
		Pen.icon(on,"person",pos-Vector2(0,47),13)

static func station(on, p: Vector2, id: int, phase: float, left := true) -> void:
	var size := Vector2(80,64)
	var index: int = on.model.s.culture*6+id
	var source := Rect2(Vector2(int(phase*16)%16,index)*size,size)
	on.draw_set_transform(p.round(),0.0,Vector2(-1 if left else 1,1))
	on.draw_texture_rect_region(TOOLS,Rect2(Vector2(-40,-49),size),source)
	on.draw_set_transform(Vector2.ZERO)

static func open(on, b: Dictionary, p: Vector2, lead: int) -> void:
	var t: float = on.elapsed if not b.paused else 0.0
	hand(on,lead,p+Vector2(-24,17),Pen.Pose.GREET if int(t)%4==0 else Pen.Pose.IDLE,t)
	for i in Staff.count(b)-1:
		hand(on,ROLES[b.kind][i],p+Vector2(28,16),Pen.Pose.IDLE,t,true)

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
			var pos := p+Vector2(40,18)
			hand(on,19,pos,Pen.Pose.GREET,t*.51,true)
			Pen.mover(on,Pen.FLAGS,on.model.s.culture,int(t*8)%8,pos-Vector2(11,10))
