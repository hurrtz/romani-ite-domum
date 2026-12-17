extends RefCounted

const G = preload("../core/grid.gd")
const Builders = preload("../core/builders.gd")
const Pen = preload("brush.gd")
const Doors = preload("doors.gd")
const March = preload("march.gd")
const Layout = preload("../art/scaffold_layout.gd")
const PEOPLE = preload("../art/builders_atlas.gd")
const CAST := [6,1,10,4,13,7]
const TRADES := ["Surveyor","Carpenter","Roofer","Roofer","Rigger","Mason"]
const ROSTERS := {3:[0,1,2],4:[0,1,3,4],5:[0,1,3,4,5],6:[0,1,3,4,5,2]}

static func scaffold(kind: String, height: int) -> int:
	return 2 if height > 91 or kind=="fort" else (1 if height > 66 else 0)

static func size_of(kind: String, culture: int) -> int:
	return scaffold(kind,Pen.Measurements.HEIGHTS[culture][Pen.TYPES.find(kind)])

static func post(row: int, role: int) -> Vector2:
	var w: int = Layout.WIDTHS[row]
	match role:
		0: return Vector2(-26,21+row*2)
		1: return Vector2(26,21+row*2)
		2: return Vector2(-w-2,Layout.HEEL)
		3: return Vector2(w+2,Layout.HEEL)
		4: return Vector2(w+19,5)
		_: return Vector2(-w-19,6)

static func seat(people: int, i: int) -> int:
	return ROSTERS[people][i]

# Offset people towards the Hall door and their work station gradually
# on the two end stretches. Use the same curve in reverse on recall.
static func route(path: Array, u: float, sill: Vector2, dest: Vector2) -> Vector2:
	var loc := March.sample(path,u)
	var offset := -loc.y*8.0
	var from_home := smoothstep(.0,1.0,u)
	var near := smoothstep(0,1.0,(path.size()-1-u)/minf(1.76,path.size()-1.0))
	var point := loc.origin+dest.lerp(sill.lerp(offset,from_home),near)
	# Walk around the front of the work yard, keeping clear of the
	# machinery installed as the last workers pick up their tools.
	var d := path.size()-1-u
	if d<1.6:
		var here := G.pos(path.back())
		var dx := absf(point.x-here.x)
		var turn := smoothstep(.0,.32,d)*(1.0-smoothstep(.88,1.6,d))
		var across := 1.0-smoothstep(24,72,dx)
		var apron := here.y+35.0-.17*dx
		point.y+=maxf(0,apron-point.y)*turn*across
	return point

static func facing(v: Vector2) -> int:
	return int(v.x<0)+2*int(v.y<0)

static func pose(culture: int, role: int, direction: int, frame: int, still: bool) -> int:
	return culture*PEOPLE.PER_BANK+(role*4+direction)*16+(8 if still else 0)+frame%8

static func spot(s: Dictionary, team: Dictionary, kind: String, i: int, back: bool, paused: bool, alpha: float) -> Dictionary:
	var path: Array = team.route
	var u := Builders.step(s,team,i,0.0 if paused else alpha,back)
	var length := float(path.size()-1)
	var role := seat(Builders.Plans.crew(kind),i+int(not back))
	var dest := post(size_of(kind,s.culture),role)
	var sill := Doors.threshold(s.culture,"hall")
	var point := route(path,u,sill,dest)
	var still := paused or u>=length
	var dir := int(dest.x>0)
	var beat := 0
	if not still:
		var v := route(path,u+.024,sill,dest)-route(path,u-.024,sill,dest)
		dir=facing(-v if back else v)
		beat=floori((length-u if back else u)*12)
	elif not paused:
		beat=floori((s.tick+alpha)*.31)+3*role
	return {"pos":point,"u":u,"role":role,"idle":still,"pose":pose(s.culture,role,dir,beat,still)}

static func collect(on, items: Array, team: Dictionary, kind: String, back := false, paused := false) -> void:
	var cell: int = team.route.back()
	var gate := Doors.place(on.model.s.culture,"hall")
	var key := Vector2i(G.HOME,gate.z)
	for i in team.positions.size():
		var walk := spot(on.model.s,team,kind,i,back,paused,on.fraction)
		var u: float = walk.u
		if u<=0 or (not back and u>=team.route.size()-1):
			continue
		if u<.96:
			var level := 1.0-smoothstep(.35,.96,u)
			on.arrivals[key]=maxf(level,on.arrivals.get(key,0.0))
		var p: Vector2 = walk.pos
		if on.visible_area.has_point(p):
			# Keep the crew in front of the unfinished lot and Hall door.
			var focus: bool = on.focus==cell and u>=team.route.size()-2.35
			var layer := p.y+(135.0 if focus else 3.0)
			items.append([layer,"builder",p,walk.pose,cell,CAST[walk.role],back])

static func draw(on, pos: Vector2, frame: int) -> void:
	on.draw_line(pos-Vector2(7,0),pos+Vector2(7,0),Color("35243370"),4)
	Pen.Frames.draw(on,PEOPLE,frame,pos)

static func wait_at(on, p: Vector2, data: Dictionary, role: int) -> void:
	var dest := post(data.row,role)
	var frame := 0 if data.paused else floori(on.elapsed*3.1)+role*3
	on.staff.place(CAST[role],p+dest)
	draw(on,p+dest,pose(data.culture,role,int(dest.x>0),frame,true))
