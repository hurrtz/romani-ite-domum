extends SceneTree

const Town = preload("voyage.gd")
const G = Town.G
const Watch = Town.Garrison
const Saves = preload("../storage/saves.gd")
const Modest = preload("../tests/modest.gd")

func _init() -> void:
	# Settlers II barracks, guardhouse, watchtower and fortress: the whole
	# claim from the first soldier, counted in edges.
	for kind in ["picket","post","fort","citadel"]:
		var radius:int={"picket":8,"post":9,"fort":10,"citadel":11}[kind]
		assert(Town.Book.GARRISONS[kind].capacity=={"picket":2,"post":3,"fort":6,"citadel":9}[kind])
		assert(Watch.radius(kind,0)==0)
		for count in range(1,Town.Book.GARRISONS[kind].capacity+1):
			assert(Watch.radius(kind,count)==radius)
		var claim:=G.within(G.at(1,2),radius)
		assert(claim.size()==3*radius*(radius+1)+1)
		for n in claim:assert(G.hops(n,G.at(1,2))<=radius)
		for n in G.near(G.at(1,2),radius+1.):
			if G.hops(n,G.at(1,2))<=radius:assert(n in claim)
	staffing()
	training()
	print("PASS guard arrivals, supply, training, recall and return to the Hall")
	quit()

func staffing() -> void:
	var sim := Town.new()
	sim.begin(144,"village")
	Modest.shrink(sim)
	var original := sim.territory.duplicate()
	var cell := G.at(6,4)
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
	for n in G.within(cell,9):
		if sim.s.land.has(n):assert(sim.territory.has(n))
	# Later soldiers only defend the claim.
	for i in 400:
		sim.advance()
		assert(sim.territory.size() == reach)
		if Watch.roster(sim.s,cell).size() == 3:break
	assert(Watch.roster(sim.s,cell).size() == 3)
	stranded(sim,cell,reach)
	assert(Watch.set_staff(sim,cell,4) != "")
	assert(Watch.set_staff(sim,cell,1) == "")
	assert(sim.territory.size() == reach)
	for i in 400:
		sim.advance()
		if not Watch.marching(sim.s,cell):break
	assert(Watch.set_staff(sim,cell,0) == "")
	assert(sim.territory == original)
	for i in 400:
		sim.advance()
		if not Watch.marching(sim.s,cell):break
	assert(Watch.roster(sim.s,G.HOME).size() == 4)
	assert(Watch.radius("citadel",9) == 11)
	assert(Watch.radius("fort",1) > Watch.radius("post",3))
	assert(Watch.radius("fort",6) == Watch.radius("fort",1))

# Settlers II: a garrison without a road keeps its land and its sight and
# still spends the coins it has (RttR nobMilitary.cpp:863).
func stranded(town,cell:int,reach:int) -> void:
	var sim := Town.new()
	sim.restore(town.s.duplicate(true))
	var gate:int=sim.front(cell)
	for lane in sim.s.carriers.duplicate():
		if gate in [lane.line.front(),lane.line.back()] and lane.line.size()>2 and not sim.s.sites.has(lane.line.front()) and not sim.s.sites.has(lane.line.back()):
			assert(sim.remove_road(lane.line[1])=="")
	assert(not sim.connected(cell) and sim.on_watch(cell)==3)
	assert(sim.territory.size()==reach and sim.s.sight[cell]==sim.Vision.HERE)
	sim.receive(sim.s.sites[cell],{"coin":1})
	for i in 90:sim.advance()
	assert(sim.s.guards.any(func(g):return g.station==cell and g.rank==1))
	assert(sim.territory.size()==reach)
	assert(Saves.new().valid({"version":Saves.VERSION,"state":sim.s,"center":Vector2.ZERO,"zoom":1.0}))

