extends RefCounted

const Way=preload("walkway.gd")
const Lens=preload("lens.gd")

const Outfit=preload("outfit.gd")
const Relief=preload("../core/relief.gd")
const G=preload("../core/grid.gd")
const Brigade = preload("brigade.gd")
const Assembly = preload("../core/assembly.gd")
const Stockyard = preload("stockyard.gd")
const Pen = preload("brush.gd")
const Sockets = preload("../art/sockets.gd")
const Book = preload("../core/catalog.gd")
const Craft = preload("workshop.gd")
const KIT = preload("../art/scaffold_atlas.gd")
const CLIMBERS = preload("../art/climbers_atlas.gd")
const Rungs = preload("../art/rungs.gd")
const Layout = preload("../art/scaffold_layout.gd")
const Timber = preload("../art/trusses_atlas.gd")
const PITCHES := Layout.PITCHES
const WORKERS = preload("../art/raising_atlas.gd")
const WIDTHS := Layout.WIDTHS
const LEVELS := Layout.LEVELS
const SIGNS := {
	"cistern":"water","forum":"shield","suncourt":"gold","indigo":"cloth",
	"tidehall":"fish","keelhouse":"board","archive":"furniture","granaries":"grain",
	"stonecircle":"stone","grove":"sapling",
	"forester":"sapling","stall":"barter","factor":"scales","store":"chest","harbour":"anchor","house":"home","court":"home","terrace":"home","market":"barter","wharf":"barter","yard":"chart","light":"chart",
	"lookout":"spyglass","catapult":"stone","bath":"water","academy":"leather","picket":"shield","post":"shield","barracks":"shield","fort":"shield","citadel":"shield","inn":"ale"
}

static func scaffold(kind: String, height: int) -> int:
	return Brigade.scaffold(kind,height)

static func plan(town, cell: int, alpha: float) -> Dictionary:
	var b: Dictionary = town.s.sites[cell]
	var id := Pen.Approach.frame(b.kind)
	var grading: bool = town.Blueprint.grading(b)
	var working: bool = town.Assignments.ready(b) and not b.paused and not b.closing and town.connected(cell) and (grading or town.missing(cell).is_empty())
	var time: float = b.progress + (town.STEP*town.pace(cell)*alpha if working else 0.0)
	var grade: int = town.Blueprint.grade(b.kind)
	var progress: float = town.Blueprint.built(b.kind,time)
	var stock := {}
	var goods := []
	var total := 0
	var present := 0
	var cost:=Book.cost(b)
	for good in cost:
		total += cost[good]
		var count: int = town.amount(cell,good)
		present += count
		if count:
			goods.append(good)
			stock[good] = count
	var ordered := float(present)/maxi(1,total) if total else 1.0
	var data := {"stores":Assembly.place(b.kind,progress,stock,cost),"progress":progress,"time":time,"goods":goods,"id":id,
		"grading":grading,"grade":grade,"duration":town.Blueprint.assembly(b.kind),"graded":minf(1.0,time/grade) if grade else 1.0,"facing":b.facing,"workers":town.Blueprint.crew(b.kind),
		"overall":time/town.work_seconds(b),"supplied":ordered,"kind":b.kind,"cost":cost,"culture":Pen.style(town.s,b),"closing":b.closing}
	data.paused=b.paused
	data.present=town.Assignments.count(b)
	data.bits=b.get("present",0)
	data.full=town.Assignments.ready(b)
	face_viewer(data)
	return data

# What depends on how the map is turned: which wall the viewer sees.
static func face_viewer(data: Dictionary) -> void:
	var side:=Lens.side(data.facing)
	data.face=Pen.profile(data.culture,side)
	data.flip=Pen.reflected(data.culture,data.kind,side)
	data.height=Sockets.HEIGHTS[data.face][data.id]
	data.row=scaffold(data.kind,data.height)
	if data.stores.rig:
		data.rig=Stockyard.positions(data)

