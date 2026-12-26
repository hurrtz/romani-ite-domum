extends SceneTree

# Woods and sea and what the Fjord Clans alone find out, always beside the
# same island without it (research.gd).
const Town=preload("voyage.gd")
const Research=preload("research.gd")
const Forester=preload("forester.gd")
const Fishery=preload("fishery.gd")
const Trails=preload("trails.gd")
const Wildlife=preload("wildlife.gd")
const Invasion=preload("invasion.gd")
const Shift=preload("../tests/shift.gd")
const Disk=preload("../storage/saves.gd")
const Climate=Town.Climate
const G=Town.G
const Book=Town.Book
const Sea=Town.Sea
const Ports=Town.Harbours
const Ships=Town.Ships
const CLANS:=2

func valid(state:Dictionary) -> bool:
	return Disk.new().valid({"version":Disk.VERSION,"state":state,"center":Vector2.ZERO,"zoom":1.})

func town(made:=[],options:={},opening:="village"):
	var sim:=Town.new()
	sim.begin_free(144,opening,CLANS,Town.Options.STANDARD.merged(options,true))
	Research.bring(sim)
	for id in made:Research.learn(sim,id)
	assert(valid(sim.s),str(made))
	return sim

func _init() -> void:
	nursery()
	reserve()
	season()
	canal()
	turf()
	furs()
	stockfish()
	voyage()
	shields()
	print("PASS foresters further out, more young game, fish that come back, long ferries, faster ships, walls of turf, furs, stockfish, full colony ships and two helpers for one")
	quit()

func nursery() -> void:
	var far:=[]
	for made in [[],["nursery"]]:
		var sim=town(made,{"size":2})
		var hut:=Shift.fit(sim,"forester",Town.Entrances.AUTO)
		var most:=0
		for n in Forester.paths(sim.s,hut):most=maxi(most,G.hops(hut,n))
		far.append(most)
		# The trees planted further out are within the forester's saved reach.
		var b:Dictionary=sim.s.sites[hut]
		var seen:=0
		for i in 9000:
			sim.advance()
			if b.has("tending"):seen=maxi(seen,G.hops(hut,b.tending.tree))
			if i%300==0:assert(valid(sim.s),str(i))
		assert(seen>0 and seen<=most)
	assert(far==[6,8],str(far))

# The time from one young animal to the next of the same tree.
func reserve() -> void:
	var waits:=[]
	for made in [[],["nursery","reserve"]]:
		var sim=town(made,{"size":2})
		var s:Dictionary=sim.s
		var quiet:=Wildlife.ways(s)
		var den:=-1
		for n in sim.territory:
			if s.land.get(n)=="tree" and not quiet.has(n) and Wildlife.Terrain.meadow(s,n):den=n
		assert(den>=0)
		s.dens={den:s.tick+Wildlife.ticks(6000)}
		var from:int=s.tick
		var due:int=s.dens[den]
		while s.dens[den]<=due:
			due=s.dens[den]
			sim.advance()
			assert(s.tick<from+3000)
		waits.append(s.tick-from)
		assert(valid(s))
	assert(absf(waits[0]/float(waits[1])-2.)<.1,str(waits))

func season() -> void:
	for made in [[],["nursery","season"]]:
		var sim=town(made)
		var s:Dictionary=sim.s
		var hut:=-1
		for n in sim.open_land:
			if sim.can_build(n,"pier",false)=="" and Fishery.any(s,n) and Shift.reach(sim,n):
				hut=n
				break
		assert(sim.build(hut,"pier")=="")
		sim.put(hut,"pier",true,false,sim.front(hut)-hut)
		sim.reindex()
		var near:=[]
		var far:=-1
		for n in G.within(hut,30):
			if not Fishery.water(s,n):continue
			if G.hops(hut,n)<=Trails.REACH.pier+1:near.append(n)
			elif G.hops(hut,n)>Trails.REACH.pier+3:far=n
		if not s.has("fish"):s.fish={}
		s.sites[hut].paused=true
		for n in near:s.fish[n]=0
		s.fish[near[0]]=Fishery.SHOAL-1
		s.fish[far]=0
		sim.footpaths.clear()
		assert(not s.sites[hut].has("fishing") and valid(s))
		s.tick=Fishery.REFILL-5
		for i in 10:sim.advance()
		if made:
			assert(not s.fish.has(near[0]) and near.slice(1).all(func(n):return s.fish[n]==1) and s.fish[far]==0)
			assert(Fishery.reachable(sim,hut))
		else:assert(s.fish[near[0]]==Fishery.SHOAL-1 and near.slice(1).all(func(n):return s.fish[n]==0))
		assert(valid(s))

