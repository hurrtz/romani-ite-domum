extends "../tests/play_scene.gd"

const Story=preload("../core/lanterns.gd")
const Gateway=preload("../view/gateway.gd")
const Gate=Story.Gate

func see(cell:int) -> void:
	for n in G.within(cell,5):
		if game.sim.s.land.has(n):game.sim.s.sight[n]=game.sim.s.tick
	assert(not game.step())

# Click the middle of the arch on the ground.
func knock() -> void:
	click(game.world.to_global(game.Lens.ground(game.sim.s,Gate.at(game.sim.s))+Gateway.HEART))

func run() -> void:
	start()
	game.act("title")
	assert(game.begin_chapter(0,0))
	game.set_speed(0)
	var s:Dictionary=game.sim.s
	var cell:=Gate.at(s)
	var quest:Dictionary=game.Logbook.quest(game.sim)
	assert(quest.action[1]=="choose/post" and quest.note==Story.Places.direction(cell)+" of the Hall")
	# Neither a command nor the chart gives the place away.
	for command in ["gate","gateview"]:
		var before:Vector2=game.center
		game.act(command)
		assert(game.modal=="" and game.center==before)
	game.act("chart")
	assert(game.chart.title(game.sim,cell)=="Unexplored" and cell not in game.chart.visitable(game.sim))
	game.act("close")
	see(cell)
	assert(Gate.found(s) and game.Logbook.quest(game.sim).action[1]=="gateview")
	await frame("card")
	hit("logbook")
	await frame("log")
	hit("gateview")
	assert(game.modal=="")
	for turn in 3:
		await frame("found%d"%turn)
		knock()
		await frame("panel%d"%turn)
		assert(game.modal=="gate" and game.selected<0)
		hit("close")
		game.act("turnview/right")
		game.act("gateview")
	game.act("chart")
	assert(game.chart.title(game.sim,cell)=="The old gate" and cell in game.chart.visitable(game.sim))
	game.chart.pin=cell
	await frame("chart")
	hit("gate")
	await frame("again")
	hit("choose/post")
	assert(game.tool=="build" and game.kind=="post")
	game.cancel()
	# The border takes it in: the game stops there and the way is open.
	game.sim.territory[cell]=true
	assert(game.step() and game.modal=="arrival" and game.journal.unlocked==1)
	await frame("arrival")
	hit("close")
	game.act("gateview")
	await frame("open")
	knock()
	assert(game.modal=="arrival")
	await frame("reply")
	hit("close")
	game.act("fold")
	await frame("folded")
	game.act("fold")
	await frame("unfolded")
	hit("nextchapter")
	assert(game.front and game.modal=="campaign" and game.campaign.port==1)
	print("PASS the gate in the card, log, panel, chart and on the ground, asleep and awake, and the way to the next chapter")
	await finish()
