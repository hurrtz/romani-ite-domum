extends "../tests/play_scene.gd"

const Roads=preload("roads.gd")

func edge(a:int,b:int) -> int:
	if a>b:return edge(b,a)
	var value:Color=game.world.roads.network.get_pixel(a%G.SIDE,floori(a/float(G.SIDE)))
	return roundi(value[Roads.STEPS.find(b-a)]*255.)&63

func run() -> void:
	start()
	var sim=game.sim
	sim.begin(144,"shore")
	var mid:=G.at(-1,0)
	var up:=G.at(-3,-2)
	var across:=G.at(-3,2)
	var line:Array=sim.plan_road(mid,up)
	assert(line.size()==3 and sim.s.rise[up]>18)
	assert(sim.pave(mid,up)=="")
	assert(sim.pave(mid,across)=="")
	assert(sim.pave(mid,G.at(0,1))=="")
	assert(sim.pave(up,G.at(-4,-4))=="")
	game.center=G.pos(mid)+Vector2(-67,-106)
	game.magnification=2.82
	game.hidden_ui=true
	await frame("track")
	assert(edge(mid,line[1])==Roads.LINK)
	assert(edge(G.at(-2,1),G.at(-2,0))==0)
	assert(edge(sim.front(G.HOME),G.HOME)&(Roads.DOOR_A|Roads.DOOR_B))
	var busy:Dictionary=sim.s.carriers[sim.sections.owner[G.edge(mid,G.at(-2,1))]]
	for t in sim.Relay.Use.WINDOW:sim.Relay.Use.sample(sim,busy,true)
	await frame("busy")
	assert(edge(mid,G.at(-2,1))==(Roads.LINK|Roads.KERB))
	assert(not sim.s.paving and edge(mid,line[1])==Roads.LINK)
	# Restore a historical partial surface to test the transition texture.
	sim.s.paving[line[1]]=true
	sim.revision+=1
	await frame("join")
	assert(edge(mid,line[1])==(Roads.LINK|Roads.FIRST))
	assert(edge(up,line[1])==(Roads.LINK|Roads.LAST))
	for cell in [up,mid,G.at(-2,1)]:sim.s.paving[cell]=true
	sim.revision+=1
	await frame("paved")
	assert(edge(mid,line[1])==(Roads.LINK|Roads.FIRST|Roads.LAST))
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
