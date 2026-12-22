extends "../tests/play_scene.gd"

const Shift=preload("../tests/shift.gd")
const Disk = preload("../storage/saves.gd")
const Book = preload("../core/catalog.gd")
const Modest = preload("../tests/modest.gd")

func run() -> void:
	start()
	var sim = game.sim
	Modest.shrink(sim)
	var cell := G.at(1,2)
	assert(sim.build(cell,"inn")=="")
	assert(sim.order_menu(cell,true)!="" and sim.order_menu(G.HOME,true)!="")
	# Isolate deliveries to the inn, including a change during pickup.
	var store: Dictionary = sim.s.sites[G.HOME].stock
	store.merge({"cloth":1,"honey":1,"ale":1,"cider":1,"meal":2})
	var inn: Dictionary = sim.s.sites[cell]
	assert(Shift.until(sim,func():return inn.ready and sim.incoming(cell,"ale")==1,1900))
	game.act("inspect/"+str(cell))
	await frame("feast")
	hit("service/1")
	await frame("requested")
	assert(sim.needs(inn)==Book.BANQUET)
	assert(Shift.until(sim,func():return inn.progress>2.0,1200))
	await frame("working")
	hit("service/0")
	assert(inn.progress==0.0 and sim.needs(inn)==Book.FEAST)
	sim.dispatch()
	assert(sim.amount(cell,"cider")==1 and sim.amount(cell,"meal")==2)
	# A busy manifest may have space for only part of the return order.
	assert(Shift.until(sim,func():return sim.available(cell,"cider")==0 and sim.available(cell,"meal")==0,350))
	hit("service/1")
	assert(sim.missing(cell)==Book.BANQUET)
	for i in 1000:
		sim.advance()
		if inn.output>0:
			break
	assert(inn.output==1 and sim.s.feast_until-sim.s.tick==60*sim.HZ)
	assert(is_equal_approx(sim.rate("saw"),1.4) and is_equal_approx(sim.rate("mine"),1.75))
	await frame("served")
	hit("service/0")
	await frame("next")
	assert(sim.amount(G.HOME,"ale")==1 and sim.amount(G.HOME,"honey")==1)
	assert(sim.total_stock().cider==0 and sim.total_stock().meal==0)
	assert(sim.needs(inn).is_empty() and is_equal_approx(sim.rate("saw"),1.4))
	var disk := Disk.new()
	var envelope := {"version":disk.VERSION,"state":sim.s,"center":Vector2.ZERO,"zoom":1.0}
	assert(disk.valid(envelope))
	inn.banquet = 1
	assert(not disk.valid(envelope))
	inn.banquet = false
	sim.s.banquet_served = "yes"
	assert(not disk.valid(envelope))
	sim.s.banquet_served = true
	var copy = game.Sim.new()
	copy.restore(bytes_to_var(var_to_bytes(sim.s)))
	for i in 1700:
		sim.advance()
		copy.advance()
		assert(sim.rate("saw")==copy.rate("saw"))
		if i<499:
			assert(sim.needs(inn).is_empty())
		if i==500:
			assert(sim.needs(inn)==Book.FEAST)
			await frame("pending")
		if inn.output==2: break
	assert(sim.s==copy.s)
	assert(inn.output==2 and sim.served().cargo==Book.FEAST)
	assert(sim.total_stock().honey==0 and sim.total_stock().ale==0)
	assert(is_equal_approx(sim.rate("saw"),1.2) and is_equal_approx(sim.rate("mine"),1.5))
	await frame("second")
	sim.begin(144,"race")
	game.visit()
	sim.rival.put(cell,"inn",true)
	sim.rival.reindex()
	game.act("inspect/"+str(cell))
	await frame("visitor")
	assert(not game.hud.hits.any(func(row): return row[1].begins_with("service/")))
	game.act("service/1")
	assert(not sim.rival.s.sites[cell].get("banquet",false))
	print("PASS inn menus, cancelled deliveries, reserved stock, timed bonuses, reload and visitor")
	await finish()
