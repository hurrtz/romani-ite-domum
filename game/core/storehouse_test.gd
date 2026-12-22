extends SceneTree

const Sim = preload("voyage.gd")
const G = Sim.G
const Houses = Sim.Warehouses
const Disk = preload("../storage/saves.gd")

var sim
var s: Dictionary
var bin := G.at(-6,0)

func valid() -> bool:
	return Disk.new().valid({"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0})

func total(good:String) -> int:
	return sim.total_stock()[good]

func run(ticks:int, done:=Callable()) -> int:
	for i in ticks:
		sim.advance()
		if i%25==0:assert(valid(),"%d ticks"%i)
		if done.is_valid() and done.call():
			assert(valid())
			return i
	assert(valid())
	return ticks

func start() -> void:
	sim=Sim.new()
	sim.begin(144,"shore")
	assert(sim.pave(G.at(0,1),G.at(-5,1))=="")
	s=sim.s

func _init() -> void:
	start()
	# A storehouse needs no keeper: it opens as soon as it stands.
	assert(sim.build(bin,"store")=="" and not G.hub(s,bin))
	run(2500,func():return s.sites[bin].ready)
	assert(G.hub(s,bin) and G.hubs(s)==[G.HOME,bin] and s.stores==[bin] and sim.Assignments.jobs(s.sites[bin]).is_empty())
	var b:Dictionary=s.sites[bin]
	# It raises helpers of its own.
	run(200,func():return sim.Residents.helpers(s,bin)>=3)
	assert(sim.Residents.helpers(s,bin)>=3)
	collect()
	stop()
	send()
	people()
	supply()
	tools()
	down()
	apart(false)
	apart(true)
	print("PASS storehouse opens without a keeper, raises helpers, collects, refuses and sends out goods and people, supplies sites, keeps its part of town going when cut off and is torn down")
	quit()

func collect() -> void:
	var boards:=total("board")
	assert(sim.amount(bin,"board")==0 and sim.amount(G.HOME,"board")>12)
	assert(Houses.toggle(sim,G.at(-3,0),"board",Houses.COLLECT)!="")
	assert(Houses.toggle(sim,bin,"nothing",Houses.COLLECT)!="")
	assert(Houses.toggle(sim,bin,"board",Houses.COLLECT)=="")
	run(3000,func():return sim.amount(bin,"board")>=12)
	assert(sim.amount(bin,"board")>=12 and total("board")==boards)
	# Collecting stands alone. Asking twice clears it.
	assert(Houses.toggle(sim,bin,"board",Houses.COLLECT)=="" and not s.sites[bin].has("rules"))
	Houses.toggle(sim,bin,"board",Houses.STOP)
	Houses.toggle(sim,bin,"board",Houses.SEND)
	assert(Houses.rule(s,bin,"board")==Houses.STOP|Houses.SEND and valid())
	Houses.toggle(sim,bin,"board",Houses.COLLECT)
	assert(Houses.rule(s,bin,"board")==Houses.COLLECT and valid())
	Houses.toggle(sim,bin,"board",Houses.COLLECT)
	run(600,func():return s.freight.is_empty())

func stop() -> void:
	# A good without a buyer goes to the nearest warehouse that takes it.
	var flag:int=sim.front(bin)
	assert(Houses.keep(sim,flag,"log")==bin)
	Houses.toggle(sim,bin,"log",Houses.STOP)
	assert(Houses.keep(sim,flag,"log")==G.HOME)
	Houses.toggle(sim,G.HOME,"log",Houses.STOP)
	assert(Houses.keep(sim,flag,"log")<0)
	Houses.toggle(sim,G.HOME,"log",Houses.STOP)
	Houses.toggle(sim,G.HOME,"log",Houses.COLLECT)
	Houses.toggle(sim,bin,"log",Houses.STOP)
	assert(Houses.keep(sim,flag,"log")==G.HOME)
	Houses.toggle(sim,G.HOME,"log",Houses.COLLECT)
	assert(Houses.keep(sim,flag,"log")==bin)
	# Select all switches everything on, and off again once all are on.
	var goods:=Sim.Book.GOODS.keys()
	Houses.toggle(sim,bin,"log",Houses.STOP)
	assert(Houses.toggle_all(sim,bin,goods,Houses.STOP)=="")
	assert(goods.all(func(good):return Houses.rule(s,bin,good)==Houses.STOP) and valid())
	Houses.toggle_all(sim,bin,goods,Houses.STOP)
	assert(not s.sites[bin].has("rules"))

func send() -> void:
	var boards:=total("board")
	Houses.toggle(sim,bin,"board",Houses.SEND)
	run(3000,func():return sim.amount(bin,"board")==0 and s.freight.is_empty())
	assert(sim.amount(bin,"board")==0 and s.freight.is_empty() and total("board")==boards)
	Houses.toggle(sim,bin,"board",Houses.SEND)

func people() -> void:
	# Trained people, soldiers, helpers and donkeys live where they are wanted.
	var smith:Dictionary=s.people[s.sites[G.HOME].family.filter(func(id):return s.people[id].phase=="idle").front()]
	smith.trade="Smith"
	smith.tool="tongs"
	s.equipment.tongs-=1
	var trade:=Houses.JOB+"Smith"
	assert(Houses.toggle(sim,bin,trade,Houses.COLLECT)=="")
	run(600,func():return smith.home==bin and smith.phase=="idle")
	assert(smith.home==bin and smith.phase=="idle" and smith.trade=="Smith" and smith.id in s.sites[bin].family)
	Houses.toggle(sim,bin,trade,Houses.SEND)
	run(600,func():return smith.home==G.HOME and smith.phase=="idle")
	assert(smith.home==G.HOME and smith.phase=="idle" and smith.id not in s.sites[bin].family)
	for key in [Houses.SOLDIER,Houses.DONKEY,Houses.HELPER]:
		s.sites[bin].erase("rules")
		var had:int=Houses.at_home(s,bin,key).size()
		assert(Houses.toggle(sim,bin,key,Houses.COLLECT)=="")
		run(900,func():return Houses.at_home(s,bin,key).size()>=had+4)
		assert(Houses.at_home(s,bin,key).size()>=had+4,key)
	s.sites[bin].erase("rules")
	run(300)

func supply() -> void:
	# A site takes its materials and its crew from the nearer storehouse.
	s.sites[G.HOME].stock.board-=6
	s.sites[bin].stock.board=6
	s.sites[G.HOME].stock.stone-=4
	s.sites[bin].stock.stone=4
	var plots:Array=sim.territory.keys().filter(func(n):return sim.can_build(n,"lookout")=="")
	plots.sort_custom(func(a,b):return G.hops(a,bin)<G.hops(b,bin))
	var site:int=plots.front()
	assert(sim.build(site,"lookout")=="")
	assert(sim.source_for(site,"board")==bin)
	run(3000,func():return s.sites[site].ready)
	assert(s.sites[site].ready and sim.amount(bin,"board")<6)

# A tool goes to the nearer storehouse and joins the common stock. An
# island saved while it is on its way opens again.
func tools() -> void:
	var plots:Array=sim.territory.keys().filter(func(n):return sim.can_build(n,"toolwright")=="")
	plots.sort_custom(func(a,b):return G.hops(a,bin)<G.hops(b,bin))
	var shop:int=plots.front()
	assert(sim.build(shop,"toolwright")=="")
	run(4000,func():return s.sites[shop].ready and sim.Assignments.ready(s.sites[shop]))
	s.sites[shop].paused=true
	run(60)
	s.sites[shop].stock["kit/mallet"]=1
	var mallets:int=s.equipment.mallet
	run(2,func():return s.freight.values().any(func(q):return q.good=="kit/mallet"))
	var trip:Array=s.freight.values().filter(func(q):return q.good=="kit/mallet")
	assert(trip.size()==1 and trip[0].to==bin,str(trip))
	run(1500,func():return s.equipment.mallet>mallets)
	assert(s.equipment.mallet==mallets+1)

func down() -> void:
	# Everybody moves on to the Hall when it comes down. The goods inside
	# burn, as in Settlers II (RttR nobBaseWarehouse.cpp:101).
	Houses.toggle(sim,bin,"board",Houses.COLLECT)
	run(40)
	var count:int=s.people.size()
	var goods:Dictionary=sim.total_stock()
	var burnt:Dictionary=s.sites[bin].stock.duplicate()
	assert(burnt.values().any(func(n):return n>0))
	# A load already in the hands of a carrier may still end up inside.
	for q in s.freight.values():
		if q.to==bin and q.aboard and q.runner>=0:burnt[q.good]=burnt.get(q.good,0)+1
	assert(sim.retire(bin)=="" and not G.hub(s,bin) and valid())
	assert(s.people.values().all(func(p):return p.home!=bin) and s.guards.all(func(g):return g.station!=bin))
	run(4000,func():return not s.sites.has(bin))
	assert(not s.sites.has(bin) and not s.has("stores"))
	run(1500,func():return s.freight.is_empty())
	assert(s.people.size()>=count and s.people.values().all(func(p):return s.sites.has(p.home)))
	for good in goods:assert(total(good)>=goods[good]-burnt.get(good,0),good)
	assert(burnt.keys().any(func(good):return burnt[good]>0 and total(good)<goods[good]))

# The road between the Hall and the storehouse is cut. Each side goes on
# with its own goods and people, and joins up again or loses its store.
func apart(lost:bool) -> void:
	start()
	sim.put(bin,"store",true,true)
	sim.reindex()
	var b:Dictionary=s.sites[bin]
	for good in ["board","stone"]:
		s.sites[G.HOME].stock[good]-=12
		b.stock[good]=12
	run(400)
	assert(sim.Residents.helpers(s,bin)>=8)
	var goods:Dictionary=sim.total_stock()
	assert(sim.pave(G.at(-5,1),G.at(-4,3))=="")
	run(200)
	var cut:=G.at(-3,1)
	assert(sim.remove_road(cut,true)=="" and valid())
	assert(sim.connected(bin) and sim.journey(bin,G.HOME).path.is_empty() and G.hub(s,bin))
	run(100)
	# Whoever still walked on the lost road has a home that knows them.
	for hub in G.hubs(s):
		for id in s.sites[hub].family:assert(s.people[id].home==hub)
	if lost:
		var flag:int=sim.front(bin)
		assert(sim.retire(bin)=="" and not sim.linked.has(flag))
		assert(valid())
		run(4000,func():return not s.sites.has(bin))
		assert(not s.sites.has(bin) and s.people.values().all(func(p):return p.home==G.HOME))
		run(1500,func():return s.people.values().all(func(p):return p.phase!="back"))
		assert(s.people.values().all(func(p):return p.phase!="back") and total("stone")<goods.stone)
		return
	var plots:Array=sim.territory.keys().filter(func(n):return G.hops(n,bin)<5 and sim.can_build(n,"lookout")=="")
	plots.sort_custom(func(a,c):return G.hops(a,bin)<G.hops(c,bin))
	var site:=-1
	for plot in plots:
		if sim.build(plot,"lookout")!="":continue
		if sim.connected(plot) and not sim.journey(bin,plot).path.is_empty():
			site=plot
			break
		sim.retire(plot)
	assert(site>=0)
	run(3000,func():return s.sites[site].ready)
	assert(s.sites[site].ready and b.stock.board<12)
	assert(sim.pave(G.at(-5,1),G.at(0,1))=="")
	assert(not sim.journey(bin,G.HOME).path.is_empty())
	run(600)
	assert(total("stone")<=goods.stone)
