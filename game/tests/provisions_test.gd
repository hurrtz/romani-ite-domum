extends SceneTree

const Town = preload("../core/voyage.gd")
const Layout = preload("workshop_town.gd")

func _init() -> void:
	var sim := Town.new()
	sim.begin(144,"village")
	# Provisions are meat, bread and ale (owner, 2026-12-22).
	for kind in ["pantry","quartermaster"]:
		assert(sim.Book.RECIPES[kind].needs.keys()==["meat","bread","ale"] and sim.Book.RECIPES[kind].out=="ration")
	for kind in ["curer","cooper"]:assert(not sim.Book.NAMES.has(kind) and not sim.Book.RECIPES.has(kind))
	for good in ["cured","barrel"]:assert(not sim.Book.GOODS.has(good))
	assert(not sim.Book.name_of("kit/plane").is_empty() and not sim.Trades.LABELS.has("driver"))
	Layout.develop(sim,[[-2,2,"hunter"],[2,0,"pantry"]])
	var smokehouse := sim.of_kind("pantry")
	var ingredients := {}
	var before:Dictionary=sim.total_stock().duplicate()
	var count := 0
	for tick in 6000:
		sim.advance()
		for trip in sim.s.freight.values():
			if trip.to==smokehouse and sim.s.sites[smokehouse].ready:ingredients[trip.good] = true
		if tick%10==0:
			var stock := sim.total_stock()
			count = sim.s.made.get("ration",0)
			assert(count%3==0)
			for good in ["bread","ale"]:assert(stock[good]+count/3==before[good],good)
			assert(stock.meat+count/3==before.meat+sim.s.made.get("meat",0))
			assert(stock.get("ration",0)==count)
			if count>=12:break
	assert(ingredients.size()==3 and ingredients.has_all(["meat","bread","ale"]),str(ingredients))
	assert(count>=12)
	print("PASS a smokehouse packed %d provisions from meat, bread and ale after %.1f s" % [count,sim.s.tick*sim.STEP])
	quit()
