extends SceneTree

const Sim=preload("voyage.gd")
const G=Sim.G
const Shift=preload("../tests/shift.gd")
const Disk=preload("../storage/saves.gd")
const LOT=G.HOME-2+2*G.SIDE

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
		# Start the tool order with no kits so it must wait for the first one.
		if kind!="toolwright":
			for key in output:hall.stock[key]=4
		for key in recipe.needs:hall.stock[key]=hall.stock.get(key,0)+recipe.needs[key]
		assert(sim.build(LOT,kind)=="")
		var b:Dictionary=s.sites[LOT]
		assert(Shift.until(sim,func():return b.ready and b.progress>0,3200),sim.status(LOT))
		var p:Dictionary=s.people[b.crew[0]]
		assert(p.home!=LOT and p.trade==Sim.Trades.SINGLE[kind] and p.tool==Sim.Trades.KIT[p.trade])
		var before:int=s.equipment.mallet
		if kind=="toolwright":
			Sim.Residents.toggle(sim,"mallet")
			assert(valid(s) and not sim.amount(G.HOME,"woodkit"))
			Sim.Residents.toggle(sim,"mallet")
			assert(not s.has("tool_orders"))
			Sim.Residents.toggle(sim,"mallet")
			s.tool_orders.append("mallet")
			assert(not valid(s))
			s.tool_orders.pop_back()
		assert(Shift.until(sim,func():return b.output>0))
		for key in output:assert(s.made[key]==output[key])
		assert(valid(s))
		if kind=="toolwright":
			assert(s.equipment.mallet==before and not sim.amount(G.HOME,"woodkit"))
			assert(Shift.until(sim,func():return s.equipment.mallet>before))
			assert(not s.has("tool_orders") and s.equipment.mallet==before+1)
			assert(Sim.Residents.fit(sim,"axe")!="" and valid(s))
		else:
			assert(Shift.until(sim,func():return output.keys().all(func(k):return sim.amount(G.HOME,k)>=4+output[k])))
	print("PASS six equipped specialists, seven physical products, delivered tool orders and cancellation")
	quit()
