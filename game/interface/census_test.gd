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
	s.shells=12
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
	hit("people/4")
	await frame("guards")
	hit("resident/"+str(s.guards.front().resident))
	await frame("guard")
	assert(game.follow and game.citizen==s.guards.front().resident)
	hit("inspect/"+str(s.people[game.citizen].home))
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
	hit("fit")
	assert(before==s)
	hit("crate")
	await frame("new-crate")
	assert(s.shells==3 and sim.available(G.HOME,"tools")==1)
	hit("fit")
	await frame("fitted")
	assert(sim.available(G.HOME,"tools")==0 and Residents.unclaimed(s,"axe")==1)
	hit("close")
	for i in 5: sim.advance()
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
	hit("worker/0")
	await frame("walk")
	assert(game.workforce.identity==id)
	for phase in ["collect","out","ready","back","idle"]:
		for tick in 450:
			if p.phase==phase: break
			sim.advance()
		assert(p.phase==phase,str(p))
		if phase=="back": lodge.paused=true
		await frame(phase)
		if phase in ["back","idle"]:
			assert(game.citizen==id and game.follow)
		else:
			assert(game.workforce.identity==id)
		if phase!="collect":
			assert(p.tool=="axe" and p.trade=="Woodcutter" and s.equipment.axe==0)
	hit("inspect/"+str(p.home))
	await frame("own-home")
	hit("census/"+str(p.home))
	await frame("still-skilled")
	assert(game.census.house==p.home)
	hit("close")
	lodge.paused=false
	for i in 20:
		sim.advance()
		if lodge.has("crew"): break
	assert(lodge.crew.front()==id and p.phase=="out" and p.path.front()==p.home)
	game.reset_tools()
	sim.begin(144,"race")
	game.visit()
	game.act("equipment/axe")
	await frame("visiting")
	before=sim.s.duplicate(true)
	game.act("fit")
	game.act("crate")
	assert(sim.s==before)
	print("PASS census by household, paging and filters, tool shortage, held and issued axe, same resident through work and home, reuse and read-only visit")
	await finish()
