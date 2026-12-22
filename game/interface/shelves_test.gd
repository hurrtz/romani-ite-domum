extends "../tests/play_scene.gd"

const Book=preload("../core/catalog.gd")
const Modest = preload("../tests/modest.gd")

func control(key: String) -> Rect2:
	for row in game.hud.hits:
		if row[1]==key and row[0].position.y>90 and game.hud.hit(row[0].get_center())==key:
			return row[0]
	assert(false,key)
	return Rect2()

func run() -> void:
	start()
	var store: Dictionary=game.sim.s.sites[G.HOME].stock
	store.grain=12567
	var grain: int=game.sim.total_stock().grain
	await frame("large-stock")
	var bar: Array=game.hud.hits.filter(func(row):return row[1]=="stock/grain" and row[0].position.y<90)
	assert(bar.size()==1 and bar[0][2].contains("%d on island"%grain) and bar[0][2].contains("12567 in the Hall"))
	var labels:={9999:"9999",12567:"12k",999999:"999k",1000000:"1M"}
	for n in labels:
		var value: String=game.hud.shelf_count(n)
		assert(value==labels[n])
		assert(game.hud.length_of(value,13,game.hud.heavy)<=bar[0][0].size.x*.48)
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
	var town=game.Sim.new()
	town.begin(144,"shore",0,{"size":1,"resources":0,"supplies":0})
	Modest.shrink(town,true)
	town.s.sites[G.HOME].stock.clear()
	game.replace_game(town,Vector2.ZERO,1.3)
	game.set_speed(0)
	for action in [["board","lodge"],["board","forester"],["board","saw"],["log","quarry"],["log","lodge"]]:
		game.act("stock/"+action[0])
		await frame("short-"+action[0])
		hit("choose/"+action[1])
		assert(game.tool=="build" and game.kind==action[1] and game.modal=="")
		game.reset_tools()
	print("PASS all %d stock rows, Hall and ledger tabs, labels and purchase buttons"%checked.size())
	await finish()
