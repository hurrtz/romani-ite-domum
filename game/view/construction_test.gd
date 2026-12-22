extends "../tests/play_scene.gd"

const Staging = preload("construction.gd")
const Book = preload("../core/catalog.gd")

func run() -> void:
	start()
	for kind in Book.NAMES:
		if kind != "hall":
			var sign_for_site:=Staging.sign_for(kind)
			if sign_for_site.begins_with("kit/"):
				assert(sign_for_site.trim_prefix("kit/") in Staging.Pen.ToolSheet.KEYS)
			else:assert(sign_for_site in Staging.Pen.ITEMS)
			for culture in Staging.Sockets.HEIGHTS.size():
				var height:int=Staging.Sockets.HEIGHTS[culture][Staging.Pen.Approach.frame(kind)]
				# A catapult's yard is a low wall; the engine stands above it.
				assert(height>=(20 if kind=="catapult" else 31 if kind in ["sandpit","pier"] else 34),str([kind,culture,height]))
				assert(Staging.scaffold(kind,height)>=0)
	var levelling:=0
	for i in 6:
		var sim = game.sim
		sim.begin(144,"village",i%4)
		var kind: String = ["brew","lodge","post","saw","well","citadel"][i]
		# The prepared village leaves few legal plots, and military sites
		# stand four edges from the Hall: take the nearest legal one.
		var cell := -1
		for limit in [4.5,6.5]:
			for candidate in sim.open_land:
				if cell<0 and sim.can_build(candidate,kind) == "" and G.distance(candidate) < limit:
					cell = candidate
		assert(sim.build(cell,kind)=="",kind)
		game.act("inspect/"+str(cell))
		game.act("watch")
		var b: Dictionary = sim.s.sites[cell]
		# Only house-sized sites on uneven ground are levelled (RttR).
		var levelled:bool=sim.Blueprint.grading(b)
		if levelled:levelling+=1
		if kind=="citadel":
			# Isolate the longest crew near home without waiting for the
			# metal chain or assigning guards to the completed stronghold.
			b.stock = Book.COST.citadel.duplicate()
		var step := 0
		var level := 0
		await frame(kind+"0")
		for tick in 1850+sim.Blueprint.seconds(kind)*sim.HZ:
			sim.advance()
			if b.ready:
				break
			var data := Staging.plan(sim,cell,.5)
			assert(data.workers==sim.Blueprint.crew(kind))
			if data.grading and data.graded>.12+level*.38 and level<3:
				assert(data.progress==0 and data.overall>0)
				level += 1
				await frame(kind+"-grade"+str(level))
			if data.progress <= 0.0:
				continue
			assert(data.supplied == 1.0 and data.goods.size() == Book.COST[kind].size())
			if data.progress > .18+.24*step and step < 4:
				step += 1
				await frame(kind+str(step))
				if step==2:
					game.act("hold")
					var frozen := Staging.plan(sim,cell,.1)
					# The work freezes, while the crew walks home.
					frozen.merge({"present":0,"bits":0,"full":false},true)
					for j in 36:
						sim.advance()
					assert(frozen == Staging.plan(sim,cell,.8) and not b.has("crew"))
					game.act("hold")
		assert(b.ready and step==4 and level==(3 if levelled else 0),kind)
		await frame(kind+"5")
		game.reset_tools()
	assert(levelling>0)
	print("PASS building signs, measured rooflines, real deliveries, six jobs, %d levelled sites and frozen hoists"%levelling)
	await finish()
