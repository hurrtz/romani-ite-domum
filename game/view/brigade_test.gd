extends "../tests/play_scene.gd"

const Errands = preload("errands.gd")
const Brigade = preload("brigade.gd")
const Plot = preload("construction.gd")
const Check = preload("../interface/inspection.gd")
const Shift = preload("../tests/shift.gd")
var peak := 0.0
var seams := 0
var levelling := 0

func trace(s: Dictionary, p: Dictionary, previous: Dictionary) -> void:
	var prev: Vector2 = previous.get(p.id,Vector2.INF)
	for f in 7:
		var foot := Errands.locate(s,p,f/6.0)
		if prev.is_finite():
			var step := prev.distance_to(foot)
			if f==0:
				assert(step<.001,str([p,prev,foot]))
				seams+=1
			peak=maxf(peak,step)
		prev=foot
	if p.phase=="idle":
		previous.erase(p.id)
	else:
		previous[p.id]=prev

# The slope at (-2,2) only takes small buildings under Settlers II rules
# and garrisons stand four edges from the Hall: use the nearest legal plot.
func nearest(sim,around:int,kind:String) -> int:
	var best:=-1
	for plot in G.near(around,6.):
		if sim.can_build(plot,kind)!="":continue
		if best<0 or G.distance_squared(plot,around)<G.distance_squared(best,around) or (G.distance_squared(plot,around)==G.distance_squared(best,around) and plot<best):best=plot
	assert(best>=0,kind)
	return best

func run() -> void:
	start()
	for c in 4:
		var sim=game.Sim.new()
		sim.begin(144,"shore",c)
		var kind:String=["well","brew","factor","citadel"][c]
		var site:=nearest(sim,G.at(-2,2),kind)
		assert(sim.build(site,kind)=="")
		var here:Dictionary=sim.s.sites[site]
		# Only house-sized sites on uneven ground send a leveller first.
		var levelled:bool=sim.Blueprint.grading(here)
		if levelled:levelling+=1
		here.stock=sim.Book.COST[kind].duplicate()
		if c%2:
			sim.s.sites[G.HOME].stock.stone=100
			for key in sim.s.links:
				sim.s.paving[key]=true
			sim.paths.clear()
			sim.revision+=1
		game.replace_game(sim,G.pos(site)*.5-Vector2(0,22),2.6)
		game.set_speed(0)
		game.hidden_ui=true
		var seen:={}
		var last:={}
		var assembly:=[]
		var stayed:=false
		var reloaded:=false
		var total:=c+3
		for t in 1400+sim.Blueprint.seconds(kind)*sim.HZ:
			var pending:bool=not here.ready
			var revision:int=sim.revision
			sim.advance()
			if pending and here.ready:assert(sim.revision>revision)
			for p in sim.s.people.values():
				if p.duty=="build" or last.has(p.id):trace(sim.s,p,last)
			if here.ready:
				assert(assembly.size()==total and seen.has(1) and seen.has(total))
				if last.is_empty():break
				if not reloaded and sim.s.people[assembly.back()].position>1.2:
					await frame(kind+"-back")
					await restore_shot(kind+"-back",kind+"-home")
					sim=game.sim
					here=sim.s.sites[site]
					reloaded=true
				continue
			var data:=Plot.plan(sim,site,0.0)
			var n:=0
			for id in here.get("crew",[]):
				var resident:Dictionary=sim.s.people[id]
				if resident.phase=="ready":
					n+=1
					var spot:=Brigade.post(data.row,Brigade.seat(total,resident.seat))
					if resident.seat==0 and data.grading:
						spot=Brigade.Relief.surveyor(Plot.plan(sim,site,1.).time,here.facing).foot
					assert(last[id]==G.pos(site)+spot)
			assert(data.workers==total and data.present==n)
			if not seen.has(n):
				seen[n]=true
				await frame(kind+"-"+str(n))
			if not stayed and n==1 and here.progress>=.5:
				here.paused=true
				last[here.crew.front()]=Errands.locate(sim.s,sim.s.people[here.crew.front()],0.)
				var holding:float=here.progress
				var surveyor:int=here.crew.front()
				await frame(kind+"-stop")
				sim.advance()
				assert(sim.s.people[surveyor].phase=="back" and not here.has("crew"))
				assert(here.progress==holding)
				await frame(kind+"-wait")
				await restore_shot(kind+"-wait",kind+"-again")
				sim=game.sim
				here=sim.s.sites[site]
				last[surveyor]=Errands.locate(sim.s,sim.s.people[surveyor],1.)
				here.paused=false
				stayed=true
			elif data.progress>0 and assembly.is_empty():
				assert(n==total and data.graded==1.0)
				assert(game.hud.length_of(Check.details(sim,site),15)<=326)
				assembly=here.crew.duplicate()
		assert(here.ready and reloaded and stayed==levelled and last.is_empty())
		# Settlers II: a builder keeps his trade and tool after the job.
		for id in assembly:assert(sim.s.people[id].phase=="idle" and sim.s.people[id].tool!="",str(sim.s.people[id]))
		# Cancel during a real walk, before the job has started.
		sim.begin(144,"shore",c)
		assert(sim.build(site,kind)=="")
		if c%2==0:sim.s.sites[G.HOME].stock.clear()
		here=sim.s.sites[site]
		if not levelled:here.stock=sim.Book.COST[kind].duplicate()
		assert(Shift.until(sim,func():return here.has("crew") and sim.s.people[here.crew[0]].position>.38,100))
		var p:Dictionary=sim.s.people[here.crew[0]]
		var foot:=Errands.locate(sim.s,p,0)
		# Settlers II: he set out from the Hall and turns back where he is.
		assert(sim.retire(site)=="")
		assert(p.phase=="back" and Errands.locate(sim.s,p,0).distance_to(foot)<.001)
		if c%2==0:assert(not sim.s.sites.has(site))
		elif sim.s.sites.has(site):assert(sim.s.sites[site].closing)
		game.replace_game(sim,G.pos(site)*.5-Vector2(0,22),2.6)
		game.set_speed(0)
		game.hidden_ui=true
		await frame(kind+"-recall")
	assert(seams>800 and peak<6.5 and levelling>0,str([seams,peak,levelling]))
	print("PASS %d builder steps join at the tick, %.2f px peak at 60 Hz. All trades, roads, recall and restored approaches and returns"%[seams,peak])
	await finish()
