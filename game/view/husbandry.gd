extends RefCounted

const Lens=preload("lens.gd")

const Way = preload("walkway.gd")
const G = preload("../core/grid.gd")
const Pen = preload("brush.gd")
const Workshop = preload("workshop.gd")
const ANIMALS = preload("../art/animals.png")
# Rows of the sheet, see artwork/pasture.mjs. A sheep has the same three
# in its fleece and shorn.
enum Row { WALK=0, GRAZE=2, PECK=4, BIRD=6, BUTTERFLY=7, STRUT=10, BROWN=16, LIFT=17, BROWN_LIFT=19 }
# A bird by the way it flies (heading.gd).
const FLIGHT := [12,12,14,14,6,6,13,15]
const Face = preload("heading.gd")
# An animal moves in real seconds, three to one of the island's clock.
const REAL := preload("../core/calendar.gd").REAL_SECONDS
const FURROWS = preload("../art/furrows.png")
const INK := Color("422539")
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
	Pen.Frames.cast(on,ANIMALS,Rect2(-32,-46,64,64),src,Vector2.ZERO)
	Pen.Frames.transform(on,Vector2.ZERO)

static func crop(on, p: Vector2, phase: float, scale: float, tint := Color.WHITE) -> void:
	var index := clampi(roundi(phase*63),0,63)
	var src := Rect2(index%8*128,floori(index/8.0)*96,128,96)
	on.draw_texture_rect_region(FURROWS,Rect2((p-Vector2(64,63)*scale).round(),Vector2(128,96)*scale),src,tint)

static func clock(town, cell: int, alpha: float) -> float:
	var b: Dictionary = town.s.sites[cell]
	return b.progress+(alpha*town.STEP*town.rate(b.kind) if town.producing(cell) else 0)

# A hen scratches about in one place, trots a few steps and pecks again.
const PATCH := [Vector2(-5,-1),Vector2(4,1),Vector2(1,-2),Vector2(6,0),Vector2(-2,2)]
const STEPS := 1.1 # seconds on the way, out of
const PAUSE := 6.4 # seconds from one place to the next
const HEN := .95
# On the ground before the walls, whichever way the house faces.
const HENS := [Vector2(-28,24),Vector2(3,31)]
static func collect(on,objects: Array,cell: int, beds: Array) -> void:
	var barn := Lens.pos(cell)
	for i in 2:
		var t:float=on.elapsed*REAL+i*3.7+posmod(cell,11)
		var leg:=floori(t/PAUSE)
		var since:=fmod(t,PAUSE)
		var from:Vector2=PATCH[posmod(leg+i,PATCH.size())]
		var to:Vector2=PATCH[posmod(leg+i+1,PATCH.size())]
		var way:=clampf(since/STEPS,0.,1.)
		var point: Vector2 = barn+HENS[i]+from.lerp(to,way)
		var pose := {"row":Row.STRUT+i,"frame":int(from.distance_to(to)*way*1.5)%8,"left":to.x<from.x}
		if way>=1.:
			var beat:=int((since-STEPS)*7.)%19
			pose.row=Row.PECK+i
			pose.frame=beat if beat<8 else 0
		objects.append([point.y,"hen",point,pose])

# The head is down most of the time. Now and then a sheep looks up.
static func graze(on, row: int, lift: int, seed_value: float, p: Vector2, scale: float, left := false) -> void:
	var t:=fmod(on.elapsed*REAL+seed_value,13.)
	var up:=smoothstep(0.,.8,t-9.)-smoothstep(0.,.8,t-12.)
	if up>0.:animal(on,lift,roundi(7*(1.-up)),p,scale,left)
	else:
		var beat:=int(t*4.)%14
		animal(on,row,beat if beat<8 else 14-beat,p,scale,left)

const SHEEP := .76
# The fold is as small as its shepherd: one plane about its middle (frames.gd).
# The flock grazes on the ground before the fence.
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
	var patient:=p+Vector2(30-12*approach_sheep,60)
	var f:=roundi(approach_sheep*8.)%8 if moving else 0
	graze(on,Row.GRAZE,Row.LIFT,cell,p+Vector2(-46,59),.68,true)
	graze(on,Row.BROWN,Row.BROWN_LIFT,cell+6.,p+Vector2(-24,54),.62)
	if not away and sim.Assignments.ready(b) and (b.progress>0 or sim.producing(cell)):
		var place := p+Vector2(1,66)
		var approach := smoothstep(0,.27,phase)
		var worker := (p+Vector2(-2,50)).lerp(place,approach)
		var cutting := phase>.27 and phase<=.76
		Workshop.hand(on,4,worker,Pen.Pose.STIR if cutting else Pen.Pose.WALK,t)
	# It keeps still for the shears.
	var shorn:=int(phase>.62)
	if approach_sheep>=1. or moving:animal(on,(Row.WALK if moving else Row.LIFT)+shorn,f,patient,SHEEP,phase<.22 and moving)
	else:graze(on,Row.GRAZE+shorn,Row.LIFT+shorn,cell+3.,patient,SHEEP)
	if not away and sim.Assignments.ready(b) and phase>.27 and phase<.76:
		var grip := patient+Vector2(-7+3*sin(t*6),-13)
		var span := 2+sin(t*12)
		for side in [-1,1]:
			var end := grip+Vector2(6,span*side)
			on.draw_line(grip-Vector2(3,span*side),end,INK,2.4)
			on.draw_line(grip,end,Color("d4ddd9"),1.2)
		for i in 6:
			var age := fmod(t*2+i*.166,1.0)
			on.draw_circle(grip+Vector2(age*8,9*age-9*sin(PI*age)),1.6,Color(WOOL,1.0-age))
	if phase>.47 and phase<.8:
		Pen.parcel(on,"wool",p+Vector2(13,69))