# From one shore flag to every other shore that a boat can reach.
func canal() -> void:
	var most:=[]
	for made in [[],["nursery","season","canal"]]:
		var sim=town(made,{"size":2,"landscape":1},"shore")
		var s:Dictionary=sim.s
		var best:=[]
		for n in sim.territory:
			if best.size()==Research.FERRY+1:break
			if not s.land.has(n) or not G.coast(s.land,n) or sim.Streets.flag_issue(sim,n):continue
			s.markers[n]=true
			s.roads[n]=true
			if Sea.can_launch(sim,n):
				for goal in sim.territory:
					if G.hops(n,goal)>Research.FERRY or not s.land.has(goal) or not G.coast(s.land,goal):continue
					var path:=Sea.extend(sim,[n],goal)
					if path.size()>best.size():best=path
			if best.is_empty() or best[0]!=n:
				s.markers.erase(n)
				s.roads.erase(n)
			elif best.size()<Research.FERRY+1:
				s.markers.erase(n)
				s.roads.erase(n)
		assert(best)
		most.append(best.size()-1)
		assert(Sea.longest(s)==(Research.FERRY if made else Sea.MAX_LINKS))
	assert(most[0]==Sea.MAX_LINKS and most[1]>most[0]+1 and most[1]<=Research.FERRY,str(most))

func turf() -> void:
	assert(Research.lean("fort",["turf"])=={"board":3} and Research.lean("post",["turf"])=={"board":2} and Research.lean("citadel",["turf"])==Book.COST.citadel)
	var sim=town(["turf"])
	var s:Dictionary=sim.s
	var cell:=-1
	for n in sim.open_land:
		if sim.can_build(n,"post",false)=="" and Shift.reach(sim,n):
			cell=n
			break
	assert(sim.build(cell,"post")=="")
	var b:Dictionary=s.sites[cell]
	assert(sim.needs(b)=={"board":2} and valid(s))
	assert(Shift.until(sim,func():return b.ready,9000))
	assert(valid(s))
	# A price nobody can have been promised.
	var wrong:Dictionary=s.duplicate(true)
	wrong.sites[cell].price={"board":1}
	assert(not valid(wrong))
	wrong.sites[cell].price={"board":2}
	wrong.research.made=[]
	assert(not valid(wrong))

func furs() -> void:
	for made in [[],["furs"]]:
		var sim=town(made,{"seasons":true,"landscape":1})
		var s:Dictionary=sim.s
		while Climate.air(s)!=Climate.Air.COLD:s.tick+=Climate.lasting(s)
		Climate.refresh(sim)
		var outside:int=G.HOME+4
		for kind in ["","lodge","pier","farm","hunter","forester","quarry"]:
			assert(Climate.comfort(sim,outside,kind)==(1. if made else .5),kind)
		assert(Climate.comfort(sim,outside,"loom")==.5)
		assert(Climate.workplace(s,{"ready":true,"closing":false,"kind":"lodge"},Climate.Air.COLD)==made.is_empty())
		assert(Climate.workplace(s,{"ready":true,"closing":false,"kind":"lodge"},Climate.Air.HOT))

