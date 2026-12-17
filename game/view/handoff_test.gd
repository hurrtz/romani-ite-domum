extends "../tests/play_scene.gd"

const Haul = preload("hauling.gd")

func waiting(cell: int) -> int:
	var objects := []
	game.world.life.collect_roadside(objects)
	for obj in objects:
		if obj[3]==cell:
			return obj[4].size()
	return 0

func run() -> void:
	start()
	var town = game.sim
	town.begin(144,"shore")
	var a := G.at(-3,0)
	var flag := G.at(-3,1)
	assert(town.pave(flag,G.at(0,1))=="")
	town.put(a,"lodge",true)
	town.s.sites[a].paused = true
	town.s.sites[a].stock.log = 1
	town.reindex()
	var p: Dictionary = town.s.carriers.filter(func(c):return c.line.back()==a).front()
	p.position = 1.
	town.request(a,G.HOME,"log")
	game.hidden_ui = true
	game.magnification = 3.2
	game.center = G.pos(flag)+Vector2(36,-12)
	var grips := {}
	var stages := {}
	var end_steps := 0
	for tick in 60:
		town.advance()
		var crew := Haul.hands(town.s,p)
		var load := Haul.goods(town.s,p)
		var age: int = town.s.tick-p.receipt.tick if p.runs else -1
		if age<0 and p.loaded:
			assert(crew==3 and load=="log" and Haul.gather(town.s,p,0)==1)
			if p.wait:
				for phase in [0.,.25,.5,.75]:
					grips[Haul.lift(town.s,p,phase,3,0)] = true
		if tick<3 or p.wait or age in [0,1,2,3]:
			await frame("timber%02d"%tick)
		if age>=0:
			stages[age] = true
			assert(crew==(3 if age<3 else 1))
			assert(load==("log" if age==0 else ""))
			assert(town.s.handoffs==1 and town.s.deliveries==0)
			if age<2:
				assert(waiting(flag)==age)
			if DisplayServer.get_name()!="headless":
				assert(game.world.life.lifters.has(p.id)==(age<3))
			if age==3:
				break
		elif p.loaded and not p.wait and p.velocity:
			end_steps += 1
	assert(grips.has_all([8,9,10,11]) and stages.has_all([0,1,2,3]) and end_steps>=3)
	var crossing: Dictionary = town.s.carriers.filter(func(c):return c.line.size()>2).front()
	while crossing.runs==0:
		town.advance()
	game.center = G.pos(crossing.line.back())+Vector2(-24,-15)
	await frame("arrival")
	assert(crossing.wait==Haul.Relay.RELEASE_TICKS and Haul.goods(town.s,crossing)=="log")
	await restore_shot("arrival","arrival_loaded")
	var restored = game.sim
	var worker: Dictionary = restored.s.carriers[crossing.id]
	assert(Haul.goods(restored.s,worker)=="log")
	for i in 35:
		restored.advance()
	assert(restored.s.deliveries==1 and restored.total_stock().log==4)
	print("PASS assembly, grip, last step, single copy at the flag, farewell and exact resumption at a handoff")
	await finish()
