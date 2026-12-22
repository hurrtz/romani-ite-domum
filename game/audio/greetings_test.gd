extends "../tests/play_scene.gd"

const Shift = preload("../tests/shift.gd")
const Workforce = preload("../interface/workforce.gd")
const Roster = preload("../interface/crewbook.gd")
const Workers = preload("../view/workers.gd")
const Voice = preload("narrator.gd")
const Book = preload("../core/catalog.gd")
const Modest = preload("../tests/modest.gd")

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
		Modest.shrink(sim)
		var site:=G.at(4,2) if kind in Book.COASTAL else G.at(-2,2)
		sim.put(site,kind,true)
		sim.reindex()
		var b:Dictionary=sim.s.sites[site]
		if kind=="stall":
			assert(sim.Surplus.list_goods(sim,site,"hide",16)=="")
			b.sale.pair=true
		if kind=="factor":
			assert(sim.commission(site,2,false)=="")
		narrate.clear()
		assert(not Workforce.welcome(sim,site,narrate))
		assert(not Workforce.greet(sim,site,Workers.SHOP,0,narrate))
		assert(sim.Assignments.offer(sim,sim.Hiring.new(sim.s),site,b))
		assert(not Workforce.welcome(sim,site,narrate))
		var seen:={}
		for i in b.crew.size():
			var p: Dictionary=sim.s.people[b.crew[i]]
			if p.phase=="collect": check(sim,site,Workers.SHOP,i,"outfit")
		for t in 250:
			for i in b.crew.size():
				if not seen.has(i) and sim.s.people[b.crew[i]].phase=="out":
					check(sim,site,Workers.SHOP,i,"onfoot")
					seen[i]=true
			if seen.size()==b.crew.size(): break
			Shift.step(sim)
		assert(seen.size()==b.crew.size(),kind)
		Shift.staff(sim,site)
		if sim.missing(site):
			for i in b.crew.size():
				check(sim,site,Workers.SHOP,i,"supply")
		b.stock=sim.needs(b).duplicate()
		b.progress=0.0 if kind=="store" else 1.0
		for i in b.crew.size():
			check(sim,site,Workers.SHOP,i,"")
		narrate.clear()
		assert(Workforce.welcome(sim,site,narrate),kind)
		assert(narrate.speaker==sim.Residents.name_of(sim.s,b.crew[0]))
		narrate.clear()
		b.paused=true
		assert(not Workforce.greet(sim,site,Workers.SHOP,0,narrate))
		var crew: Array=b.crew
		sim.Assignments.release(sim,b)
		for id in crew:
			narrate.clear()
			var person: Dictionary=sim.s.people[id]
			assert(Workforce.greet_person(sim,person,narrate))
			assert(narrate.event.begins_with("homeward") and narrate.speaker==sim.Residents.name_of(sim.s,id))
			greetings+=1
	sim.begin(144,"shore",2)
	Modest.shrink(sim,true)
	# A citadel stands five hops from the Hall on uneven ground.
	var plot:=G.at(-5,-4)
	assert(sim.build(plot,"citadel")=="")
	var b:Dictionary=sim.s.sites[plot]
	assert(Shift.until(sim,func():return b.progress>0,300))
	check(sim,plot,Workers.BUILD,0,"level")
	for i in range(1,6):assert(not Workforce.greet(sim,plot,Workers.BUILD,i,narrate))
	assert(Shift.until(sim,func():return not sim.Blueprint.grading(b),250))
	check(sim,plot,Workers.BUILD,0,"supply")
	b.stock=Book.COST.citadel.duplicate()
	assert(Shift.until(sim,func():return b.get("crew",[]).size()==6,120))
	for i in range(1,6):check(sim,plot,Workers.BUILD,i,"outfit")
	assert(Shift.until(sim,func():return sim.Assignments.ready(b),300))
	for i in 6:check(sim,plot,Workers.BUILD,i,"")
	assert(Shift.until(sim,func():return b.ready,1000))
	for i in 6:check(sim,plot,Workers.RETURN,i,"homeward")
	narrate.clear()
	assert(narrate.speak("discovery"))
	assert(not Workforce.greet(sim,plot,Workers.RETURN,1,narrate))
	assert(narrate.event=="discovery" and not narrate.pending)
	narrate.clear()
	narrate.queue_free()
	print("PASS %d personal greetings, stable cast, worker credit and no stale greetings behind reports"%greetings)
	await finish()
