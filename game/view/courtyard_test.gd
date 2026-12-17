extends "../tests/play_scene.gd"

const Doors=preload("doors.gd")
const Hearth=preload("hearth.gd")

func run() -> void:
	start()
	for c in 4:
		var sim=game.Sim.new()
		sim.begin(144,"village",c)
		var home:=G.at(2,2)
		sim.put(home,"court",true)
		sim.reindex()
		game.replace_game(sim,G.pos(home)-Vector2(0,23),3.2)
		game.set_speed(0)
		game.hidden_ui=true
		var b: Dictionary=sim.s.sites[home]
		assert(b.meals==[0,0] and sim.Blueprint.crew("court")==4)
		var prefix:="court%d"%c
		var gate:=Doors.place(c,b.kind)
		assert(gate.x>0)
		for moment in [183,1085,9467]:
			sim.s.tick=moment
			assert(Hearth.heat(sim,home)==0)
			b.stock.fish=1
			sim.work(home)
			assert(sim.servings(b,sim.s.tick)==1 and Hearth.heat(sim,home)==.5)
			sim.s.tick+=4
			assert(Doors.visit(sim,home,0,gate)==1)
			await frame(prefix+"-open"+str(moment))
			b.stock.meat=1
			sim.work(home)
			assert(b.dishes==["fish","meat"] and Hearth.heat(sim,home)==1.0)
			sim.s.tick+=28
			await frame(prefix+"-meals"+str(moment))
		await restore_shot(prefix+"-meals9467",prefix+"-again")
	print("PASS four middle homes with gates, two distinct meals, heat and identical winter restore")
	await finish()
