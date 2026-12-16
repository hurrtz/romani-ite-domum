extends SceneTree

const G = preload("../core/grid.gd")
const Sim = preload("../core/voyage.gd")
const Activity = preload("activity.gd")

func _init() -> void:
	var sim := Sim.new()
	sim.begin(144,"village")
	for cell in sim.s.sites:
		var b: Dictionary = sim.s.sites[cell]
		if not Activity.WORKERS.has(b.kind):
			continue
		var path := Activity.tour(sim,cell)
		assert(path.size() >= 2)
		assert(sim.producing(cell))
		var departure := Activity.worker(sim,cell,path,0)
		b.progress = sim.work_seconds(b)*0.5
		var work := Activity.worker(sim,cell,path,0)
		b.progress = sim.work_seconds(b)*0.99
		var back := Activity.worker(sim,cell,path,0)
		assert(departure[2] == path[0] and work[2] == path[-1])
		assert(back[2].distance_to(path[0]) < 8)
		b.paused = true
		assert(not sim.producing(cell))
	var shore := G.at(4,2)
	sim.s.last_sailing = 100
	var docked := Activity.sailing(sim,shore,10)
	var away := Activity.sailing(sim,shore,15)
	var next := Activity.sailing(sim,shore,20)
	assert(docked[3] == 1 and away[3] == 0 and next[3] == 1)
	assert(docked[2].distance_to(away[2]) > 120)
	print("PASS workshop activity, gathering cycle and ship departures")
	quit()
