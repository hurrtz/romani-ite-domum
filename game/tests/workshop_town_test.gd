extends SceneTree

const Town = preload("../core/voyage.gd")
const Layout = preload("workshop_town.gd")
const Book = Town.Book

func _init() -> void:
	var sim := Town.new()
	sim.begin(144,"village")
	Layout.plan(sim)
	Layout.develop(sim,[[4,4,"post"],[-2,6,"house"],[-5,3,"post"]])
	var expanded := false
	assert(sim.can_build(Town.G.at(4,2),"market") != "")
	var complete := false
	var feast := false
	var old_coins := 0
	var last := 0
	for tick in 25000:
		sim.advance()
		if not expanded and sim.territory.has_all([Town.G.at(6,9),Town.G.at(-5,5)]):
			Layout.southern_road(sim)
			expanded = true
		if sim.s.feast_until > sim.s.tick:
			assert(sim.rate("mine") >= 1.2)
			feast = true
		if sim.s.contracts > last:
			if sim.s.contracts<=4:
				print("Market order ",sim.s.contracts," paid at ",sim.s.tick*0.1," s")
			assert(sim.s.shells > old_coins)
			last = sim.s.contracts
		old_coins = sim.s.shells
		if sim.s.made.size()==Book.GOODS.size() and last >= 4 and feast and sim.s.team>2 and sim.s.made.get("meal",0) and sim.s.made.get("cider",0):
			complete = true
			break
	for cell in sim.s.sites:
		if not sim.s.sites[cell].ready or not complete:
			print(sim.s.sites[cell].kind,"  ",sim.status(cell),"  ",sim.s.sites[cell].stock)
	assert(complete,"Settlement stalled at order %d, teams %d" % [last,sim.s.team])
	for good in Book.GOODS:
		assert(sim.s.made.get(good,0)>0, "Never made "+good)
		var r := sim.stock_report(good)
		assert(r.free+r.booked+r.moving+r.held == sim.total_stock()[good])
	assert(sim.s.team <= sim.s.made.mule+2)
	print("PASS all %d goods, %d market orders, mule training and inn from initial supplies after %.1f s" % [Book.GOODS.size(),last,sim.s.tick*sim.STEP])
	quit()
