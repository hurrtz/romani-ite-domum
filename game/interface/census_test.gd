extends "../tests/play_scene.gd"

const Residents=preload("../core/residents.gd")

func press(key: Key) -> void:
	var event:=InputEventKey.new()
	event.keycode=key
	event.pressed=true
	game._input(event)

func run() -> void:
	start()
	var sim=game.sim
	var s: Dictionary=sim.s
	for b in s.sites.values(): b.paused=true
	s.freight.clear()
	var site: int=sim.of_kind("lodge")
	var lodge: Dictionary=s.sites[site]
	lodge.stock={}
	lodge.paused=false
	s.sites[G.HOME].stock.board=12
	s.equipment.axe=0
	sim.advance()
	assert(lodge.lacking=="axe" and not lodge.has("crew"))
	await frame("town")
	hit("census")
	await frame("all")
	assert(game.census.pages==4 and game.census.page==0)
	press(KEY_RIGHT)
	await frame("second")
	assert(game.census.page==1)
	hit("roll/-1")
	hit("people/1")
	await frame("free")
	assert(game.census.pages==3)
	for tab in [2,3]:
		hit("people/"+str(tab))
		await frame("group-"+game.census.GROUPS[tab])
		assert(game.census.tab==tab and game.census.page==0)
	hit("people/4")
	await frame("guards")
	assert(not game.hud.hits.any(func(row):return row[1].begins_with("resident/")))
	hit("close")
	game.act("inspect/"+str(s.people[s.guards.front().resident].home))
	await frame("home")
	var door: int=game.selected
	hit("census/"+str(door))
	await frame("family")
	assert(s.sites[door].family.size()==20 and game.census.house==door and game.census.pages==2)
	hit("census")
	await frame("again")
	press(KEY_N)
	assert(game.modal=="")
	game.act("inspect/"+str(site))
	await frame("no-axe")
	hit("workforce")
	await frame("vacant")
	hit("equipment/axe")
	await frame("no-stock")
	assert(game.census.kit=="axe")
	var before: Dictionary=s.duplicate(true)
	hit("orderkit")
	await frame("queued")
	assert(s.tool_orders==["axe"] and not s.equipment.axe)
	hit("orderkit")
	assert(before==s)
	var maker:=preload("../tests/shift.gd").fit(sim,"smith",G.SIDE)
	var bench:Dictionary=s.sites[maker]
	for i in 200:
		if bench.has("making"):break
		sim.advance()
	assert(bench.get("making")=="axe" and not s.equipment.axe)
	await frame("making")
	for i in 1600:
		if s.freight.values().any(func(q):return q.good=="kit/axe" and q.aboard):break
		sim.advance()
	assert(not s.equipment.axe and s.freight.values().any(func(q):return q.good=="kit/axe" and q.aboard))
	await frame("on-road")
	for i in 1200:
		if lodge.has("crew"):break
		sim.advance()
	hit("close")
	var id: int=lodge.crew.front()
	var p: Dictionary=s.people[id]
	await frame("hired")
	assert(p.phase=="fetch" and not p.tool and Residents.unclaimed(s,"axe")==0 and s.equipment.axe==1)
	press(KEY_N)
	press(KEY_TAB)
	await frame("held")
	press(KEY_RIGHT)
	await frame("fair-tools")
	assert(game.census.drawer()==1 and game.census.kit=="billhook")
	hit("kit/ingot")
	await frame("casting")
	assert(game.census.kit=="ingot")
	hit("drawer/0")
	await frame("village-tools")
	assert(game.census.drawer()==0)
	hit("kit/axe")
	await frame("axe")
	hit("close")
	await frame("crew")
	assert(not game.hud.hits.any(func(row):return row[1].begins_with("worker/")))
	var centre:Vector2=game.center
	for phase in ["collect","out","ready","back","idle"]:
		for tick in 450:
			if p.phase==phase: break
			sim.advance()
		assert(p.phase==phase,str(p))
		if phase=="ready": lodge.paused=true
		await frame(phase)
		assert(game.center==centre and game.world.life.subject<0)
		if phase in ["out","ready","back"]:
			assert(p.tool=="axe" and p.trade=="Woodcutter" and s.equipment.axe==0)
	game.act("inspect/"+str(p.home))
	await frame("own-home")
	hit("census/"+str(p.home))
	assert(not p.trade and not p.tool and s.equipment.axe==1)
	await frame("available")
	assert(game.census.house==p.home)
	hit("close")
	lodge.paused=false
	for i in 20:
		sim.advance()
		if lodge.has("crew"): break
	var next:Dictionary=s.people[lodge.crew.front()]
	assert(next.phase=="fetch" and next.path.front()==next.home and next.path.back()==G.HOME)
	game.reset_tools()
	sim.begin(144,"race")
	game.visit()
	game.act("equipment/axe")
	await frame("visiting")
	before=sim.s.duplicate(true)
	game.act("orderkit")
	assert(sim.s==before)
	print("PASS census by household, paging and filters, tool shortage, held and issued axe, actual return and next collection and read-only visit")
	await finish()
