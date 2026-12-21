extends SceneTree

const Shift=preload("../tests/shift.gd")
const Sim = preload("../core/voyage.gd")
const G = Sim.G
const Activity = preload("activity.gd")
const Fleet = preload("fleet.gd")
const Island = preload("../island.gd")

func _init() -> void:
	var sim := Sim.new()
	for seed_value in 64:
		sim.begin(seed_value,"village",seed_value%4)
		# Settlers II: the fisher walks to the bank, so the fishing hut
		# has no water lane of its own any more.
		var home := sim.of_kind("pier")
		assert(not Activity.harbour(sim).has(home))
		# The prepared pier moved to (5,1); the other quays sit on the
		# shore of the new equilateral island, south and north of it.
		sim.put(G.at(7,3),"wharf",true)
		sim.put(G.at(5,-1),"yard",true)
		var lanes := Activity.harbour(sim)
		assert(not lanes.has(home))
		for a in lanes:
			for other in lanes:
				if other<=a:
					continue
				var scale := Vector2(1,1.65)
				var d := Geometry2D.get_closest_points_between_segments(lanes[a][0]*scale,(lanes[a][0]+lanes[a][1])*scale,
					lanes[other][0]*scale,(lanes[other][0]+lanes[other][1])*scale)
				assert(d[0].distance_to(d[1])>120)
	sim.begin(144,"race")
	for i in 4390:
		sim.advance()
	var rival = sim.rival
	var quay: int = rival.of_kind("wharf")
	assert(quay>=0)
	var first: int = rival.s.orders
	var goods: Array = rival.order().cargo.keys()
	for i in 4200:
		sim.advance()
		if rival.s.orders>first:
			break
	assert(rival.s.orders==first+1)
	var sailing := Activity.sailing(rival,quay,rival.s.tick*Sim.STEP)
	assert(sailing[8]==goods and sailing[3]==1.0)
	var second := Sim.new()
	second.restore(sim.s.duplicate(true))
	assert(Activity.sailing(second.rival,quay,rival.s.tick*Sim.STEP)==sailing)
	assert(Activity.sailing(rival,quay,rival.s.tick*Sim.STEP+5)[8].is_empty())
	print("PASS four fleets, no fishing skiff, separate water lanes, loading and exact resume")
	quit()
