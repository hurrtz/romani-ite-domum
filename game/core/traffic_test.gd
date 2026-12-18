extends SceneTree

const Town=preload("voyage.gd")
const G=Town.G

func _init() -> void:
	exercise(-1,1,2)
	exercise(1,1,2)
	exercise(2,2,3)
	exercise(3,3,3)
	print("PASS two roads at one junction work at once with their own crews, Auto lends them back, manual staffing stays")
	quit()

# Two roads meet at the Hall's gate. A load waits at the far flag of
# each and a third leaves the Hall along one of them.
func exercise(quota:int, each:int, together:int) -> void:
	var sim:=Town.new()
	sim.begin(144,"village")
	var s:=sim.s
	var posts:=sim.Posts
	s.freight.clear()
	for b in s.sites.values():
		b.paused=true
		b.stock={}
	s.sites[G.HOME].stock.bread=1
	var gate:=sim.front(G.HOME)
	var roads:=[]
	var lanes:=[]
	for index in sim.sections.ends[gate]:
		lanes.append(s.carriers[index])
		if posts.road(s,s.carriers[index]):
			roads.append(s.carriers[index])
			assert(posts.quota(sim,index,quota)=="")
	assert(roads.size()==2 and lanes.size()==3)
	for src in [sim.of_kind("house"),sim.of_kind("quarry")]:
		s.sites[src].stock.grain=1
		var key:int=s.serial
		sim.request(src,G.HOME,"grain")
		var q:Dictionary=s.freight[key]
		sim.Relay.pickup(s,q)
		while q.cursor<q.path.size()-3:sim.Relay.pass_edge(sim,q)
		assert(q.path[q.cursor+1]==gate and s.markers.has(q.path[q.cursor]))
		sim.Relay.unload(s,key)
	sim.request(G.HOME,sim.of_kind("lodge"),"bread")
	sim.advance()
	var ids:=[]
	for road in roads:
		assert(road.crew.size()==each)
		for id in road.crew:
			var p:Dictionary=s.people[id]
			assert(p.phase=="out" and p.path.front()==p.home and road.line.has(p.path.back()))
			ids.append(id)
	var concurrent:=0
	for tick in 700:
		sim.advance()
		var in_use:=0
		for p in lanes:
			if p.job>=0:in_use+=1
		concurrent=maxi(concurrent,in_use)
		for road in roads:assert(road.crew.size()<=each)
	assert(s.deliveries==3 and s.freight.is_empty() and concurrent==together,str([s.deliveries,concurrent]))
	assert(sim.amount(G.HOME,"grain")==2)
	for road in roads:
		if quota<0:
			assert(road.crew.is_empty())
		else:
			assert(posts.waiting(s,road,posts.station(road)).size()==each)
	if quota<0:
		for id in ids:assert(s.people[id].phase=="idle")
