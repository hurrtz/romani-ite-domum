extends "../tests/play_scene.gd"

const Watch = preload("watch.gd")
const Doors = Watch.Doors
const Guard = Watch.Guard
const Party = preload("../core/expedition.gd")
const Atlas = preload("../core/landmarks.gd")

func run() -> void:
	start()
	var visits:=0
	var peak:=0.0
	for kind in ["fort","citadel"]:
		for culture in 4:
			var town=game.Sim.new()
			town.begin(144,"village",culture)
			var target: int=town.s.landmarks.keys()[1]
			var cell:int=Atlas.suggest(town,target).cell
			assert(town.build(cell,kind)=="")
			var b:Dictionary=town.s.sites[cell]
			b.ready=true
			var gate:=Doors.place(culture,kind)
			assert(Vector2(gate.x,gate.y).distance_to(Vector2(24,12))<2.)
			game.replace_game(town,G.pos(cell)-Vector2(0,38),3.2)
			game.set_speed(0)
			game.hidden_ui=true
			var name: String=kind+str(culture)
			game.selected=cell
			game.close_up=true
			await frame(name+"-empty")
			var poses:={}
			var open:=false
			for i in 250:
				town.advance()
				for g in town.s.guards:
					if g.path.is_empty():
						continue
					for j in 6:
						var p:=Watch.road(town.s,g,float(j)/6.0)
						if poses.has(g.id):
							var a:Vector2=poses[g.id]
							peak=maxf(peak,p.distance_to(a))
							assert(peak<6.0,str([peak,p,a,g]))
						poses[g.id]=p
				var amount:=Doors.visit(town,cell,0,gate)
				if amount>=1.0 and not open:
					open=true
					await frame(name+"-first")
					game.reset_tools()
					await frame(name+"-open")
					await restore_shot(name+"-open",name+"-resume")
					town=game.sim
					game.selected=cell
					game.close_up=true
				if Guard.roster(town.s,cell).size()==4:
					break
			assert(poses.size()==4 and open and Doors.visit(town,cell,0,gate)==0.0)
			for p in poses.values():
				assert(p.distance_to(G.pos(cell)+Doors.entry(town.s,cell))<4)
			visits+=4
			await frame(name+"-stood")
			if kind=="fort":
				assert(Guard.set_staff(town,cell,2)=="")
				for i in 4:town.advance()
				assert(Doors.visit(town,cell,0,gate)==1.0)
				await frame(name+"-relief")
			else:
				town.s.sites[cell].stock.ration=3
				assert(Party.begin(town,target,cell,"battle",3)=="")
				var seen:={}
				for i in 1000:
					town.advance()
					var mission:Dictionary=town.s.mission
					if mission.is_empty():
						break
					if Doors.visit(town,cell,0,gate)==1.0 and not seen.has(mission.stage):
						seen[mission.stage]=true
						await frame(name+"-"+mission.stage)
				assert(seen=={"out":true,"back":true} and Doors.visit(town,cell,0,gate)==0)
				var inside:=0
				for g in Guard.roster(town.s,cell):
					if g.get("arrived")==town.s.tick:inside+=1
				assert(inside==3)
			game.reset_tools()
	print("PASS %d guards at the sill, %.2f px peak at 60 Hz, changes of watch, outbound and returning parties"%[visits,peak])
	await finish()
