extends "../tests/play_scene.gd"

const Watch = preload("../core/garrison.gd")
const Command = preload("../core/command.gd")
const Priorities = preload("priorities.gd")
const Disk = preload("../storage/saves.gd")

func press(key: Key) -> void:
	var event:=InputEventKey.new()
	event.keycode=key
	event.pressed=true
	game._input(event)

func run() -> void:
	start()
	var sim = game.sim
	sim.begin(144,"village")
	game.set_speed(0)
	var s: Dictionary = sim.s
	press(KEY_O)
	await frame("orders")
	assert(game.modal=="priorities" and not s.has("command"))
	# Every step of every scale can be reached, and none beyond.
	for key in Command.SCALE:
		assert(game.hud.hits.filter(func(row):return row[1].begins_with("setting/%s/"%key)).size()==Command.SCALE[key]+1)
	assert(Priorities.meaning(s,"attack")=="A full Fortress sends 4 of 9")
	assert(Priorities.meaning(s,"border").ends_with("9 of 9 guards") and Priorities.meaning(s,"inner").ends_with("1 of 9 guards"))
	hit("setting/inner/8")
	hit("setting/attack/5")
	await frame("changed")
	assert(s.command=={"strong":3,"attack":5,"inner":8,"middle":1,"border":8})
	assert(Priorities.meaning(s,"attack")=="A full Fortress sends 8 of 9")
	assert(Disk.new().valid({"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0}))
	hit("defaults")
	assert(not s.has("command"))
	hit("close")
	assert(game.modal=="")
	# The page of a garrison sets a number of its own and hands it back.
	var site := -1
	for n in sim.open_land:
		if sim.can_build(n,"fort")=="" and sim.build(n,"fort")=="":
			site = n
			break
	assert(site>=0)
	var b: Dictionary = s.sites[site]
	b.ready = true
	sim.reindex()
	Command.change(sim,"border",0)
	Command.change(sim,"middle",0)
	assert(b.beds==1)
	for i in 400:
		sim.advance()
		if Watch.roster(s,site):break
	game.selected = site
	game.act("garrison")
	await frame("garrison")
	assert(not game.hud.hits.any(func(row):return row[1]=="unfix"))
	hit("staff/1")
	assert(b.beds==2 and b.fixed)
	hit("staff/-1")
	hit("staff/-1")
	assert(b.beds==1 and game.message=="One guard always stays",game.message)
	hit("staff/1")
	await frame("own-number")
	hit("unfix")
	assert(b.beds==1 and not b.has("fixed"))
	await frame("as-ordered")
	hit("priorities/military")
	assert(game.modal=="priorities")
	await frame("again")
	# The shares of a good, the order of the carriers, the chances of a tool.
	hit("priorities/goods")
	for row in Priorities.Shares.WEIGHTS:
		game.act("goodsrow/"+row)
		await frame("goods-"+row)
		for kind in Priorities.Shares.trades(row):
			assert(game.hud.hits.filter(func(line):return line[1].begins_with("portion/%s/"%kind)).size()==11,kind)
	game.act("goodsrow/water")
	await frame("water")
	hit("portion/oven/0")
	assert(s.portions=={"water":{"oven":0}})
	await frame("dry")
	hit("defaults")
	assert(not s.has("portions"))
	hit("priorities/carriers")
	await frame("carriers")
	hit("haulpick/11")
	await frame("picked")
	hit("haul/up")
	assert(Priorities.Haulage.order(s).find(11)==10)
	hit("haul/top")
	assert(Priorities.Haulage.order(s)[0]==11)
	hit("haul/bottom")
	assert(Priorities.Haulage.order(s).back()==11)
	await frame("moved")
	hit("defaults")
	assert(not s.has("haulage"))
	hit("priorities/tools")
	await frame("tools")
	hit("toolrate/rod/10")
	hit("toolrate/axe/0")
	assert(s.toolkit=={"rod":10,"axe":0})
	assert(Disk.new().valid({"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0}))
	await frame("fishing")
	hit("defaults")
	assert(not s.has("toolkit"))
	hit("priorities/military")
	game.cancel()
	# Pulling it down names what else would burn.
	var far := -1
	var home: Dictionary = sim.coverage(site,0)
	for n in sim.open_land:
		if not home.has(n) and G.hops(n,site)>2 and sim.can_build(n,"well")=="" and sim.build(n,"well")=="":
			far = n
			break
	assert(far>=0 and sim.toll(site)==[far])
	game.selected = site
	game.act("retire")
	await frame("toll")
	assert(game.modal=="confirm")
	hit("demolish")
	assert(s.sites.values().all(func(at):return at.kind not in ["fort","well"] or at.closing))
	assert(Disk.new().valid({"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0}))
	print("PASS town orders, their meaning, defaults, a garrison's own number and the price of pulling one down")
	await finish()
