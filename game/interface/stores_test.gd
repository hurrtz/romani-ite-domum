extends "../tests/play_scene.gd"

const Storage=preload("storage.gd")
const Houses=Storage.Houses

func offers(command:String) -> bool:
	return game.hud.hits.any(func(row):return row[1]==command and game.hud.hit(row[0].get_center())==command)

func run() -> void:
	start()
	var sim = game.sim
	# The Hall has the same settings as every storehouse.
	game.act("inspect/"+str(G.HOME))
	await frame("hall")
	hit("stores")
	await frame("hall-goods")
	assert(game.modal=="stores" and not offers("storenext/1"))
	game.act("close")
	# A medium plot on the main street beside the Hall.
	var cell := G.at(1,2)
	assert(sim.build(cell,"store")=="")
	for i in 1900:
		sim.advance()
		if sim.s.sites[cell].ready: break
	var b: Dictionary = sim.s.sites[cell]
	assert(b.ready)
	game.act("inspect/"+str(cell))
	await frame("idle")
	hit("stores")
	await frame("goods")
	for good in sim.Book.GOODS:assert(offers("storekey/"+good),good)
	hit("storekey/board")
	assert(b.rules=={"board":Houses.COLLECT})
	hit("storerule/%d"%Houses.STOP)
	hit("storekey/log")
	hit("storerule/%d"%Houses.SEND)
	hit("storekey/log")
	hit("storekey/ale")
	assert(b.rules=={"board":Houses.COLLECT,"log":Houses.STOP|Houses.SEND,"ale":Houses.SEND})
	await frame("rules")
	hit("storepage/people")
	await frame("people")
	for key in Storage.trades():assert(offers("storekey/"+key),key)
	hit("storekey/"+Houses.HELPER)
	hit("storekey/"+Houses.JOB+"Baker")
	assert(b.rules[Houses.HELPER]==Houses.SEND and b.rules[Houses.JOB+"Baker"]==Houses.SEND)
	hit("storeall")
	assert(Storage.trades().all(func(key):return Houses.rule(sim.s,cell,key)==Houses.SEND))
	await frame("all-people")
	hit("storeall")
	assert(b.rules=={"board":Houses.COLLECT,"log":Houses.STOP|Houses.SEND,"ale":Houses.SEND})
	hit("storenext/1")
	assert(game.selected==G.HOME and game.modal=="stores")
	hit("storenext/1")
	assert(game.selected==cell and game.modal=="stores")
	hit("close")
	for i in 900:
		sim.advance()
		if b.stock.get("board",0)>=9:break
	assert(b.stock.board>=9)
	await frame("filled")
	hit("stock/board")
	assert(game.modal=="stock" and game.allocation.free>=9)
	game.act("close")
	sim.begin(144,"race")
	game.visit()
	game.shown().put(cell,"store",true)
	game.shown().reindex()
	game.act("inspect/"+str(cell))
	await frame("visitor")
	assert(not game.hud.hits.any(func(row):return row[1]=="stores"))
	game.act("stores")
	assert(game.modal!="stores")
	print("PASS storehouse construction, rules for goods and people, all at once, the next store, stock at a local supplier and visitor")
	await finish()