static func layer(on, row: int, part: int, p: Vector2, color := Color.WHITE) -> void:
	var frame: int = row*KIT.COLUMNS+part
	if on.frost<1:
		Pen.Frames.draw(on,KIT,frame,p,1.0,color)
	if on.frost>0:
		Pen.Frames.draw(on,KIT,frame+24,p,1.0,color*Color(1,1,1,on.frost))

static func built_height(kind: String, height: int, progress: float) -> float:
	# Fit the last wall at ground level. Only then add the upper floors.
	var turn := .68 if Assembly.sections(kind)==2 else .61
	var sill := 41.0/(height+20.0)
	return sill*smoothstep(.04,turn,progress)+(1.0-sill)*smoothstep(turn-.03,.94,progress)

static func deck(ratio:float, side:int) -> float:
	var delay := .012 if side>0 else 0.
	return smoothstep(.005+delay,.044+delay,ratio)-smoothstep(.923+delay,.983+delay,ratio)

static func staging(on, data:Dictionary, p:Vector2, side:int) -> void:
	var row:int=data.row
	var amount:=deck(data.progress,side)
	if amount<=0.:return
	var y:=floori(lerpf(18.,-LEVELS[row]-8.,amount))
	var clip:=Rect2(-86 if side<0 else 0,y,86,24-y)
	var ladder:bool=data.workers in [3,6] if side<0 else data.workers>=4
	for part in [2,6 if side<0 else 7]:
		if part!=2 and not ladder:continue
		Pen.Frames.patch(on,KIT,row*KIT.COLUMNS+part+(24 if on.frost>.5 else 0),p,clip)

# Seat all wall sections before the first roof timber leaves the deck.
# On longer jobs the roofers have time to make three separate lifts.
static func trusses(kind:String, ratio:float) -> Array[int]:
	var result:Array[int]=[]
	var last:=Assembly.framing(kind,Assembly.sections(kind)-1)
	var first:=maxf(.57,last.y/Assembly.Plans.assembly(kind))
	var phase:=3.*clampf((ratio-first)/(.802-first),0.,1.)
	for i in 3:
		if phase<=i:break
		result.append(roundi((PITCHES-1)*smoothstep(.0,.89,phase-i)))
	return result

static func pulling(data:Dictionary, side:int) -> bool:
	if side!=(1 if data.workers in [4,5] else -1):return false
	if side>0 and data.stores.rig and data.rig.reach>=0:return false
	var frame:=trusses(data.kind,data.progress)
	return not frame.is_empty() and frame.back()<PITCHES-1

static func rafters(on, data:Dictionary, p:Vector2) -> void:
	var frame:=trusses(data.kind,data.progress)
	if frame.is_empty():return
	var row:int=data.row
	var w:int=WIDTHS[row]
	var base:=p+Vector2(0,Layout.HEEL-LEVELS[row]-2)
	var tint:=Color(1,1,1,1.-smoothstep(.807,.89,data.progress))
	var last:=Vector2.ZERO
	for i in frame.size():
		var foot:=base+Vector2(w*.44,w*.22)*(i-1)
		var pose:=row*PITCHES+frame[i]
		var peak:Vector2=foot+Layout.PEAKS[pose]
		if frame[i]==PITCHES-1 and i>0:
			on.draw_line(last,peak,Color("422736")*tint,4.)
			on.draw_line(last,peak,Color("bd6b34")*tint,2.5)
			on.draw_line(last-Vector2.DOWN,peak-Vector2.DOWN,Color("ffd582")*tint,1.)
		if frame[i]<PITCHES-1:
			var side:=1 if data.workers in [4,5] else -1
			var cleat:=p+Vector2(w*side,5-LEVELS[row])
			Stockyard.cable(on,peak,cleat)
			if pulling(data,side):
				var hand:Vector2=ascent(data,side).pos+Vector2(-side*6,-10)
				Stockyard.cable(on,cleat,p+hand)
		Pen.Frames.draw(on,Timber,pose+(3*PITCHES if on.frost>.5 else 0),foot,1.,tint)
		last=peak

