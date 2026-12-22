extends SceneTree

const Sim=preload("voyage.gd")
const G=Sim.G
const Ports=Sim.Harbours
const Ships=Sim.Ships
const Houses=Sim.Warehouses
const Shift=preload("../tests/shift.gd")
const Disk=preload("../storage/saves.gd")

var sim
var s:Dictionary
var home:=-1

func valid() -> bool:
	return Disk.new().valid({"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0})

func run(ticks:int,done:Callable) -> bool:
	for i in ticks:
		sim.advance()
		if i%40==0:assert(valid(),"%d ticks, %s"%[i,s.ships])
		if done.call():
			assert(valid(),str(s.ships))
			return true
	return false

# Goods are never lost between a stock, a quay and a hold.
func balance() -> void:
	var inventory:Dictionary=sim.total_stock()
	for good in inventory:
		var r:Dictionary=sim.stock_report(good)
		assert(r.free+r.moving+r.booked+r.held==inventory[good],good)

func survey() -> void:
	for size in 3:
		for region in 5:
			var options:=Sim.Options.STANDARD.duplicate()
			Sim.Options.choose_coast(options,region)
			options["size"]=size
			var town:=Sim.new()
			town.begin(region*57+size*13+144,"shore",region,options)
			var points:Array=Ports.points(town.s)
			assert(points.size()>=(6 if size==2 else 1+int(size)),"%s points on island %s"%[points.size(),[size,region]])
			for cell in points:
				# Nobody can clear granite off a point in time.
				assert(town.s.land[cell]=="","%s on the point %s"%[town.s.land[cell],G.offset(cell)])
				assert(Ports.dock(town.waters(),cell)>=0 and not G.within(G.HOME,Ports.APART-1).has(cell))
				assert(town.territory.has(cell) or Ports.plot(town,cell)>=0,"No room at %s on %s"%[G.offset(cell),[size,region]])
				assert(town.site_issue(cell,"harbour").begins_with("Staff") or town.territory.has(cell))
				for other in points:
					assert(other==cell or G.hops(cell,other)>=Ports.APART)
					var lane:Array=Ships.lane(town.waters(),Ports.dock(town.waters(),cell),Ports.dock(town.waters(),other))
					assert(lane.size()>=1 and lane.all(func(n):return not town.s.land.has(n)))

# A finished harbour with its street, as if the town had grown out to it.
func plant(cell:int) -> void:
	var flag:int=Ports.plot(sim,cell)
	assert(flag>=0)
	sim.put(cell,"harbour",true,false,flag-cell)
	s.roads[flag]=true
	s.markers[flag]=true
	sim.reindex()
	assert(sim.territory.has(cell) and G.hub(s,cell) and sim.connected(cell))

func start(seed:=144) -> void:
	sim=Sim.new()
	var options:=Sim.Options.STANDARD.duplicate()
	options["size"]=2
	sim.begin(seed,"shore",0,options)
	s=sim.s
	home=Ports.points(s)[0]
	plant(home)
	sim.receive(s.sites[home],{"board":40,"stone":40,"log":10,"fish":10,"bread":10})
	assert(valid())

func ship(at:int) -> Dictionary:
	s.next_ship=s.get("next_ship",0)+1
	s.ships.append({"id":s.next_ship-1,"at":Ports.dock(sim.waters(),at),"path":[],"position":0.,"phase":"idle","task":"","home":-1,"goal":-1,"until":0,"travelled":0,"cargo":Ports.load_of()})
	return s.ships.back()

func _init() -> void:
	survey()
	yard()
	colony()
	trade()
	explore()
	loss()
	print("PASS harbour points, a ship from the slip, an expedition with its colony, trade by sea, a voyage of exploration and a lost harbour")
	quit()

# Ten boards and ten steps make a ship.
func yard() -> void:
	sim=Sim.new()
	sim.begin(144,"village")
	s=sim.s
	assert(sim.Shares.WEIGHTS.board.has("yard"))
	var cell:=Shift.fit(sim,"yard",Sim.Entrances.AUTO)
	var b:Dictionary=s.sites[cell]
	b.stock={}
	assert(Ships.set_mode(sim,cell,true)=="" and valid())
	assert(sim.needs(b)=={"board":1})
	sim.receive(b,{"board":Ships.STEPS})
	assert(run(900,func():return s.ships.size()==1))
	assert(sim.amount(cell,"board")<=6 and s.ships[0].phase=="idle" and b.ships==0)
	assert(Ships.title(s,s.ships[0])=="Fortuna")
	# Half a ship stays on the slip while the yard builds boats.
	sim.receive(b,{"board":4})
	assert(run(900,func():return b.ships==3))
	assert(Ships.set_mode(sim,cell,false)=="" and b.hull==3 and valid())
	var boats:int=sim.total_stock().boat
	assert(run(1200,func():return sim.total_stock().boat>=boats+2))
	assert(Ships.set_mode(sim,cell,true)=="" and b.ships==3 and not b.has("hull") and valid())
	balance()

func colony() -> void:
	start()
	var b:Dictionary=s.sites[home]
	assert(Ports.prepare(sim,G.HOME,"colony")!="" and Ports.prepare(sim,home,"nothing")!="")
	assert(Ports.prepare(sim,home,"colony")=="" and Ports.prepare(sim,home,"colony")!="")
	assert(b.colony.goods==Sim.Book.COST.harbour and sim.amount(home,"board")==36)
	balance()
	# Giving up returns everything.
	assert(Ports.cancel(sim,home,"colony")=="" and sim.amount(home,"board")==40 and valid())
	assert(Ports.prepare(sim,home,"colony")=="")
	# The builders are helpers of this harbour or walk here.
	assert(run(4000,func():return Ports.complete(s,home,"colony")),Ports.gathered(s,home,"colony"))
	assert(Ports.gathered(s,home,"colony").contains("shipyard"))
	var vessel:=ship(home)
	assert(run(200,func():return vessel.phase=="ready"))
	assert(not b.has("colony") and vessel.cargo.goods==Sim.Book.COST.harbour and vessel.cargo.people.size()==Sim.Trades.builders("harbour").size())
	balance()
	var ways:Dictionary=Ships.ways(sim,vessel)
	assert(not ways.is_empty() and home not in ways.values())
	assert(Ships.command(sim,vessel.id,"found")!="" and Ships.command(sim,vessel.id,"sail",home)!="")
	var way:int=ways.keys()[0]
	var goal:int=ways[way]
	assert(Ships.command(sim,vessel.id,"sail",goal)=="" and vessel.phase=="sailing")
	var length:int=vessel.path.size()-1
	var began:int=s.tick
	assert(run(3000,func():return vessel.phase=="ready"))
	assert(vessel.goal==goal and absi(s.tick-began-ceili(length*Ships.EDGE_TICKS))<=1)
	assert(not sim.territory.has(goal) and sim.sees(goal))
	# Sail on, then come back and found the colony.
	assert(Ships.command(sim,vessel.id,"found")=="",Ships.command(sim,vessel.id,"found"))
	assert(vessel.phase=="idle" and s.sites[goal].has("sea") and sim.territory.has(goal) and sim.connected(goal) and not sim.can_ship(home,goal))
	assert(valid())
	balance()
	assert(run(1200,func():return s.sites[goal].ready))
	var c:Dictionary=s.sites[goal]
	assert(G.hub(s,goal) and sim.connected(goal) and c.family.size()==Sim.Trades.builders("harbour").size() and not c.has("crew") and not c.has("sea"))
	assert(not sim.can_ship(home,goal))
	assert(run(400,func():return sim.Residents.helpers(s,goal)>=3))
	assert(s.stores.has(goal))
	colony_at=goal

var colony_at:=-1

func trade() -> void:
	var far:=colony_at
	var vessel:Dictionary=s.ships[0]
	# A woodcutter's hut on the other coast gets its boards by sea.
	var plot:=-1
	for cell in G.within(far,6):
		if sim.can_build(cell,"picket")=="":
			plot=cell
			break
	assert(plot>=0)
	assert(sim.build(plot,"picket")=="")
	# Three soldiers live in the home harbour.
	for i in 3:s.guards[i].station=home
	assert(run(4000,func():return s.sites[plot].ready),"%s %s %s"%[sim.status(plot),s.ships,s.sites[home].get("orders")])
	balance()
	# Its garrison comes across as well.
	assert(run(6000,func():return not sim.Garrison.roster(s,plot).is_empty()),"%s %s"%[s.ships,s.sites[home].get("orders")])
	assert(sim.on_watch(plot)>0)
	assert(run(3000,func():return vessel.phase=="idle" and not s.sites[home].has("quay")))
	# A warehouse that collects a good gets it from the other coast too.
	assert(Houses.toggle(sim,far,"fish",Houses.COLLECT)=="")
	assert(run(4000,func():return sim.amount(far,"fish")>=6))
	assert(Houses.toggle(sim,far,"fish",Houses.COLLECT)=="")
	assert(run(3000,func():return vessel.phase=="idle" and not s.sites[home].has("quay") and not s.sites[home].has("orders")))
	# The full hold.
	s.sites[home].quay={far:Ports.load_of()}
	s.sites[home].quay[far].goods={"stone":50}
	assert(run(200,func():return vessel.phase=="loading"))
	assert(vessel.cargo.goods.stone==Ships.CAPACITY and s.sites[home].quay[far].goods.stone==10)
	assert(run(6000,func():return vessel.phase=="idle" and not s.sites[home].has("quay")))
	assert(sim.amount(far,"stone")>=50)
	balance()

func explore() -> void:
	var vessel:Dictionary=s.ships[0]
	var seen:int=s.sight.size()
	assert(Ports.prepare(sim,home,"explore")=="")
	assert(run(4000,func():return vessel.task=="explore"),Ports.gathered(s,home,"explore"))
	assert(vessel.cargo.people.size()==Ports.SCOUTS)
	assert(run(12000,func():return vessel.phase=="idle"),str(vessel))
	assert(s.sight.size()>seen+200 and vessel.travelled==0)
	for p in s.people.values():assert(p.duty!=Ports.VOYAGE)

func loss() -> void:
	var far:=colony_at
	var vessel:Dictionary=s.ships[0]
	s.sites[home].quay={far:Ports.load_of()}
	s.sites[home].quay[far].goods={"stone":5}
	assert(run(1200,func():return vessel.phase=="sailing"))
	assert(sim.retire(far)=="" and valid())
	# It turns back with its load.
	assert(run(6000,func():return vessel.phase=="idle"))
	balance()
	# With no harbour left a loaded ship waits for a new one.
	assert(Ports.prepare(sim,home,"colony")=="")
	assert(run(4000,func():return vessel.phase=="ready"),Ports.gathered(s,home,"colony"))
	var held:Dictionary=vessel.cargo.duplicate(true)
	assert(sim.retire(home)=="" and valid())
	assert(Ships.command(sim,vessel.id,"home")=="" and vessel.phase=="lost" and valid())
	for i in 50:sim.advance()
	assert(vessel.cargo==held and vessel.phase=="lost" and valid())
	var other:int=Ports.points(s).filter(func(cell):return Ports.plot(sim,cell)>=0)[0]
	plant(other)
	assert(run(6000,func():return vessel.phase=="idle"),str(vessel))
	assert(sim.amount(other,"stone")>=held.goods.stone and s.sites[other].family.size()>=held.people.size())
