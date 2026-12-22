extends "bench.gd"

const Lens=preload("lens.gd")

const Craft = preload("craft.gd")
const Step = preload("../core/doorstep.gd")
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
		# Whoever is out with a finished good is drawn on that walk.
		if b.has("errand") and i==Step.seat(b.kind):continue
		if Craft.hidden(b.kind,on.model.s.culture):continue
		var role: int = ROLES[b.kind][i-1] if i else lead
		var person:Dictionary=on.model.s.people[b.crew[i]]
		if person.has("return_step"):
			var path:=Craft.reset_path(on.model.s,person)
			var at:=Craft.place(on.model.s,person,on.fraction)
			walking_hand(on,role,p+at,on.elapsed,path[1]-path[0])
			continue
		var pos := Craft.waiting(b.kind,role,i,on.model.s,on.staff.cell,person.get("work_at",0.),Lens.turn)
		var t:float=on.elapsed+.57*role+on.staff.cell*.31
		var moment:=fmod(t,5.7)
		var tool:String=person.tool
		if tool and moment<2.1:
			inspect_tool(on,role,p+pos,tool,moment,pos.x>0)
		else:
			var greet:bool=not i and not on.model.Assignments.ready(b) and moment>4.75
			hand(on,role,p+pos,Pen.Pose.GREET if greet else Pen.Pose.IDLE,t*.65,pos.x>0)

# Between batches inspect the tool the worker actually brought. The
# first three poses lift the wrist without landing a blow or producing
# anything. Leave the other hand free to signal approaching colleagues.
static func inspect_tool(on,role:int,at:Vector2,tool:String,time:float,left:bool) -> void:
	var frame:=roundi(2.*sin(PI*time/2.1))
	hand(on,role,at,Pen.Pose.STRIKE,time,left,"",frame)
	var side:=-1 if left else 1
	var grip:Vector2=Pen.Hands.STRIKE[frame]*Vector2(side,1)
	var centre:=at+(grip+Vector2(side*3,-2))*Pen.Frames.scale(on)
	Pen.tool(on,tool,centre,12.,left)

static func work(on, b: Dictionary, p: Vector2, t: float) -> void:
	match b.kind:
		"kitchen":
			station(on,p+Vector2(44,14),5,t*.91)
