extends RefCounted

const Lens=preload("lens.gd")

const Face=preload("heading.gd")
const Hands = preload("../art/hands.gd")
const Frames = preload("frames.gd")
const Porters = preload("porters.gd")
const Measurements = preload("../art/sockets.gd")
const WHEEL = preload("../art/waterwheel_atlas.gd")
const Calendar = preload("../core/calendar.gd")
const BELL = preload("../art/belfry_atlas.gd")
const LINES = preload("../art/lines_atlas.gd")
const STANDARDS = preload("../art/standards_atlas.gd")
const LAMPLIGHT = preload("../art/lamplight_atlas.gd")
const SCONCE := Vector2(-4,-10)
const MULES = preload("../art/mules.png")
const FLAGS = preload("../art/flags.png")
const HOUSES = [preload("../art/houses_atlas.gd"),preload("../art/houses_saffron_atlas.gd"),
	preload("../art/houses_fjord_atlas.gd"),preload("../art/houses_jade_atlas.gd"),preload("../art/houses_celt_atlas.gd")]
const BACKS = [preload("../art/houses_rear_atlas.gd"),preload("../art/houses_saffron_rear_atlas.gd"),
	preload("../art/houses_fjord_rear_atlas.gd"),preload("../art/houses_jade_rear_atlas.gd"),preload("../art/houses_celt_rear_atlas.gd")]
const FACADES = HOUSES + BACKS
const FINDS = preload("../art/finds.png")
const RELICS = preload("../art/relics.png")
# The sizes each relic is drawn in, one block of nine below the other.
const RELIC := [100.0,50.0,32.0]
const SEAL := 8
const GOODS = preload("../art/goods.png")
const PEOPLE = [preload("../art/aurelia_atlas.gd"),preload("../art/saffron_atlas.gd"),
	preload("../art/fjord_atlas.gd"),preload("../art/jade_atlas.gd"),preload("../art/celt_atlas.gd")]
# The same people in the dress of a trade, and their hands before a good.
const DRESS = [preload("../art/dress_aurelia_atlas.gd"),preload("../art/dress_saffron_atlas.gd"),
	preload("../art/dress_fjord_atlas.gd"),preload("../art/dress_jade_atlas.gd"),preload("../art/dress_celt_atlas.gd")]
const SLEEVES = preload("../art/dress_arms_atlas.gd")
const Dress = preload("../art/dress.gd")
const RESIDENTS := 24
enum Pose { WALK, LADEN, IDLE, STRIKE, STIR, TOW, GREET }
const PORTERS := [1,0,3,2,4,5,12,13,14,15,16,17]
const WATCH := [18,11,20,19]
const NATURE = preload("../art/nature_atlas.gd")
const STONE = preload("../art/granite_atlas.gd")
const Granite = preload("../core/granite.gd")
const Approach = preload("../core/approach.gd")
const TYPES = Approach.TYPES
const ITEMS := ["log","board","stone","grain","flour","bread","fish","wool","cloth","barter","person","road","chart","home","remove","book",
	"water","ale","hide","leather","mule","coal","ore","iron","cattle","gold","coin","honey","ration","shield","chest","treaty",
	"clay","pot","salt","milk","cheese","fruit","cider","meal","medal","caravan","games","scales",
	"meat","","furniture","barrel","harness","fittings","glass","sand","olives","oil","sapling","tracks",
	"reeds","paper","ink","prints","books","madder","dyed","clothes","pennant","malachite","copper","compass","charts","pastry","rosette","host",
	"buckler","sword","mail","helm","boots","longbow","","spyglass"]
const ICON := Vector2(40, 40)
const PARCEL_WIDTH:=16.
const OUTCROPS := [6,7,16,17,18,19,20,21]
const STONE_TINT := [Color.WHITE,Color(.81,.928,1.055),Color(1.11,.838,.666),Color(.896,1.03,.86),Color(.863,.9,1.04)]

# Use the same stone on the chart and in the settlement.
static func stone(s: Dictionary) -> Color:
	return STONE_TINT[s.options.get("landscape",0)]

static func outcrop(s:Dictionary,cell:int) -> int:
	return OUTCROPS[posmod(hash(Vector2i(Approach.G.seed_key(cell),s.seed)),OUTCROPS.size())]

