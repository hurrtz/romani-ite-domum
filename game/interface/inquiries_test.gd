extends "../tests/play_scene.gd"

const Book = preload("../core/catalog.gd")
const Inquiry = preload("inquiries.gd")

func press(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode=code
	event.pressed=true
	game._input(event)

func check() -> void:
	assert(game.modal=="inquiry")
	var report=game.inquiry
	var row: Dictionary=report.rows[report.index]
	var note:=Inquiry.advice(game.shown(),row.steps.back())
	assert(game.hud.length_of(note[2],16,game.hud.heavy)<241,note[2])
	for item in game.hud.hits:
		var rect: Rect2=item[0]
		assert(Rect2(Vector2.ZERO,game.hud.size).encloses(rect))
		if game.watching:
			assert(not item[1].begins_with("choose/"))
	for s in row.steps:
		assert(game.hud.length_of(Book.NAMES[s.kind],15,game.hud.heavy)<162,s.kind)

func run() -> void:
	start()
	var town=game.sim
	var fort:=G.at(3,6)
	assert(town.build(fort,"quartermaster")=="")
	game.act("inspect/"+str(fort))
	var s: Dictionary=town.s
	for i in 550:
		town.advance()
		if town.incoming(fort,"board") and town.amount(fort,"board") and town.missing(fort,true).has("iron"):
			break
	await frame("citadel")
	hit("inquiry")
	await frame("order")
	check()
	assert(game.inquiry.rows[game.inquiry.index].good=="iron")
	var tick: int=s.tick
	game.set_speed(4)
	game._process(.24)
	assert(s.tick==tick)
	game.set_speed(0)
	hit("input/0")
	await frame("planks")
	check()
	var planks: Dictionary=game.inquiry.rows[0]
	assert(planks.good=="board" and planks.parcel>=0 and s.freight[planks.parcel].to==fort)
	hit("parcel/%d"%planks.parcel)
	assert(game.shipment.key==planks.parcel and game.shipment.target==fort)
	await frame("parcel")
	var last:=0.0
	var advanced:=false
	var handoff:=false
	# The first planks now arrive while these still lie in the Hall, so
	# follow them over the whole way.
	for i in 400:
		if not s.freight.has(planks.parcel):
			break
		var load: Dictionary=s.freight[planks.parcel]
		var ratio:=Inquiry.progress(s,load)
		assert(ratio>=last and ratio<1.0)
		advanced=advanced or ratio>last
		handoff=handoff or (load.aboard and load.runner<0)
		last=ratio
		town.advance()
	assert(advanced and handoff and not s.freight.has(planks.parcel))
	game.act("inspect/"+str(fort))
	press(KEY_F10)
	press(KEY_K)
	await frame("keys")
	assert(not game.hidden_ui)
	check()
	press(KEY_K)
	assert(game.modal=="" and game.selected==fort)
	press(KEY_K)
	await frame("again")
	hit("choose/foundry")
	assert(game.modal=="" and game.tool=="build" and game.kind=="foundry")
	# A working route with six stages from a citadel through smelting.
	# Current stock deliberately empty so every input has to be traced.
	town.begin(144,"village")
	s=town.s
	s.freight.clear()
	for b in s.sites.values():
		b.stock.clear()
	# Every site stands at a free point beside a flag of the prepared village.
	var keep:=G.at(1,3)
	town.put(keep,"quartermaster",false)
	town.put(G.at(3,4),"foundry",true)
	# Settlers II: a mine stands on mountain ground, here south-west.
	var mine:=G.at(-3,5)
	assert(town.build(mine,"mine")=="")
	s.sites[mine].ready=true
	town.put(G.at(1,2),"oven",true)
	town.put(G.at(-2,2),"mill",true)
	town.put(G.at(4,0),"smith",true)
	town.reindex()
	assert(town.connected(mine))
	# Without fish and meat the miners wait for bread, the longest chain.
	for b in s.sites.values():
		if b.kind in ["pier","hunter"]:b.paused=true
	game.act("inspect/"+str(keep))
	press(KEY_K)
	await frame("suppliers")
	hit("input/2")
	await frame("raw")
	check()
	assert(game.inquiry.first==0 and game.inquiry.rows[2].good=="iron" and game.inquiry.rows[2].steps.size()==5,str(game.inquiry.rows[2]))
	hit("inspect/%d"%mine)
	assert(game.selected==mine and game.modal=="")
	s.sites[G.at(1,2)].paused=true
	press(KEY_K)
	await frame("paused")
	check()
	hit("chain/bread")
	assert(game.recipes.focus=="bread")
	game.act("close")
	town.begin(144,"race")
	game.act("visit")
	assert(game.shown()==town.rival)
	assert(town.rival.build(fort,"quartermaster")=="")
	game.act("inspect/"+str(fort))
	press(KEY_K)
	await frame("visit")
	check()
	hit("stock/iron")
	assert(game.modal=="stock" and game.commodity=="iron")
	game.act("close")
	game.act("visit")
	press(KEY_K)
	assert(game.modal=="")
	print("PASS trace a construction order to a courier, workshop, pause, illustrated suppliers, keyboard and read-only visit")
	await finish()
