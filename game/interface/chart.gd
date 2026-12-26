extends "page.gd"

# The map of the island (RttR iwMinimap): press anywhere to look there.
const Map:=preload("cartography.gd")
const Gateway:=preload("../view/gateway.gd")
const Atlas:=preload("../core/landmarks.gd")
static var paper:=Map.new()
static var borders:=true
static var roads:=true
static var houses:=true
var sheet:=Rect2()

func title() -> String:
	return "Map"

func size(_on) -> Vector2:
	return Map.PIXELS+Vector2(0,48)

func extent() -> float:
	return G.Options.scale_of(sim.s)

func draw(on) -> void:
	sheet=Rect2(box.position,Map.PIXELS)
	on.register(sheet,".look")
	paper.paper(on,sheet,sim.s,Vector2.INF,sim.revealed)
	if borders:paper.boundary(on,sheet,sim)
	if roads:
		for line in sim.sections.lines:
			var way:=PackedVector2Array(line.map(func(n):return Map.pos(sheet,n,extent())))
			if way.size()>1:on.draw_polyline(way,Color("fbe3ab"),1.)
	if houses:
		for n in sim.s.sites:
			var b:Dictionary=sim.s.sites[n]
			if b.has("taken"):continue
			var p:=Map.pos(sheet,n,extent()).round()
			var big:bool=G.hub(sim.s,n)
			var half:=Vector2(3,3) if big else Vector2(2,2)
			on.draw_rect(Rect2(p-half,half*2),on.INK)
			on.draw_rect(Rect2(p-half,half*2).grow(-1),Color("ffd86a") if big else Color("e0533a") if b.kind in Book.GARRISONS else on.CREAM)
	for n in sim.s.landmarks:
		var e:Dictionary=sim.s.landmarks[n]
		if e.found<0 or not Atlas.blocks(sim.s,n):continue
		var p:=Map.pos(sheet,n,extent()).round()
		on.draw_circle(p,5,on.INK)
		on.draw_circle(p,4,on.GOOD if e.resolved>=0 else on.RED)
		on.register(Rect2(p-Vector2(7,7),Vector2(14,14)),"go/%d"%n,Atlas.NAMES[e.id])
	var heap:=Atlas.Cairn.at(sim.s)
	if Atlas.Cairn.covers(sim.s,heap):
		var p:=Map.pos(sheet,heap,extent()).round()
		on.draw_circle(p,5,on.INK)
		on.draw_circle(p,4,Color("cfc3ae"))
		on.register(Rect2(p-Vector2(7,7),Vector2(14,14)),"go/%d"%heap,"An old cairn")
	if Gateway.Gate.found(sim.s):
		Gateway.mark(on,Map.pos(sheet,Gateway.Gate.at(sim.s),extent()),4.,Gateway.Gate.awake(sim.s))
	view(on)
	var y:=Map.PIXELS.y+8
	on.token(at(0,y),"flag",".show/borders","Borders",borders)
	on.token(at(46,y),"road",".show/roads","Roads",roads)
	on.token(at(92,y),"houses",".show/houses","Buildings",houses)

# The part of the island on the screen.
func view(on) -> void:
	var span:Vector2=game.get_viewport_rect().size*Map.scale_for(sheet,extent())/game.magnification
	if Lens.turn%2:span=Vector2(2*span.y,.5*span.x)
	var part:=Rect2(Map.point(sheet,Lens.to_map(game.center),extent())-span*.5,span).intersection(sheet)
	if part.has_area():
		on.draw_rect(part.grow(1),on.INK,false,1.)
		on.draw_rect(part,on.CREAM,false,1.)

func look(point:Vector2) -> Vector2:
	return Lens.from_map(Map.world_at(sheet,point.clamp(sheet.position,sheet.end),extent()))

func act(words:Array) -> void:
	if words[0]==".show":
		match words[1]:
			"borders":borders=not borders
			"roads":roads=not roads
			"houses":houses=not houses
