extends "../tests/play_scene.gd"

const Workforce = preload("../interface/workforce.gd")
const Roster = preload("../interface/crewbook.gd")
const Workers = preload("../view/workers.gd")
const Voice = preload("narrator.gd")
const Book = preload("../core/catalog.gd")

var narrate:=Voice.new()
var greetings:=0

func check(sim, site: int, team: int, i: int, moment: String) -> void:
	narrate.clear()
	var kind: String=sim.s.sites[site].kind
	var base:=kind+(str(i) if i else "") if team==Workers.SHOP else "frame%d"%Roster.seat(kind,i)
	assert(Workforce.greet(sim,site,team,i,narrate),str([kind,i,team,moment]))
	assert(narrate.speaker==Roster.name_for(sim.s,site,i,team))
	assert(narrate.subtitle and not narrate.playing)
	var actor: String=Voice.Library.LINES[base][0][3]
	assert(Voice.Library.LINES[narrate.event][0][3]==actor)
	if moment:
		assert(narrate.event.begins_with(moment),narrate.event)
	else:
		assert(narrate.event==base)
	assert(not Workforce.greet(sim,site,team,i,narrate))
	assert(not narrate.pending)
	greetings+=1

func run() -> void:
	start()
	root.add_child(narrate)
	narrate.configure(false,true,0.0)
	var sim=game.sim
	for kind in Workforce.Duties.SHIFTS:
		sim.begin(144,"village",hash(kind)%4)
		var site:=G.at(4,2) if kind in Book.COASTAL else G.at(-2,2)
		sim.put(site,kind,true)
		sim.reindex()
		var b:Dictionary=sim.s.sites[site]
		if kind=="stall":
			assert(sim.Surplus.list_goods(sim,site,"hide",16)=="")
			b.sale.pair=true
		if kind=="factor":
			assert(sim.commission(site,2,false)=="")
		if kind in sim.Crew.JOBS:
			sim.Crew.begin(sim,site,b)
			narrate.clear()
			assert(not Workforce.greet(sim,site,Workers.SHOP,1,narrate))
			for j in 10:sim.Crew.arrive(sim.s,b)
			for i in range(1,sim.Crew.size_of(kind)):
				check(sim,site,Workers.SHOP,i,"onfoot")
			b.erase("hiring")
		if sim.missing(site):
			for i in sim.Crew.size_of(kind):
				check(sim,site,Workers.SHOP,i,"supply")
		b.stock=sim.needs(b).duplicate()
		b.progress=0.0 if kind=="store" else 1.0
		for i in sim.Crew.size_of(kind):
			check(sim,site,Workers.SHOP,i,"")
		narrate.clear()
		b.paused=true
		assert(not Workforce.greet(sim,site,Workers.SHOP,0,narrate))
	sim.begin(144,"shore",2)
	var plot:=G.at(-2,2)
	assert(sim.build(plot,"citadel")=="")
	var b:Dictionary=sim.s.sites[plot]
	for i in 20:sim.advance()
	check(sim,plot,Workers.BUILD,0,"level")
	for i in range(1,6):check(sim,plot,Workers.BUILD,i,"onfoot")
	while sim.Blueprint.grading(b):sim.advance()
	for i in 6:check(sim,plot,Workers.BUILD,i,"supply")
	b.stock=Book.COST.citadel.duplicate()
	for i in 20:sim.advance()
	for i in 6:check(sim,plot,Workers.BUILD,i,"")
	while not b.ready:sim.advance()
	for i in 6:check(sim,plot,Workers.RETURN,i,"homeward")
	narrate.clear()
	assert(narrate.speak("discovery"))
	assert(not Workforce.greet(sim,plot,Workers.RETURN,1,narrate))
	assert(narrate.event=="discovery" and not narrate.pending)
	narrate.clear()
	narrate.queue_free()
	print("PASS %d personal greetings, stable cast, worker credit and no stale greetings behind reports"%greetings)
	await finish()
