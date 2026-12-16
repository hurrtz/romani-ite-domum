extends RefCounted

const Pen = preload("brush.gd")
const Sockets = preload("../art/sockets.gd")
const Book = preload("../core/catalog.gd")
const Craft = preload("workshop.gd")
const KIT = preload("../art/scaffold.png")
const WIDTHS := [36,44,48]
const LEVELS := [32,46,68]
const SIGNS := {
	"house":"home","market":"shell","wharf":"shell","yard":"chart","light":"chart",
	"post":"shield","barracks":"shield","fort":"shield","citadel":"shield","inn":"ale"
}

static func plan(town, cell: int, alpha: float) -> Dictionary:
	var b: Dictionary = town.s.sites[cell]
	var id := Pen.TYPES.find(b.kind)
	var height: int = Sockets.HEIGHTS[town.s.culture][id]
	var row := 2 if height > 91 or b.kind=="fort" else (1 if height > 66 else 0)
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
		"grading":grading,"graded":minf(1.0,time/grade),"workers":town.Blueprint.crew(b.kind),
		"overall":time/town.work_seconds(b),"supplied":ordered,"kind":b.kind,"culture":town.s.culture,"closing":b.closing}

static func layer(on: Node2D, row: int, part: int, p: Vector2, color := Color.WHITE) -> void:
	var size := Vector2(176,184)
	var source := Rect2(Vector2(part,row)*size,size)
	on.draw_texture_rect_region(KIT,Rect2(p.round()-Vector2(88,132),size),source,color)

static func rise(on, data: Dictionary, p: Vector2) -> void:
	# Build in short courses. Stagger the top row to follow the masonry,
	# leaving the painted ground, door, eaves and ridge at their final height.
	var ratio := smoothstep(.04,.94,data.progress)
	var top := 3 * floori(lerpf(17.0,-data.height-3.0,ratio)/3.0)
	var source := Pen.house_origin(data.id+(Sockets.STRIDE if on.frost>.5 else 0))
	for i in 10:
		var y: int = 128+top+[1,0,3,-2,0,-1,2,-2,0,2][i]
		y = clampi(y,0,174)
		var clip := Rect2(Vector2(16*i,y),Vector2(16,176-y))
		var dest := Rect2(p.round()+clip.position-Vector2(80,128),clip.size)
		on.draw_texture_rect_region(Pen.HOUSES[data.culture],dest,Rect2(source+clip.position,clip.size))

static func sign_for(kind: String) -> String:
	return Book.RECIPES[kind].out if Book.RECIPES.has(kind) else SIGNS[kind]

static func site(on, data: Dictionary, p: Vector2) -> void:
	var row: int = data.row
	var ratio: float = data.progress
	var w: int = WIDTHS[row]
	if ratio < .34:
		layer(on,row,0,p,Color(1,1,1,1.0-smoothstep(.04,.34,ratio)))
		if ratio < .04:
			Pen.icon(on,sign_for(data.kind),p+Vector2(-12,-w*.5-19),16)
	if ratio >= .04:
		if ratio < .78:
			layer(on,row,1,p)
		rise(on,data,p)
		if ratio < .32:
			layer(on,row,5,p)
		if ratio < .9:
			layer(on,row,2,p)
	if data.closing:
		return
	if ratio < .93:
		for i in data.goods.size():
			var x: float = 16.0*(i-(data.goods.size()-1)*.5)
			var pos := p+Vector2(x,w*.47+4-absf(x)*.24)
			on.draw_line(pos-Vector2(7,0),pos+Vector2(8,0),Color("3526329c"),4)
			Pen.icon(on,data.goods[i],pos-Vector2(0,5),16)
	if ratio > .1 and ratio < .9:
		hoist(on,p,data)
	var bar := p+Vector2(-22,30)
	on.draw_rect(Rect2(bar,Vector2(44,6)),Craft.INK)
	on.draw_rect(Rect2(bar+Vector2.ONE,Vector2(42*data.supplied,4)),Color("aa6837"))
	on.draw_rect(Rect2(bar+Vector2.ONE,Vector2(42*data.overall,4)),Color("ffde70"))
	on.draw_rect(Rect2(bar+Vector2.ONE,Vector2(42*data.supplied,1)),Color("ffd398"))

static func hoist(on, p: Vector2, data: Dictionary) -> void:
	var row: int = data.row
	layer(on,row,3,p)
	var hook := p+Vector2(WIDTHS[row]-23,-LEVELS[row]-27)
	var cycle := fmod((data.progress-.10)*2.5,1.0)
	var raised := smoothstep(.02,.47,cycle) - smoothstep(.61,.96,cycle)
	var tray := Vector2(hook.x-3,p.y+6).lerp(hook+Vector2(-3,27),raised)
	on.draw_line(hook+Vector2(-4,0),tray-Vector2(1,17),Craft.INK,2)
	on.draw_line(hook+Vector2(-4,0),tray-Vector2(1,17),Craft.LIGHT)
	if cycle<.56 and not data.goods.is_empty():
		var good: String = data.goods[0 if data.progress<.5 else -1]
		Pen.icon(on,good,tray-Vector2(0,10),14)
	layer(on,row,4,tray)

static func crew(on, p: Vector2, data: Dictionary) -> void:
	if data.progress <= 0.0 or data.closing:
		return
	var t: float = data.time
	var ratio: float = data.progress
	var row: int = data.row
	var lift := smoothstep(.13,.41,ratio)-smoothstep(.76,.94,ratio)
	var ground := p+Vector2(-WIDTHS[row]+13,18)
	var pos := ground+Vector2(-4,-LEVELS[row]-9)*lift
	var climbing := lift>.02 and lift<.98
	var frame := int(t*8)%8
	if climbing:
		Pen.person(on,data.culture,10,3,Pen.Pose.WALK,frame,pos)
	else:
		Craft.hand(on,10,pos,Pen.Pose.STRIKE,t)
		Craft.mallet(on,pos,t,1)
		if frame>=4:
			Craft.cloud(on,pos+Vector2(13,-6),t,Craft.SUN,true)
	if ratio > .06 and ratio < .96:
		var crank := p+Vector2(WIDTHS[row]+15,7)
		Craft.hand(on,13,crank,Pen.Pose.STIR,t,true)
		var joint := crank-Vector2(10,14)
		on.draw_line(joint,joint+Vector2.from_angle(t*TAU)*4,Craft.LIGHT,1.5)
