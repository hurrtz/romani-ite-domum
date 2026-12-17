extends "../tests/play_scene.gd"

const Cargo = preload("freight.gd")

func run() -> void:
	start()
	assert(Cargo.LOADS==game.sim.Relay.HANDS.keys())
	for i in Cargo.LOADS.size():
		var good: String = Cargo.LOADS[i]
		var east := i%2==0
		var town = game.sim
		town.begin(144,"shore",i%4)
		for home in town.s.sites.values(): home.paused=true
		var a := G.at(-3,0) if east else G.at(0,-3)
		var b := G.at(-3,1) if east else G.at(-1,-3)
		assert(town.pave(b,G.at(0,1) if east else G.at(-1,0))=="")
		if not east:assert(town.pave(G.at(-1,0),town.front(G.HOME))=="")
		town.put(a,["lodge","saw","quarry","mine","joiner","cooper","glassworks","claypit","sandpit"][i],true)
		town.s.sites[a].paused = true
		town.s.sites[a].stock[good] = 28
		if i%2:
			town.s.sites[G.HOME].stock.harness = 2
		town.reindex()
		var lifted := false
		var walked := false
		var paired := false
		for j in 1600:
			town.advance()
			for p in town.s.carriers:
				if not p.loaded or p.line.size()<3 or town.s.freight[p.job].good!=good:
					continue
				var count: int = town.Relay.hands(town.s,p)
				assert(p.staff.size()==count)
				for id in p.staff: assert(town.s.people[id].phase=="carry")
				var hauling: bool = p.position>.85 and p.position<1.46
				if (walked or not hauling) and (lifted or not p.wait) and not (p.mule and p.extra>=0 and hauling):
					continue
				game.act("person/"+str(p.id))
				if not game.follow:
					game.act("follow")
				game.magnification = 3.2
				game.center = game.world.life.person_pos(p,town,0.0)
				if p.mule:
					assert(count==1)
					if p.extra>=0 and hauling:
						assert(p.get("harness",false)==bool(i%2))
						await frame(good+"-pair")
						paired = true
				else:
					assert(count==(3 if good=="log" else 2))
					if p.wait>0:
						lifted = true
						await frame(good+"-up")
					if hauling:
						walked = true
						await frame(good+"-walk")
						if DisplayServer.get_name()!="headless":
							var life = game.world.life
							assert(life.lifters[p.id].size()==count)
							assert(life.find_person(life.carriers[p.id]-Vector2(0,15))==p.id)
							for foot in life.lifters[p.id]:
								assert(life.find_person(foot-Vector2(0,17))==p.id)
			if paired:
				break
		assert(lifted and walked and paired,good)
		game.reset_tools()
	print("PASS three-person timber, two-person loads, all grips, carrier selection and pack animals")
	await finish()
