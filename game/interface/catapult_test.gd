extends "occupation_test.gd"

const Siege=preload("../core/catapult.gd")
const Onager=preload("../view/onager.gd")
const Shift=preload("../tests/shift.gd")

func run() -> void:
	start()
	game.set_speed(0)
	for culture in 5:await volley(culture)
	bombardment()
	print("PASS catapults of five peoples: helper, stones, sight, choice of target, turning arm, hits and misses, pause, replay, lost garrisons")
	await finish()

# A staffed catapult near a village, with everything it needs.
func battery(sim,camp:int) -> int:
	var post:=place(sim,camp,"fort",4)
	for i in 420:
		sim.advance()
		if sim.on_watch(post)==4:break
	var spots:Array=sim.territory.keys().filter(func(n):return Siege.distance(n,camp)<=Siege.REACH and sim.can_build(n,"catapult")=="")
	assert(spots,str(sim.s.culture))
	spots.sort_custom(func(a,b):return [Siege.distance(a,camp),a]<[Siege.distance(b,camp),b])
	var cell:int=spots[0]
	assert(sim.build(cell,"catapult")=="")
	sim.s.sites[cell].ready=true
	sim.reindex()
	assert(sim.connected(cell))
	return cell

func volley(culture:int) -> void:
	var sim=game.Sim.new()
	sim.begin(144,"village",culture)
	game.replace_game(sim,Vector2.ZERO,2.6)
	game.set_speed(0)
	var s:Dictionary=sim.s
	var camp:int=s.landmarks.keys()[1]
	var e:Dictionary=s.landmarks[camp]
	var cell:=battery(sim,camp)
	var b:Dictionary=s.sites[cell]
	game.center=March.Lens.pos(cell)-Vector2(0,30)
	# Settlers II: four boards, two stones, a medium plot, a plain helper.
	assert(sim.Book.COST.catapult=={"board":4,"stone":2} and sim.Blueprint.size_of("catapult")==sim.Blueprint.Size.MEDIUM)
	assert(sim.needs(b)=={"stone":Siege.STORE} and not sim.Assignments.ready(b),str([sim.needs(b),sim.status(cell)]))
	Shift.staff(sim,cell)
	var loader:Dictionary=s.people[b.crew.front()]
	assert(loader.role==sim.Trades.LOADER and not loader.tool and loader.phase=="ready",str(loader))
	assert(sim.status(cell)=="Waiting for stones" and not b.has("engine"))
	sim.receive(b,{"stone":3})
	s.sight[camp]=s.tick
	sim.advance()
	assert(b.engine.phase=="wait" and b.engine.left==Siege.RELOAD-1)
	# An enemy out of sight is none: the wait begins again.
	b.engine.left=1
	Siege.work(sim,cell,b)
	assert(b.engine=={"phase":"wait","left":Siege.RELOAD} and b.stock.stone==3 and not s.has("shots"))
	b.engine.left=1
	s.sight[camp]=Siege.Vision.HERE
	assert(Siege.targets(s,cell)==[camp],str([e,Siege.distance(cell,camp)]))
	assert(Disk.new().valid(envelope(s)))
	game.selected=cell
	game.act("inspect/"+str(cell))
	await frame("ready-%d"%culture)
	game.act("close")
	Siege.work(sim,cell,b)
	assert(b.engine.phase=="aim" and b.engine.target==camp and b.stock.stone==2 and b.engine.way==Siege.heading(cell,camp))
	var archive:=envelope(s)
	assert(Disk.new().valid(archive))
	archive.state.sites[cell].engine.way=posmod(b.engine.way+1,6)
	assert(not Disk.new().valid(archive))
	# A pause holds the arm where it is.
	b.paused=true
	var left:int=b.engine.left
	sim.advance()
	assert(b.engine.left==left)
	b.paused=false
	var before:int=e.defence-e.get("damage",0)
	b.engine.left=1
	Siege.work(sim,cell,b)
	assert(b.engine.phase=="back" and b.output==1 and s.shots.size()==1 and e.besieged)
	var shot:Dictionary=s.shots[0]
	var high:=Onager.position(s,shot,.5)
	assert(high.y<Onager.position(s,shot,0.).lerp(Onager.position(s,shot,1.),.5).y-54)
	archive=envelope(s)
	assert(Disk.new().valid(archive))
	archive.state.shots[0].impact=G.HOME
	assert(not Disk.new().valid(archive))
	await frame("thrown-%d"%culture)
	var copy=game.Sim.new()
	copy.restore(bytes_to_var(var_to_bytes(s)))
	for i in Siege.FLIGHT:
		sim.advance()
		copy.advance()
	assert(s==copy.s)
	# A hit costs the village one soldier, never its last.
	var now:int=e.defence-e.get("damage",0)
	assert(now==(maxi(1,before-Siege.SOLDIER) if shot.impact==camp else before))
	for i in Siege.IMPACT:sim.advance()
	assert(not s.has("shots") and Disk.new().valid(envelope(s)))
	for i in 9:Siege.strike(sim,{"enemy":false,"target":camp,"impact":camp})
	assert(e.defence-e.damage==1 and Siege.targets(s,cell).is_empty())