static func rise(on, data: Dictionary, p: Vector2) -> void:
	# Build in short courses. Stagger the top row to follow the masonry,
	# leaving the painted ground, door, eaves and ridge at their final height.
	var ratio := built_height(data.kind,data.height,data.progress)
	var index: int = data.id+(Sockets.STRIDE if on.frost>.5 else 0)
	if Pen.Frames.shade:Pen.Frames.shade.building(data.face,data.id,data.flip,p+Pen.Frames.offset(on),(data.height+20.)*ratio)
	if data.flip:Pen.reflect(on,p)
	# Work diagonally along each course and alternate the leading end.
	# Stagger the seams and finish every strip at its true sill and ridge.
	var depth:float=(data.height+20.)*ratio
	var sweep:=sin(PI*ratio)
	for i in 26:
		var slope:=absf(i-12.5)*1.4-8.+sin(depth*.14)*2.
		var bricks:=posmod(i*7,5)-2
		var y:=clampi(3*floori((17.-depth+sweep*(slope+bricks))/3.),-228,54)
		var clip:=Rect2(Vector2(8*i-104,y),Vector2(8,56-y))
		Pen.Frames.patch(on,Pen.FACADES[data.face],index,p,clip)
	if data.flip:Pen.Frames.transform(on,Vector2.ZERO)

static func sign_for(kind: String) -> String:
	if not Book.RECIPES.has(kind):return SIGNS[kind]
	var recipe:Dictionary=Book.RECIPES[kind]
	return "kit/"+recipe.tool if recipe.has("tool") else recipe.out

static func site(on, data: Dictionary, p: Vector2) -> void:
	var row: int = data.row
	var ratio: float = data.progress
	if ratio < .49:
		survey(on,p,data,1.0-smoothstep(.22,.49,ratio))
	if ratio > .0:
		if ratio < .85:
			layer(on,row,1,p,Color(1,1,1,smoothstep(.0,.048,ratio)-smoothstep(.75,.85,ratio)))
		if ratio>.57 and ratio<.89:
			rafters(on,data,p)
		rise(on,data,p)
		if ratio < .38:
			layer(on,row,5,p,Color(1,1,1,smoothstep(.0,.025,ratio)-smoothstep(.27,.38,ratio)))
		staging(on,data,p,-1)
		staging(on,data,p,1)
	if data.closing:
		return
	Stockyard.racks(on,p,data)
	if data.stores.rig:
		hoist(on,p,data)
	var bar := p+Vector2(-22,30)
	on.draw_rect(Rect2(bar,Vector2(44,6)),Craft.INK)
	on.draw_rect(Rect2(bar+Vector2.ONE,Vector2(42*data.supplied,4)),Color("aa6837"))
	on.draw_rect(Rect2(bar+Vector2.ONE,Vector2(42*data.overall,4)),Color("ffde70"))
	on.draw_rect(Rect2(bar+Vector2.ONE,Vector2(42*data.supplied,1)),Color("ffd398"))

static func hoist(on, p: Vector2, data: Dictionary) -> void:
	var row: int = data.row
	layer(on,row,3,p)
	var tray: Vector2 = p+data.rig.tray
	Stockyard.cable(on,p+data.rig.hook,tray-Vector2(0,17))
	Stockyard.load_tray(on,p,data)
	layer(on,row,4,tray)

