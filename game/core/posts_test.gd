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
	# Flags keep one point between them, so no road joins adjacent flags.
	# A short road has a plot in the middle, a long one two plots.
	var start:=G.at(-4,2)
	var end:=G.at(0,1)
	var door:=G.at(-4,3)
	var middle:=G.at(-2,1)
	var halfway:=G.at(-1,1)
	var bend:=G.at(-4,1)
	assert(sim.lay_road([end,halfway,middle,G.at(-3,1),bend,start])=="")
	assert(sim.add_flag(middle)=="")
	sim.put(door,"lodge",true,true,-G.SIDE)
	s.sites[door].paused=true
	s.sites[door].stock={"log":1,"board":1,"grain":2}
	sim.reindex()
	var posts:=sim.Posts
	var short: Dictionary=s.carriers[sim.sections.owner[G.edge(middle,halfway)]]
	var long: Dictionary=s.carriers[sim.sections.owner[G.edge(start,bend)]]
	var step: Dictionary=s.carriers[sim.sections.owner[G.edge(start,door)]]
	assert(short.line==[middle,halfway,end] and long.line==[middle,G.at(-3,1),bend,start] and step.line==[start,door],str([short.line,long.line,step.line].map(func(l):return l.map(func(c):return G.offset(c)))))
	assert(posts.road(s,short) and posts.road(s,long) and not posts.road(s,step))
	assert(posts.station(short)==halfway and posts.station(long)==G.at(-3,1) and posts.at(sim,halfway)==short.id and posts.at(sim,bend)==long.id)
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
	for lane in [short,long]:assert(lane.crew.size()==1 and s.people[lane.crew[0]].site==posts.station(lane))
	# Settlers II: only a warehouse keeps a porter at its door. The helper
	# called for the odd load at a workshop door goes back into the Hall.
	assert(step.crew.is_empty() and first.phase=="idle" and first.home==G.HOME and sound(sim),str(first))
	print("PASS one carrier on each road and on call at a door for logs, boards and grain, all handoffs, quiet posts and replay")
	quit()
