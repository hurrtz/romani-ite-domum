extends "bench.gd"

const Berths = preload("../core/berths.gd")
const Drill=preload("drill.gd")
const Craft = preload("craft.gd")
const TOOLS = preload("../art/helpers_atlas.gd")
const ROLES := {
	"papermill":[10],
	"printer":[15],
	"dyer":[12],
	"smeltery":[9],
	"chartroom":[16],
	"pavilion":[15],
	"stall":[13],"quartermaster":[14],"factor":[15],
	"sandpit":[10],"olive":[4],"oil":[15],
	"glassworks":[9],"fitter":[6],
	"joiner":[10],"cooper":[12],
	"saw":[10],"brew":[6],"tanner":[12],"foundry":[6],"smith":[10],
	"mill":[12],"loom":[16],"market":[15],"inn":[9],"wharf":[14],
	"yard":[8,14],"kitchen":[9],"barracks":[19,18]
}

static func waiting(kind: String, role: int, seat: int, s:Dictionary, cell:int, phase:=0.) -> Vector2:
	if kind in Berths.JOBS and s.sites.has(cell):
		return Berths.survey(s).docks[cell].places[seat]-Berths.G.pos(cell)
	if Craft.YARDS.has(kind):
		var side:int=s.sites.get(cell,{}).get("facing",0)
		var index:=maxi(1,Craft.source(kind,0,phase))
		if kind=="barracks" and role==Drill.ROLE and index>=Drill.Sheet.LEAVING:
			if side:
				var span:=Drill.Guard.RECRUIT_SECONDS
				return Drill.route(s,cell,phase*span,span).point-Berths.G.pos(cell)
			index=Drill.Sheet.LEAVING-1
		return Craft.station(kind,s.culture,side,role,index)
	if not seat:
		return Vector2(-40,11) if kind!="inn" else Vector2(26,17)
	return Vector2(34,17) if kind!="inn" else Vector2(-38,5)

static func station(on, p: Vector2, id: int, phase: float, left := true) -> void:
	on.staff.place([6,16,15,9,14,9][id],p)
	var index: int = (on.model.s.culture*6+id)*16+int(phase*16)%16
	on.draw_set_transform(p.round(),0.0,Vector2(-1 if left else 1,1))
	Pen.Frames.draw(on,TOOLS,index,Vector2.ZERO)
	on.draw_set_transform(Vector2.ZERO)

static func open(on, b: Dictionary, p: Vector2, lead: int) -> void:
	for i in b.crew.size():
		if not b.get("present",0)&(1<<i): continue
		var role: int = ROLES[b.kind][i-1] if i else lead
		var person:Dictionary=on.model.s.people[b.crew[i]]
		var pos := waiting(b.kind,role,i,on.model.s,on.staff.cell,person.get("work_at",0.))
		var t: float = on.elapsed+.57*role if not b.paused else 0
		var greet: bool = t>0 and not on.model.Assignments.ready(b) and not i and fmod(t,5.0)<.91
		hand(on,role,p+pos,Pen.Pose.GREET if greet else Pen.Pose.IDLE,t*.4,pos.x>0)

static func work(on, b: Dictionary, p: Vector2, t: float, ratio: float) -> void:
	match b.kind:
		"foundry":
			station(on,p+Vector2(39,14),0,t*.84)
		"market":
			station(on,p+Vector2(32,19),2,t*.49)
		"inn":
			var u := smoothstep(.1,.45,ratio)-smoothstep(.59,.98,ratio)
			var pos := p+Vector2(-38+u*7,5+u*17)
			if b.get("banquet",false):
				hand(on,9,pos,Pen.Pose.LADEN,t,ratio>.57,"meal" if ratio<.58 else "cider")
			else:
				station(on,pos,3,t*.7,ratio>.57)
		"kitchen":
			station(on,p+Vector2(44,14),5,t*.91)
