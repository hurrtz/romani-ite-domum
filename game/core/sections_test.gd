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
		var graph := Sections.new(roads,sites,chosen)
		var total := 0
		for r in roads:
			for d in G.STEPS:
				if sites.has(r+d) or (d>0 and roads.has(r+d)):
					assert(graph.owner.has(Sections.edge(r,r+d)))
					total += 1
		assert(total == graph.owner.size())
		for j in graph.lines.size():
			var line: Array = graph.lines[j]
			assert(line.size() >= 2 and line.size() <= Sections.SPAN + 1)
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
	var line := Sections.new(long,{}, {})
	assert(line.lines.size() == 6 and line.flags.size() == 7)
	var extra := Sections.new(long,{}, {G.at(-11,1):true})
	assert(extra.flags[G.at(-11,1)] == "Relay")
	print("PASS section coverage at every door, bend, junction and optional relay")
	quit()
