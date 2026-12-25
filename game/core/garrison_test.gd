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
	orders()
	land()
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
	# Settlers II: one always stays. Only pulling the building down gives
	# the land up, and the last guard walks home.
	assert(Watch.set_staff(sim,cell,0) != "" and sim.s.sites[cell].fixed)
	assert(sim.retire(cell) == "")
	assert(sim.territory == original)
	for i in 400:
		sim.advance()
		if sim.s.guards.all(func(g):return g.path.is_empty()):break
	assert(Watch.roster(sim.s,G.HOME).size() == 4)
	assert(Watch.radius("citadel",9) == 11)
	assert(Watch.radius("fort",1) > Watch.radius("post",3))
	assert(Watch.radius("fort",6) == Watch.radius("fort",1))

# How many a garrison calls depends on how near the enemy is
# (RttR nobMilitary.cpp:566-707, GamePlayer.cpp:99-110).
func orders() -> void:
	var Command:=Watch.Command
	assert(Command.START=={"strong":3,"attack":3,"aid":5,"inner":0,"middle":1,"border":8})
	var sim:=Town.new()
	sim.begin(144,"village")
	assert(not sim.s.has("command") and Command.setting(sim.s,"border")==8)
	var here:=-1
	for n in sim.open_land:
		if sim.can_build(n,"fort")=="":
			here=n
			break
	assert(here>=0 and sim.build(here,"fort")=="")
	var b:Dictionary=sim.s.sites[here]
	b.ready=true
	sim.reindex()
	var claim:=Watch.radius("fort",1)
	# An enemy whose land could touch this claim, one in marching distance
	# and one beyond it.
	var foe:=func(way:int) -> int:
		for n in G.within(here,way):
			if G.hops(n,here)==way:return n
		return -1
	assert(Command.zone(sim,here,{})==Command.FAR)
	assert(Command.zone(sim,here,{foe.call(claim+8):8})==Command.NEAR)
	assert(Command.zone(sim,here,{foe.call(claim+9):8})==Command.MID)
	assert(Command.zone(sim,here,{foe.call(25):8})==Command.MID)
	assert(Command.zone(sim,here,{foe.call(26):8})==Command.FAR)
	# One inside at any setting, all six at the highest.
	assert(Command.wanted(sim,here,{})==1)
	assert(Command.wanted(sim,here,{foe.call(claim+8):8})==6)
	assert(Command.change(sim,"middle",4)=="" and sim.s.command.middle==4)
	assert(Command.wanted(sim,here,{foe.call(claim+9):8})==3)
	assert(Command.change(sim,"middle",9)!="" and Command.change(sim,"wide",1)!="")
	assert(Command.valid(sim.s) and Command.change(sim,"middle",1)=="" and not sim.s.has("command"))
	# A share of all but one, and one fewer for every step beyond the reach.
	for row in [[1,0],[2,0],[3,1],[6,3],[9,4]]:assert(Command.attackers(sim.s,row[0],5)==row[1])
	assert(Command.attackers(sim.s,9,21)==4 and Command.attackers(sim.s,9,23)==2 and Command.attackers(sim.s,9,30)==0)
	Command.change(sim,"attack",5)
	assert(Command.attackers(sim.s,9,5)==8 and Command.attackers(sim.s,1,5)==0)
	Command.reset(sim)
	assert(not sim.s.has("command"))
	# The garrison fills and empties by itself as the settings change.
	for key in ["inner","middle","border"]:Command.change(sim,key,8)
	assert(b.beds==6)
	for i in 900:
		sim.advance()
		if Watch.roster(sim.s,here).size()==6:break
	assert(Watch.roster(sim.s,here).size()==6)
	Watch.roster(sim.s,here)[2].rank=3
	for key in ["inner","middle","border"]:Command.change(sim,key,0)
	assert(b.beds==1 and Watch.roster(sim.s,here,true).size()==1)
	assert(Watch.roster(sim.s,here)[0].rank==3)
	for i in 400:
		sim.advance()
		if not Watch.marching(sim.s,here):break
	# A number the player asks for stays until handed back.
	assert(Watch.set_staff(sim,here,4)=="" and b.fixed)
	for i in 40:sim.advance()
	assert(b.beds==4)
	assert(Saves.new().valid({"version":Saves.VERSION,"state":sim.s,"center":Vector2.ZERO,"zoom":1.0}))
	for i in 400:
		sim.advance()
		if not Watch.marching(sim.s,here):break
	Watch.release(sim,here)
	assert(b.beds==1 and not b.has("fixed"))
	sim.s.command.border=9
	assert(not Command.valid(sim.s))

# Settlers II: whatever stands on lost land burns, and the roads there go
# (RttR world/GameWorld.cpp:656-692).
func land() -> void:
	var sim:=Town.new()
	sim.begin(144,"village")
	Modest.shrink(sim)
	var cell:=G.at(6,4)
	assert(sim.build(cell,"post")=="")
	for i in 1600:
		sim.advance()
		if Watch.roster(sim.s,cell):break
	assert(Watch.roster(sim.s,cell))
	var home:Dictionary=sim.coverage(cell,0)
	var far:=-1
	var near:=-1
	for n in sim.open_land:
		if sim.can_build(n,"lodge"):continue
		if home.has(n):near=n
		elif G.hops(n,cell)>2:far=n
	assert(far>=0 and near>=0)
	assert(sim.build(far,"lodge")=="")
	assert(sim.toll(cell)==[far] and sim.toll(far)==[])
	assert(sim.retire(cell)=="")
	assert(not sim.s.sites.has(far) or sim.s.sites[far].closing)
	for n in sim.s.roads:assert(sim.territory.has(n),str(G.offset(n)))
	for n in sim.s.markers:assert(sim.territory.has(n),str(G.offset(n)))
	assert(Saves.new().valid({"version":Saves.VERSION,"state":sim.s,"center":Vector2.ZERO,"zoom":1.0}))
	for i in 700:
		sim.advance()
		if i%50==0:assert(Saves.new().valid({"version":Saves.VERSION,"state":sim.s,"center":Vector2.ZERO,"zoom":1.0}))
	assert(sim.s.guards.all(func(g):return g.station==G.HOME))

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
	threshold(sim,fort)

# The garrison is pulled down while soldiers are on the road to it, one of
# them a stride from the door. They turn round where they are, and nobody
# walks through the building.
func spot(g:Dictionary) -> Vector2:
	var i:=floori(g.position)
	return G.pos(g.path[i]).lerp(G.pos(g.path[mini(i+1,g.path.size()-1)]),g.position-i)

func threshold(sim,fort:int) -> void:
	var road:Array=sim.route(G.HOME,fort)
	var late:Array=Watch.roster(sim.s,fort).slice(0,3)
	for i in 3:
		for key in ["stand","arrived"]:late[i].erase(key)
		late[i].path=road.duplicate()
		late[i].position=road.size()-[1.3,2.,2.6][i]
	sim.reindex()
	assert(Watch.valid(sim.s))
	var before:=late.map(spot)
	sim.raze(fort)
	for i in 3:
		assert(late[i].station==G.HOME and spot(late[i]).distance_to(before[i])<.01,str([i,late[i],before[i]]))
		assert(not fort in late[i].path.slice(1),str(late[i].path))
	for i in 40:
		assert(Watch.valid(sim.s),str(i))
		sim.advance()
