extends SceneTree

const Town = preload("../core/voyage.gd")
const Layout = preload("workshop_town.gd")
const Book = Town.Book
const Disk = preload("../storage/saves.gd")

func _init() -> void:
	var sim := Town.new()
	# The whole district at Settlers II spacing needs the large island.
	sim.begin(144,"village",0,{"size":2,"resources":2,"supplies":1})
	var donkeys:int=sim.s.team
	Layout.plan(sim)
	# The first tools need both planks and iron. Supply the whole
	# chain before the western workshops start competing for them.
	var opening := ["saw","mine","foundry"]
	for kind in opening:sim.s.sites[sim.of_kind(kind)].priority=true
	Layout.develop(sim,[[4,4,"post"],[-5,1,"fort"]])
	var expanded := false
	assert(sim.can_build(Town.G.at(4,2),"market") != "")
	var complete := false
	var feast := false
	var last := 0
	# Bound the first district only. The trading house and the northern
	# district have their own production and delivery checks below.
	for tick in 58000:
		sim.advance()
		Layout.tools(sim)
		# Secure the iron miner's pick before a second stonecutter
		# can spend it. The toolsmith needs iron to supply another.
		# Wait for the watch post and the fort to be manned before the
		# southern expansion (their positions follow the Settlers II rules).
		if not expanded and sim.s.made.has("ore") and [Layout.lot(sim,4,4),Layout.lot(sim,-5,1)].all(func(c):return not Town.Garrison.roster(sim.s,c).is_empty()):
			Layout.southern_road(sim)
			sim.s.sites[sim.of_kind("quartermaster")].priority=true
			for kind in opening:sim.s.sites[sim.of_kind(kind)].priority=false
			expanded = true
		if sim.s.feast_until > sim.s.tick:
			assert(sim.rate("mine") >= 1.2)
			feast = true
		if sim.s.contracts > last:
			if sim.s.contracts<=4:
				print("Market order ",sim.s.contracts," paid at ",sim.s.tick*0.1," s")
			var returns:Dictionary=Book.CONTRACTS[last%Book.CONTRACTS.size()].bring
			for good in returns:assert(sim.amount(sim.of_kind("market"),good)>=returns[good])
			last = sim.s.contracts
		if last<4 or not feast or sim.s.team<=2 or not Layout.village_goods(sim):
			continue
		# Settlers II has no homes or supper: the district is complete once
		# a donkey is trained and the ten provisions have gone out.
		if not sim.s.get("rigged",0):
			continue
		if sim.s.sites[sim.of_kind("quartermaster")].output<10:continue
		sim.s.sites[sim.of_kind("quartermaster")].priority=false
		print("District complete after %d steps" % (tick+1))
		complete = true
		break
	for cell in sim.s.sites:
		if not sim.s.sites[cell].ready or not complete:
			print(sim.s.sites[cell].kind,"  ",sim.status(cell),"  ",sim.s.sites[cell].stock)
	assert(complete,"Settlement stalled at order %d, teams %d" % [last,sim.s.team])
	assert(sim.s.rigged>0)
	trades(sim)
	Layout.northern_road(sim,[sim.s.culture])
	for good in Book.GOODS:
		assert(sim.s.made.get(good,0)>0 or good not in Layout.goods(sim), "Never made "+good)
		var r := sim.stock_report(good)
		assert(r.free+r.booked+r.moving+r.held == sim.total_stock()[good])
	assert(sim.s.team <= sim.s.made.mule+donkeys)
	assert(sim.s.rigged>0)
	print("All %d goods on the island at %.1f s" % [Book.GOODS.size(),sim.s.tick*sim.STEP])
	print("PASS all %d goods, %d market orders, donkey training and inn from initial supplies after %.1f s" % [Book.GOODS.size(),last,sim.s.tick*sim.STEP])
	quit()

func trades(sim) -> void:
	var s: Dictionary = sim.s
	# The pastries on top of bread, ale and fodder take a further farm.
	Layout.develop(sim,[[-4,6,"factor"],[-5,2,"store"],[6,6,"farm"]])
	var warehouse: int = sim.of_kind("store")
	var trading: int = sim.of_kind("factor")
	var factor: Dictionary = s.sites[trading]
	# Both sites draw from the same supply of eight planks.
	for i in 7500:
		sim.advance()
		Layout.tools(sim)
		if factor.ready and s.sites[warehouse].ready:break
	assert(factor.ready and s.sites[warehouse].ready)
	# The winter order needs meat. Make room on the hunter’s hide rack.
	assert(sim.Warehouses.toggle(sim,warehouse,"hide",sim.Warehouses.COLLECT)=="")
	factor.priority = true
	s.sites[sim.of_kind("joiner")].priority=true

	var filled := false
	for index in Book.COMMISSIONS.size():
		var order: Dictionary = Book.COMMISSIONS[index]
		assert(sim.commission(trading,index,false)=="")
		for i in 7000:
			sim.advance()
			Layout.tools(sim)
			if sim.amount(warehouse,"hide"):
				filled = true
			if factor.order<0:break
		if factor.order>=0:
			print(order.name, "  ",sim.status(trading), "  ",factor.stock)
			print(sim.total_stock())
		assert(factor.order<0 and s.commissions[index]==1)
		for good in order.bring:assert(sim.amount(trading,good)>=order.bring[good])
		print("%s fulfilled at %.1f s" % [order.name,s.tick*sim.STEP])
	# The storehouse collects spare hides. The orders can be done first.
	for i in 9000:
		if filled:break
		sim.advance()
		Layout.tools(sim)
		filled=sim.amount(warehouse,"hide")>0
	assert(filled and factor.output==Book.COMMISSIONS.size(),str([sim.status(warehouse),sim.stock_report("hide")]))
	assert(Disk.new().valid({"version":Disk.VERSION,"center":Vector2.ZERO,"zoom":1.0,"state":s}))
	print("Supplied a storehouse and all special orders with %d active sites and %d road sections" % [s.sites.size(),s.carriers.size()])
