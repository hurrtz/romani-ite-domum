extends "../tests/play_scene.gd"

const Residents=preload("../core/residents.gd")
const Modest = preload("../tests/modest.gd")

func press(key: Key) -> void:
	var event:=InputEventKey.new()
	event.keycode=key
	event.pressed=true
	game._input(event)

func run() -> void:
	start()
	var sim=game.sim
	Modest.shrink(sim)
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
	# Settlers II: everybody lives in the Hall, ten residents a page.
	var everyone:int=s.people.values().filter(func(p):return not p.has("hall_hand")).size()
	assert(game.census.pages==ceili(everyone/10.) and game.census.pages>1 and game.census.page==0)
	press(KEY_RIGHT)
	await frame("second")
	assert(game.census.page==1)
	hit("roll/-1")
	hit("people/1")
	await frame("free")
	var free:int=s.people.values().filter(func(p):return game.census.group(p)==1).size()
	assert(game.census.pages==maxi(1,ceili(free/10.)))
	for tab in [2,3]:
		hit("people/"+str(tab))
		await frame("group-"+game.census.GROUPS[tab])
		assert(game.census.tab==tab and game.census.page==0)
	hit("people/4")
	await frame("guards")
	assert(not game.hud.hits.any(func(row):return row[1].begins_with("resident/")))
	hit("close")
	# A guard lives in the Hall; its panel opens the island census.
	game.act("inspect/"+str(s.people[s.guards.front().resident].home))
	await frame("home")
	assert(game.selected==G.HOME)
	hit("census")
	await frame("family")
	assert(game.census.house<0 and game.census.pages==ceili(everyone/10.))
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
	# The smith draws tools by lot and makes an ordered one first.
	hit("orderkit")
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
	# A Hall helper collects the new axe from the Hall he lives in.
	assert(p.phase=="collect" and not p.tool and Residents.unclaimed(s,"axe")==0 and s.equipment.axe==1)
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
	for phase in ["collect","out","ready"]:
		for tick in 450:
			if p.phase==phase: break
			sim.advance()
		assert(p.phase==phase,str(p))
		await frame(phase)
		assert(game.center==centre and game.world.life.subject<0)
		if phase in ["out","ready"]:
			assert(p.tool=="axe" and p.trade=="Woodcutter" and s.equipment.axe==0)
	# Settlers II: the axe is used up. Stopping the lodge keeps the
	# woodcutter inside with his axe; the Hall's stock stays empty.
	lodge.paused=true
	for i in 40:sim.advance()
	assert(p.phase=="ready" and p.tool=="axe" and lodge.crew==[id] and s.equipment.axe==0)
	game.act("inspect/"+str(p.home))
	await frame("own-home")
	assert(game.selected==G.HOME)
	game.reset_tools()
	sim.begin(144,"race")
	game.visit()
	game.act("equipment/axe")
	await frame("visiting")
	before=sim.s.duplicate(true)
	game.act("orderkit")
	assert(sim.s==before)
	print("PASS Hall census, paging and filters, tool shortage, a new axe collected and kept, read-only visit")
	await finish()
