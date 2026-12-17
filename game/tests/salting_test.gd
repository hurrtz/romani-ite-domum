extends SceneTree

const Town = preload("../core/voyage.gd")
const Layout = preload("workshop_town.gd")
const G = Town.G

func _init() -> void:
	var sim := Town.new()
	sim.begin(144,"village")
	Layout.develop(sim,[[-2,2,"hunter"],[4,2,"saltern"],[2,0,"curer"]])
	var home := sim.of_kind("house")
	var curer := sim.of_kind("curer")
	var ingredients := {}
	var departures := {}
	var eaten := 0
	for tick in 6000:
		sim.advance()
		for trip in sim.s.freight.values():
			if trip.to==curer and trip.good in ["meat","salt"]:
				ingredients[trip.good] = true
			if trip.to==home and trip.good=="cured":
				departures[trip.from] = true
		if tick%10==0:
			var stock := sim.total_stock()
			var count: int = sim.s.made.get("cured",0)
			assert(count%3==0)
			assert(stock.salt+count/3==sim.s.made.get("salt",0))
			assert(stock.meat+count/3<=sim.s.made.get("meat",0))
			eaten = count-stock.cured
			assert(eaten>=0 and eaten<=sim.s.eaten)
			if eaten>=3:
				break
	assert(ingredients.size()==2 and not departures.is_empty())
	assert(eaten>=3)
	print("PASS hunter, salt pans and salting house supplied %d household suppers after %.1f s" % [eaten,sim.s.tick*sim.STEP])
	quit()
