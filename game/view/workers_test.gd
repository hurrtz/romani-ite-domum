extends "../tests/play_scene.gd"

const Errands = preload("errands.gd")
const Workers = preload("workers.gd")
const Brigade = preload("brigade.gd")
const Plot = preload("construction.gd")

func run() -> void:
	var index:=Workers.new()
	assert(index.find(Vector2.ZERO)==Workers.NONE)
	index.place(4,Vector2.ZERO)
	assert(index.feet.is_empty())
	# The nearest shore plot that takes the well, brewery, factor and
	# citadel alike under the Settlers II sizes.
	var cell:=G.at(5,2)
	index.cell=cell
	index.place(4,Vector2(12,40))
	index.mark(cell,4,Vector2(16,40),Workers.RETURN)
	assert(index.feet.size()==2)
	assert(index.find(Vector2(15,27))==Vector3i(cell,4,Workers.RETURN))
	assert(index.find(Vector2(11,26))==Vector3i(cell,4,Workers.SHOP))
	assert(index.find(Vector2(7,-3))==Workers.NONE)
	index.clear()
	assert(index.cell==-1 and index.feet.is_empty())
	start()
	for c in 4:
		var sim=game.Sim.new()
		sim.begin(144,"shore",c)
		var kind:String=["well","brew","factor","citadel"][c]
		assert(sim.build(cell,kind)=="")
		var here:Dictionary=sim.s.sites[cell]
		here.stock=sim.Book.COST[kind].duplicate()
		game.replace_game(sim,G.pos(cell)*.56+Vector2(0,-29),2.62)
		game.set_speed(0)
		game.selected=cell
		game.close_up=true
		var hands=game.world.life.staff
		var done:={}
		for t in 1100+sim.Blueprint.seconds(kind)*sim.HZ:
			sim.advance()
			var check:={}
			if here.ready:
				var team:Array=sim.s.people.values().filter(func(p):return p.phase=="back" and p.duty=="build" and p.site==cell)
				if team.is_empty():break
				if team.front().position<=1.2 or done.has("back"):continue
				assert(team.size()==sim.Blueprint.crew(kind))
				for member in team:
					var role:=Errands.role(kind,member.seat,Workers.RETURN)
					check[Vector3i(cell,role,Workers.RETURN)]=Errands.locate(sim.s,member,0)
				done.back=true
			else:
				var work:=Plot.plan(sim,cell,.0)
				var state:="start" if work.grading else ("end" if work.progress>.85 else ("rise" if work.progress>.27 else ""))
				if not state or done.has(state) or not work.full:continue
				for i in work.present:
					var artist:int=Brigade.CAST[Brigade.seat(work.workers,i)]
					check[Vector3i(cell,artist,Workers.BUILD)]=Vector2.INF
				done[state]=true
			hands.selected=check.keys()[0]
			await frame(kind+"-"+done.keys().back())
			if DisplayServer.get_name()!="headless":
				for person in check:
					assert(hands.feet.has(person),str([person,hands.feet]))
					if check[person]!=Vector2.INF:
						assert(hands.feet[person].distance_to(check[person])<.01)
		# Settlers II levels only medium and large sites on uneven ground,
		# so a small well has no surveyor.
		assert(done.has_all(["rise","end","back"]) and here.ready)
	print("PASS workshop and building crew occupy separate places through a shared shift change")
	await finish()
