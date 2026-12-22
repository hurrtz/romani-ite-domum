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
	sim.begin(144,"village",1)
	sim.put(cell,"store",true)
	sim.reindex()
	assert(Porches.samples({})==[] and Porches.samples({"log":2,"board":1})==["board","log","log"])
	assert(Porches.samples({"log":90,"board":30,"ale":1,"fish":0})==["ale","board","log","board","log","board","log","board"])
	assert(sim.Warehouses.toggle(sim,cell,"board",sim.Warehouses.COLLECT)=="")
	for i in 650:
		sim.advance()
		if sim.amount(cell,"board")>=3:
			break
	assert(sim.amount(cell,"board")>=3 and sim.s.freight.values().any(func(q):return q.to==cell))
	await frame("entry")
	await restore_shot("entry","entry-load")
	await focus(cell,"entry")
	sim = game.sim
	for j in 630: sim.advance()
	assert(sim.amount(cell,"board")>8 and Porches.samples(sim.s.sites[cell].stock).size()==8)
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
	# Settlers II: the weaver hangs one cloth and waits until he has set
	# it down at the flag before weaving the next.
	for step in 120:
		sim.work(cell)
		if sim.amount(cell,"cloth")==1:
			break
	for step in 60:sim.work(cell)
	assert(sim.amount(cell,"cloth")==1 and Pen.hanging("loom",sim.amount(cell,"cloth"))==1)
	await focus(cell,"cloth1")
	for step in 240:
		sim.advance()
		if sim.amount(cell,"cloth")==0:
			break
	assert(Pen.hanging("loom",sim.amount(cell,"cloth"))==-1)
	assert(sim.s.freight.values().any(func(q):return q.from==cell and q.good=="cloth" and q.cursor>=1))
	await frame("picked")
	await restore_shot("picked","steadied")
	await focus(cell,"picked")
	print("PASS store and washing line counts change at handoff")
	await finish()
