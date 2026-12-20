extends RefCounted

const Activity = preload("activity.gd")
const Pen = preload("brush.gd")
const FLEETS := [preload("../art/fleet_aurelia_atlas.gd"),preload("../art/fleet_saffron_atlas.gd"),
	preload("../art/fleet_fjord_atlas.gd"),preload("../art/fleet_jade_atlas.gd"),preload("../art/fleet_celt_atlas.gd")]
const GEAR=preload("../art/dockgear_atlas.gd")
const BUILD=preload("../art/shipbuilding_atlas.gd")
const FRAME := Vector2(208,192)
const PIVOT := Vector2(104,151)
const FOAM := Color("def8da")
enum Stage { MOORED, SKIFF, CAST, TRADER, BERTH, KEEL, RIG, SKYLARK, REEL, LIGHT_HULL }
const CAST_START := .35
const CAST_END := .66
const CATCH := int(Activity.Book.RECIPES.pier.units)

# Each catch has sixteen poses, from the first cast to the full basket.
static func fishing(phase: float) -> int:
	var landed := clampf((phase-CAST_START)/(CAST_END-CAST_START),0,1)*CATCH
	return floori(landed*16+.00001)


static func jetty(on: Node2D, route: PackedVector2Array) -> void:
	# The walk to the jetty may start on the opposite side of the
	# building. Only the last edge of that walk lies over the water.
	span(on,route[-2],route[-1])

static func span(on: Node2D, a:Vector2, b:Vector2) -> void:
	var axis := (b-a)*Vector2(1,2)
	var across := axis.normalized().orthogonal()*Vector2(12,6)
	var count := maxi(2,roundi(axis.length()/7.0))
	var edge := Color("402536")
	var light := Color("f6bb71")
	on.draw_line(a+Vector2(0,8),b+Vector2(0,8),Color("2c2d426c"),15)
	for side in [-1,1]:
		var delta: Vector2 = across*side*0.82
		on.draw_line(a+delta+Vector2(0,3),b+delta+Vector2(0,3),edge,3.8)
	for i in count+1:
		var p := a.lerp(b, float(i)/count).round()
		var start := (p-across).round()
		var end := (p+across).round()
		var h := 7.0-3.0*absf(across.x)/12.0
		on.draw_line(start,end,edge,h+1.4)
		on.draw_line(start,end,Color("be7846") if i%2 else Color("da9354"),h-0.8)
		on.draw_line(start-Vector2(0,1),end-Vector2(0,1),light,1.3)
		for side in [-1,1]:
			var q: Vector2 = (p+across*side*.79).round()
			on.draw_rect(Rect2(q,Vector2(1,1)),edge)
			if (count-i)%4==0:
				var base: Vector2 = (p+across*side).round()
				on.draw_rect(Rect2(base-Vector2(2,6),Vector2(5,15)),edge)
				on.draw_rect(Rect2(base-Vector2(1,5),Vector2(2,12)),Color("855139"))
				on.draw_rect(Rect2(base-Vector2(1,5),Vector2(3,2)),light)

static func skiff(town, cell: int, elapsed: float, route: PackedVector2Array, alpha: float) -> Array:
	var b: Dictionary = town.s.sites[cell]
	var phase: float = b.progress if town.Assignments.ready(b) else 0.0
	if town.producing(cell):
		phase += town.STEP*town.rate(b.kind)*alpha
	phase = clampf(phase/town.work_seconds(b),0.0,1.0)
	var distance := smoothstep(0.10,0.36,phase)-smoothstep(0.66,0.90,phase)
	var moving := Activity.embarked(phase)
	var stage := Stage.SKIFF if moving else Stage.MOORED
	if phase >= CAST_START and phase <= CAST_END:
		stage = Stage.CAST
	var heading := route[1].normalized()
	var p := route[0]+route[1]*distance
	p += Vector2(sin(elapsed*1.6),cos(elapsed*2.7)*1.5)
	var velocity := sin(PI*distance) if town.producing(cell) else 0.0
	# Back water on the way home, keeping the berth on the same side.
	return [p.y,"skiff",p,stage,heading,velocity,phase]

