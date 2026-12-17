extends "../tests/play_scene.gd"

const Brigade = preload("brigade.gd")
const Plot = preload("construction.gd")
const Check = preload("../interface/inspection.gd")
var peak := 0.0
var seams := 0

func trace(sim, kind: String, team: Dictionary, back: bool, previous: Dictionary) -> void:
	var all: int = sim.Blueprint.crew(kind)
	for i in team.positions.size():
		var role := Brigade.seat(all,i+int(not back))
		var prev: Vector2 = previous.get(role,Vector2.INF)
		for f in 7:
			var state := Brigade.spot(sim.s,team,kind,i,back,false,f/6.0)
			assert(state.role==role and state.pose>=0)
			assert(floori(float(state.pose)/Brigade.PEOPLE.PER_BANK)==sim.s.culture)
			if prev!=Vector2.INF:
				var step := prev.distance_to(state.pos)
				if f==0:
					assert(step<.001,str([kind,back,i,prev,state]))
					seams+=1
				peak=maxf(peak,step)
			prev=state.pos
		previous[role]=prev

func run() -> void:
	start()
	for c in 4:
		var sim=game.Sim.new()
		sim.begin(144,"shore",c)
		var site:=G.at(-2,2)
		var kind:String=["well","brew","factor","citadel"][c]
		assert(sim.build(site,kind)=="")
		var here:Dictionary=sim.s.sites[site]
		here.stock=sim.Book.COST[kind].duplicate()
		if c%2:
			sim.s.shells=100
			for road in sim.s.roads:
				assert(sim.upgrade_road(road)=="")
		game.replace_game(sim,G.pos(site)*.5-Vector2(0,22),2.6)
		game.set_speed(0)
		game.hidden_ui=true
		var seen:={}
		var last:={}
		var assembly:=false
		var stayed:=false
		var reloaded:=false
		var total:=c+3
		for t in 1000:
			sim.advance()
			if here.ready:
				assert(assembly and seen.size()==total and not here.has("builders"))
				if not sim.s.has("returning"):break
				assert(sim.s.returning.size()==1)
				var team:Dictionary=sim.s.returning.front()
				trace(sim,kind,team,true,last)
				if not reloaded and team.positions.back()<1.4:
					await frame(kind+"-back")
					await restore_shot(kind+"-back",kind+"-home")
					sim=game.sim
					here=sim.s.sites[site]
					reloaded=true
				continue
			var data:=Plot.plan(sim,site,0.0)
			var n:=Brigade.Builders.count(here)
			assert(data.workers==total and data.present==n)
			if not seen.has(n):
				seen[n]=true
				await frame(kind+"-"+str(n))
			if here.has("builders"):
				var crew:Dictionary=here.builders
				trace(sim,kind,crew,false,last)
				assert(game.hud.length_of(Check.details(sim,site),15)<=326)
				if not stayed and t==12:
					here.paused=true
					var state:=Brigade.spot(sim.s,crew,kind,0,false,true,0)
					await frame(kind+"-stop")
					for i in 12:sim.advance()
					assert(Brigade.spot(sim.s,crew,kind,0,false,true,.93)==state)
					await frame(kind+"-wait")
					await restore_shot(kind+"-wait",kind+"-again")
					sim=game.sim
					here=sim.s.sites[site]
					here.paused=false
					stayed=true
			elif data.progress>0:
				if not assembly:
					assembly=true
					assert(n==total and data.graded==1.0)
					for role in last:
						var target:=G.pos(site)+Brigade.post(data.row,role)
						assert(last[role].distance_to(target)<.0001)
					last.clear()
		assert(here.ready and reloaded and stayed and not sim.s.has("returning"))
		for point in last.values():
			assert(point.distance_to(Brigade.Doors.threshold(c,"hall"))<.001)
		# A consignment in flight keeps the site until it is handed back.
		# An empty Hall lets the site vanish right away. Test both.
		sim.begin(144,"shore",c)
		assert(sim.build(site,kind)=="")
		if c%2==0:
			sim.s.sites[G.HOME].stock.clear()
		for i in 14:sim.advance()
		here=sim.s.sites[site]
		var out:={}
		for i in here.builders.positions.size():
			var state:=Brigade.spot(sim.s,here.builders,kind,i,false,false,0)
			if state.u>0:out[state.role]=state.pos
		assert(sim.retire(site)=="")
		assert(not out.is_empty())
		if c%2==0:assert(not sim.s.sites.has(site))
		elif sim.s.sites.has(site):assert(sim.s.sites[site].closing)
		var back:Dictionary=sim.s.returning.front()
		for i in back.positions.size():
			var state:=Brigade.spot(sim.s,back,kind,i,true,false,0)
			if state.role>0 and state.u>0:
				assert(out[state.role]==state.pos)
				out.erase(state.role)
		assert(out.is_empty())
		game.replace_game(sim,G.pos(site)*.5-Vector2(0,22),2.6)
		game.set_speed(0)
		game.hidden_ui=true
		await frame(kind+"-recall")
	assert(seams>800 and peak<6.5,str([seams,peak]))
	print("PASS %d builder steps join at the tick, %.2f px peak at 60 Hz. All trades, roads, recall and restored approaches and returns"%[seams,peak])
	await finish()
