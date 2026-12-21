extends SceneTree

const Town=preload("voyage.gd")
const G=Town.G
const Sea=Town.Sea
const Disk=preload("../storage/saves.gd")
var disk:=Disk.new()
var sim:=Town.new()
# Shore flags on the coast east of the Hall; the buildings behind them
# stand on points that do not touch water (Settlers II).
var a:=G.at(5,-1)
var b:=G.at(6,2)

func valid(state:Dictionary) -> bool:
	return disk.valid({"version":Disk.VERSION,"state":state,"center":Vector2.ZERO,"zoom":1.0})

func _init() -> void:
	sim.begin_free(144,"shore")
	var s:=sim.s
	var home:=sim.front(G.HOME)
	var quay:=a-1
	var hut:=b-1
	assert(not Sea.can_launch(sim,home) and not Sea.extend(sim,[home],b))
	assert(not Sea.wet(s,G.at(5,0)))
	# Water beyond the claimed land is not open for boats.
	assert(Sea.wet(s,G.at(13,0)) and not Sea.open(sim,G.at(13,0)))
	# Two dry points never make a boat edge.
	assert(s.land.has(a-1) and not Sea.edge(s,a,a-1))
	assert(sim.build(quay,"well",false,1)=="")
	assert(Sea.can_launch(sim,a))
	var turn:=Sea.extend(sim,[a],G.at(6,0))
	var path:=Sea.extend(sim,turn,b)
	assert(path.slice(0,turn.size())==turn and path.size()>=4)
	assert(Sea.lay(sim,turn)!="" and Sea.lay(sim,[a,b])!="")
	assert(Sea.lay(sim,[a,quay,b])!="" and not s.links and not s.markers.has(b))
	assert(Sea.lay(sim,path)=="" and s.markers.has(b))
	assert(sim.add_flag(path[1])!="")
	# Open sea leaves room for another crossing, never over this one.
	var again:=Sea.extend(sim,[a],b)
	for n in path.slice(1,-1):assert(n not in again)
	assert(Sea.lay(sim,path)!="" and sim.sections.ferries.size()==1)
	assert(sim.build(hut,"well",false,1)=="")
	for cell in [quay,hut]:
		s.sites[cell].ready=true
		s.sites[cell].paused=true
	assert(sim.pave(home,a)=="" and not sim.connected(hut))
	assert(sim.route(quay,hut).is_empty())
	assert(sim.pave(home,b)=="")
	var walk:=sim.route(quay,hut)
	assert(walk.size()>path.size()+2 and walk.all(func(n):return s.land.has(n)))
	assert(sim.shipment(quay,hut).path==[quay]+path+[hut])
	assert(valid(s))
	for bad in ["road","flag","pavement","marker"]:
		var broken:=s.duplicate(true)
		match bad:
			"road":broken.roads[path[2]]=true
			"flag":broken.markers[path[2]]=true
			"pavement":broken.paving[G.edge(path[2],path[3])]=true
			"marker":broken.carriers[sim.sections.ferries.keys()[0]].erase("boat")
		assert(not valid(broken))
	for forward in [true,false]:
		deliver(quay if forward else hut,hut if forward else quay,path)
	print("PASS two dry shore flags, six wet faces, drafts, saved rowing, two-way freight, land-only walks and a loaded boat returning after closure")
	quit()

func deliver(from:int,to:int,path:Array) -> void:
	var s:=sim.s
	var lane:Dictionary=s.carriers[sim.sections.ferries.keys()[0]]
	assert(lane.boat and Town.PackTrains.capacity(s,lane)==0)
	assert(sim.amount(to,"grain")==0)
	s.sites[from].stock.grain=1
	sim.request(from,to,"grain")
	var replay:=Town.new()
	replay.restore(bytes_to_var(var_to_bytes(s)))
	var tested:=false
	var landed:=false
	for i in 420:
		sim.advance()
		replay.advance()
		assert(s==replay.s and valid(s))
		if s.freight.is_empty():break
		if lane.loaded and lane.position>1.5 and lane.position<3. and not tested:
			tested=true
			rescue(s,lane,path)
		if tested and not lane.loaded:
			var q:Dictionary=s.freight.values()[0]
			if q.path[q.cursor]==sim.front(to):landed=true
	assert(tested and landed and sim.amount(to,"grain")==1 and not s.freight)
	assert(not lane.has("pack") and not lane.has("use") and s.mules.all(func(m):return m.phase=="idle"))

func rescue(s:Dictionary,lane:Dictionary,path:Array) -> void:
	var copy:=Town.new()
	copy.restore(bytes_to_var(var_to_bytes(s)))
	var id:int=lane.crew[0]
	var before:=G.point(lane.line,lane.position)
	var total:int=sim.total_stock().grain
	assert(copy.remove_road(path[2])=="" and not copy.sections.ferries)
	assert(copy.s.markers.has_all([a,b]) and valid(copy.s))
	var p:Dictionary=copy.s.people[id]
	# Settlers II: the ware in the boat is lost with the crossing.
	assert(p.phase=="back" and p.row_to==path.size()-1 and not p.has("rescued"))
	total-=1
	assert(copy.total_stock().grain==total)
	assert(G.point(p.path,p.position).distance_to(before)<.001)
	var replay:=Town.new()
	replay.restore(bytes_to_var(var_to_bytes(copy.s)))
	for i in 280:
		copy.advance()
		replay.advance()
		assert(copy.s==replay.s and copy.total_stock().grain==total)
		if i%10==0:assert(valid(copy.s))
		if copy.s.people[id].phase=="idle":break
	# The rower comes ashore and stays on as a helper in the Hall.
	assert(copy.s.people[id].phase=="idle" and copy.s.people[id].home==G.HOME and valid(copy.s))