static func ripples(on, p: Vector2, axis: Vector2, t: float, length: float, movement: float, alpha: float) -> void:
	var across := axis.orthogonal()
	across.y *= 0.56
	# Water peels away from the travelling end, including when a
	# fishing boat backs into its berth. The bow wave dies at rest.
	if movement>.01:
		for side in [-1,1]:
			for j in 17:
				var f:=fposmod(t*1.14+j/17.,1.)
				var bend:=sqrt(f)*length*.43+sin(j*3.5+t*4.)*1.4
				var crest:Vector2=p+axis*length*(.85-f*.96)+side*across*bend
				var power:=movement*alpha*sin(PI*f)*.76
				on.draw_line(crest.round(),(crest-axis*4.).round(),Color(FOAM,power),1.4)
				if j%3==0:
					on.draw_rect(Rect2((crest+side*across*4.).round(),Vector2(2,1)),Color(FOAM,power*.72))
	for i in 12:
		var f := fmod(t*0.62+i*0.08333,1.0)
		var behind := p-axis*(length*(0.6+f*0.7)+f*31)
		var width := length*(0.26+f*.42)+sin(i*18.7+t*.85)*3.3
		var strength := alpha*(1-f)*movement*.77
		for d in [-1,1]:
			var q: Vector2 = behind + d*width*across
			on.draw_line(q,q+Vector2(7.5-f*4,0),Color(FOAM,strength),1.5)
			if f<0.54:
				on.draw_line(q+Vector2(4,2),q+Vector2(10,2),Color(FOAM,strength*.46))
	for i in 16:
		var f := fmod(i*.0625+t*.25,1.0)
		var q := p+axis*(f-.5)*length*1.6
		q.y += sin(f*8.0+t*.92)*2.1+4.0
		var power := sin(f*PI)*alpha
		on.draw_line(q,q+Vector2(5,0),Color(FOAM,power*.57),1.2)

static func reflection(on, sheet, index: int, t: float, alpha: float) -> void:
	# Sample the trimmed art in the ship's own coordinates. Shorter hulls
	# stop reflecting long before the top of a tall sail.
	var art := Pen.Frames.texture(sheet,index)
	var cut := Pen.Frames.bounds(sheet,index)
	var origin := Pen.Frames.origin(sheet,index)
	var rate: float = sheet.DENSITY
	var port: Vector2 = (cut.position-sheet.PIVOT)/rate
	for j in 17:
		var low := -6.0*j
		var row := Rect2(Vector2(cut.position.x,sheet.PIVOT.y+low*rate),Vector2(cut.size.x,5*rate)).intersection(cut)
		if not row.has_area():
			continue
		var drift := 1.0+j*.35
		var x := drift*(sin(j*3.4+t*2)+cos(t*3.1+j*.92))
		var y: float = 8+2*j+((row.position.y-sheet.PIVOT.y)/rate-low)*.4
		var area := Rect2(port.x+roundf(x),y,cut.size.x/rate,row.size.y/rate*.4)
		var strength := alpha*(1-j/17.0)*.36
		var src := Rect2(origin+row.position-cut.position,row.size)
		on.draw_texture_rect_region(art,area,src,Color(.53,.86,.96,strength))

# Mirror the seated position in artwork/fishing.mjs. Its thwart sits
# fourteen units aft, two to starboard and seven above the waterline.
static func fisher(vessel: Array, clock: float) -> Vector2:
	var p: Vector2 = vessel[2]
	var axis: Vector2 = vessel[4]
	var aft:=Vector2(-14,2).rotated(.5 if axis.y>=0 else -.5)
	var seat:=Vector2(aft.x,aft.y*.49-7.0).round()
	if axis.x<0:seat.x*=-1
	var rock:=sin(clock*1.8+p.x*.018)*.027
	return p.round()+seat.rotated(rock)

static func bearing(culture:int,axis:Vector2) -> int:
	return (culture*2+int(axis.y>=0))*BUILD.PER_BANK

# Match the last 64th of each phase to the finished fleet artwork.
# The same vessel then has sixteen poses as the wind fills the sails.
static func assembling(vessel:Array) -> int:
	var progress:float=vessel[7]
	match vessel[3]:
		0:return clampi(ceili(progress*64.)-1,0,63)
		1:if progress>0.:return 64+clampi(ceili(progress*64.)-1,0,63)
		3:if progress>0. and progress<1.:return 128+clampi(ceili(progress*16.)-1,0,15)
	return -1

static func roll(p:Vector2,t:float,amplitude:=.011) -> float:
	return sin(t*1.8+p.x*.018)*amplitude

# The line runs from the carpenter's hand to the moving masthead. Read
# the pin from the same model that set the spar and its tackle.
static func mast(vessel:Array,culture:int,t:float) -> Vector2:
	var frame:=assembling(vessel)-64
	if frame<0:return deck(vessel,0,t)
	var p:Vector2=vessel[2]
	var axis:Vector2=vessel[4]
	var bank:=culture*2+int(axis.y>=0)
	var eye=BUILD.TACKLES[bank*64+frame]
	if eye==null:return deck(vessel,0,t)
	if axis.x<0:eye.x*=-1
	return p.round()+eye.rotated(roll(p,t))

