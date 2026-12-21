extends SceneTree

const G = preload("grid.gd")

func _init() -> void:
	for i in G.COUNT:
		assert(G.pick(G.pos(i)) == i)
	assert(G.pick(Vector2(10000, 0)) == -1)
	for world_seed in range(128):
		var land := G.generate(world_seed)
		assert(land == G.generate(world_seed))
		assert(land.size() >= 410)
		for tile in land:
			var p := G.offset(tile)
			assert(absf(p.x) < G.CENTER and absf(p.y) < G.CENTER)
			# A point is land when any of its six triangles is dry.
			assert(G.elevation(p, world_seed) >= -1. and G.land_faces(p, world_seed, 1, PackedVector4Array()) > 0)
		assert(land[G.at(-4, 0)] == "tree" and land[G.at(0, -5)] == "rock")
		# The coast gained a ring of points, so the cleared bank now lies
		# one point inside the shore.
		assert(land[G.at(4, 0)] == "" and not G.coast(land, G.at(4, 0)) and G.coast(land, G.at(5, 0)))
		assert(land[G.HOME] == "")
	var roads := {G.at(1, 0): true, G.at(1, 1): true, G.at(4, 0): true}
	assert(G.connected(roads).size() == 3)
	assert(G.path(G.HOME, G.at(1, 1), roads) == [G.HOME, G.at(1, 1)])
	assert(G.path(G.HOME, G.at(4, 0), roads).is_empty())
	assert(G.path(G.at(2, 1), -1, {}, G.connected(roads)) == [G.at(2, 1), G.at(1, 1)])
	assert(G.near(G.HOME,1.).size()==7 and G.near(G.HOME,2.).size()==19)
	assert(G.STEPS.size()==6 and G.RING.size()==12)
	for i in 6:
		var n:int=G.HOME+G.FAN[i]
		var next:int=G.HOME+G.FAN[(i+1)%6]
		assert(G.adjacent(n,next) and G.adjacent(n,G.HOME))
		assert(G.distance(n)==1. and G.time_cost(G.HOME,n,{})==10.)
		assert(G.path(G.HOME,n,{})==[G.HOME,n])
	for d in G.RING:
		var target:int=G.HOME+d
		assert(not G.adjacent(G.HOME,target) and G.distance(target)>1.)
		assert(G.path(G.HOME,target,{}).is_empty())
		assert(G.path(G.HOME,target,{target:true},{},false,{}, {G.edge(G.HOME,target):true}).is_empty())
	assert(not G.adjacent(G.SIDE-1,G.SIDE) and not G.adjacent(0,-1))
	assert(G.path(G.SIDE-1,-1,{}, {G.SIDE:true}).is_empty())
	assert(G.path(G.COUNT-1,G.COUNT,{}).is_empty())
	assert(not G.connected({-1:true},null,[G.SIDE-1]).has(-1))
	assert(not G.connected({G.SIDE:true},null,[G.SIDE-1]).has(G.SIDE))
	print("PASS grid and 128 island seeds")
	quit()
