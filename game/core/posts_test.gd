extends SceneTree

const Sim = preload("voyage.gd")
const G = Sim.G
const Disk = preload("../storage/saves.gd")

func sound(sim) -> bool:
	return Disk.new().valid({"version":Disk.VERSION,"state":sim.s,"center":Vector2.ZERO,"zoom":1.0})

func _init() -> void:
	var sim:=Sim.new()
	sim.begin(144,"shore")
	var s:=sim.s
	for b in s.sites.values(): b.paused=true
	var start:=G.at(-3,1)
	var end:=G.at(0,1)
	var door:=G.at(-3,0)
	var middle:=G.at(-2,1)
	var halfway:=G.at(-1,1)
	assert(sim.pave(start,end)=="")
	assert(sim.add_flag(middle)=="")
	sim.put(door,"lodge",true)
	s.sites[door].paused=true
	s.sites[door].stock={"log":1,"board":1,"grain":2}
	sim.reindex()
	var posts:=sim.Posts
	# Two roads: one between adjacent flags, one with a plot in the middle.
	var short: Dictionary=s.carriers[sim.sections.owner[G.edge(start,middle)]]
	var long: Dictionary=s.carriers[sim.sections.owner[G.edge(middle,halfway)]]
	var step: Dictionary=s.carriers[sim.sections.owner[G.edge(start,door)]]
	assert(short.line==[start,middle] and long.line==[middle,halfway,end] and step.line==[start,door])
	assert(posts.road(s,short) and posts.road(s,long) and not posts.road(s,step))
	assert(posts.station(short)==start and posts.station(long)==halfway and posts.at(sim,halfway)==long.id)
	assert(posts.at(sim,start)<0 and posts.at(sim,door)<0)
	assert(not s.has("posts") and sound(sim))
	var freight:=sim.total_stock()
	for good in ["log","board","grain","grain"]:sim.request(door,G.HOME,good)
	sim.advance()
	assert(step.crew.size()==1 and short.crew.size()==1 and long.crew.size()==1)
	var first:Dictionary=s.people[step.crew[0]]
	assert(first.path.front()==first.home and first.path.back()==start and first.phase=="out" and first.role=="Carrier" and not first.tool)
	var seen:={}
	var snapshot:={}
	for i in 800:
		sim.advance()
		if i%10==0:assert(sound(sim) and sim.total_stock()==freight)
		for lane in [short,long,step]:
			assert(lane.crew.size()<=1 and lane.need<=1 and not lane.mule)
			if not lane.has("staff"):continue
			assert(lane.staff==lane.crew and lane.staff.size()==1)
			var id:int=lane.staff[0]
			assert(posts.of(s,id)==lane and s.people[id].phase=="carry")
			if lane.loaded:
				var good:String=s.freight[lane.job].good
				seen[[lane.id,good]]=true
				if lane==short and good=="log" and not snapshot:snapshot=s.duplicate(true)
		if s.deliveries==4:break
	assert(seen.size()==9 and snapshot and not s.freight and s.handoffs==8)
	var copy:=Sim.new()
	copy.restore(snapshot)
	while copy.s.tick<s.tick:copy.advance()
	assert(copy.s==s)
	for i in 335:sim.advance()
	for lane in [short,long,step]:assert(lane.crew.size()==1 and s.people[lane.crew[0]].site==posts.station(lane))
	assert(first.phase=="ready" and first.id==step.crew[0] and sound(sim))
	print("PASS one carrier on each road and door for logs, boards and grain, all handoffs, quiet posts and replay")
	quit()
