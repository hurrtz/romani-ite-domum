extends RefCounted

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
	"forester":"sapling","factor":"scales","store":"chest","house":"home","terrace":"home","market":"shell","wharf":"shell","yard":"chart","light":"chart",
	"picket":"shield","post":"shield","barracks":"shield","fort":"shield","citadel":"shield","inn":"ale"
}

static func scaffold(kind: String, height: int) -> int:
	return 2 if height > 91 or kind=="fort" else (1 if height > 66 else 0)

static func plan(town, cell: int, alpha: float) -> Dictionary:
	var b: Dictionary = town.s.sites[cell]
	var id := Pen.TYPES.find(b.kind)
	var height: int = Sockets.HEIGHTS[town.s.culture][id]
	var row := scaffold(b.kind,height)
	var grading: bool = town.Blueprint.grading(b)
	var working: bool = not b.paused and not b.closing and town.connected(cell) and (grading or town.missing(cell).is_empty())
	var time: float = b.progress + (town.STEP*alpha if working else 0.0)
	var grade: int = town.Blueprint.grade(b.kind)
	var progress: float = town.Blueprint.built(b.kind,time)
	var goods := []
	var total := 0
	var present := 0
	for good in Book.COST[b.kind]:
		total += Book.COST[b.kind][good]
		var count: int = town.amount(cell,good)
		present += count
		if count:
			goods.append(good)
	var ordered := float(present)/maxi(1,total) if total else 1.0
	return {"row":row,"height":height,"progress":progress,"time":time,"goods":goods,"id":id,
		"grading":grading,"grade":grade,"duration":town.Blueprint.assembly(b.kind),"graded":minf(1.0,time/grade),"workers":town.Blueprint.crew(b.kind),
		"overall":time/town.work_seconds(b),"supplied":ordered,"kind":b.kind,"culture":town.s.culture,"closing":b.closing}

static func layer(on, row: int, part: int, p: Vector2, color := Color.WHITE) -> void:
	var frame: int = row*KIT.COLUMNS+part
	if on.frost<1:
		Pen.Frames.draw(on,KIT,frame,p,1.0,color)
	if on.frost>0:
		Pen.Frames.draw(on,KIT,frame+24,p,1.0,color*Color(1,1,1,on.frost))

static func rise(on, data: Dictionary, p: Vector2) -> void:
	# Build in short courses. Stagger the top row to follow the masonry,
	# leaving the painted ground, door, eaves and ridge at their final height.
	var ratio := smoothstep(.04,.94,data.progress)
	var top := 3 * floori(lerpf(17.0,-data.height-3.0,ratio)/3.0)
	var index: int = data.id+(Sockets.STRIDE if on.frost>.5 else 0)
	for i in 10:
		var y: int = 128+top+[1,0,3,-2,0,-1,2,-2,0,2][i]
		y = clampi(y,0,174)
		var clip := Rect2(Vector2(16*i-80,y-128),Vector2(16,176-y))
		Pen.Frames.patch(on,Pen.HOUSES[data.culture],index,p,clip)

static func sign_for(kind: String) -> String:
	return Book.RECIPES[kind].out if Book.RECIPES.has(kind) else SIGNS[kind]

static func site(on, data: Dictionary, p: Vector2) -> void:
	var row: int = data.row
	var ratio: float = data.progress
	var w: int = WIDTHS[row]
	if ratio < .49:
		layer(on,row,0,p,Color(1,1,1,1.0-smoothstep(.22,.49,ratio)))
		if ratio < .04:
			Pen.icon(on,sign_for(data.kind),p+Vector2(-12,-w*.5-19),16)
	if ratio==0:
		earth(on,p,data)
	if ratio >= .04:
		if ratio < .78:
			layer(on,row,1,p)
		rise(on,data,p)
		if ratio < .32:
			layer(on,row,5,p)
		if ratio < .94:
			layer(on,row,2,p)
			layer(on,row,6,p)
			if data.workers>=6:
				layer(on,row,7,p)
	if data.closing:
		return
	if ratio < .93:
		for i in data.goods.size():
			var x: float = 16.0*(i-(data.goods.size()-1)*.5)
			var pos := p+Vector2(x,w*.47+4-absf(x)*.24)
			if ratio>.04:
				pos = p+Vector2(w+14-(i%2)*14,15+floorf(i*.5)*10)
			on.draw_line(pos-Vector2(7,0),pos+Vector2(8,0),Color("3526329c"),4)
			Pen.icon(on,data.goods[i],pos-Vector2(0,5),16)
	if data.workers >= 4 and ratio > .1 and ratio < .9:
		hoist(on,p,data)
	var bar := p+Vector2(-22,30)
	on.draw_rect(Rect2(bar,Vector2(44,6)),Craft.INK)
	on.draw_rect(Rect2(bar+Vector2.ONE,Vector2(42*data.supplied,4)),Color("aa6837"))
	on.draw_rect(Rect2(bar+Vector2.ONE,Vector2(42*data.overall,4)),Color("ffde70"))
	on.draw_rect(Rect2(bar+Vector2.ONE,Vector2(42*data.supplied,1)),Color("ffd398"))

