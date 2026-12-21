extends "../tests/play_scene.gd"

const Shift=preload("../tests/shift.gd")
const Craft=preload("craft.gd")
const Sounds=preload("../audio/work.gd")
const Duties=preload("../interface/duties.gd")
const Workers=preload("workers.gd")

func table(n:int,side:int,luxury:bool) -> void:
	var sim=game.Sim.new()
	sim.begin(144,"village",n)
	var cell:=Shift.fit(sim,"inn",G.STEPS[side])
	var b:Dictionary=sim.s.sites[cell]
	assert(sim.order_menu(cell,luxury)=="")
	var meal:Dictionary=sim.menu(b)
	b.stock=meal.cargo.duplicate()
	var normal:float=sim.rate("oven")
	var label:="%s-%d-%d"%[meal.name,n,side]
	var crew:Array=b.crew.duplicate()
	assert(crew.size()==2 and not Craft.dining(sim.s,b))
	game.replace_game(sim,G.pos(cell)+Vector2(0,-12),3.2)
	game.set_speed(0)
	game.hidden_ui=true
	var cues:=[]
	var pin:Dictionary=Craft.Pen.Measurements.BENCHES.inn
	for i in 60:
		var old:float=b.progress
		sim.work(cell)
		var clip:=Sounds.work(sim,cell,old)
		if clip:
			cues.append(clip)
			var pos:=Sounds.source_point(sim,cell,clip)
			assert(pos==G.pos(cell)+(pin.at+pin[clip])*Craft.axis("inn",n,G.side(b.facing,0)))
		if i<59:
			assert(Craft.banquet(sim.s,b)==luxury)
			assert(b.stock==meal.cargo and not b.output and sim.rate("oven")==normal)
		if i==28:
			assert(Duties.task(sim,cell,Workers.SHOP,0,0.)==("Drawing cider" if luxury else "Drawing ale"))
			assert(Duties.task(sim,cell,Workers.SHOP,1,0.)==("Stirring the meals" if luxury else "Drizzling honey"))
			game.selected=cell
			game.close_up=true
			await frame(label)
			game.reset_tools()
			if side==n:
				await frame(label+"-pause")
				await restore_shot(label+"-pause",label+"-reopen")
				sim=game.sim
				b=sim.s.sites[cell]
	assert(cues==["brew","ceramic","whisk" if luxury else "honey","toast"])
	assert(b.progress==0. and b.output==1 and sim.s.feast_until-sim.s.tick==meal.seconds*sim.HZ)
	for good in meal.cargo:assert(sim.amount(cell,good)==0)
	sim.Assignments.release(sim,b,true)
	for k in 300:
		if crew.all(func(id):return sim.s.people[id].phase=="idle"):break
		Shift.step(sim)
	assert(crew.all(func(id):return sim.s.people[id].phase=="idle"))
	assert(sim.order_menu(cell,not luxury)=="")
	assert(sim.menu(b)!=meal and sim.served()==meal)
	assert(Craft.dining(sim.s,b) and Craft.banquet(sim.s,b)==luxury)
	assert(is_equal_approx(sim.rate("oven"),normal*(1.+meal.boost*.01)))
	if side==n:
		await frame(label+"-served")
		if DisplayServer.get_name()!="headless":
			for id in crew:assert(not game.world.life.walkers.has(id))
			for role in Craft.YARDS.inn.CAST:
				assert(not game.world.life.staff.feet.has(Vector3i(cell,role,Workers.SHOP)))
		await restore_shot(label+"-served",label+"-waiting")
		sim=game.sim
		b=sim.s.sites[cell]
	sim.s.tick=sim.s.feast_until-1
	assert(Craft.dining(sim.s,b) and Craft.banquet(sim.s,b)==luxury)
	Shift.step(sim)
	assert(not Craft.dining(sim.s,b) and Craft.banquet(sim.s,b)!=luxury)
	assert(sim.rate("oven")==normal and sim.needs(b)==sim.menu(b).cargo)

func run() -> void:
	start()
	for n in 4:
		for side in 4:
			for luxury in [false,true]:await table(n,side,luxury)
	print("PASS 32 inn services, actual menu and two workers, late menu change, food, sound, effect and saves")
	await finish()
