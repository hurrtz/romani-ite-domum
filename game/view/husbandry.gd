extends RefCounted

const Lens=preload("lens.gd")

const Way = preload("walkway.gd")
const G = preload("../core/grid.gd")
const Pen = preload("brush.gd")
const Workshop = preload("workshop.gd")
const ANIMALS = preload("../art/animals.png")
const FURROWS = preload("../art/furrows.png")
const INK := Color("422539")
const SOIL := Color("75442c")
const WHEAT := Color("f5b534")
const STRAW := Color("fff286")
const WOOL := Color("fff4db")

# Prefer a visible strip in front of the barn, then try the other sides.
# Fields stay available for construction. A surrounded farm uses its yard.
static func plots(town) -> Dictionary:
	var farms := {}
	var occupied := {}
	for cell in town.s.sites:
		var b: Dictionary = town.s.sites[cell]
		if b.kind=="farm" and b.ready and not b.closing:
			farms[cell] = []
	for turn in 3:
		for cell in farms:
			for d in G.STEPS:
				var crop: int = cell+d
				if occupied.has(crop) or town.s.roads.has(crop) or not town.open_land.has(crop):
					continue
				occupied[crop] = true
				farms[cell].append(crop)
				break
	return farms

static func animal(on, row: int, frame: int, p: Vector2, scale := 1.0, left := false, tint := Color.WHITE) -> void:
	var src := Rect2(frame*128,row*128,128,128)
	scale*=Pen.Frames.scale(on)      # animals keep their size beside people
	Pen.Frames.transform(on,p.round(),0.0,Vector2(-scale if left else scale,scale))
	on.draw_texture_rect_region(ANIMALS,Rect2(-32,-46,64,64),src,tint)
	Pen.Frames.transform(on,Vector2.ZERO)

static func crop(on, p: Vector2, phase: float, scale: float) -> void:
	var index := clampi(roundi(phase*63),0,63)
	var src := Rect2(index%8*128,floori(index/8.0)*96,128,96)
	on.draw_texture_rect_region(FURROWS,Rect2((p-Vector2(64,63)*scale).round(),Vector2(128,96)*scale),src)

static func clock(town, cell: int, alpha: float) -> float:
	var b: Dictionary = town.s.sites[cell]
	return b.progress+(alpha*town.STEP*town.rate(b.kind) if town.producing(cell) else 0)

static func field(cell: int, plots_for_site: Array) -> Vector2:
	return Lens.pos(cell)+Vector2(5,19) if plots_for_site.is_empty() else Lens.pos(plots_for_site[0])

static func trail(s: Dictionary, cell: int, where: Vector2, target: Vector2) -> PackedVector2Array:
	var field_cell:=Lens.pick(where)
	if cell==field_cell:
		return Way.yard(s,cell,target-Lens.pos(cell))
	return Way.trail(s,[cell,field_cell],Way.Doors.entry(s,cell),target,Lens.turn)

static func farmer(s: Dictionary, cell: int, where: Vector2, phase: float, scale: float) -> Array:
	var a := where+Vector2(-39,6)*scale
	var b := where+Vector2(34,8)*scale
	var end := where+Vector2(9,15)*scale
	var p: Vector2
	var v: Vector2
	var pose := Pen.Pose.WALK
	if phase<.13:
		var path:=trail(s,cell,where,a)
		var u:=phase/.13
		p=Way.along(path,u)
		v=Way.along(path,u+.02)-Way.along(path,u-.02)
	elif phase<.31:
		p = a.lerp(b,(phase-.13)/.18)
		v = Vector2.RIGHT
		pose = Pen.Pose.STIR
	elif phase<.555:
		p = b.lerp(a,(phase-.31)/.245)+Vector2(0,sin((phase-.31)*PI/.245)*7.5)*scale
		v = Vector2.LEFT if p.x>where.x else Vector2.RIGHT
		pose = Pen.Pose.STIR
	elif phase<.78:
		p = a.lerp(b,(phase-.555)/.225)
		v = Vector2.RIGHT
		pose = Pen.Pose.STIR
	elif phase<.845:
		p = b.lerp(end,(phase-.78)/.065)
		v = Vector2.LEFT
		pose = Pen.Pose.STIR
	else:
		var path:=trail(s,cell,where,end)
		var u:=(1.-phase)/.155
		p=Way.along(path,u)
		v=Way.along(path,u-.02)-Way.along(path,u+.02)
		pose = Pen.Pose.LADEN
	return [p.y+3.0,"farmer",p,v,phase,pose]

static func collect(on,objects: Array,cell: int, beds: Array) -> void:
	var sim = on.model
	var b: Dictionary = sim.s.sites[cell]
	var phase := clampf(clock(sim,cell,on.fraction)/sim.work_seconds(b),0.0,1.0)
	var scale := .42 if beds.is_empty() else 1.0
	var where := field(cell,beds)
	if beds.is_empty():
		objects.append([where.y-1,"garden",where,phase])
	else:
		crop(on,where,phase,1.0)
		# The two smaller perimeter beds show a younger crop and a windbreak.
		for i in range(1,beds.size()):
			var f := .36 if i==1 else .53
			crop(on,Lens.pos(beds[i]),f+.026*sin(on.elapsed*2+i),.86)
	if sim.Assignments.ready(b) and (sim.producing(cell) or b.progress>0):
		objects.append(farmer(sim.s,cell,where,phase,scale)+[cell])
	var barn := Lens.pos(cell)
	for i in 2:
		var point := barn+Vector2(-20+i*19+5*sin(on.elapsed*.78+i),13+i*5+cos(on.elapsed*1.1))
		objects.append([point.y,"hen",point,i])

