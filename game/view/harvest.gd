extends "bench.gd"

const Places=preload("../core/workplaces.gd")
const JOBS=Places.HARVEST
const ROLES=Places.GROWERS
const STANCES := [
	Vector2(-5,17),Vector2(-7,21),Vector2(-9,17),Vector2(-11,20),
	Vector2(-14,21),Vector2(7,18),Vector2(-13,19),Vector2(-13,21)
]
const DOORS := [
	Vector2(-19,4),Vector2(-5,4),Vector2(-18,6),Vector2(0,6),
	Vector2(-1,5),Vector2(-12,5),Vector2(-9,4),Vector2(0,5)
]
enum Task { DIG, SHAPE, RAKE, MILK, CURE, PICK, PRESS, COOK }

static func work(on: Node2D, id: int, point: Vector2, t: float, speed := 8.0) -> void:
	on.staff.place(ROLES[id],point)
	var frame := int(t*speed)%8
	var nation: int = on.model.s.culture
	on.draw_line(point-Vector2(6,0),point+Vector2(7,0),Color("34243974"),4)
	prop(on,64+nation*64+id*8+frame,point)

static func operate(on: Node2D, kind: String, base: Vector2, t: float, phase: float) -> void:
	var id := JOBS.find(kind)
	var busy := phase>0.0
	var doing := phase>=.12 and phase<.87
	var recipe: Dictionary = Book.RECIPES[kind]
	var point: Vector2 = base+STANCES[id]
	if busy and not doing:
		var arriving := phase<.12
		var amount := smoothstep(0,.12,phase)-smoothstep(.87,1,phase)
		var walk: Vector2 = (base+DOORS[id]).lerp(point,amount)
		var good: String = recipe.out
		if arriving:
			good = recipe.needs.keys()[0] if recipe.needs else ""
		var travel:Vector2=STANCES[id]-DOORS[id]
		walking_hand(on,ROLES[id],walk,t,travel if arriving else -travel,good)
	match id:
		Task.DIG: pit(on,point,t,phase,doing)
		Task.SHAPE: wheel(on,point,t,phase,doing)
		Task.RAKE: pans(on,point,t,phase,doing)
		Task.MILK: dairy(on,point,t,phase,doing)
		Task.CURE: creamery(on,point,t,phase,doing)
		Task.PICK: trees(on,point,t,phase,doing)
		Task.PRESS: squeeze(on,point,t,phase,doing)
		Task.COOK: hearth(on,point,t,phase,doing)

static func pit(on, p: Vector2, t: float, phase: float, active: bool) -> void:
	var table := p+Vector2(27,4)
	prop(on,55,table)
	if not active:
		return
	var f := int(t*6)%8
	if phase<.70:
		work(on,Task.DIG,p,t,6)
		if f>=6:
			var u := fmod(t*6,8)*.5-3
			prop(on,53,p+Vector2(20+u*7,-13+13*u*u),.47)
			cloud(on,table,t,Color("d57532c7"),true)
	else:
		hand(on,ROLES[Task.DIG],p+Vector2(12,2),Pen.Pose.STIR,t)
	if phase>.21:
		prop(on,53 if phase<.72 else 51,table+Vector2(0,-2),.9)

static func wheel(on, p: Vector2, t: float, phase: float, active: bool) -> void:
	var stand := p+Vector2(16,-1)
	prop(on,25,p)
	prop(on,24,stand)
	if not active:
		return
	var frame := clampi(int((phase-.16)*14),0,7)
	var rim := stand-Vector2(0,11)
	var dot := Vector2(sin(t*13)*10,cos(t*13)*3)
	on.draw_rect(Rect2((rim+dot).round(),Vector2(2,1)),LIGHT)
	prop(on,32+frame,rim,.83)
	work(on,Task.SHAPE,p,t,6.0)
	if phase>.68:
		cloud(on,p+Vector2(-20,-56),t,Color("fff0d67a"))

static func pans(on, p: Vector2, t: float, phase: float, active: bool) -> void:
	if not active:
		return
	var travel := sin((phase-.12)*PI/.75)
	var q := p+Vector2(travel*21,-travel*8)
	work(on,Task.RAKE,q,t,6)
	var amount := smoothstep(.18,.86,phase)
	if amount>.05:
		prop(on,52,p+Vector2(16,6),.32+amount*.5)
	for i in 6:
		var age := fmod(t+i*.18,1.0)
		var salt := q+Vector2(19+age*7-1.6*i,-3*sin(PI*age)+2-4*age)
		on.draw_rect(Rect2(salt.round(),Vector2(1.7,1.7)),Color("fcf4cd"))

