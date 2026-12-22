extends "../tests/play_scene.gd"

const Shift=preload("../tests/shift.gd")
const Chart = preload("chart.gd")
const Grove = Chart.Grove

func pin(cell: int, shot: String) -> void:
	game.act("chart")
	await frame("entry"+shot)
	click(Chart.Paper.pos(game.chart.box,cell,game.chart.extent,game.chart.focus))
	assert(game.chart.pin==cell)
	assert(game.chart.title(game.sim,cell)==("Clearing" if game.sim.s.stumps.has(cell) else Grove.label(game.sim.s,cell)))
	await frame(shot)

func run() -> void:
	start()
	var options:=G.Options.STANDARD.duplicate()
	for r in Grove.HABITATS.size():
		var sim=game.sim
		G.Options.choose_coast(options,r)
		sim.begin(144,"village",r%4,options)
		var hut:int=sim.of_kind("forester")
		var lodge:int=sim.of_kind("lodge")
		assert(Shift.until(sim,func():return sim.s.sites[lodge].has("harvest"),300))
		var plot:int=sim.s.sites[lodge].harvest.tree
		var identity:=Grove.form(sim.s,plot)
		await pin(plot,"tree%d"%r)
		hit("close")
		for i in 300:
			sim.advance()
			if sim.s.stumps.has(plot):break
		assert(sim.s.stumps.has(plot))
		await pin(plot,"stump%d"%r)
		hit("inspect/%d"%hut)
		assert(game.selected==hut and game.modal=="")
		# The forester plants where he likes; set the sapling here.
		sim.s.stumps.erase(plot)
		sim.s.land[plot]="tree"
		sim.s.regrowth[plot]=sim.s.tick
		sim.refresh_land()
		assert(sim.s.regrowth.has(plot) and not sim.s.stumps.has(plot))
		for i in 105:sim.advance()
		await pin(plot,"sapling%d"%r)
		hit("close")
		assert(Grove.form(sim.s,plot)==identity)
		game.reset_tools()
	var town=game.sim
	town.Lanterns.start(town,1,2)
	await pin(G.at(-3,-1),"bare")
	hit("choose/forester")
	assert(game.modal=="" and game.tool=="build" and game.kind=="forester")
	print("PASS chart identifies a tree, stump and sapling in every region with a direct route to replanting")
	await finish()
