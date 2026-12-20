extends "../tests/play_scene.gd"

const Streets=preload("../core/streets.gd")

func path(first: int, step: int, count: int) -> Array:
	var result:=[]
	for i in count:
		result.append(first+i*step)
	return result

func show_plan(line: Array, title: String) -> void:
	var sim=game.sim
	assert(sim.plan_road(line.front(),line.back())==line)
	game.act("road")
	await frame(title+"-tool")
	click(game.screen(G.pos(line.front())))
	assert(game.road_start==line.front())
	game.set_process(false)
	game.hover=line.back()
	var trip:Dictionary=game.plans.forecast(sim,line.front(),line.back())
	assert(trip.line==line and trip.out>0. and trip.back>0.)
	if title=="vertical":
		assert(trip.up==0 and trip.down==2 and trip.out<trip.back)
	game.hud.queue_redraw()
	game.plans.queue_redraw()
	await frame(title+"-preview")
	game.set_process(true)
	var meets:bool=sim.s.markers.has(line.back())
	click(game.screen(G.pos(line.back())))
	if not meets:
		assert(game.road_draft==line and game.modal=="roadtip")
		game.act("endroad")
	assert(game.selected==line.back() and game.road_start<0 and game.tool=="")
	game.reset_tools()
	await frame(title)
	for i in range(1,line.size()):
		var first:=G.pos(line[i-1])
		var last:=G.pos(line[i])
		assert(sim.s.links.has(G.edge(line[i-1],line[i])))
		var side:=(last-first).orthogonal().normalized()*6.
		for offset in [side,-side]:
			assert(Streets.pick(sim.s,first.lerp(last,.49)+offset)==line[i-1])
			assert(Streets.pick(sim.s,first.lerp(last,.51)+offset)==line[i])
	for r in line.slice(1,-1):assert(not sim.s.markers.has(r))

func run() -> void:
	start()
	var sim=game.sim
	sim.begin(144,"shore")
	for b in sim.s.sites.values(): b.paused=true
	var left:=G.at(-3,2)
	var mid:=G.at(-1,0)
	var up:=G.at(-3,-2)
	var down:=G.at(0,1)
	var across:=path(left,1-G.SIDE,5)
	var vertical:=path(up,1+G.SIDE,3)
	game.center=G.pos(mid)
	game.magnification=1.72
	await frame("start")
	await show_plan(across,"across")
	assert(G.duration(across,{})==56)
	var a:=G.at(-2,0)
	var b:=G.at(-1,1)
	assert(not G.road_edge(sim.s.land,sim.s.links,a,b))
	assert(sim.plan_road(a,b).size()>=3)
	assert(not G.road_edge({a:true,b:true},{},a,b))
	assert(not G.road_edge(sim.s.land,{},G.SIDE-1,G.SIDE))
	# The larger Hall hides the middle of the plot behind it: click the
	# part of that plot which shows beside the Hall.
	click(game.screen(G.pos(mid)+(G.pos(mid)-G.pos(G.HOME)).normalized()*26.))
	await frame("interior")
	assert(game.chosen_plot==mid and game.modal=="site")
	hit("plotflag")
	await frame("relay")
	await show_plan(vertical,"vertical")
	await show_plan([mid,down],"down")
	# Old saves can contain partial paving on both diagonals.
	sim.s.paving[across[1]]=true
	sim.s.paving[vertical[1]]=true
	sim.paths.clear()
	sim.revision+=1
	for n in [a,b]:
		assert(sim.pave(mid,n)=="")
	assert(sim.sections.ends[mid].size()>=6)
	# A paved spot on its own does not upgrade either adjoining link.
	assert(G.duration(across,sim.s.paving)==56 and Streets.valid(sim.s))
	# Staff the two roads that lead from the crossing to these flags.
	var crews:=[]
	for flag in [left,up]:
		var road: Dictionary=sim.s.carriers[sim.sections.ends[flag].filter(func(index): return sim.s.carriers[index].line.has(mid)).front()]
		preload("../tests/crews.gd").post(sim,road)
		crews.append(road.id)
	for i in 12: sim.advance()
	for index in crews:
		var road: Dictionary=sim.s.carriers[index]
		assert(road.crew.size()==1)
		for id in road.crew:
			var p: Dictionary=sim.s.people[id]
			assert(p.path==sim.route(p.home,sim.Posts.station(road)) and road.line.has(p.path.back()))
	game.hidden_ui=true
	await frame("leaving")
	await restore_shot("leaving","resumed")
	sim=game.sim
	for i in 150: sim.advance()
	for index in crews:
		assert(sim.Posts.waiting(sim.s,sim.s.carriers[index]).size()==1)
	await frame("staffed")
	assert(sim.remove_road(mid)=="")
	for i in 200:sim.advance()
	assert(not sim.s.roads.has(mid) and sim.s.markers.has_all([a,b,left,up,down,across.back()]))
	assert(not sim.s.roads.has(across[1]) and not sim.s.roads.has(vertical[1]))
	assert(sim.s.paving.is_empty() and Streets.valid(sim.s))
	await frame("cleared")
	print("PASS screen-horizontal and vertical roads, hit width, crossing detour, paving, crew, flag removal and saved positions")
	await finish()