static func ascent(data: Dictionary, side: int) -> Dictionary:
	var row: int = data.row
	var steps := 1+roundi(float(LEVELS[row])/Layout.STEP)
	var count := steps*Rungs.FRAMES
	# Reserve a fixed time per rung on long jobs, leaving the rest for roof work.
	var duration := minf(steps*.30,data.duration*Assembly.CLIMB)
	if data.workers==3:
		duration = minf(steps*.32,data.duration*.29)
	var t: float = data.time-data.grade
	var up: float = data.duration*.058+(.48 if side<0 and data.workers==6 else 0.0)
	var down: float = data.duration*.92-(.68 if side<0 and data.workers==6 else .0)
	var progress := clampf(minf(t-up,down-t)/duration,0,1)
	var phase := floori(progress*count)
	var position := Vector2(0,0)
	var pose := -1
	if progress>=1:
		position = Vector2(Layout.LEAN,LEVELS[row])
	elif progress>0:
		var frame: int = Rungs.FIRST[row]+phase
		position = Rungs.POSES[frame]
		pose = data.culture*CLIMBERS.PER_BANK+int(side>0)*Rungs.POSES.size()+frame
	var standing := Vector2(side*(WIDTHS[row]+2-position.x),Layout.HEEL-position.y)
	return {"pos":standing,"pose":pose,"up":progress>=1,"returning":t>(up+down)*.5}

static func roofer(on, p: Vector2, data: Dictionary, side: int) -> void:
	var work := ascent(data,side)
	var foot: Vector2 = p+work.pos
	on.staff.place(10 if side<0 else 4,foot)
	if work.pose>=0:
		Pen.Frames.draw(on,CLIMBERS,work.pose,foot)
		return
	if side>0 and work.up and data.stores.rig and data.rig.reach>=0:
		worker(on,foot,data.culture,64+data.rig.reach)
		return
	var t: float = data.time-data.grade+(.37 if side>0 else 0.0)
	if work.up and pulling(data,side):
		Craft.hand(on,10 if side<0 else 4,foot,Pen.Pose.TOW,t*1.35,side>0)
		return
	Craft.hand(on,10 if side<0 else 4,foot,Pen.Pose.STRIKE,t,side>0)
	Craft.mallet(on,foot,t,-side)
	if int(t*8)%8>=4:
		Craft.cloud(on,foot+Vector2(-13*side,-6),t,Craft.SUN,true)

static func crew(on, p: Vector2, data: Dictionary) -> void:
	if data.closing or data.present==0:
		return
	if data.progress<=0.0 or not data.full:
		for i in range(data.workers-1,-1,-1):
			if data.bits&(1<<i) and (i>0 or not data.grading):
				Brigade.wait_at(on,p,data,Brigade.seat(data.workers,i))
		if data.grading and data.bits&1:
			shoveller(on,p,data)
		return
	var t: float = data.time-data.grade
	var row: int = data.row
	if data.workers==3 or data.workers==6:
		roofer(on,p,data,-1)
	if data.workers>=4:
		var crank := p+Vector2(WIDTHS[row]+19,5)
		if data.stores.rig:
			worker(on,crank,data.culture,32+data.rig.turn)
		else:
			Brigade.wait_at(on,p,data,4)
	if data.workers>=5:
		var tread := sin(t*2.7)*3
		worker(on,p+Vector2(-WIDTHS[row]-19+tread,6),data.culture,48+int(t*9)%16)
	if data.workers>=4:
		roofer(on,p,data,1)
	frames(on,p,data)

static func walls(kind: String, t: float) -> Dictionary:
	var active := -1
	var fitted := []
	for i in Assembly.sections(kind):
		var window := Assembly.framing(kind,i)
		var index := 96+i*96
		if t<window.x:
			break
		if t<window.y:
			active=index+roundi(inverse_lerp(window.x,window.y,t)*Assembly.PICKS)
			break
		var duration := float(Assembly.Plans.assembly(kind))
		var fade := smoothstep(window.y+duration*.03,window.y+duration*.2,t)
		if fade<1.0:
			fitted.append([index+95,1.0-fade])
	return {"active":active,"fitted":fitted}

