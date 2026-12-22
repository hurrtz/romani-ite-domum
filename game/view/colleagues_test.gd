extends "../tests/play_scene.gd"

const Shift = preload("../tests/shift.gd")
const Errands = preload("errands.gd")
const Painter = preload("colleagues.gd")
const Inspection = preload("../interface/inspection.gd")
const Modest = preload("../tests/modest.gd")

func run() -> void:
	start()
	var sim=game.sim
	var workers:=0
	for kind in sim.Trades.JOBS:
		sim.begin(144,"village",hash(kind)%4)
		Modest.shrink(sim)
		var site:=G.at(4,2) if kind in sim.Book.COASTAL else G.at(-2,2)
		for other in sim.s.sites.values():other.paused=true
		sim.put(site,kind,true)
		sim.reindex()
		var b: Dictionary=sim.s.sites[site]
		var jobs:Array=sim.Assignments.jobs(b)
		assert(jobs.size()==Painter.ROLES[kind].size()+1)
		assert(sim.Assignments.offer(sim,sim.Hiring.new(sim.s),site,b))
		var team:Array=b.crew.duplicate()
		for i in team.size():
			var p:Dictionary=sim.s.people[team[i]]
			# Settlers II: a helper takes a new tool from the Hall's stock.
			assert(p.role==jobs[i] and p.phase=="collect")
			assert(Errands.locate(sim.s,p,0)==G.pos(p.home)+Errands.stop(sim.s,p,p.home))
			workers+=1
		for i in 200:
			Shift.step(sim)
			if team.all(func(id):return sim.s.people[id].phase=="out"):break
		for id in team:
			var p:Dictionary=sim.s.people[id]
			assert(p.phase=="out" and p.tool==sim.Trades.KIT[p.role])
			assert(p.path==sim.route(G.HOME,site))
		game.act("inspect/"+str(site))
		game.center=G.pos(site).lerp(G.pos(G.HOME),.48)
		game.magnification=1.8
		await frame(kind+"-walk")
		assert(Inspection.status(sim,site)=="Crew arriving  ·  0 / %d here"%team.size())
		var text:=Inspection.details(sim,site)
		assert(game.hud.length_of(text,15)<=326,text)
		# Settlers II: stopping production keeps the crew; they walk in
		# and stay inside, and no tool goes back to the Hall.
		if kind=="pavilion":
			# Fair hosts come only for a fair: an idle pavilion sends them back.
			sim.Assignments.hire(sim,sim.Hiring.new(sim.s))
			assert(b.get("crew",[]).is_empty())
			game.reset_tools()
			continue
		b.paused=true
		var stock:Dictionary=sim.s.equipment.duplicate()
		sim.Assignments.hire(sim,sim.Hiring.new(sim.s))
		assert(b.crew==team)
		if kind=="barracks":
			assert(team.size()==1 and jobs[0]=="Instructor")
			assert(Shift.until(sim,func():return b.get("present",0)==1,400))
			assert(sim.s.people[team[0]].phase=="ready" and b.crew==team)
			assert(sim.Assignments.count(b)==1 and not sim.Assignments.ready(b))
			assert(stock==sim.s.equipment)
			await frame(kind+"-permanent")
			game.reset_tools()
			continue
		assert(Shift.until(sim,func():return team.all(func(id):return sim.s.people[id].phase=="ready"),400))
		b.paused=false
		Shift.staff(sim,site)
		assert(team==b.crew and stock==sim.s.equipment,str([kind,team,b.crew]))
		for i in team.size():
			var p:Dictionary=sim.s.people[team[i]]
			var role:=Errands.role(kind,i,Errands.Workers.SHOP)
			var spot:=Painter.Craft.waiting(kind,role,i,sim.s,site)
			assert(Errands.locate(sim.s,p,0)==G.pos(site)+spot)
		assert(sim.Assignments.count(b)==team.size())
		await frame(kind+"-here")
		# Fund just the illustrated batch after the same workers return.
		if kind=="factor":assert(sim.commission(site,2,false)=="")
		if kind=="stall":
			assert(sim.Surplus.list_goods(sim,site,"hide",16)=="")
			b.sale.pair=true
		b.stock=sim.needs(b).duplicate()
		b.progress=sim.work_seconds(b)*.6
		game.act("watch")
		await frame(kind+"-work")
		game.reset_tools()
	print("PASS %d specialists collected new tools, workshop teams stayed through a pause and the instructor stayed"%workers)
	await finish()
