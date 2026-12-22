extends SceneTree

const Sim = preload("voyage.gd")
const G = Sim.G
const Disk = preload("../storage/saves.gd")

var sim: Sim
var disk:=Disk.new()
func carry(door: int, limit:=700) -> void:
	var s:=sim.s
	var done: int=s.deliveries
	s.sites[door].stock={"grain":1}
	var key: int=s.serial
	sim.request(door,G.HOME,"grain")
	for i in limit:
		sim.advance()
		if i%50==0: assert(disk.valid({"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0}))
		if not s.freight.has(key): break
	assert(not s.freight.has(key) and s.deliveries==done+1,str([s.freight.keys(),s.deliveries]))

# A Hall serves every section while all of its residents remain available.
func _init() -> void:
	sim=Sim.new()
	sim.begin(144,"shore")
	var s:=sim.s
	for b in s.sites.values(): b.paused=true
	# Flags keep one point between them: two sections run west from the
	# Hall flag and a third turns south from the end flag.
	var start:=G.at(-4,1)
	var middle:=G.at(-2,1)
	var first:=G.at(-3,0)
	var second:=G.at(-5,0)
	assert(sim.pave(G.at(0,1),start)=="")
	assert(sim.add_flag(middle)=="")
	assert(sim.lay_road([start,G.at(-4,2),G.at(-4,3)])=="")
	for door in [[first,G.SIDE+1],[second,G.SIDE+1]]:
		sim.put(door[0],"lodge",true,true,door[1])
		s.sites[door[0]].paused=true
	sim.reindex()
	var posts:=sim.Posts
	var roads: Array=s.carriers.filter(func(lane): return posts.road(s,lane) and lane.line.any(func(cell): return cell in [start,middle]))
	assert(roads.size()==3,str(s.carriers.map(func(lane): return [lane.line.map(func(c): return G.offset(c)),posts.road(s,lane)])))
	for lane in roads: assert(lane.quota==posts.AUTO)
	var population:=sim.population()
	var posted:={}
	sim.advance()
	for lane in s.carriers:
		if not sim.linked.has(lane.line.front()):continue
		# Settlers II: a workshop's own worker sets its goods down at the
		# flag, so a quiet doorstep has nobody on it.
		if not posts.road(s,lane) and not posts.warehouse(s,lane.line.back()):
			assert(lane.crew.is_empty())
			continue
		assert(lane.crew.size()==1,str(lane))
		var worker:Dictionary=s.people[lane.crew[0]]
		assert(worker.hall_hand and worker.home==G.HOME and worker.phase=="out" and worker.path.front()==G.HOME)
		posted[lane.id]=worker.id
	# Carriers are helpers of the Hall: nobody extra, nobody leaves it.
	assert(s.people.size()==population and sim.population()==population)
	var available:=Sim.Hiring.new(s).all
	assert(not available.any(func(id):return id in posted.values()))
	var record:={"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0}
	assert(disk.valid(record))
	var member:Dictionary=s.people[available.front()]
	member.hall_hand=true
	assert(not disk.valid(record))
	member.erase("hall_hand")
	carry(second)
	for i in 360:sim.advance()
	carry(first)
	for i in 375:sim.advance()
	for index in posted:
		var lane:Dictionary=s.carriers[index]
		assert(lane.crew==[posted[index]] and s.people[posted[index]].phase=="ready")
	# Everybody idle stays in the Hall; it raised more helpers meanwhile.
	var idle:=Sim.Hiring.new(s).all
	assert(idle.size()>available.size() and idle.slice(0,available.size())==available)
	assert(disk.valid(record))
	print("PASS Hall helpers carry every road and stay across demand and quiet periods, malformed rolls rejected")
	quit()
