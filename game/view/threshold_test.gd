extends "../tests/play_scene.gd"

const Life=preload("life.gd")
const Door=Life.Doors
const Haul=Life.Haul

# Inspect a whole working morning: helpers collecting tools, carriers
# delivering through a doorway and a donkey's delivery. Settlers II:
# workers set their goods down at the flag, so no carrier fetches them.
func run() -> void:
	start()
	game.sim.begin(144,"village")
	# Equip busy links in both directions. The first mule can remain
	# on a single outward street for the whole morning.
	game.sim.s.sites[G.HOME].stock.mule=20
	game.set_speed(0)
	game.hidden_ui=true
	game.magnification=3.2
	var indoors:={}
	var stepped:={}
	var deliveries:={}
	var thresholds:={}
	var checked:={}
	var pack:=false
	var visits:=0
	var life=game.world.life
	for t in 1300:
		var town=game.sim
		# Visit both thresholds on foot, then put the same streets through
		# the actual traffic threshold in time for a second shift.
		if t==245:
			for lane in town.s.carriers:
				if not town.Posts.road(town.s,lane):continue
				for sample in town.Relay.Use.WINDOW:town.Relay.Use.sample(town,lane,true)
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
				assert(Life.Errands.locate(s,p,0.)==G.pos(p.site)+Door.entry(s,p.site))
				visits+=1
		for p in s.carriers:
			if not p.has("staff"):continue
			if p.mule:
				var stance:=Life.stance(p,town,0.)
				assert(not p.staff and stance.feet.is_empty() and Haul.inside(s,p,0.)<0)
				if p.has("trip") and p.job<0 and not pack:
					assert(stance.animal.is_finite())
					pack=true
					game.center=stance.animal
					await frame("mule-sill")
				continue
			assert(p.staff.size()==1)
			var who:=Haul.inside(s,p,0.)
			var leaving:bool=p.loaded and Haul.at_pickup(p)
			var types:="1-out" if leaving else "1-in"
			if who>=0:
				assert(who==0 and not (leaving and (Haul.outside(s,p) or Haul.outside(s,p,true))))
				var line:=Haul.track(p)
				var door:=Haul.Relay.FlagStore.target(line,p.forward!=leaving)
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
						assert(not life.carriers.has(p.id))
						assert(life.mules.has(p.id)==p.mule)
					break
			elif p.loaded and not leaving and p.staff[0]==deliveries.get("1-out",-1) and not shot:
				shot="1-out-back"
				deliveries["1-out"]=-1
				game.center=thresholds["1-out"]
				assert(Haul.outside(s,p)!="")
		# Whoever delivered comes back out for the walk to the middle.
		var visitor:int=deliveries.get("1-in",-1)
		if visitor>=0 and s.people[visitor].phase=="post" and life.walkers.has(visitor) and not shot:
			shot="1-in-back"
			deliveries["1-in"]=-1
			game.center=thresholds["1-in"]
		if shot and not checked.has(shot):
			checked[shot]=true
			if shot not in deliveries:await frame(shot)
			if shot in ["tools","1-out","1-in"]:
				await restore_shot(shot,shot+"-again")
		if pack and deliveries.has("1-in") and deliveries.values().all(func(id):return id==-1) and visits>=3:break
	# Mules serve flag-to-flag roads and cross a doorway on the final
	# delivery step only. A carrier fetches goods from inside only while
	# nobody works there yet: the village opens with a few in store.
	assert(stepped and visits>=3 and pack and deliveries.has("1-in"),str([stepped,visits,deliveries]))
	for key in deliveries:assert(key in ["1-in","1-out"],key)
	for key in deliveries:
		assert(checked.has(key+"-back"),key)
	print("PASS %d equipped residents, %d workshop threshold steps, delivery on foot and with a donkey" % [stepped.size(),visits])
	await finish()
