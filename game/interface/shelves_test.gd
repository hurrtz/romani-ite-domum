extends "../tests/play_scene.gd"

const Book=preload("../core/catalog.gd")

func control(key: String) -> Rect2:
	for row in game.hud.hits:
		if row[1]==key and row[0].position.y>90 and game.hud.hit(row[0].get_center())==key:
			return row[0]
	assert(false,key)
	return Rect2()

func run() -> void:
	start()
	var checked:={}
	for hall in [false,true]:
		game.act("inspect/"+str(G.HOME) if hall else "ledger")
		await frame("hall" if hall else "ledger")
		for shelf in Book.SHELVES:
			click(control("shelf/"+shelf).get_center())
			await frame(("hall-" if hall else "ledger-")+shelf)
			assert(game.shelf==shelf)
			for name in Book.SHELVES:
				var box:=control("shelf/"+name)
				var w: float=game.hud.length_of(name,13 if hall else 16,game.hud.heavy)
				assert(box.size.x>=w+8,"%s · %.1f in %.1f"%[name,w,box.size.x])
			for good in Book.SHELVES[shelf]:
				control("stock/"+good)
				if hall:continue
				assert(not checked.has(good))
				checked[good]=true
				control("buy/"+good)
				assert(game.hud.length_of(Book.GOODS[good],17,game.hud.heavy)<=116,good)
		game.act("close")
		await frame("closed")
	assert(checked.size()==Book.GOODS.size())
	game.act("stock/board")
	await frame("planks")
	hit("freight/board")
	await frame("priority")
	assert(game.sim.s.priority_good=="board")
	hit("ledger")
	await frame("marked")
	hit("stock/board")
	await frame("return")
	hit("freight/board")
	assert(not game.sim.s.has("priority_good"))
	print("PASS all %d stock rows, Hall and ledger tabs, labels and purchase buttons"%checked.size())
	await finish()
