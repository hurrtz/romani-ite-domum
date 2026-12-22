extends "occupation_test.gd"

const Siege=preload("../core/catapult.gd")
const Onager=preload("../view/onager.gd")

func run() -> void:
	start()
	game.set_speed(0)
	var sim=game.sim
	sim.begin(144,"village")
	var s:Dictionary=sim.s
	var camp:int=s.landmarks.keys()[1]
	var post:=place(sim,camp,"fort",4)
	var b:Dictionary=s.sites[post]
	var e:Dictionary=s.landmarks[camp]
	for i in 420:sim.advance()
	assert(Siege.construct(sim,G.HOME)!="")
	game.selected=post
	game.act("garrison")
	await frame("fort")
	hit("catapult")
	await frame("assemble")
	hit("engine")
	b.coins=false
	assert(sim.needs(b)==Siege.COST and b.engine.work==0)
	assert(Siege.construct(sim,post)!="")
	sim.receive(b,Siege.COST)
	for i in Siege.BUILD:sim.advance()
	assert(b.engine.work==Siege.BUILD and sim.needs(b)=={"stone":1})
	assert(Siege.fire(sim,post,camp)!="")
	b.stock.stone=2
	assert(Siege.fire(sim,post,G.HOME)!="")
	s.sight[camp]=s.tick
	assert(Siege.fire(sim,post,camp)!="")
	s.sight[camp]=Siege.Vision.HERE
	assert(camp in Siege.targets(s,post))
	game.act("catapult")
	await frame("loaded")
	hit("fire/"+str(camp))
	assert(s.shots.size()==1 and b.stock.stone==1 and Siege.fire(sim,post,camp)!="")
	var shot:Dictionary=s.shots[0]
	var before:=Party.opponent(e,"battle")
	var high:=Onager.position(s,shot,.5)
	assert(high.y<Onager.position(s,shot,0.).lerp(Onager.position(s,shot,1.),.5).y-54)
	var archive:=envelope(s)
	assert(Disk.new().valid(archive))
	archive.state.shots[0].impact=G.HOME
	assert(not Disk.new().valid(archive))
	var copy=game.Sim.new()
	copy.restore(bytes_to_var(var_to_bytes(s)))
	for i in Siege.FLIGHT:
		sim.advance()
		copy.advance()
	assert(s==copy.s and b.engine.ready>s.tick and e.has("battery"))
	assert((Party.opponent(e,"battle")<before)==(shot.impact==camp))
	for i in Siege.IMPACT:sim.advance()
	assert(not s.has("shots") and Disk.new().valid(envelope(s)))
	if shot.impact!=camp:
		Siege.strike(sim,{"enemy":false,"target":camp,"impact":camp})
		assert(Party.opponent(e,"battle")<before)
	# If the countershot finds a defender it forces one retreat.
	e.battery.ready=s.tick
	var magazine:int=e.battery.stone
	Siege.bombard(sim,camp)
	assert(s.shots.size()==1 and s.shots[0].enemy and e.battery.stone==magazine-1)
	var incoming:Dictionary=s.shots[0]
	incoming.impact=post
	for i in Siege.FLIGHT:sim.advance()
	assert(sim.on_watch(post)==3 and not b.has("captor") and Disk.new().valid(envelope(s)))
	assert(s.guards.any(func(g):return g.station==G.HOME and g.path.front()==post))
	# Send the rest home, then compare the same shot with a reinforcement.
	b.beds=0
	for i in Siege.IMPACT:sim.advance()
	s.erase("raid")
	for g in Watch.roster(s,post,true):Response.retreat(g,sim.route(post,G.HOME))
	sim.reindex()
	assert(Watch.present(s,post).is_empty())
	e.battery={"ready":s.tick,"stone":1}
	Siege.bombard(sim,camp)
	assert(s.shots.size()==1 and s.shots.front().target==post)
	s.shots.front().impact=post
	assert(Disk.new().valid(envelope(s)))
	var reinforced=game.Sim.new()
	reinforced.restore(s.duplicate(true))
	var defender:Dictionary=reinforced.s.guards.filter(func(g):return g.station==G.HOME and not g.path).front()
	reinforced.s.sites[post].beds=4
	defender.station=post
	defender.path=reinforced.route(G.HOME,post)
	defender.position=defender.path.size()-1.01
	for i in Siege.FLIGHT:reinforced.advance()
	assert(not reinforced.s.sites[post].has("captor") and defender.station==G.HOME and defender.path)
	assert(Disk.new().valid(envelope(reinforced.s)))
	for i in Siege.FLIGHT:sim.advance()
	assert(b.get("captor")==camp and Disk.new().valid(envelope(s)))
	Siege.strike(sim,{"enemy":false,"target":post,"impact":post+1})
	assert(b.has("captor"))
	Siege.strike(sim,{"enemy":false,"target":post,"impact":post})
	assert(not b.has("captor") and Disk.new().valid(envelope(s)))
	print("PASS catapult UI, materials, sight, magazine, recoil, replay, injury, occupation and liberation")
	await finish()
