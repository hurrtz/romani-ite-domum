extends SceneTree

const Village = preload("village.gd")
const G = preload("grid.gd")

func _init() -> void:
	for world_seed in range(32):
		var v := Village.new()
		v.start(world_seed)
		for cell in v.s.sites:
			assert(v.connected(cell))
			assert(v.s.land[cell] == "")
			assert(not v.s.roads.has(cell))
		assert(v.remove_road(G.at(-3, 1)) != "")
		assert(v.linked.has(G.at(-3, 1)))
		assert(v.build(G.HOME, "post") != "")
		assert(v.build(G.at(-4, 1), "saw") != "")
		assert(v.build(G.at(-2, 2), "saw") == "")
		assert(v.build(G.at(-2, 2), "house") != "")
		assert(v.build(G.at(-2, -2), "mill", false) == "")
		assert(not v.connected(G.at(-2, -2)))
		assert(v.pave(G.at(-2, -2), G.at(-2, 1)) == "")
		assert(v.connected(G.at(-2, -2)))
		assert(v.build(G.at(-1, -3), "pier") != "")
		assert(v.build(G.at(4, 2), "wharf") == "")
		assert(v.build(G.at(4, 3), "wharf") != "")
		assert(v.count("saw") == 0 and v.count("saw", false) == 1)
	print("PASS site constraints, road editing and 32 starting villages")
	quit()
