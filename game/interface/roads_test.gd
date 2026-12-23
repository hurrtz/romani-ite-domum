extends "../tests/play_scene.gd"

# Laying a road as in Settlers II: from a flag, click by click.
func right(point:Vector2) -> void:
	for down in [true,false]:
		var event:=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_RIGHT
		event.pressed=down
		event.position=point
		game.mouse_button(event)

func run() -> void:
	start()
	var sim=game.sim
	sim.begin(144,"shore")
	await frame("start")
	var gate:int=sim.front(G.HOME)
	# The longest open way straight out of the Hall's flag.
	var line:=[]
	for step in G.STEPS:
		var way:=[gate]
		while way.size()<9 and sim.road_point(way.back()+step) and not sim.s.roads.has(way.back()+step):way.append(way.back()+step)
		if way.size()>line.size():line=way
	assert(line.size()>=7,str(line))
	game.world_click(gate)
	await frame("flag")
	assert(game.hud.has("ground/%d"%gate))
	assert(not game.hud.hits.any(func(item):return item[1].begins_with("unflag")),"The Hall keeps its flag")
	hit("path/%d"%gate)
	assert(game.road_draft==[gate] and not game.hud.panes)
	# On, on and back again.
	game.world_click(line[4])
	assert(game.road_draft.front()==gate and game.road_draft.back()==line[4])
	game.world_click(line[6])
	assert(game.road_draft.back()==line[6])
	game.world_click(line[2])
	assert(game.road_draft.back()==line[2])
	game.world_click(line[4])
	await frame("draft")
	var before:int=game.road_draft.size()
	game.act("undoroad")
	assert(game.road_draft.size()==before-1)
	right(game.screen(G.pos(line[4])))
	assert(game.road_draft.size()==before-2)
	# Nowhere: a quiet line says why and the draft stays.
	var sea:=-1
	for n in G.near(gate,40.):
		if sea<0 and not sim.s.land.has(n):sea=n
	var draft:Array=game.road_draft.duplicate()
	game.world_click(sea)
	assert(game.message=="No road can lead here" and game.message_left>0 and game.road_draft==draft)
	await frame("refused")
	# A click on the end asks; the flag completes the road.
	game.world_click(line[4])
	game.world_click(line[4])
	await frame("end")
	assert(game.hud.has("way/%d"%line[4]))
	hit("endroad")
	assert(not game.road_draft and not game.hud.panes and sim.s.markers.has(line[4]) and sim.linked.has(line[4]))
	# From the new flag to one that stands: a single click completes it.
	game.world_click(line[4])
	await frame("second")
	hit("path/%d"%line[4])
	game.world_click(line[6])
	assert(game.road_draft)
	game.world_click(gate)
	assert(not game.road_draft or game.message_left>0)
	game.drop_tools()
	# A free point off this road.
	var beside:=-1
	for n in G.near(line[4],4.):
		if beside<0 and G.hops(n,line[4])>1 and sim.road_point(n) and not sim.s.roads.has(n):beside=n
	var kept:Dictionary=sim.s.roads.duplicate()
	# Escape gives the whole road up, the shovel does so in the window.
	game.act("path/%d"%line[4])
	game.world_click(beside)
	game.cancel()
	assert(not game.road_draft and sim.s.roads==kept)
	game.act("path/%d"%line[4])
	game.world_click(beside)
	game.world_click(beside)
	await frame("give")
	hit("dropway")
	assert(not game.road_draft and not game.hud.panes and sim.s.roads==kept)
	# A road or a flag goes with one click, a flag in the middle comes back.
	game.world_click(line[2])
	await frame("road")
	hit("flag/%d"%line[2])
	assert(sim.s.markers.has(line[2]))
	game.world_click(line[1])
	await frame("cut")
	hit("cut/%d"%line[1])
	assert(not sim.s.roads.has(line[1]) and sim.s.markers.has(line[2]))
	game.world_click(line[2])
	await frame("lone")
	hit("unflag/%d"%line[2])
	assert(not sim.s.markers.has(line[2]))
	print("PASS roads laid, led on, shortened, refused, finished, given up and cut")
	await finish()
