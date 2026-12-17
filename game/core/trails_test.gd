extends SceneTree

const G = preload("grid.gd")
const Sim = preload("voyage.gd")
const Trails = preload("trails.gd")

func _init() -> void:
	for kind in ["lodge","quarry"]:
		var sim := Sim.new()
		sim.begin(144,"shore")
		var origin := G.at(-2,1)
		var through := origin-1
		var source := origin-2
		for cell in G.near(origin,Trails.RADIUS):
			if cell!=G.HOME and not sim.s.roads.has(cell):
				sim.s.land[cell] = "rock" if kind=="lodge" else "tree"
		sim.s.land[origin] = ""
		sim.s.land[source] = sim.Book.RESOURCE[kind]
		sim.reindex()
		assert(sim.can_build(origin,kind,false).begins_with("Needs a walk"))
		assert(sim.gathering_routes(origin,kind).is_empty())
		sim.s.land[through] = ""
		sim.s.land[origin+G.SIDE]=""
		sim.reindex()
		assert(sim.gathering_routes(origin,kind)==[[origin,through,source]])
		assert(sim.build(origin,kind,false,G.SIDE)=="")
		assert(sim.build(through,"house",false).begins_with("Keep the last trail"))
		var hut := G.at(-1,2)
		sim.s.land[hut] = ""
		sim.put(hut,"forester",true)
		sim.reindex()
		assert(Sim.Forester.order(sim,hut,through)=="Keep the last gathering trail open")
		sim.s.sites.erase(hut)
		sim.reindex()
		if kind=="lodge":
			sim.s.regrowth[source] = sim.s.tick
			assert(Trails.paths(sim.s,origin,kind,true).is_empty())
			assert(sim.gathering_routes(origin,kind)==[[origin,through,source]])
			sim.s.regrowth.clear()
		assert(sim.pave(origin,through)=="")
		assert(sim.gathering_routes(origin,kind)==[[origin,through,source]])
		assert(sim.remove_road(through)=="")
		for tile in [origin,through,source]:
			sim.s.land[tile+G.SIDE] = ""
		sim.reindex()
		sim.s.land[through-G.SIDE]=""
		sim.reindex()
		# A second route exists. An active worker still needs the old
		# one for the homeward trip.
		var b:Dictionary=sim.s.sites[origin]
		b.ready=true
		b.progress=.1
		if kind=="lodge":assert(sim.Woodland.begin(sim.s,origin))
		else:assert(sim.Granite.begin(sim,origin))
		assert(sim.field_trips()[origin]==[origin,through,source])
		assert(sim.build(through,"house",false,-G.SIDE)=="Wait for the worker to return")
		if kind=="lodge":sim.Woodland.finish(sim,b)
		else:sim.Granite.release(sim,b,false)
		b.progress=0.
		assert(sim.build(through,"house",false,-G.SIDE)=="")
		assert(sim.gathering_routes(origin,kind)==[[origin,origin+G.SIDE,through+G.SIDE,source+G.SIDE,source]])
		assert(sim.can_build(through+G.SIDE,"house",false).begins_with("Keep the last trail"))
	print("PASS resource access through growth, road crossings, blocked deposits and detours")
	quit()
