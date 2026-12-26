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
const PADDIES = preload("../art/paddies.png")

const Fields = preload("../core/fields.gd")

# Working farms keep their hens; the crops are the real grain fields.
static func plots(town) -> Array:
	var farms := []
	for cell in town.s.sites:
		var b: Dictionary = town.s.sites[cell]
		if b.kind=="farm" and b.ready and not b.closing:
			farms.append(cell)
	return farms

# The points around every farm, whoever owns it. Wild plants stay away from
# there for good and do not come and go with each harvest.
static func tilled(towns:Array) -> Dictionary:
	var ground:={}
	for s in towns:
		for cell in s.sites:
			if s.sites[cell].kind!="farm":continue
			for ring in Fields.Trails.rings(cell,Fields.Trails.span(s,"farm")):
				for n in ring:ground[n]=true
	return ground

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
		objects.append([p.y-40,"field",p,phase(s,cell,on.fraction),tint,PADDIES if Fields.Trails.Terrain.wet(s,cell) else FURROWS])

static func animal(on, row: int, frame: int, p: Vector2, scale := 1.0, left := false, tint := Color.WHITE) -> void:
	var src := Rect2(frame*128,row*128,128,128)
	scale*=Pen.Frames.scale(on)      # animals keep their size beside people
	Pen.Frames.transform(on,p.round(),0.0,Vector2(-scale if left else scale,scale))
	on.draw_texture_rect_region(ANIMALS,Rect2(-32,-46,64,64),src,tint)
	Pen.Frames.cast(on,ANIMALS,Rect2(-32,-46,64,64),src,Vector2.ZERO)
	Pen.Frames.transform(on,Vector2.ZERO)

static func crop(on, p: Vector2, phase: float, scale: float, tint := Color.WHITE, sheet: Texture2D = FURROWS) -> void:
	var index := clampi(roundi(phase*63),0,63)
	var src := Rect2(index%8*128,floori(index/8.0)*96,128,96)
	on.draw_texture_rect_region(sheet,Rect2((p-Vector2(64,63)*scale).round(),Vector2(128,96)*scale),src,tint)

static func clock(town, cell: int, alpha: float) -> float:
	var b: Dictionary = town.s.sites[cell]
	return b.progress+(alpha*town.STEP*town.pace(cell) if town.producing(cell) else 0)

# A hen scratches about in one place, trots a few steps and pecks again.
const PATCH := [Vector2(-5,-1),Vector2(4,1),Vector2(1,-2),Vector2(6,0),Vector2(-2,2)]
const STEPS := 1.1 # seconds on the way, out of
const PAUSE := 6.4 # seconds from one place to the next
const HEN := .95
# On the ground before the walls, whichever way the house faces.
const HENS := [Vector2(-28,24),Vector2(3,31)]
static func collect(on,objects: Array,cell: int) -> void:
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
static func graze(on, row: int, lift: int, seed_value: float, p: Vector2, scale: float, left := false, shown := 1.) -> void:
	var t:=fmod(on.elapsed*REAL+seed_value,13.)
	var up:=smoothstep(0.,.8,t-9.)-smoothstep(0.,.8,t-12.)
	var tint:=Color(1.,1.,1.,shown)
	if up>0.:animal(on,lift,roundi(7*(1.-up)),p,scale,left,tint)
	else:
		var beat:=int(t*4.)%14
		animal(on,row,beat if beat<8 else 14-beat,p,scale,left,tint)

const SHEEP := .76
# The fold is as small as its shepherd: one plane about her yard (frames.gd).
# The flock grazes on the ground before the fence. The sheep whose turn it is
# belongs to the drawing of the yard (artwork/shearing.mjs) while she works;
# until 2026-12-23 it slid to and fro here under a pair of drawn lines.
const Shearing := preload("../art/shearing_atlas.gd")
const OTHERS := [Vector2(-74,9),Vector2(-60,6)]
static func flock(on, cell: int, p: Vector2) -> void:
	var sim = on.model
	var b: Dictionary = sim.s.sites[cell]
	var way := Workshop.Craft.axis("fold",Pen.style(sim.s,b),Lens.side(b.facing))
	var base := p+Workshop.Craft.pivot("fold",Pen.style(sim.s,b),Lens.side(b.facing))*way
	var left := way.x<0.
	Pen.Frames.small(on,base)
	graze(on,Row.BROWN,Row.BROWN_LIFT,cell+6.,base+OTHERS[1]*way,.62,left)
	graze(on,Row.GRAZE,Row.LIFT,cell,base+OTHERS[0]*way,.68,not left)
	if Workshop.time_at(on,cell,b)<=0.:
		var wool := fleece(sim,cell,b)
		var spot := base+Shearing.FLOCK*way
		if wool<1.:graze(on,Row.GRAZE+1,Row.LIFT+1,cell+3.,spot,SHEEP,left)
		if wool>0.:graze(on,Row.GRAZE,Row.LIFT,cell+3.,spot,SHEEP,left,wool)
	Pen.Frames.full(on)

# How much wool the sheep of the last round has again: it grows while the
# shepherd comes back from the flag. Below 0 it is not with the others.
static func fleece(sim, cell: int, b: Dictionary) -> float:
	var held:=Workshop.resting(sim,cell,b)
	if held>0.:
		var picture:=Workshop.Craft.source("fold",0,held)
		if picture<Shearing.LED:return 1.
		return 0. if picture>=Shearing.BACK else -1.
	var errand:Dictionary=b.get("errand",{})
	if errand.is_empty():return 1.
	return float(errand.step)/errand.span if errand.leg==Workshop.Colleagues.Step.Leg.HOME else 0.
