extends SceneTree

const G = preload("grid.gd")
const Sections = preload("sections.gd")

func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 934
	for i in 100:
		var roads := {}
		var sites := {G.HOME:true}
		var chosen := {}
		for cell in G.near(G.HOME,12):
			if cell == G.HOME:
				continue
			if rng.randf() < 0.6:
				roads[cell] = true
				if rng.randf() < 0.1:
					chosen[cell] = true
			elif rng.randf() < 0.4:
				sites[cell] = true
		var map := {"roads":roads,"sites":sites,"markers":chosen}
		Sections.Streets.survey(map,true)
		var graph := Sections.new(map)
		assert(graph.complete)
		var total := 0
		for r in roads:
			for d in G.STEPS:
				if sites.has(r+d) or (d>0 and roads.has(r+d)):
					assert(graph.owner.has(Sections.edge(r,r+d)))
					total += 1
		assert(total == graph.owner.size())
		for j in graph.lines.size():
			var line: Array = graph.lines[j]
			assert(line.size() >= 2 and line.size() <= 5)
			assert(graph.flags.has(line[0]))
			assert(graph.flags.has(line[-1]) or sites.has(line[-1]))
			assert(j in graph.ends[line[0]] and j in graph.ends[line[-1]])
			for n in range(1,line.size()):
				assert(graph.owner[Sections.edge(line[n-1],line[n])] == j)
				total -= 1
		assert(total == 0)
	var long := {}
	for x in range(-12,10):
		long[G.at(x,1)] = true
	var map := {"roads":long,"sites":{},"markers":{}}
	Sections.Streets.survey(map)
	var line := Sections.new(map)
	assert(line.complete and line.lines.size()==1 and line.flags.size()==2)
	map.markers[G.at(-11,1)] = true
	var extra := Sections.new(map)
	assert(extra.flags[G.at(-11,1)] == "Relay")
	assert(extra.lines.size()==2 and extra.flags.size()==3)
	# Adjacent stretched roads have no accidental crossings or shortcuts.
	var s := {"roads":{},"sites":{G.HOME:true},"markers":{},"links":{},"traffic":{},"paving":{}}
	var long_way := [G.at(0,1),G.at(0,2),G.at(-1,2),G.at(-2,2),G.at(-2,3),G.at(-1,3),G.at(0,3),G.at(1,3)]
	var lane := [G.at(1,2),G.at(2,2),G.at(3,2)]
	Sections.Streets.lay(s,long_way)
	Sections.Streets.lay(s,lane)
	s.sites[G.at(-1,1)] = true
	var graph := Sections.new(s)
	assert(graph.complete and graph.flags.size()==4 and graph.lines.size()==4)
	assert(not graph.flags.has(G.at(-1,2)))
	assert(not graph.owner.has(G.edge(G.at(-1,2),G.at(-1,1))))
	var linked := G.connected(s.roads,graph.owner)
	assert(linked.size()==long_way.size()+1 and not linked.has(lane.front()))
	assert(G.path(G.HOME,long_way.back(),linked,{},true,{},graph.owner)==[G.HOME]+long_way)
	assert(graph.lines.has(long_way))
	# Splitting the bend creates one stop, with a precise cut back to it.
	var fork: int = long_way[4]
	var twig := [fork,G.at(-3,3),G.at(-3,4)]
	Sections.Streets.lay(s,twig)
	graph = Sections.new(s)
	assert(graph.flags[fork]=="Junction" and graph.ends[fork].size()==3)
	var before := s.duplicate(true)
	var cut := Sections.Streets.clearance(s,graph,fork)
	Sections.Streets.clear(s,cut)
	assert(Sections.new(s).complete and s.roads.size()==lane.size()+3)
	assert(s.roads.has_all(lane+[long_way.front(),long_way.back(),twig.back()]))
	assert(s.links.size()==2 and not s.markers.has(fork))
	# Both flags survive clearing just the intervening road, even a single edge.
	before.markers[long_way[1]]=true
	cut=Sections.Streets.clearance(before,Sections.new(before),long_way[1])
	Sections.Streets.clear(before,cut)
	assert(before.roads.has_all([long_way.front()]+long_way.slice(4)+twig+lane))
	assert(not before.links.has(G.edge(long_way[0],long_way[1])))
	assert(Sections.new(before).complete)
	before.links[G.edge(long_way.front(),twig.back())]=true
	assert(not Sections.new(before).complete)
	print("PASS legacy streets, explicit endpoints, bends, parallel roads and exact cuts at three-way junctions")
	quit()
