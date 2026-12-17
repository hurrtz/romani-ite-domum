extends RefCounted

const Fleet=preload("fleet.gd")
const Work=preload("workshop.gd")
const Pen=preload("brush.gd")
const G=preload("../core/grid.gd")

static func collect(on,objects:Array,cell:int,pier:Dictionary) -> void:
	var deck:PackedVector2Array=pier.planks
	var bounds:=Rect2(deck[0],Vector2.ZERO).expand(deck[1]).expand(deck[2])
	if not on.visible_area.intersects(bounds.grow(32)):return
	Fleet.span(on,deck[0],deck[1])
	Fleet.span(on,deck[1],deck[2])
	objects.append([pier.berth.y+30.,"pier",pier.centre,cell])

static func draw(on,cell:int,pier:Dictionary) -> void:
	var b:Dictionary=on.model.s.sites[cell]
	if not b.has("crew") or b.closing:return
	if b.progress<=0. or not on.model.Assignments.ready(b):
		Work.Colleagues.open(on,b,G.pos(cell),Work.ROLE[b.kind])
		return
	var t:float=b.progress
	if not b.paused and on.model.connected(cell):t+=on.fraction*on.model.STEP
	var left:bool=pier.axis.x>0
	var places:PackedVector2Array=pier.places
	var phase:float=t/on.model.work_seconds(b)
	if b.kind=="wharf":
		Work.Colleagues.station(on,places[1],4,t*.54,not left)
		var goods:Array=on.model.needs(b).keys()
		var item:String=goods[mini(goods.size()-1,int(phase*goods.size()))]
		Work.hand(on,1,places[0],Pen.Pose.LADEN,t,left,item)
	else:
		Work.Colleagues.station(on,places[2],4,t*.57,not left)
		for i in 2:
			var swing:float=t+.46*i
			Work.hand(on,10 if not i else 8,places[i],Pen.Pose.STRIKE,swing,left)
			Work.mallet(on,places[i],swing,-1 if left else 1)