static func dairy(on, p: Vector2, t: float, phase: float, active: bool) -> void:
	var stall := p+Vector2(21,-5)
	var f := int(t*3)%8
	prop(on,56+f,stall,1.15)
	prop(on,25,p)
	if not active:
		return
	work(on,Task.MILK,p,t,6.0)
	var bucket := p+Vector2(13,4)
	if sin(t*9.4)>.0:
		on.draw_line(stall+Vector2(-3,-4),bucket-Vector2(0,5),Color("ffeed0"),1.4)
	prop(on,26,bucket,.92)
	if phase>.5:
		Pen.icon(on,"milk",p+Vector2(-8,-3),13)

static func creamery(on, p: Vector2, t: float, phase: float, active: bool) -> void:
	var vat := p+Vector2(20,-1)
	prop(on,27,vat)
	if not active:
		return
	if phase<.27:
		hand(on,ROLES[Task.CURE],p,Pen.Pose.LADEN,t,false,"salt")
		for i in 6:
			var u := fmod(t*1.5+i*.15,1.0)
			var q := p+Vector2(10+u*10,-15-sin(PI*u)*6+2*u)
			on.draw_rect(Rect2(q.round(),Vector2(2,2)),LIGHT)
	else:
		work(on,Task.CURE,p,t)
		var a := t*TAU
		for i in 7:
			var q := vat+Vector2(sin(a+i*.97)*9,-12+cos(a+i*.97)*2)
			on.draw_circle(q.round(),1.4,Color("f4b334"))
	if phase>.63:
		prop(on,28,vat+Vector2(14,3),.87)

static func trees(on, p: Vector2, t: float, phase: float, active: bool) -> void:
	var basket := p+Vector2(-4,5)
	prop(on,30,basket)
	prop(on,31,p+Vector2(1,-2))
	if not active:
		return
	var height := smoothstep(.12,.28,phase)-smoothstep(.72,.87,phase)
	var foot := p+Vector2(3,-14)*height
	if phase<.28 or phase>.72:
		walking_hand(on,ROLES[Task.PICK],foot,t,Vector2.UP if phase<.28 else Vector2.DOWN)
	else:
		var cycle := (phase-.28)/.44
		var clock := cycle*4
		work(on,Task.PICK,foot,clock)
		var fall := smoothstep(.65,1.0,fmod(clock,1.0))
		if fall>0.0:
			var a := foot+Vector2(12,-18)
			var fruit := Vector2(lerpf(a.x,basket.x,fall),lerpf(a.y,basket.y-10,fall*fall))
			prop(on,54,fruit)
	if phase>.38:
		prop(on,29,basket-Vector2(0,7),.45+smoothstep(.38,.72,phase)*.36)

static func squeeze(on, p: Vector2, t: float, phase: float, active: bool) -> void:
	var press := p+Vector2(24,1)
	var jar := press+Vector2(24,9)
	var height := smoothstep(.2,.72,phase)-smoothstep(.79,.96,phase)
	prop(on,40+roundi(height*7),press)
	prop(on,49,jar,.7)
	if not active:
		return
	work(on,Task.PRESS,p,t,6)
	if phase>.45 and phase<.8:
		var run := press+Vector2(24,-9)
		var lower := jar-Vector2(0,11)
		on.draw_line(run,lower,Color("ef9e2e"),2)
		on.draw_circle(run.lerp(lower,fmod(t*3,1)),1.6,LIGHT)
	elif phase<.2:
		prop(on,54,press-Vector2(5,20))

static func hearth(on, p: Vector2, t: float, phase: float, active: bool) -> void:
	var fire := p+Vector2(21,1)
	prop(on,48,fire)
	if not active:
		return
	if phase<.25:
		hand(on,ROLES[Task.COOK],p,Pen.Pose.LADEN,t,false,"fruit")
	else:
		work(on,Task.COOK,p,t,7)
		cloud(on,fire-Vector2(0,18),t,Color("fff0d6b7"))
		var flicker := 1.0+sin(t*16)*.85
		on.draw_circle(fire-Vector2(0,3),flicker,Color("ffc62d"))
	if phase>.73:
		prop(on,50,fire+Vector2(16,2),.9)
