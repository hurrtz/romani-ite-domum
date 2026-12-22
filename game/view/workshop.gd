extends "bench.gd"

const Lens=preload("lens.gd")

const Harvest = preload("harvest.gd")
const Porches = preload("porches.gd")
const Craft = preload("craft.gd")
const Merchants = preload("merchants.gd")
const Colleagues = preload("colleagues.gd")
const ROLE=Craft.ROLE
const Batches=preload("../core/batches.gd")

static func illustrated(kind: String) -> bool:
	return ROLE.has(kind) or kind in Harvest.JOBS or kind in Book.HOMES or kind in ["store","harbour","lookout"]

static func time_at(on,cell:int,b:Dictionary) -> float:
	var sim=on.model
	if b.progress<=0. or not sim.Assignments.ready(b) or away(sim,b):return 0.
	if b.paused or not sim.connected(cell):return b.progress
	var bonus: float=sim.rate(b.kind) if b.ready and Book.RECIPES.has(b.kind) else 1.0
	return b.progress+on.fraction*sim.STEP*bonus

# Between two pieces the bench rests while its good goes to the flag.
static func away(sim,b:Dictionary) -> bool:
	return b.has("errand") or b.crew.any(func(id):return sim.s.people[id].has("return_step"))

# The point of the drawing at which a yard without workers stands: what
# is finished lies there until its turn to be carried out.
static func resting(sim,cell:int,b:Dictionary) -> float:
	if b.closing:return 0.
	var left:=0
	for good in b.stock:
		if sim.output_good(b.kind,good):left+=b.stock[good]
	if b.get("errand",{}).get("good",""):left-=1
	if left>0 and Batches.DONE.has(b.kind) and Batches.pieces(b.kind)==1:return Batches.DONE[b.kind]
	if b.has("turned") and away(sim,b):return Batches.opening(b.kind,b.turned)+.004
	return Batches.sheet(b.kind,b.progress/sim.work_seconds(b))

static func operate(on: Node2D, cell: int, base: Vector2) -> void:
	var sim = on.model
	var b: Dictionary = sim.s.sites[cell]
	if b.kind in Book.HOMES:
		Porches.supper(on,cell,b,base)
		return
	if b.kind in ["store","harbour"]:
		Porches.store(on,b,base)
		return
	# The loader stands on the deck beside the engine (onager.gd).
	if b.kind=="catapult":return
	if b.kind=="lookout":
		if sim.Assignments.ready(b) and not b.closing and not b.paused and sim.connected(cell):
			Porches.observe(on,cell,b,base)
		return
	var t:=time_at(on,cell,b)
	var working:=t>0.
	var kind: String = b.kind
	var ratio := Batches.sheet(kind,clampf(t/sim.work_seconds(b),0.0,1.0))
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
		var held:=0. if working else resting(sim,cell,b)
		# The yard and what lies in it are as small as the people who work there.
		Pen.Frames.small(on,base+Craft.hold(kind,sim.s.culture)*Craft.axis(kind,sim.s.culture,Lens.side(b.facing)))
		if kind=="market":Merchants.hitch(on,base,b)
		if Craft.dining(sim.s,b):held=1.
		Craft.draw(on,kind,base,ratio,Lens.side(b.facing),held,Craft.banquet(sim.s,b))
		if kind=="market":Merchants.shelves(on,base,b,maxf(ratio,held))
		if kind=="pavilion" and ratio>0:
			var celebration: Dictionary=sim.Fair.active(sim.s,cell)
			if celebration.get("stage")=="open":
				var gifts: Array=sim.Fair.EVENTS[celebration.guest].cost.keys()
				var placing: Array=Craft.YARDS.pavilion.PLACES[Craft.source(kind,0,ratio)]
				for i in placing.size():
					Pen.parcel(on,gifts[i],base+Vector2(1,20)+placing[i])
		if kind=="stall" and ratio>0 and b.sale.good:
			var axle:Vector2=Craft.YARDS.stall.AXLES[Craft.source(kind,0,ratio)]
			for dx in [-6,6]:
				Pen.parcel(on,b.sale.good,base+axle+Vector2(1+dx,1))
		if kind=="factor" and b.order>=0 and ratio>0 and ratio<.71:
			var parts: Array = Book.COMMISSIONS[b.order].cargo.keys()
			var loading := ratio/.71*parts.size()
			var parcel: String = parts[mini(parts.size()-1,floori(loading))]
			var rise := 3.0*absf(sin(loading*PI))
			Pen.parcel(on,parcel,base+Vector2(-11,-9-rise))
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
