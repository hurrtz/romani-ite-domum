extends SceneTree

const Shift=preload("../tests/shift.gd")
const G = preload("../core/grid.gd")
const Sim = preload("../core/voyage.gd")
const Forestry = preload("forestry.gd")
const Activity = preload("activity.gd")

func _init() -> void:
	var sim := Sim.new()
	sim.begin(144,"village")
	for cell in sim.s.sites:
		var b: Dictionary = sim.s.sites[cell]
		if not Activity.WORKERS.has(b.kind):
			continue
		assert(not sim.producing(cell))
		Shift.staff(sim,cell)
		# The worker first sets the goods inside down at the flag.
		sim.carry_out(cell)
		# Out on a shift at a randomly chosen face.
		b.rest_until=sim.s.tick
		assert(sim.Granite.begin(sim,cell))
		var path := Activity.tour(sim,cell)
		assert(path.size() >= 2 and path[0]==G.pos(cell)+Forestry.Doors.entry(sim.s,cell))
		assert(sim.producing(cell))
		var departure := Activity.worker(sim,cell,path,0)
		b.progress = sim.Granite.moment(b.cutting,(sim.Granite.CUT+sim.Granite.HAUL)/2)
		var work := Activity.worker(sim,cell,path,0)
		b.progress = sim.work_seconds(b)*0.99
		var back := Activity.worker(sim,cell,path,0)
		assert(departure[2] == path[0] and work[2] == path[-1])
		assert(back[2].distance_to(path[0]) < 8)
		b.paused = true
		assert(not sim.producing(cell))
	var lodge := sim.of_kind("lodge")
	var b: Dictionary = sim.s.sites[lodge]
	assert(Shift.until(sim,func():return b.has("harvest"),300))
	var origin := G.pos(lodge)+Forestry.Doors.landing(sim.s,lodge)
	var doorway := G.pos(lodge)+Forestry.Doors.entry(sim.s,lodge)
	var tree := G.pos(b.harvest.tree)
	var leave := Forestry.job(sim,lodge,tree,0)
	assert(leave.phase == sim.Woodland.Phase.LEAVE and leave.pos.distance_to(doorway)<12 and doorway!=origin)
	assert(origin.distance_to(G.pos(sim.front(lodge)))<27)
	var stages:=sim.Woodland.times(b.harvest)
	b.progress=stages[sim.Woodland.Phase.FALL]+.5
	var trim := Forestry.job(sim,lodge,tree,0)
	assert(trim.phase == sim.Woodland.Phase.TRIM and trim.pose == 3)
	b.progress=stages[sim.Woodland.Phase.TRIM]+.6
	var carry := Forestry.job(sim,lodge,tree,0)
	assert(carry.phase==sim.Woodland.Phase.HAUL and carry.pose==Forestry.Pen.Pose.LADEN and carry.handoff==Vector3.ZERO)
	b.progress = sim.work_seconds(b)-.81
	assert(Forestry.job(sim,lodge,tree,0).pos==origin)
	b.progress = sim.work_seconds(b)-.08
	var indoors:=Forestry.job(sim,lodge,tree,0)
	assert(indoors.pos.distance_to(doorway)<2)
	# Settlers II: the woodcutter sets each log down at his flag.
	var pile:=Forestry.Lens.pos(sim.front(lodge))+Vector2(-6,4)
	assert(indoors.handoff==Vector3(pile.x,pile.y,1.))
	var shore := G.at(4,2)
	sim.s.last_sailing = 100
	var docked := Activity.sailing(sim,shore,10)
	var away := Activity.sailing(sim,shore,15)
	var next := Activity.sailing(sim,shore,20)
	assert(docked[3] == 1 and away[3] == 0 and next[3] == 1)
	assert(docked[2].distance_to(away[2]) > 120)
	sim.put(shore,"yard",true)
	assert(Activity.skylark(sim,shore,10).is_empty())
	sim.s.sites[shore].stage = 1
	var hull := Activity.skylark(sim,shore,10)
	assert(hull[3] == 1 and hull[5] == 1.0)
	sim.s.sites[shore].stage = 3
	sim.s.launch_tick = 100
	var sailing := Activity.skylark(sim,shore,25)
	assert(sailing[2].distance_to(hull[2]) > 120 and sailing[5] < 1)
	assert(Activity.skylark(sim,shore,33).is_empty())
	for seed_value in [0,9,118,144,431,10833]:
		sim.begin(seed_value,"village")
		for cell in sim.s.land:
			if sim.s.land[cell] != "" or not G.coast(sim.s.land,cell):
				continue
			var lane := Activity.channel(sim,cell)
			for j in 17:
				for offset in [-48,0,48]:
					var p := lane[0] + lane[1]*j/16.0 + Vector2(offset,0)
					assert(G.elevation(G.unproject(p),seed_value) < -0.1)
	print("PASS workshop activity, gathering cycle, hull clearance and ship departures")
	quit()
