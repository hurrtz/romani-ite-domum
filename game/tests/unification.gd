extends RefCounted

const Layout = preload("workshop_town.gd")
const G = preload("../core/grid.gd")
const Atlas = preload("../core/landmarks.gd")
const Watch = preload("../core/garrison.gd")
const Party = preload("../core/expedition.gd")
const WEST := G.HOME-5+G.SIDE*3
const NORTH := G.HOME+4-G.SIDE
const SOUTH := G.HOME+4+G.SIDE*4
const CAMP := G.HOME-2+G.SIDE*6
const OPENING := [[-5,3,"fort"],[4,4,"citadel"],[4,-1,"citadel"],[-2,6,"barracks"],[4,2,"wharf"]]
const HOMES := [[-4,5,"house"],[-3,6,"house"],[-1,7,"house"]]
const JOURNEYS := [
	[0,WEST,"search",0], [1,WEST,"battle",2], [4,SOUTH,"search",0],
	[3,NORTH,"offer",0], [2,NORTH,"search",0], [5,SOUTH,"battle",5]
]

static func build(sim, plans: Array) -> void:
	for entry in plans:
		var reason: String = sim.build(G.at(entry[0],entry[1]),entry[2])
		assert(reason.is_empty(),"%s %s" % [entry,reason])

static func start(sim) -> void:
	Layout.plan(sim)
	build(sim,OPENING)
	sim.s.sites[CAMP].priority = true

static func order(sim, index: int) -> bool:
	var journal: Array = sim.s.landmarks.keys()
	var task: Array = JOURNEYS[index]
	var location: int = journal[task[0]]
	if sim.s.landmarks[location].found < 0 or task[1] not in Atlas.posts(sim,location):
		return false
	if Party.volunteers(sim.s,task[1]).size() < task[3]:
		return false
	var reason := Party.begin(sim,location,task[1],task[2],task[3])
	assert(reason.is_empty(),reason)
	sim.s.sites[task[1]].priority = true
	return true

static func expand(sim) -> void:
	if sim.count("house",false) == 3 and sim.territory.has(G.at(-1,7)) and sim.territory.has(G.at(-4,5)):
		build(sim,HOMES)
	if sim.s.orders >= 3 and sim.of_kind("light")<0:
		assert(sim.build(G.at(5,3),"light") == "")
