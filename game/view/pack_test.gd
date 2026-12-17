extends "../tests/play_scene.gd"

const Pack = preload("pack.gd")
const Life = preload("life.gd")

func run() -> void:
	start()
	var touched := 0
	var max_gap := 0.0
	for n in 4:
		var sim = game.Sim.new()
		sim.begin(144,"shore",n)
		var src := G.at(-3,0) if n%2==0 else G.at(0,-3)
		var start := G.at(-3,1) if n%2==0 else G.at(1,-3)
		var dest := G.at(0,1) if n%2==0 else G.at(1,0)
		assert(sim.pave(start,dest)=="")
		sim.put(src,"lodge",true)
		sim.s.sites[src].paused = true
		sim.s.sites[src].stock.log = 20
		if n>=2:
			sim.s.sites[G.HOME].stock.harness = 2
		sim.reindex()
		game.replace_game(sim,G.pos(start),3.2)
		game.set_speed(0)
		var p: Dictionary = sim.s.carriers.filter(func(c):return c.line.size()>2).front()
		var phases := {}
		var angles := {}
		for tick in 1600:
			sim.advance()
			if not p.mule or not Life.has_animal(p,sim):
				continue
			var foot := Life.person_pos(p,sim,0.)
			var offset := Life.team_offset(p,sim)
			var direction := (G.pos(p.line.back())-G.pos(p.line.front())).normalized()
			if p.velocity<0:
				direction = -direction
			var rig := Pack.pose(sim,p,direction,offset,0.)
			var palm: Vector2 = foot.round()+rig.hand*Vector2(rig.flip,1)
			var ring := Pack.anchor(foot-offset,rig,rig.ring)
			assert(ring.distance_to(palm)<48)
			if p.velocity:
				angles[rig.row] = true
			if Pack.stroke(sim.s,p,0.)<0:
				continue
			assert(rig.frame>=16 and rig.frame<24)
			for side in [Vector2(28,6),Vector2(28,-6),Vector2(28,8),Vector2(-28,8),Vector2(-28,6),Vector2(-28,-6)]:
				var place := Pack.pose(sim,p,direction,side,0.)
				var hand: Vector2 = foot.round()+place.hand*Vector2(place.flip,1)
				var nose := Pack.anchor(foot-side,place,place.nose)
				max_gap = maxf(max_gap,hand.distance_to(nose))
				touched += 1
			if phases.has(rig.frame):
				continue
			game.act("person/"+str(p.id))
			game.center = foot-offset*.5+Vector2(0,-17)
			phases[rig.frame] = true
			if rig.frame in [16,18,20,23]:
				await frame("mule%d-%d"%[n,rig.frame])
			if phases.size()==8:
				break
		assert(phases.size()==8 and angles.size()>=2)
		game.hidden_ui = true
		await frame("pet%d"%n)
		await restore_shot("pet%d"%n,"pet%d-loaded"%n)
	assert(touched>=192 and max_gap<3.0)
	print("PASS harness, rein, idle handler, %d touches within %.2f pixels of the moving muzzle, all sides and reload"%[touched,max_gap])
	await finish()
