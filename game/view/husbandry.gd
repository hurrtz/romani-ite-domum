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

const Fields = preload("../core/fields.gd")

# Working farms keep their hens; the crops are the real grain fields.
static func plots(town) -> Dictionary:
	var farms := {}
	for cell in town.s.sites:
		var b: Dictionary = town.s.sites[cell]
		if b.kind=="farm" and b.ready and not b.closing:
			farms[cell] = []
	return farms

# Sheet frames: 0-7 fresh furrows, 8-33 sprouting to green and gold,
# 34-39 ripe, then reaped and stubble. A withered field browns away.
static func phase(s: Dictionary, cell: int, alpha := 0.) -> float:
	var grown:=Fields.growth(s,cell,alpha)
	if grown<1.:return lerpf(4.,33.,grown)/63.
	return 36./63.

static func fields(on, objects: Array, area: Rect2) -> void:
	var s: Dictionary = on.model.s
	for cell in s.get("fields",{}):
		var p:=Lens.pos(cell)+Vector2(0,10)
		if not area.has_point(p) or not on.model.charted(cell):continue
		var grown:=Fields.growth(s,cell,on.fraction)
		var tint:=Color.WHITE
		if grown>1.:tint=Color(.62,.52,.42,clampf(2.-grown,0.,1.)*.9+.1)
		objects.append([p.y-40,"field",p,phase(s,cell,on.fraction),tint])

static func animal(on, row: int, frame: int, p: Vector2, scale := 1.0, left := false, tint := Color.WHITE) -> void:
	var src := Rect2(frame*128,row*128,128,128)
	scale*=Pen.Frames.scale(on)      # animals keep their size beside people
	Pen.Frames.transform(on,p.round(),0.0,Vector2(-scale if left else scale,scale))
	on.draw_texture_rect_region(ANIMALS,Rect2(-32,-46,64,64),src,tint)
	Pen.Frames.transform(on,Vector2.ZERO)

static func crop(on, p: Vector2, phase: float, scale: float, tint := Color.WHITE) -> void:
	var index := clampi(roundi(phase*63),0,63)
	var src := Rect2(index%8*128,floori(index/8.0)*96,128,96)
	on.draw_texture_rect_region(FURROWS,Rect2((p-Vector2(64,63)*scale).round(),Vector2(128,96)*scale),src,tint)

static func clock(town, cell: int, alpha: float) -> float:
	var b: Dictionary = town.s.sites[cell]
	return b.progress+(alpha*town.STEP*town.rate(b.kind) if town.producing(cell) else 0)

static func collect(on,objects: Array,cell: int, beds: Array) -> void:
	var barn := Lens.pos(cell)
	for i in 2:
		var point := barn+Vector2(-20+i*19+5*sin(on.elapsed*.78+i),13+i*5+cos(on.elapsed*1.1))
		objects.append([point.y,"hen",point,i])

# The fold is as small as its shepherd: one plane about its middle (frames.gd).
static func flock(on, cell: int, p: Vector2) -> void:
	Pen.Frames.small(on,p)
	_flock(on,cell,p)
	Pen.Frames.full(on)

static func _flock(on, cell: int, p: Vector2) -> void:
	var sim = on.model
	var b: Dictionary = sim.s.sites[cell]
	var t := clock(sim,cell,on.fraction)
	var phase: float = Workshop.Batches.sheet("fold",t/sim.work_seconds(b))
	# The fleeces go to the flag one by one. The sheep trots off while
	# the shepherd brings the last one away.
	var away:=Workshop.away(sim,b) if b.has("crew") else false
	if away:
		phase=Workshop.resting(sim,cell,b)
		if b.has("errand") and not phase:phase=lerpf(1.,.84,float(b.errand.step)/b.errand.span) if b.errand.leg==Workshop.Colleagues.Step.Leg.HOME else .84
	# Graze in place. Only the sheep at the shears walks in and out.
	var approach_sheep:=smoothstep(.01,.22,phase)-smoothstep(.84,.99,phase)
	var moving:=approach_sheep>0. and approach_sheep<1.
	var patient:=p+Vector2(26-12*approach_sheep,15)
	var f:=roundi(approach_sheep*8.)%8 if moving else int(on.elapsed*2)%8
	animal(on,2,int(on.elapsed*2+5)%8,p+Vector2(-19,12),.76,true)
	animal(on,2,int(on.elapsed*1.6)%8,p+Vector2(4,8),.64)
	if not away and sim.Assignments.ready(b) and (b.progress>0 or sim.producing(cell)):
		var place := p+Vector2(-3,21)
		var approach := smoothstep(0,.27,phase)
		var worker := (p+Vector2(-9,8)).lerp(place,approach)
		var cutting := phase>.27 and phase<=.76
		Workshop.hand(on,4,worker,Pen.Pose.STIR if cutting else Pen.Pose.WALK,t)
	animal(on,(0 if moving else 2)+int(phase>.62),f,patient,.96,phase<.22 and moving)
	if not away and sim.Assignments.ready(b) and phase>.27 and phase<.76:
		var grip := patient+Vector2(-7+3*sin(t*6),-10)
		var span := 2+sin(t*12)
		for side in [-1,1]:
			var end := grip+Vector2(6,span*side)
			on.draw_line(grip-Vector2(3,span*side),end,INK,2.4)
			on.draw_line(grip,end,Color("d4ddd9"),1.2)
		for i in 6:
			var age := fmod(t*2+i*.166,1.0)
			on.draw_circle(grip+Vector2(age*8,9*age-9*sin(PI*age)),1.6,Color(WOOL,1.0-age))
	if phase>.47 and phase<.8:
		Pen.parcel(on,"wool",p+Vector2(9,24))
