extends "bench.gd"

const Lens=preload("lens.gd")

const Craft = preload("craft.gd")
const Step = preload("../core/doorstep.gd")
const ROLES=Craft.ROLES

static func open(on, b: Dictionary, p: Vector2, lead: int) -> void:
	for i in b.crew.size():
		if not b.get("present",0)&(1<<i): continue
		# Whoever is out with a finished good is drawn on that walk.
		if b.has("errand") and i==Step.seat(b.kind):continue
		if Craft.hidden(b.kind,Pen.style(on.model.s,b)):continue
		var role: int = ROLES[b.kind][i-1] if i else lead
		var person:Dictionary=on.model.s.people[b.crew[i]]
		if person.has("return_step"):
			var path:=Craft.reset_path(on.model.s,person)
			var at:=Craft.place(on.model.s,person,on.fraction)
			walking_hand(on,role,p+at,on.elapsed,path[1]-path[0])
			continue
		var pos := Craft.waiting(b.kind,role,i,on.model.s,on.staff.cell,person.get("work_at",0.),Lens.turn)
		var t:float=on.elapsed+.57*role+on.staff.cell*.31
		var word:=speaking(on,b,i)
		if word>=0:hand(on,role,p+pos,Pen.Pose.GREET,t,pos.x>0,"",word)
		else:hand(on,role,p+pos,Pen.Pose.IDLE,t*.65,pos.x>0)

# Whoever has nothing to do stands quietly; the tools lie in the yard, where the
# work goes on. Now and then one says something with a hand and the other
# answers. Somebody whose colleague is still on the way calls out alone.
# Returns the picture of the gesture, or -1.
const TALK:=4.2
const WORD:=.55
static func speaking(on,b:Dictionary,seat:int) -> int:
	if b.crew.size()<2:return -1
	var all:bool=b.present==(1<<b.crew.size())-1
	if not all and seat:return -1
	var moment:=fmod(on.elapsed+on.staff.cell*1.7,TALK)-seat*(WORD+.15)
	return int(moment/WORD*8.) if moment>=0. and moment<WORD else -1
