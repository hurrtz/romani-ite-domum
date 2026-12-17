extends "../tests/play_scene.gd"

const Shift=preload("../tests/shift.gd")
const Pen = preload("brush.gd")
const Porches = preload("porches.gd")

func focus(cell: int, label: String) -> void:
	game.selected = cell
	game.close_up = true
	await frame(label+"-focus")
	game.reset_tools()

func run() -> void:
	start()
	game.hidden_ui = true
	var cell := G.at(-2,2)
	game.magnification = 3.2
	game.center = G.pos(cell)+Vector2(0,-14)
	var sim = game.sim
	for kind in ["house","court","terrace"]:
		sim.begin(144,"village",3 if kind=="house" else 2)
		sim.put(cell,kind,true)
		sim.reindex()
		var b: Dictionary = sim.s.sites[cell]
		var count: int = sim.Book.HOMES[kind]
		for i in count:
			assert(Porches.time_outdoors(sim,b,i,0)==-1.0)
			var food: String = "meat" if kind=="house" else ["bread","fish","cured"][i]
			b.stock[food] = 1
			sim.work(cell)
			assert(Porches.time_outdoors(sim,b,i,0)==0.0)
			assert(sim.dish(b,i)==food)
			for j in 17: sim.advance()
		assert(sim.s.eaten>=count)
		for j in 5: sim.advance()
		await frame(kind+"-meal")
		await focus(cell,kind+"-meal")
		await restore_shot(kind+"-meal",kind+"-meal-resume")
		sim=game.sim
		b=sim.s.sites[cell]
		for j in 87: sim.advance()
		await frame(kind+"-later")
		if kind=="terrace":
			await restore_shot(kind+"-later",kind+"-resume")
			sim = game.sim
			b = sim.s.sites[cell]
		await focus(cell,kind+"-later")
		b.paused = true
		for i in count:
			assert(Porches.time_outdoors(sim,b,i,0)==-1.0)
	sim.begin(144,"village",1)
	sim.put(cell,"store",true)
	sim.reindex()
	assert(sim.provision(cell,"board")=="")
	for i in 650:
		sim.advance()
		if sim.amount(cell,"board")>=3:
			break
	assert(Porches.transfer(sim,cell))
	await frame("entry")
	await restore_shot("entry","entry-load")
	await focus(cell,"entry")
	sim = game.sim
	for j in 630: sim.advance()
	assert(sim.amount(cell,"board")==8 and not Porches.transfer(sim,cell))
	await frame("full")
	await focus(cell,"full")
	sim=game.sim
	sim.begin(144,"village",0)
	sim.put(cell,"loom",true)
	sim.reindex()
	var loom: Dictionary=sim.s.sites[cell]
	loom.stock.wool=2*sim.LOCAL_LIMIT
	Shift.staff(sim,cell)
	assert(Pen.hanging("loom",0)==-1)
	await focus(cell,"empty")
	for count in range(1,sim.LOCAL_LIMIT+1):
		for step in 120:
			sim.work(cell)
			if sim.amount(cell,"cloth")==count:
				break
		assert(Pen.hanging("loom",sim.amount(cell,"cloth"))==count)
		await focus(cell,"cloth%d"%count)
	sim.request(cell,G.HOME,"cloth")
	assert(sim.available(cell,"cloth")==sim.LOCAL_LIMIT-1)
	assert(Pen.hanging("loom",sim.amount(cell,"cloth"))==sim.LOCAL_LIMIT)
	for step in 240:
		sim.advance()
		if sim.amount(cell,"cloth")==sim.LOCAL_LIMIT-1:
			break
	assert(Pen.hanging("loom",sim.amount(cell,"cloth"))==sim.LOCAL_LIMIT-1)
	await frame("picked")
	await restore_shot("picked","steadied")
	await focus(cell,"picked")
	print("PASS each household takes its own supper, pauses and resumes. Store and washing line counts change at handoff")
	await finish()
