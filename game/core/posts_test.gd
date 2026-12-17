extends SceneTree

const Sim = preload("voyage.gd")
const G = Sim.G

func _init() -> void:
	var sim:=Sim.new()
	sim.begin(144,"shore")
	var s:=sim.s
	for b in s.sites.values(): b.paused=true
	var start:=G.at(-3,1)
	var end:=G.at(0,1)
	var door:=G.at(-3,0)
	var middle:=G.at(-2,1)
	assert(sim.pave(start,end)=="")
	assert(sim.toggle_flag(middle)=="")
	sim.put(door,"lodge",true)
	s.sites[door].paused=true
	s.sites[door].stock={"log":1,"board":1,"grain":1}
	sim.reindex()
	var posts:=sim.Posts
	assert(posts.quota(sim,door,2)!="" and posts.quota(sim,start,4)!="")
	assert(posts.quota(sim,start,2)=="" and posts.quota(sim,middle,3)=="" and posts.quota(sim,end,3)=="")
	sim.request(door,G.HOME,"log")
	sim.advance()
	for r in [start,middle,end]:
		var post: Dictionary=s.posts[r]
		assert(post.crew.size()==(2 if r==start else 3))
		for id in post.crew:
			var p: Dictionary=s.people[id]
			assert(p.path.front()==p.home and p.path.back()==r and p.phase=="out" and p.role=="Carrier" and not p.tool)
	for i in 145: sim.advance()
	assert(sim.amount(door,"log")==1 and posts.waiting(s,s.posts[start]).size()==2)
	assert(posts.quota(sim,start,3)=="")
	var snapshot:={}
	var roster:={}
	var log_id: int=s.serial-1
	var crossed:=false
	var retreat:=false
	for i in 400:
		sim.advance()
		if not s.freight.has(log_id): break
		var q: Dictionary=s.freight[log_id]
		if q.runner<0: continue
		var lane: Dictionary=s.carriers[q.runner]
		assert(lane.staff.size()==3 and lane.staff==s.posts[lane.post].crew)
		if lane.post==start and not snapshot:
			snapshot=s.duplicate(true)
		roster[lane.post]=lane.staff.duplicate()
		if lane.post==middle:
			assert(lane.line.has(middle) and lane.line.has(start))
			if not lane.loaded and lane.velocity!=0.0:
				crossed=true
				assert(sim.Relay.FlagStore.grounded(s,q) and q.path[q.cursor]==start)
				assert(roster[start].all(func(id):return s.people[id].phase=="ready"))
			if lane.loaded and lane.velocity!=0.0 and crossed:
				retreat=true
	assert(roster.size()==3 and crossed and retreat and sim.amount(G.HOME,"log")==4)
	assert(roster[start].all(func(id):return id not in roster[middle] and id not in roster[end]))
	for cell in roster:
		for id in roster[cell]:
			var member: Dictionary=s.people[id]
			assert(member.last_trip.loads[0].order==log_id)
			assert(member.trips==(2 if cell==end else 1))
	var repeat:=Sim.new()
	repeat.restore(snapshot)
	while repeat.s.tick<s.tick: repeat.advance()
	assert(repeat.s==s)
	for pair in [["board",2],["grain",1]]:
		var before: int=s.deliveries
		sim.request(door,G.HOME,pair[0])
		var lifted:=false
		for i in 240:
			sim.advance()
			for lane in s.carriers:
				if lane.loaded:
					assert(lane.staff.size()==pair[1])
					lifted=true
			if s.deliveries>before: break
		assert(lifted and s.deliveries==before+1)
	assert(posts.quota(sim,end,0)=="")
	for i in 140: sim.advance()
	assert(s.posts[end].crew.is_empty() and s.posts[middle].crew==roster[middle])
	for id in roster[end]: assert(s.people[id].phase=="idle")
	for id in roster[middle]: assert(s.people[id].phase=="ready")
	print("PASS chosen quotas, eight real walks from home, a blocked log, three distinct teams, empty approaches, lighter goods and exact replay")
	quit()