# The end of the hoist and the landed crate use one deck position.
# Keep the label facing the player on either heading.
static func deck(vessel:Array,i:int,t:float) -> Vector2:
	var p:Vector2=vessel[2]
	var axis:Vector2=vessel[4]
	var large:bool=vessel[1]=="skylark"
	var u:=(-6 if large else -4)+16*i
	var offset:=Vector2(u*(-1 if axis.x<0 else 1),(-24 if large else -21)+u*(.2677 if axis.y>=0 else -.2677))
	return p.round()+offset.rotated(roll(p,t))

static func crate(on:CanvasItem,good:String,p:Vector2,alpha:=1.) -> void:
	var tint:=Color(Color.WHITE,alpha)
	Pen.Frames.draw(on,GEAR,4,p,1.,tint)
	var id:=Pen.ITEMS.find(good)
	var tile:=Vector2(id%4,floori(id/4.))*Pen.ICON
	on.draw_texture_rect_region(Pen.GOODS,Rect2(p.round()-Vector2(7,7),Vector2(14,14)),Rect2(tile,Pen.ICON),tint)

static func draw(on: Node2D, obj: Array, t: float) -> void:
	var p: Vector2 = obj[2]
	var stage := 0
	var axis: Vector2 = obj[4].normalized()
	var alpha := 1.0
	var motion := 0.0
	var small: bool = obj[1] == "skiff"
	var bounce := 0.011
	var clock := t
	if small:
		stage = obj[3]
		motion = obj[5]
		bounce = 0.027
		clock = obj[6]*18
	elif obj[1] == "boat":
		alpha = obj[3]
		stage = Stage.BERTH if obj[7] else Stage.TRADER
		motion = minf(1.0,obj[5]*5)
	else:
		stage=Stage.KEEL+maxi(0,obj[3]-1)
		if obj[3]==0:bounce*=smoothstep(.85,1.,obj[7])
		if obj[3]==3 and obj[7]==0.:stage=Stage.RIG
		alpha = obj[5]
		motion = minf(1.0,obj[6]*32)
	if alpha <= 0.0:
		return
	var face := Vector2(-1 if axis.x<0 else 1,1)
	var down := int(axis.y>=0)
	var frame := int(clock*6)%8
	if stage==Stage.SKIFF:
		frame=posmod(floori(clock*32.)*(1 if obj[6]<CAST_START else -1),8)
	var landing := fishing(obj[6]) if small else 0
	if stage==Stage.CAST:
		var action := mini(landing,CATCH*16-1)%16
		frame = action%8
		if action>=8:
			stage = Stage.REEL
	var row := stage*2+down
	var sheet = FLEETS[on.model.s.culture]
	var index := row*8+frame
	var light:bool=obj[1]=="skylark" and obj[3]==-1
	if light:
		index=Stage.LIGHT_HULL*16+down*8+mini(7,floori(obj[7]*8.))
	elif obj[1]=="skylark":
		var build:=assembling(obj)
		if build>=0:
			sheet=BUILD
			index=bearing(on.model.s.culture,axis)+build
	var length := 32.0 if small or light else (65.0 if obj[1]=="skylark" else 48.0)
	var heading := Vector2(face.x,0.27 if down else -0.27).normalized()
	var astern:bool=(small and obj[6]>.66) or (obj[1]=="boat" and obj[6])
	var wake:=-heading if astern else heading
	ripples(on,p,wake,t,length,motion,alpha)
	Pen.Frames.transform(on,p.round(),0.0,face)
	reflection(on,sheet,index,t,alpha)
	for i in 7:
		var y := sin(t*1.83+i*.5)*1.3
		var a := Vector2(-length*.82,(-0.2 if down else 0.2)*length+1+i+y)
		var b := Vector2(length*.77,(0.2 if down else -0.2)*length+1+i-y)
		on.draw_line(a,b,Color(.056,.2,.24,alpha*.19),2.6)
	var rock := roll(p,t,bounce)
	Pen.Frames.transform(on,p.round(),rock,face)
	Pen.Frames.draw(on,sheet,index,Vector2.ZERO,1.0,Color(Color.WHITE,alpha))
	if stage in [Stage.CAST,Stage.REEL] and landing%16 in [3,4,5,6,7,8,9,10,11]:
		var hook := Vector2(24,15) if down else Vector2(39,-2)
		for j in 2:
			var radius := fmod(t*5.0+j*4,8.0)
			on.draw_arc(hook,radius+1,0,TAU,16,Color(FOAM,0.8-radius*.09),1.2)
	if small and Activity.embarked(obj[6]):
		var basket := Vector2(11,-12) if down else Vector2(12,-18)
		for i in landing>>4:
			Pen.icon(on,"fish",basket+Vector2(-1+2*i,-2*i),11)
	Pen.Frames.transform(on,Vector2.ZERO)
	if not small:
		for i in obj[8].size():crate(on,obj[8][i],deck(obj,i,t),alpha)