static func rock(on,s:Dictionary,cell:int,pos:Vector2,scale:float,frost:float,tint:=Color.WHITE) -> void:
	var step:=Granite.stage(s,cell)
	var model:=outcrop(s,cell)
	var atlas=NATURE if step==0 else STONE
	var frame:int=model if step==0 else (step-1)*OUTCROPS.size()+OUTCROPS.find(model)
	if frost<1.:Frames.draw(on,atlas,frame,pos,scale,stone(s)*tint)
	if frost>0.:Frames.draw(on,atlas,frame+(40 if step==0 else 48),pos,scale,tint*Color(1,1,1,frost))

static func winter(on, id: int, pos: Vector2, scale := 1.0, tint := Color.WHITE) -> void:
	var frost: float = on.frost
	if frost < 1.0:
		var light := stone(on.model.s) if id in OUTCROPS else Color.WHITE
		Frames.draw(on,NATURE,id,pos,scale,light*tint)
	if frost > 0.0:
		Frames.draw(on,NATURE,id+40,pos,scale,tint*Color(1,1,1,frost))

static func key(culture: int, kind: String) -> int:
	return Approach.key(culture,kind)

# The two other views are reflections in the vertical through the plot.
# Use that one axis for every attachment, right down to the moving latch.
static func profile(culture: int, side: int) -> int:
	return culture+(HOUSES.size() if side<0 else 0)

static func reflected(culture: int, kind: String, side: int) -> bool:
	return Approach.reflected(culture,kind,side)

static func direction(culture: int, kind: String, side: int) -> Vector2:
	return Approach.direction(culture,kind,side)

static func beacon(culture:int,side:int) -> Vector2:
	return Measurements.BEACONS[culture]*direction(culture,"light",side)

static func reflect(on: CanvasItem, p: Vector2) -> void:
	Frames.transform(on,Vector2(2*p.x,0),0,Vector2(-1,1))

static func elevation(on: CanvasItem, culture: int, id: int, pos: Vector2, scale: float, tint: Color) -> void:
	# Sails have an additional 40 world units below their axis.
	if id%Measurements.STRIDE==15:
		pos.y += 40*scale
	Frames.draw(on,FACADES[culture],id,pos,scale,tint)

static func swing(seconds: float) -> int:
	if seconds<Calendar.HALF_DAY:
		return 16
	var age := fmod(seconds,Calendar.HALF_DAY)
	var pull := sin(age*PI/(2.0*Calendar.BELL_DELAY))
	return 16+roundi(16*pull*exp(-1.26*maxf(0,age-Calendar.BELL_DELAY)))

static func hoist(on: CanvasItem, kind: String, p: Vector2, culture: int, scale: float, tint: Color, seconds: float) -> void:
	if kind=="hall":
		Frames.draw(on,BELL,swing(seconds),p+Measurements.BELLS[culture]*scale,scale*Measurements.BELL_SCALE[culture],tint)
	var site := key(culture,kind)
	if not Measurements.MASTS.has(site):
		return
	var gust := int(seconds*7.0+sin(seconds*2.35)*.72)
	for mast in Measurements.MASTS[site]:
		var pin := p+Vector2(mast.x,mast.y)*scale
		var id: int = mast.z*8+posmod(gust+mast.x,8)
		Frames.draw(on,STANDARDS,id,pin,scale,tint)

static func hanging(kind: String, stock: int) -> int:
	match kind:
		"house": return 0
		"terrace": return 7
		"loom": return mini(stock,6) if stock>0 else -1
	return -1

static func linen(on: CanvasItem, kind: String, pos: Vector2, culture: int, scale: float, tint: Color, seconds: float, stock: int) -> void:
	var row := hanging(kind,stock)
	if row<0:
		return
	var gust := int(seconds*8.0+sin(seconds*2.35)*1.6+pos.x*.027)
	Frames.draw(on,LINES,(culture*8+row)*16+posmod(gust,16),pos,scale,tint)

# Model one vertical plane for the linen sails. Its horizontal spar
# recedes along the face of the tower. Rotate in that plane before
# projecting to the screen, including in the reflected view.
static func rotor(culture:int,side:int,point:Vector2,scale:float,angle:float) -> Transform2D:
	var facing:=direction(culture,"mill",side)
	var pivot:Vector2=Measurements.WINDMILLS[culture]*facing
	var across:=Vector2(.83,.415)*facing
	var plane:=Transform2D(across*scale,Vector2.DOWN*scale,point+pivot*scale)
	return plane*Transform2D(angle,Vector2.ZERO)

