extends "../tests/play_scene.gd"

const Roads=preload("roads.gd")

func edge(a:int,b:int) -> int:
	if a>b:return edge(b,a)
	var value:Color=game.world.roads.network.get_pixel(a%G.SIDE,floori(a/float(G.SIDE)))
	return roundi(value[G.FORWARD.find(b-a)]*255.)&63

# Flag pixels carry PLOT and PAVED above the link bits of the first axis.
func point(cell:int) -> int:
	var value:Color=game.world.roads.network.get_pixel(cell%G.SIDE,floori(cell/float(G.SIDE)))
	return roundi(value.r*255.)&~63

func run() -> void:
	start()
	var sim=game.sim
	sim.begin(144,"shore")
	# Roads start at flags and every junction is a flag, so the crossing
	# is a flag on the street from the Hall, two edges below the slope.
	var mid:=G.at(-3,1)
	var up:=G.at(-5,0)
	var across:=G.at(-2,3)
	assert(sim.pave(G.at(0,1),mid)=="")
	var line:Array=sim.plan_road(mid,up)
	# Heights are drawn at 0.7 of their former size and the Settlers II
	# terrain is gentler here: the road still climbs seven steps.
	assert(line.size()==3 and sim.s.rise[up]>8 and sim.s.rise[up]-sim.s.rise[mid]>6)
	var lower:Array=sim.plan_road(mid,across)
	assert(sim.pave(mid,up)=="")
	assert(sim.pave(mid,across)=="")
	assert(sim.pave(up,G.at(-5,-2))=="")
	game.center=G.pos(mid)+Vector2(-50,-70)
	game.magnification=2.82
	game.hidden_ui=true
	await frame("track")
	assert(edge(mid,line[1])==Roads.LINK)
	# Two neighbouring street points on different roads are not joined.
	assert(G.adjacent(line[1],lower[1]) and sim.s.roads.has(line[1]) and sim.s.roads.has(lower[1]))
	assert(edge(line[1],lower[1])==0)
	assert(edge(sim.front(G.HOME),G.HOME)&(Roads.DOOR_A|Roads.DOOR_B))
	var busy:Dictionary=sim.s.carriers[sim.sections.owner[G.edge(mid,G.at(-2,1))]]
	for t in sim.Relay.Use.WINDOW:sim.Relay.Use.sample(sim,busy,true)
	await frame("busy")
	assert(edge(mid,G.at(-2,1))==(Roads.LINK|Roads.KERB))
	assert(not sim.s.paving and edge(mid,line[1])==Roads.LINK)
	assert(point(mid)==Roads.PLOT and point(line[1])==Roads.PLOT)
	# Stone belongs to a link: pave the lower half of the slope only.
	# The upper link stays dirt right up to the paved point between them.
	sim.s.paving[G.edge(mid,line[1])]=true
	sim.revision+=1
	await frame("join")
	assert(edge(mid,line[1])==(Roads.LINK|Roads.FIRST|Roads.LAST))
	assert(edge(up,line[1])==Roads.LINK)
	assert(point(mid)==Roads.PLOT|Roads.PAVED and point(line[1])==Roads.PLOT|Roads.PAVED and point(up)==Roads.PLOT)
	G.pave(sim.s.paving,[mid,line[1],up])
	G.pave(sim.s.paving,[mid,G.at(-2,1)])
	sim.revision+=1
	await frame("paved")
	assert(edge(up,line[1])==(Roads.LINK|Roads.FIRST|Roads.LAST))
	assert(edge(mid,G.at(-2,1))==(Roads.LINK|Roads.FIRST|Roads.LAST|Roads.KERB))
	assert(point(up)==Roads.PLOT|Roads.PAVED)
	var fork:Dictionary=sim.s.carriers[sim.sections.owner[G.edge(mid,line[1])]]
	for t in sim.Relay.Use.WINDOW:sim.Relay.Use.sample(sim,fork,true)
	await frame("kerb")
	assert(edge(mid,line[1])&Roads.KERB)
	await restore_shot("kerb","again")
	sim=game.sim
	sim.s.tick=1020
	await frame("rain")
	assert(game.world.weather.precipitation>.9)
	sim.s.tick=9600
	await frame("snow")
	assert(game.world.life.frost>.95)
	print("PASS sloping dirt and stone roads, half-paving, door thresholds, reinforced kerbs, restored junction, rain and snow")
	await finish()
