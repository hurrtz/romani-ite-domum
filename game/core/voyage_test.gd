extends SceneTree

const Voyage = preload("voyage.gd")
const G = preload("grid.gd")

func _init() -> void:
	var bare := Voyage.new()
	bare.begin(144,"shore")
	assert(bare.s.sites.size() == 2 and bare.s.roads.size() == 5)
	assert(bare.s.people.size()==20 and bare.s.freight.is_empty())
	assert(bare.next_kind() == "lodge")
	assert(bare.build(G.at(-3,0),"lodge") == "")
	assert(bare.connected(G.at(-3,0)))
	assert(bare.next_kind() == "quarry")
	assert(bare.build(G.at(0,-3),"quarry") == "")
	assert(bare.build(G.at(-2,1),"saw") == "")
	assert(bare.build(G.at(-4,1),"forester") == "")
	for i in 3300:
		bare.advance()
	assert(bare.s.chapter == 1 and bare.s.made.board > 6)
	var first := Voyage.new()
	first.begin(3,"shore")
	assert(first.build(G.at(0,2),"farm") == "")
	assert(first.connected(G.at(0,2)))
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
		assert(town.s.sites.size() == 9 and town.s.orders == 0)
		print("Gullhaven finished seed %d in %.1f s" % [world_seed,other.s.tick*0.1])
	print("PASS bare shore bootstrap and eight independent trading opponents")
	quit()