# Somebody small with all they carry: one plane about the feet (frames.gd).
static func draw_farmer(on, obj: Array) -> void:
	Pen.Frames.small(on,(obj[2] as Vector2).round())
	_draw_farmer(on,obj)
	Pen.Frames.full(on)

static func _draw_farmer(on, obj: Array) -> void:
	var p: Vector2 = obj[2]
	var v: Vector2 = obj[3]
	var phase: float = obj[4]
	var pose: int = obj[5]
	var side := -1 if v.x<0 else 1
	var angle:=int(v.x<0) if pose==Pen.Pose.STIR else Pen.Face.of(v)
	var t := phase*15.0
	var frame := int(t*(8 if pose==Pen.Pose.STIR else 13))%8
	on.draw_line(p-Vector2(7,0),p+Vector2(7,0),Color("35243780"),4)
	Pen.person(on,on.model.s.culture,7,angle,pose,frame,p)
	var hand := p+Vector2(6*side,-12)
	if phase<.31:
		on.draw_circle(hand,4,SOIL)
		on.draw_line(hand-Vector2(3,2),hand+Vector2(3,-2),WHEAT,2)
		if phase>=.13:
			for i in 9:
				var age := fmod(t*1.6+i*.11,1.)
				var q := hand+Vector2(age*(7+i),age*12-sin(age*PI)*11)
				on.draw_rect(Rect2(q.round(),Vector2(2,2)),STRAW)
	elif phase<.555:
		var bucket := hand+Vector2(side*3,3)
		Workshop.prop(on,18,bucket,.62)
		for i in 8:
			var u := fmod(t*2.35+i*.125,1.)
			var q := bucket + Vector2(side*(4+(8+i*.85)*u),4*u-sin(u*PI)*5)
			on.draw_line(q,q+Vector2(0,2),Color("8eeaed"),1.55)
	elif phase<.845:
		var tip := p+Vector2(side*(12+4*sin(t*6)),1)
		on.draw_line(hand-Vector2(side*4,4),tip,INK,2.4)
		on.draw_line(hand-Vector2(side*4,4),tip,Workshop.SUN,1.3)
		on.draw_circle(hand,1.8,Workshop.LIGHT)
		for i in range(-2,3):
			on.draw_line(tip+Vector2(i*2,0),tip+Vector2(i*2,3),SOIL)
		on.draw_line(tip-Vector2(5,0),tip+Vector2(5,0),WHEAT,2)
	else:
		bundle(on,hand,side)

static func bundle(on, p: Vector2, side: int) -> void:
	for i in 12:
		var a := p+Vector2(side*(3+i*.72),-10+i%4)
		var b := p+Vector2(side*(-9+i*.73),10-i%3)
		var waist := p+Vector2(side*(i*.31-.4),0)
		var color := WHEAT if i%2 else Workshop.SUN
		on.draw_line(a,waist,color,1.6)
		on.draw_line(b,waist,color,1.6)
		on.draw_line(a,a+Vector2(side*(1+i%3),-4+i%2),STRAW if i%2 else WHEAT,2)
	on.draw_line(p-Vector2(3,2),p+Vector2(6,2),INK,3)
	on.draw_line(p-Vector2(3,3),p+Vector2(6,1),Workshop.SUN,1)
	on.draw_rect(Rect2(p-Vector2(2,1),Vector2(3,3)),Workshop.LIGHT)

# The fold is as small as its shepherd: one plane about its middle (frames.gd).
static func flock(on, cell: int, p: Vector2) -> void:
	Pen.Frames.small(on,p)
	_flock(on,cell,p)
	Pen.Frames.full(on)

static func _flock(on, cell: int, p: Vector2) -> void:
	var sim = on.model
	var b: Dictionary = sim.s.sites[cell]
	var t := clock(sim,cell,on.fraction)
	var phase: float = t/sim.work_seconds(b)
	# Graze in place. Only the sheep at the shears walks in and out.
	var approach_sheep:=smoothstep(.01,.22,phase)-smoothstep(.84,.99,phase)
	var moving:=approach_sheep>0. and approach_sheep<1.
	var patient:=p+Vector2(26-12*approach_sheep,15)
	var f:=roundi(approach_sheep*8.)%8 if moving else int(on.elapsed*2)%8
	animal(on,2,int(on.elapsed*2+5)%8,p+Vector2(-19,12),.76,true)
	animal(on,2,int(on.elapsed*1.6)%8,p+Vector2(4,8),.64)
	if sim.Assignments.ready(b) and (b.progress>0 or sim.producing(cell)):
		var place := p+Vector2(-3,21)
		var approach := smoothstep(0,.27,phase)-smoothstep(.76,1,phase)
		var worker := (p+Vector2(-9,8)).lerp(place,approach)
		var cutting := phase>.27 and phase<=.76
		var pose := Pen.Pose.STIR if cutting else (Pen.Pose.LADEN if phase>.76 else Pen.Pose.WALK)
		Workshop.hand(on,4,worker,pose,t,phase>.76,"wool" if phase>.76 else "")
	animal(on,(0 if moving else 2)+int(phase>.62),f,patient,.96,phase<.22 and moving)
	if sim.Assignments.ready(b) and phase>.27 and phase<.76:
		var grip := patient+Vector2(-7+3*sin(t*6),-10)
		var span := 2+sin(t*12)
		for side in [-1,1]:
			var end := grip+Vector2(6,span*side)
			on.draw_line(grip-Vector2(3,span*side),end,INK,2.4)
			on.draw_line(grip,end,Color("d4ddd9"),1.2)
		for i in 6:
			var age := fmod(t*2+i*.166,1.0)
			on.draw_circle(grip+Vector2(age*8,9*age-9*sin(PI*age)),1.6,Color(WOOL,1.0-age))
	if phase>.47 and phase<.84:
		Pen.icon(on,"wool",p+Vector2(9,24),17)
