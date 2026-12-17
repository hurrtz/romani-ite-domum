extends "../tests/play_scene.gd"

const Staff = preload("../core/crews.gd")
const Painter = preload("colleagues.gd")
const Inspection = preload("../interface/inspection.gd")

func run() -> void:
	start()
	var sim = game.sim
	for kind in Staff.JOBS:
		sim.begin(144,"village",hash(kind)%4)
		var site := G.at(4,2) if kind in sim.Book.COASTAL else G.at(-2,2)
		sim.put(site,kind,true)
		sim.reindex()
		var b: Dictionary = sim.s.sites[site]
		if kind=="factor":
			assert(sim.commission(site,2,false)=="")
		Staff.begin(sim,site,b)
		assert(Painter.ROLES[kind].size()+1==Staff.size_of(kind))
		for i in 12:
			sim.advance()
		assert(b.has("hiring"))
		game.act("inspect/"+str(site))
		game.center = G.pos(site).lerp(G.pos(G.HOME),.48)
		game.magnification = 1.8
		await frame(kind+"-walk")
		assert(Inspection.status(sim,site)=="Crew arriving from the Hall")
		var text := Inspection.details(sim,site)
		assert(game.hud.length_of(text,15)<=326,text)
		var items := []
		Painter.collect(game.world.life,items,site,b)
		assert(items.size()==Staff.size_of(kind)-1)
		b.paused = true
		var stopped := items.duplicate(true)
		items.clear()
		for i in 25:
			sim.advance()
		Painter.collect(game.world.life,items,site,b)
		for i in items.size():
			assert(items[i][2]==stopped[i][2])
		b.paused = false
		for i in 200:
			sim.advance()
			if not b.has("hiring"):
				break
		assert(Staff.count(b)==Staff.size_of(kind))
		# Fund the current batch in this isolated illustration. The
		# inspector must agree with the work pose.
		for good in sim.needs(b):
			b.stock[good] = maxi(b.stock.get(good,0),sim.needs(b)[good])
		b.progress = sim.work_seconds(b)*.6
		game.act("watch")
		await frame(kind+"-work")
		game.reset_tools()
	print("PASS workshop arrivals on roads, paused positions, staffing panels and specialist pairs")
	await finish()