# The guards walk out of the burning house before its site is free.
func lost(s:Dictionary,cell:int) -> bool:
	return not s.sites.has(cell) or s.sites[cell].closing

# A village under fire answers from its own small store of stones.
func bombardment() -> void:
	var sim=game.Sim.new()
	sim.begin(144,"village")
	game.replace_game(sim,Vector2.ZERO,1.)
	game.set_speed(0)
	var s:Dictionary=sim.s
	var camp:int=s.landmarks.keys()[1]
	var e:Dictionary=s.landmarks[camp]
	var cell:=battery(sim,camp)
	var post:int=s.sites.keys().filter(func(n):return s.sites[n].kind=="fort").front()
	# Peaceful until a stone lands.
	Siege.bombard(sim,camp)
	assert(not e.has("battery"))
	e.besieged=true
	Siege.bombard(sim,camp)
	assert(e.battery=={"ready":s.tick+Siege.RELOAD,"stone":ceili(e.defence/2.)} and not s.has("shots"))
	e.battery.ready=s.tick
	Siege.bombard(sim,camp)
	assert(s.shots.size()==1 and s.shots[0].enemy and s.shots[0].target==post and e.battery.stone==ceili(e.defence/2.)-1)
	assert(Disk.new().valid(envelope(s)))
	s.shots.clear()
	s.erase("shots")
	s.command={"strong":3,"attack":5,"inner":0,"middle":0,"border":0}
	for left in [3,2,1]:
		var here:Array=Watch.present(s,post)
		Siege.strike(sim,{"enemy":true,"source":camp,"target":post,"impact":post+1})
		assert(Watch.present(s,post)==here)
		Siege.strike(sim,{"enemy":true,"source":camp,"target":post,"impact":post})
		assert(Watch.present(s,post).size()==left and Disk.new().valid(envelope(s)))
	# With the last guard goes the building, and the land with it.
	var land:int=sim.territory.size()
	Siege.strike(sim,{"enemy":true,"source":camp,"target":post,"impact":post})
	assert(lost(s,post) and s.burns.has(post))
	assert(sim.territory.size()<land)
	assert(lost(s,cell) and Disk.new().valid(envelope(s)))
	assert(Shift.until(sim,func():return not s.sites.has(post) and not s.sites.has(cell),1500))
	assert(Disk.new().valid(envelope(s)))
	# So does a garrison an enemy has taken.
	var again:=place(sim,camp,"fort",1)
	for i in 420:
		sim.advance()
		if sim.on_watch(again)==1:break
	e.attempts=1
	for g in Watch.roster(s,again):Response.retreat(g,sim.route(again,G.HOME))
	sim.reindex()
	assert(Response.capture(sim,again,camp) and s.sites[again].captor==camp)
	Siege.strike(sim,{"enemy":false,"target":again,"impact":again})
	assert(lost(s,again) and s.burns.has(again) and Disk.new().valid(envelope(s)))
