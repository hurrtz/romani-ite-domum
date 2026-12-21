extends "../tests/play_scene.gd"

const Shift=preload("../tests/shift.gd")
const Inspect = preload("inspection.gd")

func run() -> void:
	start()
	var sim = game.sim
	# A medium plot beside the main street, its door on the Hall street flag.
	var cell := G.at(1,2)
	assert(sim.can_build(cell,"factor")=="")
	sim.put(cell,"factor",true,true,G.at(0,1)-cell)
	sim.reindex()
	var b: Dictionary = sim.s.sites[cell]
	game.act("inspect/"+str(cell))
	await frame("welcome")
	for index in sim.Book.COMMISSIONS.size():
		var order: Dictionary = sim.Book.COMMISSIONS[index]
		hit("merchants")
		await frame("merchants%d" % index)
		for repeat in [1,0]:
			hit("fulfil/%d/%d" % [index,repeat])
			await frame("plan%d-%d" % [index,repeat])
			assert(b.order==index and b.repeat==bool(repeat))
			assert(game.hud.length_of(Inspect.details(sim,cell),15)<=326)
			assert(Inspect.materials(sim,cell).size()==order.cargo.size())
			if repeat:
				hit("merchants")
				await frame("repeat")
		b.stock = order.cargo.duplicate()
		Shift.staff(sim,cell)
		for i in 140:
			sim.work(cell)
		assert(b.order==-1 and b.output==index+1)
		for good in order.bring:assert(sim.amount(cell,good)==order.bring[good])
		await frame("paid")
	hit("merchants")
	await frame("again")
	hit("fulfil/3/1")
	await frame("standing")
	hit("merchants")
	await frame("active")
	hit("fulfil/-1/0")
	await frame("idle")
	assert(b.order==-1 and not b.repeat)
	hit("merchants")
	await frame("look")
	hit("stock/furniture")
	await frame("supply")
	assert(game.allocation.producer=="joiner")
	hit("chain/furniture")
	await frame("map")
	assert(game.recipes.uses.contains("trading house"))
	print("PASS six selectable contracts, recurring shipments, cancellation, supply links and income")
	await finish()