static func frames(on, p: Vector2, data: Dictionary) -> void:
	var start := p+Vector2(0,12+data.row*2)
	var t: float = data.time-data.grade
	var section := walls(data.kind,t)
	for part in section.fitted:
		var index: int = data.culture*WORKERS.PER_BANK+part[0]
		Pen.Frames.draw(on,WORKERS,index,start,1.0,Color(1,1,1,part[1]))
	if section.active>=0:
		worker(on,start,data.culture,section.active)
		return
	for side in [-1,1]:
		var foot := start+Vector2(side*26,9)
		var clock := Assembly.swing(t,side>0)
		Craft.hand(on,6 if side<0 else 1,foot,Pen.Pose.STRIKE,clock,side>0)
		Craft.mallet(on,foot,clock,-side)
		# Throw little curls of wood only on contact, on the same beat
		# as the recorded blows. A paused or restored site keeps the arc.
		var beat:=fposmod(t,Assembly.BAR)
		for contact in Assembly.BEATS[int(side>0)]:
			var age:float=(beat-contact)/.32
			if age<0. or age>=1.:continue
			for j in 4:
				var point:=foot+Vector2(-side*(11.+(j*5.-6.)*age),-6.+age*9.-(4.+j)*sin(PI*age))
				on.draw_rect(Rect2(point.round(),Vector2(2,1)),Color(Craft.SUN,1.-age))

static func worker(on: Node2D, p: Vector2, nation: int, frame: int) -> void:
	for role in WORKERS.CAST:
		var point = WORKERS.CAST[role][frame]
		if point!=null:
			on.staff.place(role,p+point*Pen.Frames.size(on,WORKERS))
	Pen.Frames.draw(on,WORKERS,nation*WORKERS.PER_BANK+frame,p)

# Of the original architect's kit only the wooden sign travels with
# the pegs. The actual soil and its changing slope belong to the land.
static func survey(on,p:Vector2,data:Dictionary,opacity:float) -> void:
	var w:int=WIDTHS[data.row]
	var d:=roundi(w*.5)
	var tint:=Color(1,1,1,opacity)
	var s:Dictionary=on.model.s
	var cord:=PackedVector2Array()
	var rear:=p+Vector2(0,-d)
	for foot in [rear,p+Vector2(w,0),p+Vector2(0,d),p-Vector2(w,0)]:
		var end:Vector2=(Lens.lift(s,foot)-on.soil_offset).round()
		cord.append(end-Vector2(0,7))
		on.draw_line(end-Vector2(0,1),end+Vector2(7,2),Color("35283c80")*tint,3.)
		on.draw_rect(Rect2(end-Vector2(2,12),Vector2(4,13)),Color("593333")*tint)
		on.draw_rect(Rect2(end-Vector2(1,11),Vector2(2,10)),Color("d8853a")*tint)
		on.draw_rect(Rect2(end-Vector2(2,12),Vector2(3,2)),Color("ffe08c")*tint)
	cord.append(cord[0])
	on.draw_polyline(cord,Color("683637")*tint,1.8)
	on.draw_polyline(cord,Color("ffe799")*tint,.86)
	if data.progress>=.31:return
	var base:=cord[0]+Vector2(0,d+7)
	on.draw_line(base+Vector2(-12,-d),base+Vector2(-12,-d-12),Color("602d2f")*tint,4.)
	Pen.Frames.patch(on,KIT,data.row*KIT.COLUMNS,base,Rect2(-25,-d-32,27,25))
	Pen.icon(on,sign_for(data.kind),base+Vector2(-12,-d-19),16)

static func shoveller(on, p: Vector2, data: Dictionary) -> void:
	var pose:=Relief.surveyor(data.time,data.facing,Lens.turn)
	var foot:Vector2=p+pose.foot
	on.place_on_ground(foot)
	if pose.frame>=0:
		worker(on,foot,data.culture,pose.frame)
		return
	var dir:=Brigade.facing(pose.direction)
	var stride:=Lens.pos(G.HOME+1).distance_to(Lens.pos(G.HOME))/Relief.WALK
	var beat:=floori(data.time*stride*8./Way.cycle(6))%8
	on.staff.place(6,foot)
	Pen.shade(on,foot)
	var digger:=Pen.dressed("builder",6)
	Pen.person(on,data.culture,digger,dir,Pen.Pose.LADEN,beat,foot)
	Outfit.carry(on,data.culture,digger,dir,beat,"spade",foot)