static func sails(on:CanvasItem,culture:int,side:int,point:Vector2,scale:float,tint:Color,angle:float) -> void:
	Frames.matrix(on,rotor(culture,side,point,scale,angle))
	elevation(on,culture,Approach.frame("sails"),Vector2.ZERO,1.,tint)
	Frames.transform(on,Vector2.ZERO)

# How far the sails turn for one sack of flour, a little under one round.
const MILL_TURN:=6.2
static func mill_angle(town, cell:int, alpha:float) -> float:
	var b:Dictionary=town.s.sites[cell]
	var extra:float=town.STEP*town.rate("mill")*alpha if town.producing(cell) else 0.
	return fmod((b.output+(b.progress+extra)/town.work_seconds(b))*MILL_TURN,TAU)

static func house(on: CanvasItem, kind: String, pos: Vector2, culture: int, scale := 1.0, tint := Color.WHITE, side:=0) -> void:
	var flip:=reflected(culture,kind,side)
	if flip:reflect(on,pos)
	elevation(on,profile(culture,side),Approach.frame(kind),pos,scale,tint)
	linen(on,kind,pos,culture,scale,tint,0,6)
	hoist(on,kind,pos,culture,scale,tint,0)
	if flip:Frames.transform(on,Vector2.ZERO)
	if kind=="mill":sails(on,culture,side,pos,scale,tint,0.)

# Two full revolutions per batch. Eight equal spokes repeat the image
# each eighth of a turn. A stopped press holds its last angular position.
static func axle(sim, cell: int, fraction: float) -> int:
	var b: Dictionary=sim.s.sites[cell]
	var phase: float=b.progress
	if fraction>0 and phase>0 and sim.producing(cell):
		phase+=fraction*sim.STEP*sim.rate(b.kind)
	var span:int=WHEEL.PER_BANK/WHEEL.AXLES.size()
	return span*sim.s.culture+floori(phase*16.0*span/sim.work_seconds(b))%span

static func dwelling(on, kind: String, pos: Vector2, culture: int, tint := Color.WHITE, cell := -1) -> void:
	var id := Approach.frame(kind)
	var frost: float = on.frost
	var site:Dictionary=on.model.s.sites.get(cell,{})
	var side:int=Lens.side(site.get("facing",0))
	var face:=profile(culture,side)
	var flip:=reflected(culture,kind,side)
	if flip:reflect(on,pos)
	if frost<1.0:
		elevation(on,face,id,pos,1.0,tint)
	if frost>0.0:
		elevation(on,face,id+Measurements.STRIDE,pos,1.0,tint*Color(1,1,1,frost))
	if cell>=0 and tint.a==1.0:
		lamps(on,kind,pos,face,on.night,on.elapsed,cell)
	# A paper mill whose wheel is only painted (no measured axle) keeps it still.
	if kind=="papermill" and cell>=0 and WHEEL.AXLES[culture]!=null:
		Frames.draw(on,WHEEL,axle(on.model,cell,on.fraction),pos+WHEEL.AXLES[culture],1.0,tint)
	var bolts: int = on.model.amount(cell,"cloth") if kind=="loom" and cell>=0 else 0
	linen(on,kind,pos,culture,1.0,tint,on.elapsed,bolts)
	var staffed:bool=not site.has("beds") or on.model.on_watch(cell)>0
	if kind=="lookout" and cell>=0:
		staffed=on.model.Assignments.ready(site) and not site.paused and on.model.connected(cell)
	if staffed:
		hoist(on,kind,pos,culture,1.0,tint,on.elapsed)
	if flip:Frames.transform(on,Vector2.ZERO)
	if kind=="mill":
		var angle:=mill_angle(on.model,cell,on.fraction) if cell>=0 else 0.
		sails(on,culture,side,pos,1.,tint,angle)

# Draw the lamp in the same pass as its owner, so later shutters, tools,
# porters and animals all mask its bright centre. Counter the twilight tint.
static func lamps(on: Node2D, kind: String, p: Vector2, culture: int, night: float, seconds: float, cell: int) -> void:
	if night<=.03:
		return
	var index: int = Measurements.LAMPS.get(key(culture,kind),-1)
	if index<0:
		return
	var light: Color = on.modulate
	var phase := seconds*1.83+cell*.27
	var intensity := night*(.924+.048*sin(phase)+.028*cos(phase*3.1))
	var tint := Color(1.0/light.r,1.0/light.g,1.0/light.b,intensity)
	Frames.draw(on,LAMPLIGHT,index,p,1.0,tint)

