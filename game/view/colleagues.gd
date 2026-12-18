extends "bench.gd"

const Lens=preload("lens.gd")

const Craft = preload("craft.gd")
const TOOLS = preload("../art/helpers_atlas.gd")
const ROLES=Craft.ROLES

static func station(on, p: Vector2, id: int, phase: float, left := true) -> void:
	on.staff.place([6,16,15,9,14,9][id],p)
	var index: int = (on.model.s.culture*6+id)*16+int(phase*16)%16
	Pen.Frames.transform(on,p.round(),0.0,Vector2(-1 if left else 1,1))
	Pen.Frames.draw(on,TOOLS,index,Vector2.ZERO)
	Pen.Frames.transform(on,Vector2.ZERO)

static func open(on, b: Dictionary, p: Vector2, lead: int) -> void:
	for i in b.crew.size():
		if not b.get("present",0)&(1<<i): continue
		var role: int = ROLES[b.kind][i-1] if i else lead
		var person:Dictionary=on.model.s.people[b.crew[i]]
		if person.has("return_step"):
			var path:=Craft.reset_path(on.model.s,person)
			var at:=Craft.place(on.model.s,person,on.fraction)
			hand(on,role,p+at,Pen.Pose.WALK,on.elapsed,path[1].x<path[0].x)
			continue
		var pos := Craft.waiting(b.kind,role,i,on.model.s,on.staff.cell,person.get("work_at",0.),Lens.turn)
		var t: float = on.elapsed+.57*role if not b.paused else 0
		var greet: bool = t>0 and not on.model.Assignments.ready(b) and not i and fmod(t,5.0)<.91
		hand(on,role,p+pos,Pen.Pose.GREET if greet else Pen.Pose.IDLE,t*.4,pos.x>0)

static func work(on, b: Dictionary, p: Vector2, t: float) -> void:
	match b.kind:
		"kitchen":
			station(on,p+Vector2(44,14),5,t*.91)
