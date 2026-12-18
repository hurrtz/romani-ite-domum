extends "bench.gd"

const Lens=preload("lens.gd")

const Harvest = preload("harvest.gd")
const Porches = preload("porches.gd")
const Craft = preload("craft.gd")
const Merchants = preload("merchants.gd")
const Colleagues = preload("colleagues.gd")
const ROLE=Craft.ROLE

static func illustrated(kind: String) -> bool:
	return ROLE.has(kind) or kind in Harvest.JOBS or kind in Book.HOMES or kind in ["store","lookout"]

static func time_at(on,cell:int,b:Dictionary) -> float:
	var sim=on.model
	if b.progress<=0. or not sim.Assignments.ready(b):return 0.
	if b.paused or not sim.connected(cell):return b.progress
	var bonus: float=sim.rate(b.kind) if b.ready and Book.RECIPES.has(b.kind) else 1.0
	return b.progress+on.fraction*sim.STEP*bonus

# Two spaces on the finishing rack. A replacement order takes both
# passes of the bench for a single tool. After the worker lets go, a
# booked unit remains on display until the first carrier collects it.
static func finished(b:Dictionary,ratio:float) -> Array:
	var items:=[]
	for good in b.stock:
		if good.begins_with("kit/") and b.stock[good]>0:items.append(good)
		if items.size()==2:return items
	var product:String=Book.RECIPES[b.kind].out
	var count:int=b.stock.get(product,0)
	if b.has("making"):
		if ratio>=.955:items.append(Craft.Trades.Equipment.cargo(b.making))
	else:
		count+=int(ratio>=.46)+int(ratio>=.955)
	while items.size()<2 and count>0:
		items.append(product)
		count-=1
	return items

static func operate(on: Node2D, cell: int, base: Vector2) -> void:
	var sim = on.model
	var b: Dictionary = sim.s.sites[cell]
	if b.kind in Book.HOMES:
		Porches.supper(on,cell,b,base)
		return
	if b.kind=="store":
		Porches.store(on,cell,b,base)
		return
	if b.kind=="lookout":
		if sim.Assignments.ready(b) and not b.closing and not b.paused and sim.connected(cell):
			Porches.observe(on,cell,b,base)
		return
	var t:=time_at(on,cell,b)
	var working:=t>0.
	var ratio := clampf(t/sim.work_seconds(b),0.0,1.0)
	var kind: String = b.kind
	if not working and not b.closing and b.get("present",0):
		Colleagues.open(on,b,base,Craft.job(kind,0))
	elif working:
		Colleagues.work(on,b,base,t)
	if kind in Harvest.JOBS:
		Harvest.operate(on,kind,base,t,ratio)
		return
	if not ROLE.has(kind):
		return
	if Craft.YARDS.has(kind):
		var held:float=b.progress/sim.work_seconds(b) if not working and not b.closing else 0.
		# The yard and what lies in it are as small as the people who work there.
		Pen.Frames.small(on,base+Craft.hold(kind,sim.s.culture)*Craft.axis(kind,sim.s.culture,Lens.side(b.facing)))
		if kind=="market":Merchants.hitch(on,base,b)
		if Craft.dining(sim.s,b):held=1.
		Craft.draw(on,kind,base,ratio,Lens.side(b.facing),held,Craft.banquet(sim.s,b))
		if kind in ["smith","toolwright"]:
			var items:=finished(b,maxf(ratio,held))
			var axis:=Craft.axis(kind,sim.s.culture,Lens.side(b.facing))
			var shelf:Vector2=Craft.pivot(kind,sim.s.culture)
			for i in items.size():
				var slot:=Vector2(24+18*i,-6+5*i) if kind=="smith" else Vector2(22+15*i,-15)
				Pen.icon(on,items[i],base+(shelf+slot)*axis,15)
		if kind=="market":Merchants.shelves(on,base,b,maxf(ratio,held))
		if kind=="pavilion" and ratio>0:
			var celebration: Dictionary=sim.Fair.active(sim.s,cell)
			if celebration.get("stage")=="open":
				var gifts: Array=sim.Fair.EVENTS[celebration.guest].cost.keys()
				var placing: Array=Craft.YARDS.pavilion.PLACES[Craft.source(kind,0,ratio)]
				for i in placing.size():
					Pen.icon(on,gifts[i],base+Vector2(1,20)+placing[i],12)
		if kind=="stall" and ratio>0 and b.sale.good:
			var axle:Vector2=Craft.YARDS.stall.AXLES[Craft.source(kind,0,ratio)]
			for dx in [-6,6]:
				Pen.icon(on,b.sale.good,base+axle+Vector2(1+dx,1),12)
		if kind=="factor" and b.order>=0 and ratio>0 and ratio<.71:
			var parts: Array = Book.COMMISSIONS[b.order].cargo.keys()
			var loading := ratio/.71*parts.size()
			var parcel: String = parts[mini(parts.size()-1,floori(loading))]
			var rise := 3.0*absf(sin(loading*PI))
			Pen.icon(on,parcel,base+Vector2(-11,-9-rise),15)
		Pen.Frames.full(on)


static func mallet(on: Node2D, p: Vector2, t: float, side: int) -> void:
	var f := int(t*8)%8
	Pen.Frames.small(on,p.round())
	var grip: Vector2 = p.round()+Pen.Hands.STRIKE[f]*Vector2(side,1)
	var point := grip + Vector2(side*([6,3,-2,4,7,7,8,7][f]),[-7,-9,-10,-9,-5,-4,-4,-5][f])
	on.draw_line(grip,point,WOOD,3)
	on.draw_line(grip,point,SUN,1)
	on.draw_rect(Rect2(point-Vector2(4,3),Vector2(8,6)),INK)
	on.draw_rect(Rect2(point-Vector2(3,2),Vector2(6,4)),Color("625869"))
	on.draw_line(point+Vector2(-3,-2),point+Vector2(2,-2),METAL,1.0)
	on.draw_rect(Rect2(point+Vector2(1 if side>0 else -3,-2),Vector2(2,4)),Color("97909b"))
	on.draw_rect(Rect2(point+Vector2(1 if side>0 else -3,-2),Vector2(2,1)),Color("ffe8a6"))
	on.draw_rect(Rect2(point-Vector2.ONE,Vector2(1,2)),WOOD)
	Pen.Frames.full(on)