static func street_light(on: Node2D, pole: Vector2, night: float) -> void:
	var a := pole+SCONCE
	var ink := Color("382331")
	on.draw_line(a-Vector2(1,6),pole+Vector2(0,-16),ink,1)
	on.draw_line(a-Vector2(0,6),a,Color("d9994e"),1)
	on.draw_rect(Rect2(a-Vector2(2.5,4),Vector2(5,8)),ink)
	on.draw_rect(Rect2(a-Vector2(1.5,3),Vector2(3,5)),Color("ae7745"))
	on.draw_line(a-Vector2(2,3),a+Vector2(2,-3),Color("efbb55"),1)
	on.draw_line(a-Vector2(2,-2),a+Vector2(2,2),Color("b26a39"),1)
	if night>.03:
		var light: Color = on.modulate
		on.draw_rect(Rect2(a-Vector2(1.5,2),Vector2(3,4)),Color(1.0/light.r,.87/light.g,.44/light.b,night))

# One bit per world pixel. No texture readback on the first hover.
static var hall_masks:={}
static func hall_at(culture:int,side:int,point:Vector2) -> bool:
	var sheet=FACADES[profile(culture,side)]
	if reflected(culture,"hall",side):point.x=-point.x
	var bell:Vector2=Measurements.BELLS[culture]
	if Rect2(bell-Vector2(7,1),Vector2(14,12)).has_point(point):return true
	for mast in Measurements.MASTS.get(key(culture,"hall"),[]):
		if Rect2(Vector2(mast.x,mast.y-18),Vector2(23,15)).has_point(point):return true
	var at:Vector2=point+sheet.PIVOT/sheet.DENSITY
	var size:Vector2=sheet.SIZE/sheet.DENSITY
	if not Rect2(Vector2.ZERO,size).has_point(at):return false
	if not hall_masks.has(culture):
		hall_masks[culture]=Marshalls.base64_to_raw(Measurements.HALLS[culture])
	var i:=floori(at.y)*int(size.x)+floori(at.x)
	return (hall_masks[culture][i>>3]&(1<<(i&7)))!=0

# Whether a building's picture hides a point of the ground behind it,
# measured from its own plot. The Hall has an exact mask. Elsewhere
# take the body of the picture without eaves, chimney tops and masts.
static func covers(s:Dictionary,cell:int,point:Vector2) -> bool:
	var b:Dictionary=s.sites[cell]
	var side:int=Lens.side(b.get("facing",0))
	if b.kind=="hall":return hall_at(s.culture,side,point)
	var id:=Approach.frame(b.kind)
	if id<0:return false
	var body:Rect2=Measurements.BOUNDS[profile(s.culture,side)*TYPES.size()+id]
	if reflected(s.culture,b.kind,side):body.position.x=-body.end.x
	var eaves:=6.+.1*body.size.x
	return body.grow_individual(-eaves,-12.,-eaves,0.).has_point(point)

static func silhouette(kind: String, culture: int, side:=0) -> Rect2:
	var site := key(culture,kind)
	var visible: Rect2 = Measurements.BOUNDS[key(profile(culture,side),kind)]
	for mast in Measurements.MASTS.get(site,[]):
		visible = visible.merge(Rect2(Vector2(mast.x,mast.y-19),Vector2(24,18)))
	if kind == "mill":
		# Enclose every angle of a 43-unit spar under the same projection.
		visible=visible.merge(Rect2(Measurements.WINDMILLS[culture]-Vector2(36,47),Vector2(72,94)))
	if reflected(culture,kind,side):visible.position.x=-visible.end.x
	return visible

static func miniature(on: CanvasItem, kind: String, culture: int, box: Rect2, limit := 1.0) -> void:
	var visible := silhouette(kind,culture)
	var factor := minf(limit,minf(box.size.x/visible.size.x,box.size.y/visible.size.y))
	var point := box.get_center()-visible.get_center()*factor
	house(on,kind,point,culture,factor)

const ToolSheet=preload("../art/equipment.gd")
const TOOLS=preload("../art/instruments.png")
static func tool(on: CanvasItem, key: String, point: Vector2, width:=32., left:=false, step_y:=0.) -> void:
	var index:=ToolSheet.KEYS.find(key)
	if index<0: return
	var span:=Vector2.ONE*width
	var source:=Vector2(index%ToolSheet.ROW,floori(float(index)/ToolSheet.ROW))*ToolSheet.TILE
	var size:=Vector2.ONE*ToolSheet.TILE
	var target:=Rect2((point-span*.5).round()+Vector2(0,step_y),span)
	if left: target.size.x=-target.size.x
	on.draw_texture_rect_region(TOOLS,target,Rect2(source,size))

