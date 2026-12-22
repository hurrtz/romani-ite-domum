extends SceneTree

const Sim=preload("voyage.gd")
const G=Sim.G
const Shift=preload("../tests/shift.gd")
const Disk=preload("../storage/saves.gd")
# A medium plot between the two southern streets of the prepared village.
const LOT=G.HOME+1+2*G.SIDE

func valid(s:Dictionary) -> bool:
	return Disk.new().valid({"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.})

func _init() -> void:
	for kind in Sim.Book.GROUPS.Arms:
		var sim:=Sim.new()
		sim.begin(144,"village")
		var s:=sim.s
		var hall:Dictionary=s.sites[G.HOME]
		var recipe:Dictionary=Sim.Book.RECIPES[kind]
		var output:Dictionary=Sim.Book.products(kind)
		# Every piece must still travel to the Hall past the old four-item limit.
		# An advance order must wait for the current tool to finish.
		if kind!="toolwright":
			for key in output:hall.stock[key]=4
		for key in recipe.needs:hall.stock[key]=hall.stock.get(key,0)+recipe.needs[key]
		assert(sim.build(LOT,kind)=="")
		var b:Dictionary=s.sites[LOT]
		assert(Shift.until(sim,func():return b.ready and b.progress>0,3200),sim.status(LOT))
		var p:Dictionary=s.people[b.crew[0]]
		assert(p.home!=LOT and p.trade==Sim.Trades.SINGLE[kind] and p.tool==Sim.Trades.KIT[p.trade])
		var kit:="mallet" if b.get("making")!="mallet" else "rod"
		var before:int=s.equipment[kit]
		if kind=="toolwright":
			Sim.Residents.toggle(sim,kit)
			assert(valid(s) and b.has("making"))
			Sim.Residents.toggle(sim,kit)
			assert(not s.has("tool_orders"))
			Sim.Residents.toggle(sim,kit)
			s.tool_orders.append(kit)
			assert(not valid(s))
			s.tool_orders.pop_back()
		# The pieces of a batch are finished one after the other.
		assert(Shift.until(sim,func():return b.output>0 and output.keys().all(func(k):return s.made.get(k,0)>=output[k])))
		for key in output:assert(s.made[key]==output[key])
		assert(valid(s))
		if kind=="toolwright":
			assert(s.equipment[kit]==before and b.output==1)
			assert(Shift.until(sim,func():return s.equipment[kit]>before))
			assert(not s.has("tool_orders") and s.equipment[kit]==before+1)
			assert(valid(s) and b.output>=2)
		else:
			assert(Shift.until(sim,func():return output.keys().all(func(k):return sim.amount(G.HOME,k)>=4+output[k])))
	print("PASS six equipped specialists, seven physical products, delivered tool orders and cancellation")
	quit()