static func hoist(on, p: Vector2, data: Dictionary) -> void:
	var row: int = data.row
	layer(on,row,3,p)
	var hook := p+Vector2(WIDTHS[row]-28,-LEVELS[row]-29)
	var rounds := maxf(2,roundf(data.duration*.8/4.0))
	var cycle := fmod((data.progress-.10)*rounds/.8,1.0)
	var raised := smoothstep(.02,.47,cycle) - smoothstep(.61,.96,cycle)
	var tray := Vector2(hook.x,p.y+6).lerp(hook+Vector2(0,41),raised)
	on.draw_line(hook,tray-Vector2(0,17),Craft.INK,2)
	on.draw_line(hook,tray-Vector2(0,17),Craft.LIGHT)
	if cycle<.56 and not data.goods.is_empty():
		var good: String = data.goods[0 if data.progress<.5 else -1]
		Pen.icon(on,good,tray-Vector2(0,10),14)
	layer(on,row,4,tray)

static func ascent(data: Dictionary, side: int) -> Dictionary:
	var row: int = data.row
	var steps := 1+roundi(float(LEVELS[row])/Layout.STEP)
	var count := steps*Rungs.FRAMES
	# Reserve a fixed time per rung on long jobs, leaving the rest for roof work.
	var duration := minf(steps*.32,data.duration*.29)
	var t: float = data.time-data.grade
	var up := minf(3.0,data.duration*.11)+(.48 if side>0 else 0.0)
	var down: float = data.duration*.91-(.68 if side<0 and data.workers==6 else .0)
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
	if work.pose>=0:
		Pen.Frames.draw(on,CLIMBERS,work.pose,foot)
		return
	var t: float = data.time-data.grade+(.37 if side>0 else 0.0)
	Craft.hand(on,10 if side<0 else 4,foot,Pen.Pose.STRIKE,t,side>0)
	Craft.mallet(on,foot,t,-side)
	if int(t*8)%8>=4:
		Craft.cloud(on,foot+Vector2(-13*side,-6),t,Craft.SUN,true)

static func crew(on, p: Vector2, data: Dictionary) -> void:
	if data.closing or data.time<=0:
		return
	if data.grading:
		shoveller(on,p,data)
		return
	if data.progress<=0.0:
		return
	var t: float = data.time-data.grade
	var ratio: float = data.progress
	var row: int = data.row
	roofer(on,p,data,-1)
	if data.workers>=4:
		var crank := p+Vector2(WIDTHS[row]+19,5)
		if ratio>.1 and ratio<.9:
			worker(on,crank,data.culture,80+int(t*12)%16)
		else:
			Craft.hand(on,13,crank,Pen.Pose.WALK,t,true)
	if data.workers>=5:
		var tread := sin(t*2.7)*3
		worker(on,p+Vector2(-WIDTHS[row]-19+tread,6),data.culture,96+int(t*9)%16)
	if data.workers>=6:
		roofer(on,p,data,1)
	# The pair build one wall at a time around the sill. Once it is
	# upright, they step away and work at the two front corners.
	var walls := clampi(roundi(data.duration*.55/4),1,6)
	var turn := clampf((ratio-.08)/.6,0.0,1.0)*walls
	var part := mini(walls-1,floori(turn))
	var start := p+Vector2(0,12+row*2)
	if ratio>.08 and ratio<.68:
		var offset := 0 if walls==1 else (-5 if part%2==0 else 5)
		worker(on,start+Vector2(offset,0),data.culture,32+roundi((turn-part)*47))
	else:
		var position := smoothstep(.90,1.0,ratio)
		for sign in [-1,1]:
			var foot := start+Vector2(sign*(23.0+position*10.0),5+position*4)
			var clock := t+(.54 if sign>0 else .03)
			Craft.hand(on,8 if sign<0 else 1,foot,Pen.Pose.STRIKE,clock,sign>0)
			Craft.mallet(on,foot,clock,-sign)

static func worker(on: Node2D, p: Vector2, nation: int, frame: int) -> void:
	Pen.Frames.draw(on,WORKERS,nation*112+frame,p)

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
	worker(on,p+target+Vector2(offset,0),data.culture,mini(15,floori(phase*16))+(16 if flip else 0))