# Let goods rise with the hands after rounding the base grip. Keep
# any existing portrait transform intact for the foreground arm.
static func icon(on: CanvasItem, kind: String, point: Vector2, size := 28.0, top := -INF, step_y:=0.) -> void:
	picture(on,kind,point,roundf(size*1.17),top,step_y)

static func parcel(on:CanvasItem,kind:String,point:Vector2,top:=-INF,step_y:=0.) -> void:
	picture(on,kind,point,Frames.local_width(PARCEL_WIDTH),top,step_y)

static func picture(on:CanvasItem,kind:String,point:Vector2,width:float,top:float,step_y:float) -> void:
	if kind.begins_with("kit/"):
		tool(on,kind.trim_prefix("kit/"),point,width,false,step_y)
		return
	var id := ITEMS.find(kind)
	if kind=="boat":
		rowing_boat(on,(point+Vector2(0,step_y)).round(),width/40.)
		return
	var src := Rect2(Vector2(id % 4, floori(id / 4.0)) * ICON, ICON)
	var span := Vector2.ONE*width
	var target:=Rect2((point-span/2).round()+Vector2(0,step_y),span)
	if top>=target.end.y:return
	if top>target.position.y:
		# Clip the source and destination equally. A blind passing over
		# a shelf conceals its contents without moving or scaling them.
		var edge:=src.size.y*(top-target.position.y)/target.size.y
		src.position.y+=edge
		src.size.y-=edge
		target.size.y=target.end.y-top
		target.position.y=top
	on.draw_texture_rect_region(GOODS,target,src)

# The finds are drawn at the buildings' density, two picture pixels to a
# unit. Rows 0-2 hold the three settings, row 3 the chest alone; the same
# four rows follow in winter.
const CHEST_ALONE := 3
static func cache(on: CanvasItem, id: int, step: int, point: Vector2, factor := 1.0, frost := 0.0) -> void:
	var size := Vector2(256,224)
	var target := Rect2((point-Vector2(64,85)*factor).round(),size*.5*factor)
	if frost<1.0:
		on.draw_texture_rect_region(FINDS,target,Rect2(Vector2(step,id)*size,size))
	if frost>0.0:
		on.draw_texture_rect_region(FINDS,target,Rect2(Vector2(step,id+4)*size,size),Color(Color.WHITE,frost))

static func relic(on: CanvasItem, id: int, point: Vector2, width := 100.0, tint := Color.WHITE) -> void:
	var size:float = RELIC[0] if width>60 else (RELIC[1] if width>36 else RELIC[2])
	var top:float = 0. if width>60 else 3*RELIC[0]+(0. if width>36 else 3*RELIC[1])
	var source := Rect2(Vector2(id%3,floori(id/3.0))*size+Vector2(0,top),Vector2.ONE*size)
	var span := Vector2.ONE*width
	on.draw_texture_rect_region(RELICS,Rect2((point-span*.5).round(),span),source,tint)

static func mover(on: CanvasItem, tex: Texture2D, row: int, frame: int, point: Vector2, scale := 1.0) -> void:
	var animal := tex==MULES
	var cell := Vector2(128,112) if animal else Vector2(96,96)
	var origin := Vector2(64,90) if animal else Vector2(28,86)
	var unit := .5*scale*(Frames.scale(on) if animal else 1.)
	on.draw_texture_rect_region(tex,Rect2((point-origin*unit).round(),cell*unit),Rect2(Vector2(frame,row)*cell,cell))

# A role below 24 is a resident in their own clothes. Any other is a row of
# the sheets in the dress of a trade.
static func dressed(kind:String,role:int) -> int:
	return Dress.KINDS.get(kind,{}).get(role,role)

# Who that is: names, strides and hands go by the resident.
static func resident(role:int) -> int:
	return role if role<RESIDENTS else Dress.BASE[role-RESIDENTS]

static func sheet(culture:int,role:int):
	return PEOPLE[culture] if role<RESIDENTS else DRESS[culture]

