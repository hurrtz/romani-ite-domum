extends "../tests/play_scene.gd"

const Duties = preload("duties.gd")
const Roster = preload("crewbook.gd")
const Workers = preload("../view/workers.gd")
const Book = preload("../core/catalog.gd")
var gestures:={}

func measure(text: String) -> void:
	if gestures.has(text):return
	gestures[text]=true
	assert(text and game.hud.length_of(text,15)<=231,text)

func run() -> void:
	start()
	var sim=game.sim
	assert(Duties.SHIFTS.size()==Roster.TRADES.size()+sim.Crew.JOBS.size())
	for kind in Duties.SHIFTS:
		var jobs:Array=Duties.SHIFTS[kind]
		assert(Roster.slots(kind,Workers.SHOP)==jobs.size())
		sim.begin(144,"village",hash(kind)%4)
		var site:=G.at(4,2) if kind in Book.COASTAL else G.at(-2,2)
		sim.put(site,kind,true)
		sim.reindex()
		var b:Dictionary=sim.s.sites[site]
		for i in jobs.size():
			var ratio:=-1.0
			for step in jobs[i]:
				if step is String:measure(step)
				else:
					assert(step>ratio and step>0 and step<1)
					ratio=step
			for frame_id in 161:measure(Duties.busy(kind,i,frame_id/160.0))
			b.paused=true
			assert(Duties.task(sim,site,Workers.SHOP,i,.95)=="Paused")
			b.paused=false
			measure(Duties.task(sim,site,Workers.SHOP,i,.95))
		if kind=="factor":
			assert(sim.commission(site,2,false)=="")
		if kind in sim.Crew.JOBS:
			sim.Crew.begin(sim,site,b)
			assert(Duties.task(sim,site,Workers.SHOP,0,.0)=="Waiting for the crew")
			assert(Duties.task(sim,site,Workers.SHOP,1,.0)=="At the Hall")
			sim.Crew.arrive(sim.s,b)
			assert(Duties.task(sim,site,Workers.SHOP,1,.0)=="Walking to work")
			b.erase("hiring")
		if kind in ["hunter","forester","lodge","store"]:continue
		if not sim.needs(b).is_empty():
			assert(Duties.task(sim,site,Workers.SHOP,0,.0)=="Waiting for supplies",kind)
		b.stock=sim.needs(b).duplicate()
		b.progress=sim.work_seconds(b)*.58
		for i in jobs.size():
			assert(Duties.task(sim,site,Workers.SHOP,i,.0)==Duties.busy(kind,i,.58),kind)
	for kind in ["well","brew","factor","citadel"]:
		sim.begin(144,"shore")
		var cell:=G.at(-2,2)
		assert(sim.build(cell,kind)=="")
		var b:Dictionary=sim.s.sites[cell]
		b.stock=sim.Book.COST[kind].duplicate()
		var count:=Roster.slots(kind,Workers.BUILD)
		for t in 1000:
			var team:=Workers.RETURN if b.ready else Workers.BUILD
			for i in count:
				measure(Duties.task(sim,cell,team,i,.1))
			if b.ready and not sim.s.has("returning"):break
			sim.advance()
	for action in ["Levelling the soil","Raising the frame","Climbing the ladder","Climbing down","Receiving the load","Working the winch","Walking home","Back at the Hall"]:
		assert(gestures.has(action),action)
	print("PASS %d distinct activities across every trade and four sizes of construction crew"%gestures.size())
	await finish()
