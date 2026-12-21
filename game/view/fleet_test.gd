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
		var home := sim.of_kind("pier")
		var lane := Activity.channel(sim,home,true)
		var path := Activity.tour(sim,home,lane)
		assert(path[0]==G.pos(home)+Activity.Way.Doors.entry(sim.s,home))
		assert(path[-1].distance_to(lane[0])<25)
		var b: Dictionary = sim.s.sites[home]
		assert(Fleet.skiff(sim,home,4.0,lane,0)[3]==Fleet.Stage.MOORED)
		Shift.staff(sim,home)
		for step in range(0,101,5):
			b.progress = sim.work_seconds(b)*step/100.0
			var boat := Fleet.skiff(sim,home,step/10.0,lane,0.0)
			var pos: Vector2 = boat[2]
			var screen := (pos-Island.HOME_CAMERA)*Island.DEFAULT_ZOOM+Vector2(720,450)
			# The prepared pier now stands at (5,1), one edge further east,
			# so its skiff reaches 1382 px: still 58 px inside the window.
			assert(screen.x<1385 and screen.y<778,str(screen))
			for offset in [-30,0,30]:
				assert(G.elevation(G.unproject(pos+Vector2(offset,0)),seed_value)<-0.1)
			if step<=10 or step>=90:
				assert(boat[3]==Fleet.Stage.MOORED and pos.distance_to(lane[0])<3)
			elif step>=36 and step<=65:
				assert(boat[3]==Fleet.Stage.CAST and pos.distance_to(lane[0]+lane[1])<3)
			elif step<35 or step>66:
				assert(boat[3]==Fleet.Stage.SKIFF)
		b.progress = 4.0
		b.paused = true
		var frozen := Fleet.skiff(sim,home,4.0,lane,0)
		assert(frozen == Fleet.skiff(sim,home,4.0,lane,0.99) and frozen[5]==0)
		var copy := Sim.new()
		copy.restore(sim.s.duplicate(true))
		assert(frozen==Fleet.skiff(copy,home,4.0,Activity.harbour(copy)[home],0))
		# The prepared pier moved to (5,1); the other quays sit on the
		# shore of the new equilateral island, south and north of it.
		sim.put(G.at(7,3),"wharf",true)
		sim.put(G.at(5,-1),"yard",true)
		var lanes := Activity.harbour(sim)
		assert(lanes[home]==lane)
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
	print("PASS four fleets, skiff cycle and framing, separate water lanes, loading and exact resume")
	quit()
