extends RefCounted

# Names over the roofs, and how busy each house is (key C).
const Lens:=preload("../view/lens.gd")
const Pen:=preload("../view/brush.gd")
const Book:=preload("../core/catalog.gd")
const Facts:=preload("facts.gd")
const EDGE:=[Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1),Vector2(-1,0),Vector2(1,0),Vector2(0,-1),Vector2(0,2)]

static func detail(town,cell:int) -> String:
	var b:Dictionary=town.s.sites[cell]
	if b.closing:return ""
	if not b.ready:return "%d %%"%floori(100.*b.progress/town.work_seconds(b))
	if b.paused:return "stopped"
	var rate:=Facts.rate(town,b)
	return "%d %%"%rate if rate>=0 else ""

static func draw(on,busy:bool) -> void:
	var town=on.sim
	var view:=Rect2(Vector2.ZERO,on.size).grow(60)
	for cell in town.s.sites:
		if not town.sees(cell):continue
		var b:Dictionary=town.s.sites[cell]
		if b.has("taken"):continue
		var p:Vector2=on.spot(cell)
		if not view.has_point(p):continue
		var words:String=Book.NAMES[b.kind]
		var more:=detail(town,cell) if busy else ""
		var y:float=p.y-26.*on.game.magnification/on.scale.x
		for line in [[words,on.heavy],[more,on.heavy]]:
			if not line[0]:continue
			var box:=Rect2(p.x-90,y,180,18)
			for d in EDGE:on.centered(line[0],Rect2(box.position+d,box.size),14,on.INK,line[1])
			on.centered(line[0],box,14,on.CREAM,line[1])
			y+=17
