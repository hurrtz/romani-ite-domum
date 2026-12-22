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
const JOURNEYS := [
	[0,"search",0], [1,"battle",2], [4,"search",0],
	[3,"offer",0], [2,"search",0], [5,"battle",5]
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
	# All but one of every garrison may march.
	assert(Watch.Command.change(sim,"attack",5)=="")
	build(sim,OPENING)
	sim.s.sites[site(sim,CAMP)].priority = true
	sim.s.sites[site(sim,WEST)].priority = true

# The nearest legal plot can put a planned fort on the far side of the
# island. Send a party from whichever garrison reaches its destination, the
# one with the most volunteers first. Returns -1 while none is ready.
static func base(sim, location: int, people:=0) -> int:
	var best:=-1
	var most:=-1
	for post in Atlas.posts(sim,location):
		if not Watch.incoming(sim.s,post).is_empty():continue
		var ready:=Party.volunteers(sim.s,post).size()
		if ready<people or ready<=most:continue
		best=post
		most=ready
	return best

static func order(sim, index: int) -> bool:
	var journal: Array = sim.s.landmarks.keys()
	var task: Array = JOURNEYS[index]
	var location: int = journal[task[0]]
	if Atlas.posts(sim,location).is_empty():
		# No claim happened to come near: build what the Council suggests.
		var idea:=Atlas.suggest(sim,location)
		# It lies beyond any plot of ours: claim the land in between first.
		if idea.is_empty():Layout.claim(sim,location)
		elif not idea.placed:
			var verdict:String=sim.build(idea.cell,idea.kind)
			assert(verdict=="",verdict)
			sim.s.sites[idea.cell].priority=true
		return false
	if sim.s.landmarks[location].found < 0:
		return false
	var fight:bool=task[1]=="battle"
	var post:=base(sim,location,0 if fight else task[2])
	if post<0 or (fight and Party.army(sim,location).limit<task[2]):
		# Only single sentries within reach: call for more of them.
		for near in Atlas.posts(sim,location):
			var room:int=Watch.Book.GARRISONS[sim.s.sites[near].kind].capacity
			if sim.s.sites[near].beds<room and Watch.staffing_problem(sim,near,room)=="":
				assert(Watch.set_staff(sim,near,room)=="")
		return false
	var reason := Party.begin(sim,location,post,task[1],task[2])
	assert(reason.is_empty(),reason)
	for camp in Watch.origins(sim.s.mission):sim.s.sites[camp].priority=true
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
	# Open the forges once the western fort is manned (its plot follows
	# the Settlers II rules). Settlers II has no homes to add.
	var west:=site(sim,WEST)
	if sim.of_kind("armourer")<0 and not Watch.roster(sim.s,west).is_empty():
		Layout.armoury(sim)
		sim.s.sites[west].priority=false
	if sim.s.orders >= 3 and sim.of_kind("light")<0:
		build(sim,[[5,3,"light"]])
