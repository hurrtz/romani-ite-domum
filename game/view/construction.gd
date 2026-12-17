extends RefCounted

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
const WORKERS = preload("../art/raising_atlas.gd")
const WIDTHS := Layout.WIDTHS
const LEVELS := Layout.LEVELS
const SIGNS := {
	"pavilion":"rosette","forester":"sapling","stall":"shell","factor":"scales","store":"chest","house":"home","court":"home","terrace":"home","market":"shell","wharf":"shell","yard":"chart","light":"chart",
	"picket":"shield","post":"shield","barracks":"shield","fort":"shield","citadel":"shield","inn":"ale"
}

static func scaffold(kind: String, height: int) -> int:
	return Brigade.scaffold(kind,height)

static func plan(town, cell: int, alpha: float) -> Dictionary:
	var b: Dictionary = town.s.sites[cell]
	var id := Pen.TYPES.find(b.kind)
	var face:=Pen.profile(town.s.culture,b.facing)
	var height: int = Sockets.HEIGHTS[face][id]
	var row := scaffold(b.kind,height)
	var grading: bool = town.Blueprint.grading(b)
	var working: bool = town.Assignments.ready(b) and not b.paused and not b.closing and town.connected(cell) and (grading or town.missing(cell).is_empty())
	var time: float = b.progress + (town.STEP*alpha if working else 0.0)
	var grade: int = town.Blueprint.grade(b.kind)
	var progress: float = town.Blueprint.built(b.kind,time)
	var stock := {}
	var goods := []
	var total := 0
	var present := 0
	for good in Book.COST[b.kind]:
		total += Book.COST[b.kind][good]
		var count: int = town.amount(cell,good)
		present += count
		if count:
			goods.append(good)
			stock[good] = count
	var ordered := float(present)/maxi(1,total) if total else 1.0
	var data := {"stores":Assembly.place(b.kind,progress,stock),"row":row,"height":height,"progress":progress,"time":time,"goods":goods,"id":id,
		"grading":grading,"grade":grade,"duration":town.Blueprint.assembly(b.kind),"graded":minf(1.0,time/grade),"workers":town.Blueprint.crew(b.kind),
		"overall":time/town.work_seconds(b),"supplied":ordered,"kind":b.kind,"culture":town.s.culture,"closing":b.closing}
	data.face=face
	data.flip=Pen.reflected(town.s.culture,b.kind,b.facing)
	data.paused=b.paused
	data.present=town.Assignments.count(b)
	data.bits=b.get("present",0)
	data.full=town.Assignments.ready(b)
	if data.stores.rig:
		data.rig=Stockyard.positions(data)
	return data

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

static func rise(on, data: Dictionary, p: Vector2) -> void:
	# Build in short courses. Stagger the top row to follow the masonry,
	# leaving the painted ground, door, eaves and ridge at their final height.
	var ratio := built_height(data.kind,data.height,data.progress)
	var top := 3 * floori(lerpf(17.0,-data.height-3.0,ratio)/3.0)
	var index: int = data.id+(Sockets.STRIDE if on.frost>.5 else 0)
	if data.flip:Pen.reflect(on,p)
	for i in 10:
		var y: int = 128+top+[1,0,3,-2,0,-1,2,-2,0,2][i]
		y = clampi(y,0,174)
		var clip := Rect2(Vector2(16*i-80,y-128),Vector2(16,176-y))
		Pen.Frames.patch(on,Pen.FACADES[data.face],index,p,clip)
	if data.flip:Pen.Frames.transform(on,Vector2.ZERO)

static func sign_for(kind: String) -> String:
	return Book.RECIPES[kind].out if Book.RECIPES.has(kind) else SIGNS[kind]

static func site(on, data: Dictionary, p: Vector2) -> void:
	var row: int = data.row
	var ratio: float = data.progress
	var w: int = WIDTHS[row]
	if ratio < .49:
		layer(on,row,0,p,Color(1,1,1,1.0-smoothstep(.22,.49,ratio)))
		if ratio < .31:
			Pen.icon(on,sign_for(data.kind),p+Vector2(-12,-w*.5-19),16)
	if ratio==0:
		earth(on,p,data)
	if ratio >= .04:
		if ratio < .78:
			layer(on,row,1,p)
		rise(on,data,p)
		if ratio < .38:
			layer(on,row,5,p)
		if ratio < .94:
			layer(on,row,2,p)
			if data.workers==3 or data.workers==6:
				layer(on,row,6,p)
			if data.workers>=4:
				layer(on,row,7,p)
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

static func worker(on: Node2D, p: Vector2, nation: int, frame: int) -> void:
	for role in WORKERS.CAST:
		var point = WORKERS.CAST[role][frame]
		if point!=null:
			on.staff.place(role,p+point)
	Pen.Frames.draw(on,WORKERS,nation*WORKERS.PER_BANK+frame,p)

static func pile(row: int, index: int, count: int) -> Vector2:
	# Two traverses along the grain of the earth, from rear to front.
	var lanes := 1 if count<=4 else 2
	var plates := ceili(count/float(lanes))
	var back := index<plates
	var span := plates if back else count-plates
	var k := index if back else index-plates
	var ratio := float(k)/maxi(1,span-1)
	var half: float = WIDTHS[row]*(.57 if lanes==1 else .49)
	var shift := -6 if back and lanes>1 else (6 if lanes>1 else 0)
	return Vector2((ratio*2-1)*half*(1 if back else -1),shift+3).round()

static func earth(on, p: Vector2, data: Dictionary) -> void:
	for i in data.grade:
		var point := p+pile(data.row,i,data.grade)
		var leveled := smoothstep(i+.31,i+.59,data.time)
		var height := 1+roundi((5+((i*7+data.row)%5))*(1.0-leveled))
		for y in range(height):
			var w := roundi((10.0-y*.5)*(1.0-y/float(height)*.64))
			point.x += (i%3-1)*.25
			on.draw_line(point+Vector2(-w,-y),point+Vector2(w,-y),Color("693332") if y else Color("c18847"),1.2)
			on.draw_line(point+Vector2(-w,-y),point+Vector2(2,-y),Color("bc6437") if y else Color("edb462"),1.2)
			if y%2==1:
				on.draw_line(point+Vector2(-w,-y),point+Vector2(-w+3,-y),Color("ffbf64"),1.2)

static func shoveller(on, p: Vector2, data: Dictionary) -> void:
	var i := mini(data.grade-1,floori(data.time))
	var next := mini(data.grade-1,i+1)
	var phase: float = data.time-i
	var flip: bool = i>=ceili(data.grade*.5) and data.grade>4
	var target := pile(data.row,i,data.grade).lerp(pile(data.row,next,data.grade),smoothstep(.72,1.0,phase))
	var change: bool = next>=ceili(data.grade*.5) and data.grade>4 and not flip
	var offset := 14.0 if flip else -14.0
	if change:
		offset = lerpf(-14,14,smoothstep(.72,1,phase))
	var foot := target+Vector2(offset,0)
	if i==data.grade-1:
		foot=foot.lerp(Brigade.post(data.row,0),smoothstep(.72,1.0,phase))
	worker(on,p+foot,data.culture,mini(15,floori(phase*16))+(16 if flip else 0))
