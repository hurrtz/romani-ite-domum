extends "../tests/play_scene.gd"

const Paper = preload("cartography.gd")
const Chart = preload("chart.gd")
const Plan = preload("../tests/unification.gd")
const Atlas = preload("../core/landmarks.gd")

func press(code: int) -> void:
	var event := InputEventKey.new()
	event.keycode=code
	event.pressed=true
	game._input(event)

func select(cell: int) -> void:
	click(Paper.pos(game.chart.box,cell))
	assert(game.chart.pin==cell)

func run() -> void:
	start()
	var sim = game.sim
	var chart = game.chart
	await frame("entry")
	hit("chart")
	await frame("first")
	assert(game.modal=="chart" and chart.pin==G.HOME and chart.places.is_empty())
	test_labels(chart.box)
	for cell in sim.s.landmarks:
		assert(chart.title(sim,cell)==(("Mountain ground" if sim.veins.has(cell) else "Meadow") if sim.sees(cell) else "Unexplored"))
	for cell in sim.s.land:
		select(cell)
	press(KEY_2)
	press(KEY_RIGHT)
	assert(chart.layer==Chart.SUPPLY and chart.visitable(sim).is_empty())
	press(KEY_M)
	assert(game.modal=="")
	var lonely := G.at(-2,-2)
	assert(sim.build(lonely,"well",false)=="")
	press(KEY_F10)
	press(KEY_M)
	await frame("disconnected")
	assert(not game.hidden_ui and chart.checks[lonely]==Chart.ISOLATED)
	hit("nextpin/1")
	assert(chart.pin==lonely)
	press(KEY_ENTER)
	assert(game.modal=="" and game.center==G.pos(lonely))
	game.act("choose/well")
	game.act("chart")
	await frame("planning")
	select(G.at(-3,1))
	hit("travel")
	assert(game.tool=="build" and game.kind=="well" and game.center==G.pos(G.at(-3,1)))
	game.reset_tools()
	sim.begin(144,"village",3)
	Plan.start(sim)
	for i in 56000:
		sim.advance()
		if i%10==0:
			Plan.expand(sim)
			if not sim.Garrison.roster(sim.s,Plan.site(sim,Plan.WEST)).is_empty() and Plan.base(sim,sim.s.landmarks.keys()[0])>=0 and sim.s.carriers.any(func(c):return c.mule) and sim.s.landmarks.values().all(func(e):return e.found>=0):
				break
	game.act("chart")
	await frame("demand")
	hit("layer/0")
	await frame("towns")
	hit("layer/2")
	var team: Array = sim.s.carriers.filter(func(c):return c.mule)
	assert(not team.is_empty())
	var street: int = team.front().line.filter(func(n):return sim.s.roads.has(n)).front()
	select(street)
	await frame("roads")
	hit("inspect/%d"%street)
	assert(game.selected==street and game.modal=="")
	press(KEY_M)
	await frame("back")
	hit("layer/3")
	# The fort stands on the nearest legal plot, not at its planned address.
	var west:=Plan.site(sim,Plan.WEST)
	select(west)
	await frame("border")
	hit("staffing")
	assert(game.modal=="garrison" and game.selected==west)
	hit("close")
	press(KEY_M)
	await frame("frontier")
	for cell in chart.places:
		select(cell)
		assert(chart.title(sim,cell)==Atlas.NAMES[sim.s.landmarks[cell].id])
	await frame("known")
	for cell in chart.places:
		hit("maptag/%d"%cell)
		assert(chart.pin==cell)
	assert(not chart.places.is_empty())
	hit("landmark/%d"%chart.pin)
	assert(game.modal=="council" and game.council.cell==chart.pin)
	hit("close")
	assert(Plan.order(sim,0))
	for i in 26:
		sim.advance()
	press(KEY_M)
	game.set_speed(4)
	var tick: int = sim.s.tick
	await frame("trip")
	assert(tick==sim.s.tick)
	press(KEY_ESCAPE)
	game.set_speed(0)
	sim.begin(144,"race")
	game.act("visit")
	press(KEY_M)
	await frame("visitor")
	assert(chart.places.is_empty() and not game.hud.hits.any(func(row): return row[1]=="staffing"))
	press(KEY_1)
	select(G.HOME)
	await frame("hall")
	hit("inspect/%d"%G.HOME)
	assert(game.watching and game.selected==G.HOME)
	print("PASS chart controls, map picks, shortages, teams, staffing, expedition line, pause and visitor")
	await finish()

func test_labels(box: Rect2) -> void:
	var island = game.Sim.new()
	for world_seed in 256:
		island.begin(world_seed,"village",world_seed%4)
		var s: Dictionary = island.s
		var tags := Chart.arrange(game.hud,s,s.landmarks.keys(),box)
		assert(tags.size()==6)
		for tile in tags:
			var r: Rect2 = tags[tile]
			assert(box.encloses(r))
			for other in tags:
				assert(tile==other or not r.intersects(tags[other]))
				assert(not r.has_point(Paper.pos(box,other)))
			for n in s.sites:
				assert(not r.has_point(Paper.pos(box,n)))
			for n in s.roads:
				assert(not r.has_point(Paper.pos(box,n)))
