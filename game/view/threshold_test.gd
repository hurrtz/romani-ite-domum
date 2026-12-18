extends "../tests/play_scene.gd"

const Life=preload("life.gd")
const Door=Life.Doors
const Haul=Life.Haul
const Citizen=preload("../interface/citizen.gd")

# Inspect a whole working morning, including callers from different
# households, both ends of a heavy load and the driver's return.
func run() -> void:
	start()
	game.sim.begin(144,"village")
	# Equip busy links in both directions. The first mule can remain
	# on a single outward street for the whole morning.
	game.sim.s.sites[G.HOME].stock.mule=5
	game.set_speed(0)
	game.hidden_ui=true
	game.magnification=3.2
	var indoors:={}
	var stepped:={}
	var deliveries:={}
	var thresholds:={}
	var checked:={}
	var visits:=0
	var life=game.world.life
	for t in 1300:
		var town=game.sim
		town.advance()
		var s: Dictionary=town.s
		life.refresh(town,Rect2(-1200,-800,2400,1600),0.)
		life.walkers.clear()
		Life.Errands.collect(life,[])
		var shot:=""
		for p in s.people.values():
			if p.phase=="collect":
				assert(not life.walkers.has(p.id))
				assert(Life.Errands.locate(s,p,0)==G.pos(G.HOME)+Door.entry(s,G.HOME))
				if not indoors.has(p.id):
					if not indoors:
						game.center=G.pos(G.HOME)
						shot="tools"
					indoors[p.id]=s.tick
			elif p.phase=="out" and p.since<=s.tick and indoors.has(p.id):
				assert(s.tick-indoors[p.id]>=Life.Errands.Residents.PICKUP)
				assert(life.walkers.has(p.id) and p.tool and p.trade==p.role)
				indoors.erase(p.id)
				stepped[p.id]=true
				if not checked.has("equipped"):
					shot="equipped"
					game.center=G.pos(G.HOME)
			elif p.phase in ["out","back"] and p.duty=="shop" and p.since<=s.tick and not life.walkers.has(p.id):
				assert(Citizen.point(game,p,0.)==G.pos(p.site)+Door.entry(s,p.site))
				visits+=1
		for p in s.carriers:
			if not p.has("staff"):continue
			var who:=Haul.inside(s,p,0.)
			var types:=str(p.staff.size())+("-pack" if p.mule else "")+("-out" if p.loaded else "-in")
			if who>=0:
				assert(who==(p.staff.size()-1 if p.loaded else 0))
				assert(not Haul.outside(s,p) and not Haul.outside(s,p,true))
				var line:=Haul.track(p)
				var door:=Haul.Relay.FlagStore.target(line,p.forward!=p.loaded)
				assert(s.sites.has(door) and s.sites[door].ready)
				var place: Vector2=Life.stance(p,town,0).feet[who]
				assert(place.distance_to(G.pos(door)+Door.entry(s,door))<18.,str([place,door,p]))
				if types not in deliveries and not shot:
					deliveries[types]=p.staff[who]
					thresholds[types]=G.pos(door)
					game.center=G.pos(door)
					shot=types
					await frame(shot)
					if DisplayServer.get_name()!="headless":
						assert(life.carriers.has(p.id)==(p.staff.size()>1))
						assert(life.mules.has(p.id)==p.mule)
						if p.staff.size()>1:
							var feet:Array=life.lifters[p.id]
							assert(feet[who]==Vector2.INF and feet.count(Vector2.INF)==1)
					break
			elif types in deliveries and p.staff.has(deliveries[types]) and not shot:
				shot=types+"-back"
				deliveries[types]=-1
				game.center=thresholds[types]
				if p.loaded:assert(Haul.outside(s,p)!="")
		if shot and not checked.has(shot):
			checked[shot]=true
			if shot not in deliveries:await frame(shot)
			if shot in ["tools","1-out","3-in","1-pack-in"]:
				await restore_shot(shot,shot+"-again")
		if deliveries.size()==8 and deliveries.values().all(func(id):return id==-1) and visits>=3:break
	assert(stepped and visits>=3 and deliveries.size()==8,str([stepped,visits,deliveries]))
	for key in deliveries:
		assert(checked.has(key+"-back"),key)
	print("PASS %d equipped residents, %d workshop threshold steps, eight arrivals and returns with hands and mules" % [stepped.size(),visits])
	await finish()
