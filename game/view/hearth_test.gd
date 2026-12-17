extends "../tests/play_scene.gd"

const Shift=preload("../tests/shift.gd")
const Hearth = preload("hearth.gd")

func run() -> void:
	start()
	var cell:=G.at(-2,2)
	var order:=["house","oven","kiln","brew","terrace"]
	for i in order.size():
		var kind: String = order[i]
		var town=game.Sim.new()
		town.begin(144,"village",i%4)
		town.put(cell,kind,true)
		town.reindex()
		game.replace_game(town,G.pos(cell)-Vector2(0,53),3.2)
		game.set_speed(0)
		game.hidden_ui=true
		var b: Dictionary = town.s.sites[cell]
		assert(Hearth.heat(town,cell)==0.0)
		if town.Book.HOMES.has(kind):
			for meal in town.Book.HOMES[kind]:
				b.stock.bread=1
				var last := Hearth.heat(town,cell)
				town.work(cell)
				assert(Hearth.heat(town,cell)>last)
		else:
			b.stock=town.Book.RECIPES[kind].needs.duplicate()
			assert(Hearth.heat(town,cell)==0.0)
			Shift.staff(town,cell)
			town.work(cell)
			assert(Hearth.heat(town,cell)==1.0)
			var input: String = b.stock.keys().front()
			b.stock[input]=0
			assert(Hearth.heat(town,cell)==0.0)
			b.stock[input]=1
		b.paused=true
		assert(Hearth.heat(town,cell)==0.0)
		await frame(kind+"-cold")
		b.paused=false
		for j in 35:
			town.advance()
		assert(Hearth.heat(town,cell)>.4)
		await frame(kind+"-working")
		if kind=="brew":
			await restore_shot(kind+"-working",kind+"-resume")
	print("PASS four kinds of smoke and steam from working hearths, meals, shortages, pauses and a saved batch")
	await finish()
