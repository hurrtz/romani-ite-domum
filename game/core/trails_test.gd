extends SceneTree

const G = preload("grid.gd")
const Sim = preload("voyage.gd")
const Trails = preload("trails.gd")

func _init() -> void:
	for kind in ["lodge","quarry"]:
		var sim := Sim.new()
		sim.begin(144,"shore")
		# Buildings never touch each other or granite, so the trail needs a
		# point two edges from the gatherer for the house of the detour.
		# The walk bends: origin, near, through, bend, source.
		var origin := G.at(-2,0)
		var near := origin-1
		var through := origin-2
		var bend := through-G.SIDE-1
		var source := bend-G.SIDE
		# The detour south of the walk, through the door of the house.
		var detour := [origin+G.SIDE-1,through+G.SIDE,through-1]
		var walk := [origin,near,through,bend,source]
		for cell in G.near(origin,Trails.RADIUS):
			if cell!=G.HOME and not sim.s.roads.has(cell):
				sim.s.land[cell] = "rock" if kind=="lodge" else "tree"
		# Open water beside the two building plots blocks the walk without
		# touching a foundation, as granite or a tree would.
		for plot in [origin,through]:
			for step in G.STEPS:
				if plot+step not in walk+[origin+G.SIDE]:sim.s.land.erase(plot+step)
		for cell in [origin,near,bend,origin+G.SIDE]:sim.s.land[cell] = ""
		sim.s.land[source] = sim.Book.RESOURCE[kind]
		sim.reindex()
		assert(sim.can_build(origin,kind,false).begins_with("Needs a walk"))
		assert(sim.gathering_routes(origin,kind).is_empty())
		sim.s.land[through] = ""
		sim.reindex()
		assert(sim.gathering_routes(origin,kind)==[walk])
		assert(sim.build(origin,kind,false,G.SIDE)=="")
		assert(sim.build(through,"house",false).begins_with("Keep the last trail"))
		var hut := origin+G.SIDE+1
		sim.s.land[hut] = ""
		sim.put(hut,"forester",true)
		sim.reindex()
		assert(Sim.Forester.order(sim,hut,through)=="Keep the last gathering trail open")
		sim.s.sites.erase(hut)
		sim.s.land.erase(hut)
		sim.reindex()
		if kind=="lodge":
			sim.s.regrowth[source] = sim.s.tick
			assert(Trails.paths(sim.s,origin,kind,true).is_empty())
			assert(sim.gathering_routes(origin,kind)==[walk])
			sim.s.regrowth.clear()
		assert(sim.pave(origin,through)=="")
		assert(sim.gathering_routes(origin,kind)==[walk])
		assert(sim.remove_road(through)=="")
		for cell in detour:sim.s.land[cell]=""
		sim.reindex()
		# A second route exists. An active worker still needs the old
		# one for the homeward trip.
		var b:Dictionary=sim.s.sites[origin]
		b.ready=true
		b.progress=.1
		if kind=="lodge":assert(sim.Woodland.begin(sim.s,origin))
		else:assert(sim.Granite.begin(sim,origin))
		assert(sim.field_trips()[origin]==walk)
		assert(sim.build(through,"house",false,G.SIDE)=="Wait for the worker to return")
		if kind=="lodge":sim.Woodland.finish(sim,b)
		else:sim.Granite.release(sim,b,false)
		b.progress=0.
		assert(sim.build(through,"house",false,G.SIDE)=="")
		assert(sim.gathering_routes(origin,kind)==[[origin,origin+G.SIDE]+detour+[bend,source]])
		assert(sim.can_build(bend,"house",false).begins_with("Keep the last trail"))
	print("PASS resource access through growth, road crossings, blocked deposits and detours")
	quit()
