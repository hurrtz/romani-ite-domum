extends "../tests/play_scene.gd"

const Pack = preload("pack.gd")
const Citizen=preload("../interface/citizen.gd")
const Life = preload("life.gd")

func run() -> void:
	start()
	for leading in [false,true]:
		var scale:=Pack.SMALL if leading else Pack.GROWN
		var distance:=3.*scale*Pack.Pen.Frames.SMALL
		var path:=[G.HOME,G.HOME+1,G.HOME+2]
		# The hoof cycle is measured in ground pixels; an edge is G.EDGE long.
		var stride:=distance*sqrt(2.)
		for step in floori(2.*G.EDGE/stride):
			var u:float=step*stride/G.EDGE
			assert(Pack.Haul.Way.beat(path,u,false,Pack.cycle(leading))==step%8)
			assert(Pack.Haul.Way.beat(path,u,true,Pack.cycle(leading))==posmod(-step,8))
	var touched := 0
	var max_gap := 0.0
	for n in 4:
		var sim = game.Sim.new()
		sim.begin(144,"shore",n)
		for b in sim.s.sites.values(): b.paused=true
		var src := G.at(-3,0) if n%2==0 else G.at(0,-3)
		var start := G.at(-3,1) if n%2==0 else G.at(-1,-3)
		# Roads start at a flag, and flags keep a point between them.
		var dest := G.at(0,1) if n%2==0 else G.at(-2,0)
		if n%2:assert(sim.pave(sim.front(G.HOME),dest)=="")
		assert(sim.pave(dest,start)=="")
		sim.put(src,"lodge",true)
		sim.s.sites[src].paused = true
		sim.s.sites[src].stock.log = 20
		if n>=2:
			sim.s.sites[G.HOME].stock.harness = 2
		sim.reindex()
		game.replace_game(sim,G.pos(start),3.2)
		game.set_speed(0)
		var p: Dictionary = sim.s.carriers.filter(func(c):return c.line.has(start) and c.line.has(dest)).front()
		for sample in sim.Relay.Use.WINDOW:sim.Relay.Use.sample(sim,p,true)
		var keeper: int=-1
		var phases := {}
		var angles := {}
		for tick in 2600:
			sim.advance()
			if not p.mule: continue
			if p.has("staff"):
				var stance:=Life.stance(p,sim,0.)
				var direction:=Life.road_direction(p,0.)*(1 if p.velocity>=0 else -1)
				var rig:=Pack.pose(sim,p,direction,stance.centre-stance.animal,0.)
				assert(not p.staff and not stance.feet and stance.centre==stance.animal)
				assert(p.crew and sim.s.people[p.crew[0]].phase!="carry")
				if p.velocity: angles[rig.row]=true
				continue
			var animal: Dictionary=sim.s.mules[p.pack]
			if animal.phase!="ready": continue
			# One of the crew that waits beside the animal looks after it.
			var person:={}
			var care:={}
			for id in p.crew:
				care=Life.Errands.care(sim.s,sim.s.people[id],0.)
				if care:
					person=sim.s.people[id]
					break
			if not care or care.animal.id!=animal.id: continue
			var foot:=Life.Errands.locate(sim.s,person,0.)
			var offset: Vector2=care.offset
			var rig: Dictionary=care.rig
			assert((foot-offset).is_equal_approx(Life.Errands.locate(sim.s,animal,0.)))
			assert(Citizen.task(sim,person)=="Tending the donkey")
			assert(rig.frame>=16 and rig.frame<24)
			for full in [Vector2(28,6),Vector2(28,-6),Vector2(28,8),Vector2(-28,8),Vector2(-28,6),Vector2(-28,-6)]:
				var side: Vector2=full*Pack.Pen.Frames.SMALL
				var place:=Pack.tend(sim.s,person,animal,side,rig.frame-16)
				var hand: Vector2=foot.round()+place.hand*Vector2(place.flip,1)*Pack.Pen.Frames.SMALL
				var nose:=Pack.anchor(foot-side,place,place.nose)
				max_gap=maxf(max_gap,hand.distance_to(nose))
				touched+=1
			if phases.has(rig.frame):
				continue
			keeper=person.id
			game.center = foot-offset*.5+Vector2(0,-17)
			phases[rig.frame] = true
			if rig.frame in [16,18,20,23]:
				await frame("mule%d-%d"%[n,rig.frame])
			if phases.size()==8:
				break
		assert(phases.size()==8 and angles.size()>=2 and keeper>=0,str([n,angles,phases,keeper,p,sim.s.mules]))
		game.hidden_ui = true
		await frame("pet%d"%n)
		await restore_shot("pet%d"%n,"pet%d-loaded"%n)
		var s: Dictionary=game.sim.s
		assert(Life.Errands.care(s,s.people[keeper],0.))
		assert(game.sim.PackTrains.limit(game.sim,game.sim.Posts.of(s,keeper).id,0)=="")
		assert(not Life.Errands.care(s,s.people[keeper],0.))
	assert(touched>=192 and max_gap<3.0)
	print("PASS independent donkey, harness, resting worker, %d touches within %.2f pixels of the moving muzzle, all sides and reload"%[touched,max_gap])
	await finish()
