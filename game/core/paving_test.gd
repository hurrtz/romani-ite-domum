extends SceneTree

const G = preload("grid.gd")
const Town = preload("voyage.gd")

func _init() -> void:
	var start := G.at(-4,-2)
	var end := G.at(4,-2)
	var network := {}
	var paving := {}
	for x in range(-4,5):
		network[G.at(x,-1)] = true
		paving[G.at(x,-1)] = true
		if x > -4 and x < 4:
			network[G.at(x,-2)] = true
	var short := G.path(start,end,network,{},true)
	var quick := G.path(start,end,network,{},true,paving)
	assert(short.size() == 9)
	assert(quick.size() == 11)
	assert(G.duration(short,paving) == 80)
	assert(G.duration(quick,paving) == 64)
	var town := Town.new()
	town.begin(144,"village")
	var first := G.at(0,1)
	var before: Array = town.s.freight[0].path.duplicate()
	var workshop := G.at(-3,0)
	var time: int = town.journey(G.HOME,workshop).time
	assert(town.upgrade_road(G.HOME) != "")
	assert(town.upgrade_road(first) == "")
	assert(town.amount(G.HOME,"stone")==7 and town.s.paving.has(first))
	assert(town.journey(G.HOME,workshop).time == time-4)
	assert(town.upgrade_road(first) != "")
	assert(town.amount(G.HOME,"stone")==7 and town.s.freight[0].path == before)
	var last := G.at(1,3)
	assert(town.upgrade_road(last) == "")
	assert(town.remove_road(last) == "")
	assert(not town.s.paving.has(last))
	town.s.sites[G.HOME].stock.stone=0
	assert(town.upgrade_road(G.at(1,2)) != "")
	print("PASS road works, payment, route choice and clearance")
	quit()
