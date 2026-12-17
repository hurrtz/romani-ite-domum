extends "bench.gd"

const PEOPLE = preload("../art/porches_atlas.gd")
const Doors = preload("doors.gd")
const DISHES := {"cured":0,"meat":1,"fish":2,"bread":3,"":4}
const SEATS := [Vector2(-32,20),Vector2(-4,28),Vector2(35,21)]
const ROLES := [16,2,13]

static func show(on: Node2D, row: int, f: int, pos: Vector2, left := false) -> void:
	var index: int = on.model.s.culture*PEOPLE.PER_BANK+row*32+f%32
	on.draw_set_transform(pos.round(),0.0,Vector2(-1 if left else 1,1))
	Pen.Frames.draw(on,PEOPLE,index,Vector2.ZERO)
	on.draw_set_transform(Vector2.ZERO)

# Each household's own supper timer controls the appearance, activity
# and departure of one resident. Households without a delivery have no one eating outside.
static func time_outdoors(sim, b: Dictionary, i: int, alpha: float) -> float:
	return Doors.outdoors(sim,b,i,alpha)

static func supper(on, cell: int, b: Dictionary, p: Vector2) -> void:
	for i in Book.HOMES[b.kind]:
		var t := time_outdoors(on.model,b,i,on.fraction)
		var cast: int = (cell+i)%3
		var pos: Vector2 = p+SEATS[i]
		if b.kind=="house":pos=p+Vector2(16,21)
		if b.kind=="court":pos=p+Vector2(-28 if i==0 else 21,25)
		var parts := Doors.goes_inside(cell,i)
		if t<.16 or t>parts-.16:
			continue
		var loc := p+Doors.threshold(on.model.s.culture,b.kind,i)
		var step := smoothstep(.16,1.35,t)-smoothstep(parts-1.35,parts-.16,t)
		if step<1.0:
			var point:=loc.lerp(pos,step)
			if b.kind=="court":
				var bottom:=loc+Vector2(7,6)
				var around:=pos+Vector2(9,8)
				point=loc.lerp(bottom,step*4.0) if step<.25 else bottom.bezier_interpolate(bottom+Vector2(0,20),around,pos,(step-.25)/.75)
			hand(on,ROLES[cast],point,Pen.Pose.WALK,t,(loc.x>pos.x)==(t<2.0))
		else:
			var action: int = DISHES[on.model.dish(b,i)] if t<9.0 else (5 if (cell+i)%2==0 else 6)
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
	if transfer(on.model,cell):
		on.staff.place(15,p+Vector2(-19,24))
		show(on,21,int(on.elapsed*13.0),p+Vector2(-11,22))
	elif amount:
		hand(on,15,p+Vector2(-13,15),Pen.Pose.IDLE,on.elapsed)
