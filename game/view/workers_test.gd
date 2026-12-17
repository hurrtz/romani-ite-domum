extends "../tests/play_scene.gd"

const Workers = preload("workers.gd")
const Brigade = preload("brigade.gd")
const Plot = preload("construction.gd")

func run() -> void:
	var index:=Workers.new()
	assert(index.find(Vector2.ZERO)==Workers.NONE)
	index.place(4,Vector2.ZERO)
	assert(index.feet.is_empty())
	var cell:=G.at(-2,2)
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
		for t in 1000:
			sim.advance()
			var check:={}
			if here.ready:
				if not sim.s.has("returning"):break
				var team:Dictionary=sim.s.returning.front()
				if team.positions.back()<=1.2 or done.has("back"):continue
				for i in team.positions.size():
					var march:=Brigade.spot(sim.s,team,kind,i,true,false,0)
					check[Vector3i(cell,Brigade.CAST[march.role],Workers.RETURN)]=march.pos
				if here.has("hiring"):
					check[Vector3i(cell,Plot.Craft.ROLE[kind],Workers.SHOP)]=Vector2.INF
				done.back=true
			else:
				var work:=Plot.plan(sim,cell,.0)
				var state:="start" if work.grading else ("end" if work.progress>.85 else ("rise" if work.progress>.27 else ""))
				if not state or done.has(state):continue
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
		assert(done.size()==4 and here.ready)
	print("PASS workshop and building crew occupy separate places through a shared shift change")
	await finish()