static func body(role: int, direction: int, pose: int, frame: int) -> int:
	if role<RESIDENTS:return (role*7+pose)*64+direction*8+frame%8
	var row:=role-RESIDENTS
	var first:int=Dress.FIRST[row]*Dress.BLOCK
	var outdoors:=row<Dress.OUTDOORS
	match pose:
		Pose.WALK:return first+direction*8+frame%8
		Pose.LADEN:return first+64+direction*8+frame%8
		Pose.STRIKE,Pose.TOW:
			if outdoors:return first+Dress.BLOCK+(64 if pose==Pose.TOW else 0)+direction*8+frame%8
			pose=Pose.STIR if pose==Pose.STRIKE else Pose.WALK
			if pose==Pose.WALK:return first+direction*8+frame%8
	# Somebody who stands is seen from the front, on the land from any side.
	var part:int=[Pose.IDLE,Pose.STIR,Pose.GREET].find(pose)
	if direction<2 or not outdoors:return first+CARRIED+96+part*16+direction%2*8+frame%8
	return first+Dress.BLOCK+128+part*48+(direction-2)*8+frame%8

# Somebody in the dress of a trade with a good in both arms: eight steps,
# then four stages of setting it down, as in Porters.
const CARRIED:=128
static func bearer(role:int,direction:int,step:int) -> int:
	return Dress.FIRST[role-RESIDENTS]*Dress.BLOCK+CARRIED+direction*12+step

# Projected offsets belong to the clothed model seen in this direction.
# A front or rear wrist is off-centre even on a perfectly vertical road.
static func palm(culture:int,role:int,direction:int,frame:int,track:=Hands.LADEN) -> Vector2:
	return track[(culture*RESIDENTS+resident(role))*8+direction][frame%8]

static func person(on: CanvasItem, culture: int, role: int, direction: int, pose: int, frame: int, point: Vector2, scale := 1.0) -> void:
	var shift:=Vector2.ZERO
	if pose in [Pose.WALK,Pose.LADEN,Pose.TOW] and scale==1.0:
		shift=Porters.walk_offset(on,frame%8,point)
	if shift:Frames.transform(on,shift)
	Frames.draw(on,sheet(culture,role),body(role,direction,pose,frame),point,scale)
	if shift:Frames.transform(on,Vector2.ZERO)

static func in_hands(on:CanvasItem,culture:int,p:Vector2,v:Vector2,frame:int,role:int) -> Vector2:
	var dir:=Face.of(v)
	var grip:=palm(culture,role,dir,frame)
	return p+(grip+Vector2(signf(Face.vector(dir).x)*3,0))*Frames.size(on,sheet(culture,role))

static func cargo(on: CanvasItem, culture: int, good: String, p: Vector2, v: Vector2, frame: int, role: int, shift:=Vector3.ZERO) -> void:
	# The load rides in the posed hands. Seen from behind they are ahead
	# of the body, which then covers the load it carries.
	var dir:=Face.of(v)
	var loc:=in_hands(on,culture,p,v,frame,role)
	parcel(on,good,loc.lerp(Vector2(shift.x,shift.y),shift.z))
	if Face.rear(dir):
		if shift.z<=0:
			person(on,culture,role,dir,Pose.LADEN,frame,p)
		return
	# Reuse the carrier's actual fingers over the near side of the load.
	var grip:=palm(culture,role,dir,frame)
	var patch := Rect2(grip-Vector2(1,2),Vector2(3,4))
	Frames.patch(on,sheet(culture,role),body(role,dir,Pose.LADEN,frame),p,patch)

# A small rowing boat for the ferry good, drawn until the icon sheet has
# its own picture: a plank hull seen from the side with one oar.
static func rowing_boat(on:CanvasItem,p:Vector2,k:float) -> void:
	var ink:=Color("34202b")
	var hull:=PackedVector2Array([Vector2(-17,-3),Vector2(17,-3),Vector2(11,7),Vector2(-11,7)])
	var rim:=PackedVector2Array([Vector2(-15,-3),Vector2(15,-3),Vector2(13,0),Vector2(-13,0)])
	for i in hull.size():hull[i]=p+hull[i]*k
	for i in rim.size():rim[i]=p+rim[i]*k
	on.draw_line(p+Vector2(-6,-11)*k,p+Vector2(9,9)*k,ink,maxf(3.*k,2.))
	on.draw_line(p+Vector2(-6,-11)*k,p+Vector2(9,9)*k,Color("c98a4b"),maxf(1.5*k,1.))
	on.draw_colored_polygon(hull,ink)
	var inner:=PackedVector2Array()
	for v in hull:inner.append(p+(v-p)*.84)
	on.draw_colored_polygon(inner,Color("a8642f"))
	on.draw_colored_polygon(rim,Color("e0a25c"))
	on.draw_line(p+Vector2(-12,3)*k,p+Vector2(12,3)*k,Color("7d4524"),maxf(1.*k,1.))
