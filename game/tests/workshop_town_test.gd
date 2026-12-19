extends SceneTree

const Town = preload("../core/voyage.gd")
const Layout = preload("workshop_town.gd")
const Book = Town.Book
const Disk = preload("../storage/saves.gd")

func _init() -> void:
	var sim := Town.new()
	sim.begin(144,"village")
	Layout.plan(sim)
	# The first tools need both planks and iron. Supply the whole
	# chain before the western workshops start competing for them.
	var opening := ["saw","mine","foundry"]
	for kind in opening:sim.s.sites[sim.of_kind(kind)].priority=true
	Layout.develop(sim,[[4,4,"post"],[-2,6,"house"],[-5,1,"post"]])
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
		if not expanded and sim.s.made.has("ore") and sim.territory.has_all([Town.G.at(6,9),Town.G.at(-5,5),Town.G.at(-9,6)]):
			Layout.develop(sim,[[-1,7,"court"]])
			Layout.southern_road(sim)
			for kind in ["curer","quartermaster"]:sim.s.sites[sim.of_kind(kind)].priority=true
			Layout.develop(sim,[[-3,6,"terrace"]])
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
		if not sim.s.get("rigged",0) or sim.count("terrace")<2:
			continue
		var families := sim.servings(sim.s.sites[Town.G.at(-3,6)],sim.s.tick)
		if sim.s.sites[sim.of_kind("quartermaster")].output<10:continue
		# Once the ten provisions have gone out, give the remote terrace
		# first choice at supper until three families eat together.
		sim.s.sites[sim.of_kind("quartermaster")].priority=false
		sim.s.sites[Town.G.at(-3,6)].priority=true
		if families==3:
			print("Three households served after %d district steps" % (tick+1))
			sim.s.sites[Town.G.at(-3,6)].priority=false
			complete = true
			break
	for cell in sim.s.sites:
		if not sim.s.sites[cell].ready or not complete:
			print(sim.s.sites[cell].kind,"  ",sim.status(cell),"  ",sim.s.sites[cell].stock)
	assert(complete,"Settlement stalled at order %d, teams %d" % [last,sim.s.team])
	assert(sim.households(true)==15 and sim.s.people.size()==108 and sim.s.rigged>0)
	trades(sim)
	Layout.northern_road(sim,[sim.s.culture])
	for good in Book.GOODS:
		assert(sim.s.made.get(good,0)>0, "Never made "+good)
		var r := sim.stock_report(good)
		assert(r.free+r.booked+r.moving+r.held == sim.total_stock()[good])
	assert(sim.s.team <= sim.s.made.mule+2)
	assert(sim.households(true)==21 and sim.s.people.size()==148 and sim.s.rigged>0)
	print("All %d goods on the island at %.1f s" % [Book.GOODS.size(),sim.s.tick*sim.STEP])
	print("PASS all %d goods, %d market orders, mule training and inn from initial supplies after %.1f s" % [Book.GOODS.size(),last,sim.s.tick*sim.STEP])
	quit()

func trades(sim) -> void:
	var s: Dictionary = sim.s
	Layout.develop(sim,[[-4,6,"factor"],[-3,7,"store"]])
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
	assert(sim.provision(warehouse,"hide")=="")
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
	assert(filled and factor.output==Book.COMMISSIONS.size())
	assert(Disk.new().valid({"version":Disk.VERSION,"center":Vector2.ZERO,"zoom":1.0,"state":s}))
	print("Supplied a storehouse and all special orders with %d active sites and %d road sections" % [s.sites.size(),s.carriers.size()])
