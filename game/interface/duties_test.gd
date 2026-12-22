extends "../tests/play_scene.gd"

const Shift = preload("../tests/shift.gd")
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
	assert(Duties.SHIFTS.size()==Roster.TRADES.size()+sim.Trades.JOBS.size())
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
			for frame_id in 161:
				measure(Duties.busy(kind,i,frame_id/160.0))
				if kind in ["inn","barracks"]:measure(Duties.busy(kind,i,frame_id/160.0,1))
			b.paused=true
			assert(Duties.task(sim,site,Workers.SHOP,i,.95)=="Paused")
			b.paused=false
			measure(Duties.task(sim,site,Workers.SHOP,i,.95))
		if kind=="factor":
			assert(sim.commission(site,2,false)=="")
		assert(sim.Assignments.offer(sim,sim.Hiring.new(sim.s),site,b))
		for i in b.crew.size():
			assert(Roster.resident(sim.s,site,i,Workers.SHOP)==b.crew[i])
			# A helper first collects a new tool from his Hall's stock.
			var task:String=Duties.task(sim,site,Workers.SHOP,i,.0)
			assert(task=="On the way to work" or task.begins_with("Collecting "),task)
		if kind=="barracks":
			assert(b.crew.size()==1)
			assert(sim.Assignments.offer(sim,sim.Hiring.new(sim.s),site,b))
		for t in 450:
			if sim.Assignments.ready(b): break
			for i in b.crew.size():
				var task:=Duties.task(sim,site,Workers.SHOP,i,.0)
				measure(task)
			Shift.step(sim)
		assert(sim.Assignments.ready(b))
		# Helpers leave the Hall together at one pace, so a crew may arrive
		# at once; "Waiting for the crew" is still required across all trades.
		if kind in ["store","catapult"] or sim.Residents.Field.TASK.has(kind):continue
		if not sim.needs(b).is_empty():
			assert(Duties.task(sim,site,Workers.SHOP,0,.0)=="Waiting for supplies",kind)
		b.stock=sim.needs(b).duplicate()
		b.progress=sim.work_seconds(b)*.58
		for i in jobs.size():
			assert(Duties.task(sim,site,Workers.SHOP,i,.0)==Duties.busy(kind,i,Duties.Workshop.Batches.sheet(kind,.58)),kind)
		if kind=="yard":
			sim.s.ribbon=true
			for stage in [1,2]:
				b.stage=stage
				b.stock=sim.needs(b).duplicate()
				for ratio in [.1,.45,.56,.63,.94]:
					b.progress=sim.work_seconds(b)*ratio
					for i in 3:
						var action:=Duties.task(sim,site,Workers.SHOP,i,.0)
						assert(action==Duties.busy(kind,i,ratio,stage))
						assert(action!=Duties.busy(kind,i,ratio))
						measure(action)
			sim.s.ribbon=false
	for kind in ["well","brew","factor","citadel"]:
		sim.begin(144,"shore")
		# The nearest large plot, on uneven ground five hops from the Hall.
		var cell:=G.at(5,2)
		assert(sim.build(cell,kind)=="")
		var b:Dictionary=sim.s.sites[cell]
		b.stock=sim.Book.COST[kind].duplicate()
		var count:=Roster.slots(kind,Workers.BUILD)
		var back:=false
		for t in 1600:
			var team:=Workers.RETURN if b.ready else Workers.BUILD
			for i in count:
				measure(Duties.task(sim,cell,team,i,.1))
			if b.ready:
				if Roster.resident(sim.s,cell,0,Workers.RETURN)<0: break
				back=true
			sim.advance()
		assert(b.ready and back)
	for action in ["Levelling the soil","Raising the frame","Climbing the ladder","Climbing down","Receiving the load","Working the winch","Walking home","On the way to work","Waiting for the crew"]:
		assert(gestures.has(action),action)
	print("PASS %d distinct activities across every trade and four sizes of construction crew"%gestures.size())
	await finish()