func training() -> void:
	var sim := Town.new()
	sim.begin(144,"village",3)
	Modest.shrink(sim)
	var camp := G.at(1,2)
	var fort := G.at(6,4)
	sim.s.sites[G.HOME].stock.merge({"cloth":2,"coin":4,"ale":3,"boots":3,"buckler":3,"mail":3,"helm":3,"sword":3})
	sim.s.sites[G.HOME].stock.bread+=18
	assert(sim.build(camp,"barracks") == "")
	assert(sim.build(fort,"fort") == "")
	var b: Dictionary = sim.s.sites[fort]
	assert(b.coins)
	var copy := Town.new()
	var resumes := 0
	for i in 6100:
		sim.advance()
		if resumes > 0:
			copy.advance()
		if (resumes == 0 and Watch.marching(sim.s,fort)) or (resumes==1 and b.has("promotion") and sim.s.tick>b.promotion.from):
			if resumes == 1:
				assert(copy.s == sim.s)
			var data := {"version":Saves.VERSION,"state":sim.s.duplicate(true),"center":Vector2.ZERO,"zoom":1.0}
			assert(Saves.new().valid(data))
			copy.restore(data.state)
			resumes += 1
		if b.has("promotion"):
			assert(sim.amount(fort,"coin") > 0)
			# RttR: 100 to 399 game frames, five to twenty seconds.
			assert(b.promotion.at-b.promotion.from in range(17,68))
		assert(sim.amount(fort,"coin")+sim.incoming(fort,"coin")<=4)
	assert(resumes == 2 and copy.s == sim.s)
	assert(Watch.roster(sim.s,fort).size() == 6)
	# Settlers II: every set of gear makes a soldier; the spare one waits
	# at the Hall.
	assert(Watch.roster(sim.s,G.HOME).size() == 1 and sim.s.guards.size() == 7)
	assert(sim.s.sites[camp].output == 3 and sim.total_stock().boots == 0)
	assert(sim.total_stock().coin == 0)
	# The five Settlers II ranks, with names of its own for each people.
	assert(Watch.RANKS[0]==["Private","Private First Class","Sergeant","Officer","General"])
	assert(Watch.RANKS.size()==Watch.People.NAMES.size() and Watch.RANKS.all(func(list):return list.size()==5))
	var used:={}
	for list in Watch.RANKS:
		for word in list:used[word]=true
	assert(used.size()==25)
	for culture in 5:
		assert(Watch.title({"culture":culture},{"rank":2})==Watch.RANKS[culture][2] and Watch.highest({"culture":culture})==Watch.RANKS[culture][4])
	var ranks := []
	for g in Watch.roster(sim.s,fort):
		ranks.append(Watch.rank(g))
	ranks.sort()
	assert(ranks==[0,0,1,2,3,4],str(ranks))
	assert(Watch.valid(sim.s))
	var guards:=Watch.roster(sim.s,fort)
	# Generals leave a coin where it is.
	for g in guards:g.rank=Watch.TOP
	b.erase("promotion")
	b.stock.coin=1
	sim.work(fort)
	assert(b.stock.coin==1 and not b.has("promotion") and Watch.pupils(sim.s,fort).is_empty())
	# One coin raises one guard of each of the four ranks below, once each.
	for i in 4:guards[i].rank=i
	assert(Watch.pupils(sim.s,fort).size()==4)
	sim.work(fort)
	assert(b.stock.coin==1 and b.promotion.from==sim.s.tick)
	assert(Watch.valid(sim.s))
	sim.s.tick=b.promotion.at
	sim.work(fort)
	assert(b.stock.coin==0 and not b.has("promotion"))
	assert(guards.map(func(g):return g.rank)==[1,2,3,4,4,4])
	assert(Watch.valid(sim.s))
	guards[0].rank=Watch.TOP+1
	assert(not Watch.valid(sim.s))
	guards[0].rank=1
	b.promotion={"from":sim.s.tick+1,"at":sim.s.tick+9}
	assert(not Watch.valid(sim.s))
	b.erase("promotion")
	purse(sim,fort)

# A building stores its number of coins without being asked, stops when told
# to and still uses up what it has.
func purse(sim,fort:int) -> void:
	var b:Dictionary=sim.s.sites[fort]
	assert(Watch.COINS=={"picket":1,"post":2,"fort":4,"citadel":6})
	for g in Watch.roster(sim.s,fort):g.rank=Watch.TOP
	sim.s.sites[G.HOME].stock.coin=9
	for i in 900:sim.advance()
	assert(b.stock.coin==4 and sim.amount(G.HOME,"coin")==5,str(b.stock))
	b.stock.coin=1
	sim.advance()
	assert(sim.incoming(fort,"coin")>0)
	Watch.accept(sim,fort,false)
	for i in 900:sim.advance()
	assert(b.stock.coin<=2 and b.stock.coin+sim.amount(G.HOME,"coin")==6 and sim.incoming(fort,"coin")==0,str([b.stock,sim.amount(G.HOME,"coin")]))
	assert(Watch.valid(sim.s))
	var left:int=b.stock.coin
	Watch.roster(sim.s,fort)[0].rank=0
	for i in 70:sim.advance()
	assert(Watch.roster(sim.s,fort)[0].rank==1 and b.stock.coin<left)
	# Two coins due weigh as much as three soldiers who can still rise.
	for g in Watch.roster(sim.s,fort):g.rank=0
	assert(Watch.coin_points(sim.s,fort,2,5)==6*20-60-5)
	assert(Watch.best(sim,{fort:[2,5]})==fort and Watch.best(sim,{})==-1)
