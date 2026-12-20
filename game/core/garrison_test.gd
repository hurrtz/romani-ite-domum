extends SceneTree

const Town = preload("voyage.gd")
const G = Town.G
const Watch = Town.Garrison
const Saves = preload("../storage/saves.gd")

func _init() -> void:
	for kind in ["picket","post","fort","citadel"]:
		var radius:float={"picket":5.2,"post":6.4,"fort":7.6,"citadel":8.8}[kind]
		assert(Watch.radius(kind,0)==0.)
		for count in range(1,Town.Book.GARRISONS[kind].capacity+1):
			assert(is_equal_approx(Watch.radius(kind,count),radius+.5*(count-1)))
	staffing()
	training()
	print("PASS guard arrivals, supply, training, recall and return to the Hall")
	quit()

func staffing() -> void:
	var sim := Town.new()
	sim.begin(144,"village")
	var original := sim.territory.duplicate()
	var cell := G.at(-3,2)
	assert(sim.build(cell,"post") == "")
	var saw_walker := false
	for i in 1600:
		sim.advance()
		if not Watch.roster(sim.s,cell).is_empty():
			break
		assert(sim.territory == original)
		if Watch.marching(sim.s,cell):
			saw_walker = true
			assert(sim.s.sites[cell].ready)
			assert(sim.s.roads.has(sim.s.guards.front().path[1]))
			assert(Watch.set_staff(sim,cell,0) != "")
	assert(saw_walker and Watch.roster(sim.s,cell).size() == 1)
	assert(sim.territory.size() > original.size())
	var reach := sim.territory.size()
	for i in 20:
		sim.advance()
	assert(sim.territory.size() > reach)
	assert(Watch.roster(sim.s,cell).size() == 2)
	assert(Watch.set_staff(sim,cell,3) != "")
	assert(Watch.set_staff(sim,cell,1) == "")
	assert(sim.territory.size() == reach)
	for i in 70:
		sim.advance()
	assert(Watch.set_staff(sim,cell,0) == "")
	assert(sim.territory == original)
	for i in 70:
		sim.advance()
	assert(Watch.roster(sim.s,G.HOME).size() == 4)
	assert(Watch.radius("citadel",7) == 11.8)
	assert(Watch.radius("fort",1) > Watch.radius("post",2))
	assert(Watch.radius("fort",4) > Watch.radius("fort",1))

func training() -> void:
	var sim := Town.new()
	sim.begin(144,"village",3)
	var camp := G.at(-2,2)
	var fort := G.at(2,2)
	sim.s.sites[G.HOME].stock.merge({"cloth":2,"coin":4,"ale":3,"boots":3,"buckler":3,"mail":3,"helm":3,"sword":3,"nails":1})
	sim.s.sites[G.HOME].stock.bread+=18
	assert(sim.build(camp,"barracks") == "")
	assert(sim.build(fort,"fort") == "")
	var b: Dictionary = sim.s.sites[fort]
	b.train = true
	var copy := Town.new()
	var resumes := 0
	for i in 6100:
		sim.advance()
		if resumes > 0:
			copy.advance()
		if (resumes == 0 and Watch.marching(sim.s,fort)) or (resumes==1 and b.drill > 30):
			if resumes == 1:
				assert(copy.s == sim.s)
			var data := {"version":Saves.VERSION,"state":sim.s.duplicate(true),"center":Vector2.ZERO,"zoom":1.0}
			assert(Saves.new().valid(data))
			copy.restore(data.state)
			resumes += 1
		if b.drill > 0.0:
			assert(sim.amount(fort,"coin") > 0)
		if sim.s.tick < 450:
			assert(sim.total_stock().coin == 4)
	assert(resumes == 2 and copy.s == sim.s)
	assert(Watch.roster(sim.s,fort).size() == 4)
	assert(Watch.roster(sim.s,G.HOME).size() == 2)
	assert(sim.s.guards.size() == Watch.capacity(sim))
	assert(sim.s.sites[camp].output == 2 and sim.total_stock().boots == 1)
	assert(sim.total_stock().coin == 0)
	assert(Watch.RANKS==["Private","Private First Class","Sergeant","Officer","General"])
	var ranks := []
	for g in Watch.roster(sim.s,fort):
		assert(g.xp==g.trained*Watch.RANK_STEP and g.trained==g.rank_drills)
		ranks.append(Watch.rank(g))
	ranks.sort()
	assert(ranks==[1,2,3,4],str(ranks))
	assert(Watch.valid(sim.s))
	var guards:=Watch.roster(sim.s,fort)
	for g in guards:
		g.wins=4
		g.xp=Watch.MAX_XP
	b.stock.coin=1
	b.drill=Watch.TRAIN_SECONDS-.05
	sim.work(fort)
	assert(b.stock.coin==1 and Watch.pupils(sim.s,fort).is_empty())
	for i in guards.size():
		var g:Dictionary=guards[i]
		g.wins=i
		g.trained=1
		g.erase("rank_drills")
		g.xp=1+i*Watch.RANK_STEP
	assert(Watch.valid(sim.s))
	assert(Watch.pupils(sim.s,fort).size()==4)
	sim.work(fort)
	assert(b.stock.coin==0 and b.drill==0.)
	for i in guards.size():
		var g:Dictionary=guards[i]
		assert(g.xp==mini(Watch.MAX_XP,5+i*4) and g.trained==2 and g.rank_drills==1)
	assert(Watch.valid(sim.s))
	guards[0].rank_drills=3
	assert(not Watch.valid(sim.s))
	guards[0].rank_drills=1
	assert(Watch.valid(sim.s))
	guards[0].wins = 1
	assert(not Watch.valid(sim.s))
