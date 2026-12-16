extends "../tests/play_scene.gd"

const Staging = preload("construction.gd")
const Book = preload("../core/catalog.gd")

func run() -> void:
	start()
	for kind in Book.NAMES:
		if kind != "hall":
			assert(Staging.sign_for(kind) in Staging.Pen.ITEMS)
			for culture in 4:
				assert(Staging.Sockets.HEIGHTS[culture][Staging.Pen.TYPES.find(kind)] > 33)
	for i in 4:
		var sim = game.sim
		sim.begin(144,"village",i)
		var cell := G.at(-3,2)
		var kind: String = ["brew","lodge","post","house"][i]
		if kind=="lodge":
			for candidate in sim.open_land:
				if sim.can_build(candidate,kind) == "" and G.offset(candidate).length() < 4.5:
					cell = candidate
					break
		assert(sim.build(cell,kind)=="",kind)
		game.act("inspect/"+str(cell))
		game.act("watch")
		var b: Dictionary = sim.s.sites[cell]
		var step := 0
		await frame(kind+"0")
		for tick in 610:
			sim.advance()
			if b.ready:
				break
			var data := Staging.plan(sim,cell,.5)
			if data.progress <= 0.0:
				continue
			assert(data.supplied == 1.0 and data.goods.size() == Book.COST[kind].size())
			if data.progress > .18+.24*step and step < 4:
				step += 1
				await frame(kind+str(step))
				if step==2:
					game.act("hold")
					var frozen := Staging.plan(sim,cell,.1)
					for j in 36:
						sim.advance()
					assert(frozen == Staging.plan(sim,cell,.8))
					game.act("hold")
		assert(b.ready and step==4,kind)
		await frame(kind+"5")
		game.reset_tools()
	print("PASS building signs, measured rooflines, real deliveries, four jobs and frozen hoists")
	await finish()
