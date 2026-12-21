extends RefCounted

const Layout = preload("workshop_town.gd")
const G = preload("../core/grid.gd")
const Atlas = preload("../core/landmarks.gd")
const Watch = preload("../core/garrison.gd")
const Party = preload("../core/expedition.gd")
const WEST := G.HOME-5+G.SIDE
const NORTH := G.HOME+4-G.SIDE
const SOUTH := G.HOME+4+G.SIDE*4
const CAMP := G.HOME-2+G.SIDE*6
const OPENING := [[-5,1,"fort"],[4,4,"citadel"],[4,-1,"citadel"],[-2,6,"barracks"],[4,2,"wharf"]]
const HOMES := [[-3,6,"court"],[-4,6,"court"],[-1,7,"court"]]
const JOURNEYS := [
	[0,WEST,"search",0], [1,WEST,"battle",2], [4,SOUTH,"search",0],
	[3,NORTH,"offer",0], [2,NORTH,"search",0], [5,SOUTH,"battle",5]
]

# WEST, NORTH, SOUTH and CAMP name planned addresses. Under the Settlers II
# rules each order takes the nearest legal plot; this is where it stands.
static func site(sim, planned: int) -> int:
	var at:=Vector2i(G.offset(planned))
	return Layout.lot(sim,at.x,at.y)

static func build(sim, plans: Array) -> void:
	Layout.develop(sim,plans)

static func start(sim) -> void:
	Layout.plan(sim)
	build(sim,OPENING)
	sim.s.sites[site(sim,CAMP)].priority = true
	sim.s.sites[site(sim,WEST)].priority = true

static func order(sim, index: int) -> bool:
	var journal: Array = sim.s.landmarks.keys()
	var task: Array = JOURNEYS[index]
	var location: int = journal[task[0]]
	var post:=site(sim,task[1])
	if sim.s.landmarks[location].found < 0 or post not in Atlas.posts(sim,location):
		return false
	if Party.volunteers(sim.s,post).size() < task[3]:
		return false
	var reason := Party.begin(sim,location,post,task[2],task[3])
	assert(reason.is_empty(),reason)
	sim.s.sites[post].priority = true
	return true

static func expand(sim) -> void:
	# Sixteen posts in the plan. Six beds in the north reach the last
	# treasure (9.9 plots). Six in the south leave five volunteers.
	# Choose each target as soon as the building opens, independently
	# of which of the two construction crews happens to finish first.
	for planned in [NORTH,SOUTH]:
		var post:=site(sim,planned)
		var citadel: Dictionary = sim.s.sites[post]
		if citadel.ready and citadel.beds>6:
			if Watch.marching(sim.s,post) and Watch.roster(sim.s,post,true).size()>6:
				continue
			assert(Watch.set_staff(sim,post,6)=="")
	# A field survey can finish on any tick. This caller already samples
	# the tool requests once every ten ticks.
	Layout.tools(sim,16,true)
	# Open the forges and homes once the western fort and the southern
	# citadel are manned (their plots follow the Settlers II rules).
	var west:=site(sim,WEST)
	var south:=site(sim,SOUTH)
	if sim.of_kind("armourer")<0 and not Watch.roster(sim.s,west).is_empty():
		Layout.armoury(sim)
		sim.s.sites[west].priority=false
	if not sim.has_meta("homes") and not Watch.roster(sim.s,south).is_empty():
		sim.set_meta("homes",true)
		build(sim,HOMES)
	if sim.s.orders >= 3 and sim.of_kind("light")<0:
		build(sim,[[5,3,"light"]])
