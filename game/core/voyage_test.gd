extends SceneTree

const Voyage = preload("voyage.gd")
const G = preload("grid.gd")

# The nearest plot that takes this building under the Settlers II rules.
func nearest(town,kind:String) -> int:
	for plot in G.near(G.HOME,7.5):
		if town.can_build(plot,kind)=="":return plot
	assert(false,"No plot for "+kind)
	return -1

func _init() -> void:
	var bare := Voyage.new()
	bare.begin(144,"shore")
	# The Hall alone with the street (0,1)..(4,1). Its helpers, guards and
	# specialists live in it.
	var folk:=52+46
	for number in bare.Options.HEADQUARTERS[1].people.values():folk+=number
	assert(bare.s.sites.size() == 1 and bare.s.roads.size() == 5)
	assert(bare.s.people.size()==folk and bare.s.freight.is_empty())
	assert(bare.next_kind() == "lodge")
	assert(bare.build(G.at(-3,0),"lodge") == "")
	assert(bare.connected(G.at(-3,0)))
	assert(bare.next_kind() == "quarry")
	# Granite beside a point leaves room for a flag only, so the quarry
	# takes the nearest legal plot instead of (0,-3).
	assert(bare.build(nearest(bare,"quarry"),"quarry") == "")
	assert(bare.build(nearest(bare,"saw"),"saw") == "")
	assert(bare.build(nearest(bare,"forester"),"forester") == "")
	for i in 3300:
		bare.advance()
	assert(bare.s.chapter == 1 and bare.s.made.board > 6)
	var first := Voyage.new()
	first.begin(3,"shore")
	var farm:=nearest(first,"farm")
	assert(first.build(farm,"farm") == "")
	assert(first.connected(farm))
	for world_seed in [0,1,7,23,144,928,1380,889173]:
		var town := Voyage.new()
		town.begin(world_seed,"race")
		var other = town.rival
		assert(other.total_stock() == town.total_stock())
		assert(other.s.land == town.s.land)
		for tick in 19000:
			town.advance()
			if other.s.ribbon:
				break
		assert(town.s.tick == other.s.tick)
		assert(other.s.ribbon and town.winner() == "Gullhaven won","stuck on seed %s, plan %s" % [world_seed,other.choose()])
		assert(other.s.orders >= 3 and other.s.deliveries >= 100)
		assert(town.s.sites.size() == 6 and town.s.orders == 0)
		print("Gullhaven finished seed %d in %.1f s" % [world_seed,other.s.tick*0.1])
	print("PASS bare shore bootstrap and eight independent trading opponents")
	quit()
