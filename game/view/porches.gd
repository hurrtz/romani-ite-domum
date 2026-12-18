extends "bench.gd"

const PEOPLE = preload("../art/porches_atlas.gd")
const Way = preload("walkway.gd")
const Doors = preload("doors.gd")
const Lens=preload("lens.gd")
const DISHES := {"cured":0,"meat":1,"fish":2,"bread":3,"":4}
const SEATS := [Vector2(-32,20),Vector2(-4,28),Vector2(35,21)]
const ROLES := [16,2,13]

static func show(on: Node2D, row: int, f: int, pos: Vector2, left := false) -> void:
	var index: int = on.model.s.culture*PEOPLE.PER_BANK+row*32+f%32
	Pen.Frames.transform(on,pos.round(),0.0,Vector2(-1 if left else 1,1))
	Pen.Frames.draw(on,PEOPLE,index,Vector2.ZERO)
	Pen.Frames.transform(on,Vector2.ZERO)

# Each household's own supper timer controls the appearance, activity
# and departure of one resident. Households without a delivery have no one eating outside.
static func time_outdoors(sim, b: Dictionary, i: int, alpha: float) -> float:
	return Doors.outdoors(sim,b,i,alpha)

static func supper(on, cell: int, b: Dictionary, p: Vector2) -> void:
	for i in Book.HOMES[b.kind]:
		var t := time_outdoors(on.model,b,i,on.fraction)
		var dining:=t>=0.
		if not dining and i==0:t=Doors.leisure(on.model,cell,b,on.fraction)
		var cast: int = (cell+i)%3
		var pos: Vector2 = p+SEATS[i]
		if b.kind=="house":pos=p+Vector2(16,21)
		if b.kind=="court":pos=p+Vector2(-28 if i==0 else 21,25)
		var parts := Doors.goes_inside(cell,i)
		if t<.16 or t>parts-.16:
			continue
		var step := smoothstep(.16,1.35,t)-smoothstep(parts-1.35,parts-.16,t)
		if step<1.0:
			var path:=Way.yard(on.model.s,cell,pos-p)
			var point:=Way.along(path,step)
			# The far side of the house hides someone stepping outside.
			if point.y<p.y and absf(point.x-p.x)<49:continue
			var towards:=Way.along(path,step+.02)-Way.along(path,step-.02)
			walking_hand(on,ROLES[cast],point,t,towards if t<2. else -towards)
		else:
			var action: int = DISHES[on.model.dish(b,i)] if dining and t<9.0 else (5 if (cell+i)%2==0 else 6)
			var period := 3.8 if action==5 else 2.45
			show(on,action*3+cast,int((t/period+cast*.23)*32),pos,pos.x>p.x)

static func transfer(sim, cell: int) -> bool:
	for q in sim.s.freight.values():
		if q.to==cell or (q.from==cell and not q.aboard):
			return true
	return false

static func parcel(on, a: Vector2) -> void:
	on.draw_rect(Rect2(a-Vector2(5,8),Vector2(9,9)),INK)
	on.draw_rect(Rect2(a-Vector2(4,7),Vector2(7,7)),WOOD)
	on.draw_rect(Rect2(a-Vector2(4,7),Vector2(7,2)),SUN)
	on.draw_rect(Rect2(a-Vector2(3,5),Vector2(5,4)),Color("aa5032"))
	on.draw_rect(Rect2(a-Vector2(2,7),Vector2(1,7)),LIGHT)
	on.draw_rect(Rect2(a-Vector2(4,3),Vector2(7,1)),SUN)

static func store(on, cell: int, b: Dictionary, p: Vector2) -> void:
	var good: String = b.stocking
	var amount: int = on.model.amount(cell,good)
	if good:
		# Each visible parcel stands for a unit on the rack. Reservations
		# stay on the rack until a carrier physically collects them.
		for i in mini(Book.STOREHOUSE,amount):
			var a := p+Vector2(19+(i%4)*8,22-floori(i/4.0)*8)
			parcel(on,a)
		Pen.icon(on,good,p+Vector2(30,-3),19)
	if b.paused or b.closing or not on.model.connected(cell) or not on.model.Assignments.ready(b):
		return
	# Check the ledger between handoffs, including before the first load.
	var pace:=13.0 if transfer(on.model,cell) else 5.0
	on.staff.place(15,p+Vector2(-19,24))
	show(on,21,int(on.elapsed*pace),p+Vector2(-11,22))

# Each lookout has a brass eyepiece just behind the upper rail. The
# scout and the glass share the reflection of the building below them.
const EYE := [Vector2(16.5,-76),Vector2(13.5,-70.5),Vector2(15,-75),Vector2(17,-57.5)]
static func observe(on,cell:int,b:Dictionary,p:Vector2) -> void:
	var n:int=on.model.s.culture
	var side:=Lens.side(b.facing)
	var axis:=Pen.direction(n,b.kind,side)
	var t:float=on.elapsed+cell*.71
	var tilt:=sin(t*1.1)*.28-.08
	var reach:=cos(t*.74)
	var eye:Vector2=EYE[n]+Vector2(reach*1.5,sin(t*2.)*.55)
	var who:=15
	var pose:=Pen.body(who,Pen.Face.RIGHT,Pen.Pose.IDLE,int(t*5)%8)
	var body=Pen.PEOPLE[n]
	var crown:float=(Pen.Frames.bounds(body,pose).position.y-body.PIVOT.y)/body.DENSITY
	var foot:=eye+Vector2(-2,(-crown-5)*Pen.Frames.size(on,body))
	on.staff.place(who,p+foot*axis)
	if axis.x<0:Pen.reflect(on,p)
	Pen.Frames.patch(on,body,pose,p+foot,Rect2(-10,crown,20,19))
	var dir:=Vector2.from_angle(tilt)
	var start:=p+eye
	var rim:=start+dir*(10+reach*2)
	on.draw_line(start,rim,INK,3.5)
	on.draw_line(start,rim,SUN,1.5)
	on.draw_line(start.lerp(rim,.52),rim,WOOD,2.5)
	on.draw_line(start.lerp(rim,.52)-Vector2.UP*.5,rim,SUN,1.)
	on.draw_circle(rim,2.6,INK)
	on.draw_circle(rim,1.9,SUN)
	on.draw_circle(rim+Vector2(.6,0),1.3,Color("3b727d"))
	if reach>.7:on.draw_circle(rim+Vector2(.6,-.6),.85,Color("e6ffff"))
	if axis.x<0:Pen.Frames.transform(on,Vector2.ZERO)
