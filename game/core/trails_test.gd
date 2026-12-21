extends SceneTree

const G = preload("grid.gd")
const Sim = preload("voyage.gd")
const Trails = preload("trails.gd")

# Clear a meadow around a point so each check sets up its own ground.
func meadow(sim, centre:int, radius:int) -> void:
	for cell in G.near(centre,radius+1.5):
		if cell==G.HOME or sim.s.roads.has(cell) or sim.s.sites.has(cell) or G.occupied(sim.s,cell):continue
		sim.s.land[cell]=""
	sim.s.regrowth.clear()
	sim.reindex()

func _init() -> void:
	# Ring r holds the 6r points r edges away, as RttR searches them.
	var centre:=G.at(3,3)
	var all:=Trails.rings(centre,4)
	for r in range(1,5):
		assert(all[r].size()==6*r)
		for n in all[r]:assert(G.hops(centre,n)==r)
	assert(Trails.REACH=={"lodge":6,"quarry":8,"forester":6,"pier":7,"farm":2,"hunter":19})
	assert(Trails.ticks(789)==132 and Trails.ticks(20)==3)

	var sim := Sim.new()
	sim.begin(144,"shore")
	var origin := G.at(-3,0)
	meadow(sim,origin,9)
	# Any hut may stand where its size fits, with or without work nearby.
	assert(sim.can_build(origin,"lodge",false)=="")
	assert(sim.can_build(origin,"quarry",false)=="")
	assert(sim.gathering_routes(origin,"lodge").is_empty())
	sim.put(origin,"lodge",true,true,G.SIDE)
	sim.reindex()

	# People walk through trees; granite stops them (PathConditionHuman).
	var far:=G.at(-3,-4)
	sim.s.land[far]="tree"
	var wall:=[]
	for n in Trails.rings(far,1)[1]:
		wall.append(n)
		sim.s.land[n]="rock"
	sim.footpaths.clear()
	assert(Trails.walk(sim.s,origin,far,Trails.OUT).is_empty())
	sim.s.land[wall[0]]="tree"
	var through:=Trails.walk(sim.s,origin,far,Trails.OUT)
	assert(through.size()>=2 and through.back()==far and wall[0] in through)
	assert(through.size()-1==G.hops(origin,far) or wall[0] in through)
	for n in wall:sim.s.land[n]=""

	# The woodcutter takes the nearest ring with a tree and the next one,
	# never a farther tree while a nearer one stands.
	var near_tree:=G.at(-3,2)
	var next_tree:=G.at(-6,0)
	var distant:=G.at(-3,5)
	for n in [near_tree,next_tree,distant]:sim.s.land[n]="tree"
	sim.reindex()
	var picked:={}
	for tick in 60:
		sim.s.tick=1000+tick
		var walk:Array=Trails.choose(sim.s,origin,"lodge",Trails.resource(sim.s,"lodge"))
		assert(walk.front()==origin)
		picked[walk.back()]=true
	assert(picked.has(near_tree) and picked.has(next_tree) and not picked.has(distant) and not picked.has(far))
	# Same tick, same seed: the same choice.
	sim.s.tick=1234
	assert(Trails.choose(sim.s,origin,"lodge",Trails.resource(sim.s,"lodge"))==Trails.choose(sim.s,origin,"lodge",Trails.resource(sim.s,"lodge")))
	# A growing tree is not felled.
	sim.s.regrowth[near_tree]=sim.s.tick
	sim.s.regrowth[next_tree]=sim.s.tick
	for tick in 20:
		sim.s.tick=2000+tick
		assert(Trails.choose(sim.s,origin,"lodge",Trails.resource(sim.s,"lodge")).back() in [distant,far])
	sim.s.regrowth.clear()

	# The stonemason keeps to the nearest ring with granite.
	var quarry:=G.at(4,-3)
	meadow(sim,quarry,9)
	sim.put(quarry,"quarry",true,true,G.SIDE)
	var close:=G.at(6,-3)
	var further:=G.at(4,3)
	for n in [close,further]:sim.s.land[n]="rock"
	sim.reindex()
	for tick in 20:
		sim.s.tick=3000+tick
		assert(Trails.choose(sim.s,quarry,"quarry",Trails.resource(sim.s,"quarry")).back()==close)
	# Granite beyond eight edges is out of reach.
	sim.s.land[close]=""
	sim.s.land[further]=""
	var outside:=G.at(4,6)
	sim.s.land[outside]="rock"
	sim.reindex()
	assert(G.hops(quarry,outside)>Trails.REACH.quarry)
	assert(Trails.paths(sim.s,quarry,"quarry").is_empty())
	sim.s.land[outside]=""
	sim.s.land[further]="rock"
	sim.reindex()

	# A worker out on his walk keeps it clear until he is back.
	sim.footpaths.clear()
	var b:Dictionary=sim.s.sites[quarry]
	b.ready=true
	b.progress=.1
	b.rest_until=0
	assert(sim.Granite.begin(sim,quarry))
	var trail:Array=sim.field_trips()[quarry]
	assert(trail.front()==quarry and trail.back()==further)
	var middle:int=trail[trail.size()/2]
	assert(sim.build(middle,"well",false)=="Wait for the worker to return")
	sim.Granite.release(sim,b,false)
	b.progress=0.
	assert(not sim.field_trips().has(quarry))
	print("PASS RttR reach, rings, random nearest choice, walks through trees, granite blocks")
	quit()
