extends SceneTree

const Town = preload("../core/voyage.gd")
const Layout = preload("workshop_town.gd")
const G = Town.G

func _init() -> void:
	var sim := Town.new()
	sim.begin(144,"village")
	Layout.develop(sim,[[-2,2,"hunter"],[4,2,"saltern"],[2,0,"curer"]])
	var curer := sim.of_kind("curer")
	var ingredients := {}
	var larder:int=sim.total_stock().meat
	var count := 0
	for tick in 6000:
		sim.advance()
		for trip in sim.s.freight.values():
			if trip.to==curer and trip.good in ["meat","salt"]:
				ingredients[trip.good] = true
		if tick%10==0:
			var stock := sim.total_stock()
			count = sim.s.made.get("cured",0)
			assert(count%3==0)
			assert(stock.salt+count/3==sim.s.made.get("salt",0))
			assert(stock.meat+count/3<=larder+sim.s.made.get("meat",0))
			# Settlers II has no household supper: nothing eats the portions.
			assert(stock.cured==count)
			if count>=6:
				break
	assert(ingredients.size()==2)
	assert(count>=6)
	print("PASS hunter, salt pans and salting house packed %d portions of salted meat after %.1f s" % [count,sim.s.tick*sim.STEP])
	quit()