func stockfish() -> void:
	for made in [[],["furs","stockfish"]]:
		var sim=town(made)
		var s:Dictionary=sim.s
		var cell:=Shift.fit(sim,"pantry",Town.Entrances.AUTO)
		var b:Dictionary=s.sites[cell]
		for other in s.sites.values():
			if other!=b:
				other.paused=true
				for good in ["meat","fish"]:other.stock.erase(good)
		b.stock={"bread":4,"ale":4,"fish":2}
		assert(sim.wanted(cell).has("fish")==(made!=[]) and sim.wanted(cell).get("meat",0)==(3 if made else 6))
		assert(sim.missing(cell)==({} if made else {"meat":1}))
		if not made:
			for i in 400:sim.advance()
			assert(b.output==0)
			continue
		assert(Shift.until(sim,func():return b.output>=3,2000))
		assert(b.stock.get("fish",0)==1 and b.has("instead") and valid(s))
		# Whichever there is more of goes in, and of nothing it takes what comes.
		b.stock.meat=3
		assert(b.progress>0 or sim.needs(b).has("meat"))
		# A delivery does not change what already hangs over the fire.
		b.progress=1.
		assert(sim.needs(b).has("fish") and b.stock.meat>b.stock.fish)
		b.progress=0.
		assert(sim.needs(b).has("meat"))
		b.stock.erase("meat")
		b.stock.erase("fish")
		assert(sim.missing(cell)=={"meat":1})
		sim.receive(s.sites[G.HOME],{"fish":2})
		sim.reindex()
		assert(sim.missing(cell)=={"fish":1},str(sim.missing(cell)))
		var held:int=b.output
		assert(Shift.until(sim,func():return b.output>held,3000) and valid(s))

# A colony ship with and without the settlers' stores, and the time she takes.
func voyage() -> void:
	var speed:=[]
	for made in [[],["turf","settlers","nursery","season","canal","clinker"]]:
		var sim=town(made,{"size":2},"shore")
		var s:Dictionary=sim.s
		var home:int=Ports.points(s)[0]
		var flag:int=Ports.plot(sim,home)
		sim.put(home,"harbour",true,false,flag-home)
		s.roads[flag]=true
		s.markers[flag]=true
		sim.reindex()
		sim.receive(s.sites[home],{"board":40,"stone":40})
		s.next_ship=1
		s.ships=[{"id":0,"at":Ports.dock(sim.waters(),home),"path":[],"position":0.,"phase":"idle","task":"","home":-1,"goal":-1,"until":0,"travelled":0,"cargo":Ports.load_of()}]
		var ship:Dictionary=s.ships[0]
		assert(Ports.prepare(sim,home,"colony")=="")
		assert(Shift.until(sim,func():return ship.phase=="ready",5000),Ports.gathered(s,home,"colony"))
		var times:=2 if made else 1
		for good in Book.COST.harbour:assert(ship.cargo.goods[good]==Book.COST.harbour[good]*times)
		# A ship that left with the usual goods stays valid.
		var early:Dictionary=s.duplicate(true)
		early.ships[0].cargo.goods=Book.COST.harbour.duplicate()
		assert(valid(s) and valid(early))
		early.ships[0].cargo.goods.board+=1
		assert(not valid(early))
		var ways:=Ships.ways(sim,ship)
		var goal:int=ways.values()[0]
		assert(Ships.command(sim,0,"sail",goal)=="")
		var length:int=ship.path.size()-1
		var from:int=s.tick
		assert(Shift.until(sim,func():return ship.phase=="ready",3000))
		speed.append(length/float(s.tick-from))
		assert(Ships.command(sim,0,"found")=="",Ships.command(sim,0,"found"))
		assert(valid(s))
		var b:Dictionary=s.sites[goal]
		assert(Shift.until(sim,func():return b.ready,2400))
		for good in Book.COST.harbour:assert(b.stock.get(good,0)==Book.COST.harbour[good]*(times-1),str(b.stock))
		assert(valid(s))
	assert(absf(speed[1]/speed[0]-Research.HULL)<.06,str(speed))

func shields() -> void:
	var sim=town([],{"size":2})
	var s:Dictionary=sim.s
	var forts:=[]
	for i in 2:
		for n in sim.open_land:
			if sim.can_build(n,"fort",false)=="" and Shift.reach(sim,n) and sim.build(n,"fort")=="":
				sim.put(n,"fort",true,false,sim.front(n)-n)
				sim.reindex()
				forts.append(n)
				break
	assert(forts.size()==2)
	assert(Shift.until(sim,func():return forts.all(func(n):return sim.Garrison.roster(s,n).size()==6),9000))
	var count:=func(n:int) -> int:
		return Invasion.willing(sim,forts[0],n).values().reduce(func(sum,crew):return sum+crew.size(),0)
	# One fort is near enough, and its last soldier stays.
	assert([1,2,9].map(count)==[1,2,5])
	for id in ["turf","shields"]:Research.learn(sim,id)
	assert([1,2,9].map(count)==[2,4,5])
