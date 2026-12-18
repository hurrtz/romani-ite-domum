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
	# The player staffs a road. A doorstep and a flag take no number.
	assert(posts.quota(sim,step.id,2)!="" and posts.quota(sim,short.id,4)!="" and posts.quota(sim,-1,1)!="")
	assert(posts.quota(sim,short.id,2)=="" and posts.quota(sim,long.id,3)=="")
	assert(step.quota==posts.AUTO and not s.has("posts"))
	sim.request(door,G.HOME,"log")
	sim.advance()
	for lane in [short,long]:
		assert(lane.crew.size()==(2 if lane==short else 3))
		for id in lane.crew:
			var p: Dictionary=s.people[id]
			assert(p.path.front()==p.home and p.path.back()==posts.station(lane) and p.site==posts.station(lane))
			assert(p.phase=="out" and p.role=="Carrier" and not p.tool)
	assert(step.crew.is_empty() and sound(sim))
	for i in 145: sim.advance()
	# A log needs three. The doorstep borrows the road it leaves on.
	assert(posts.host(s,sim.sections,step,s.freight[s.serial-1])==short)
	assert(sim.amount(door,"log")==1 and posts.waiting(s,short).size()==2 and posts.waiting(s,long,halfway).size()==3)
	assert(posts.quota(sim,short.id,3)=="")
	var snapshot:={}
	var roster:={}
	var log_id: int=s.serial-1
	var fetched:=false
	var stayed:=false
	var through:=false
	for i in 500:
		sim.advance()
		if i%40==0: assert(sound(sim))
		if not s.freight.has(log_id): break
		var q: Dictionary=s.freight[log_id]
		if q.runner<0: continue
		var lane: Dictionary=s.carriers[q.runner]
		var crew: Dictionary=posts.of(s,lane.staff[0])
		assert(lane.staff.size()==3)
		for id in lane.staff: assert(id in crew.crew)
		# One order along the road: the lowest seat leads a forward load.
		var seats:=[]
		for id in lane.staff: seats.append(s.people[id].seat)
		assert(seats==([0,1,2] if lane.forward else [2,1,0]))
		for id in lane.staff: assert(s.people[id].site==lane.post and s.people[id].rank==lane.staff.find(id))
		if lane==step:
			# The whole crew of the short road came over to the door.
			fetched=true
			assert(crew==short and lane.post==start)
			if not snapshot: snapshot=s.duplicate(true)
		elif lane==short:
			# It set out again from the flag where the log lay.
			assert(fetched and lane.post==start)
			stayed=true
		else:
			assert(lane==long and crew==long and lane.post==halfway)
			if lane.has("trip"): through=true
		roster[lane.id]=lane.staff.duplicate()
		roster[lane.id].sort()
	assert(roster.size()==3 and fetched and stayed and through and sim.amount(G.HOME,"log")==4)
	assert(roster[short.id]==roster[step.id])
	assert(roster[short.id].all(func(id):return id not in roster[long.id]))
	for lane in [short,long]:
		for id in roster[lane.id]:
			var member: Dictionary=s.people[id]
			assert(member.last_trip.loads[0].order==log_id)
			assert(member.trips==(2 if lane==short else 1))
	var repeat:=Sim.new()
	repeat.restore(snapshot)
	while repeat.s.tick<s.tick: repeat.advance()
	assert(repeat.s==s)
	# Between calls everybody waits beside the middle of the road.
	for i in 80: sim.advance()
	for lane in [short,long]:
		for id in lane.crew:
			assert(s.people[id].phase=="ready" and s.people[id].site==posts.station(lane))
	for pair in [["board",2],["grain",1]]:
		var before: int=s.deliveries
		sim.request(door,G.HOME,pair[0])
		var lifted:=false
		for i in 300:
			sim.advance()
			for lane in s.carriers:
				if lane.loaded:
					assert(lane.staff.size()==pair[1])
					lifted=true
			if s.deliveries>before: break
		assert(lifted and s.deliveries==before+1)
	# A new flag in the middle divides the road and its crew stays.
	var crew: Array=long.crew.duplicate()
	assert(sim.add_flag(halfway)=="" and sound(sim))
	var west: Dictionary=s.carriers[sim.sections.owner[G.edge(middle,halfway)]]
	var east: Dictionary=s.carriers[sim.sections.owner[G.edge(halfway,end)]]
	assert(west.line==[middle,halfway] and east.line==[halfway,end] and west.quota==3 and east.quota==3)
	assert(west.crew+east.crew==crew or east.crew+west.crew==crew)
	for i in 140: sim.advance()
	assert(west.crew.size()==3 and east.crew.size()==3 and sound(sim))
	for lane in [west,east]:
		var seats:={}
		for id in lane.crew:
			var member: Dictionary=s.people[id]
			assert(member.phase=="ready" and member.site==posts.station(lane) and not seats.has(member.seat))
			seats[member.seat]=true
	assert(posts.quota(sim,east.id,0)=="")
	var sent: Array=east.crew.duplicate()
	for i in 140: sim.advance()
	assert(east.crew.is_empty() and west.crew.size()==3 and short.crew==roster[short.id])
	for id in sent: assert(s.people[id].phase=="idle" and not s.people[id].has("rank"))
	for id in west.crew: assert(s.people[id].phase=="ready")
	# With nobody on the last road the goods wait at its flag.
	sim.request(door,G.HOME,"grain")
	for i in 400: sim.advance()
	var waiting: Dictionary=s.freight[s.serial-1]
	assert(waiting.path[waiting.cursor]==halfway and waiting.has("slot") and sound(sim))
	assert(posts.quota(sim,east.id,posts.AUTO)=="")
	var called:=0
	for i in 300:
		sim.advance()
		called=maxi(called,east.crew.size())
	assert(not s.freight.has(s.serial-1) and called==1 and sound(sim))
	print("PASS carriers posted to roads, a doorstep on a borrowed crew, a blocked log, the next load from the same flag, a divided road and exact replay")
	quit()
