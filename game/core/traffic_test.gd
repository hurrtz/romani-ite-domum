extends SceneTree

const Town=preload("voyage.gd")
const G=Town.G

func _init() -> void:
	exercise()
	print("PASS two flag roads and a doorstep work concurrently with three different residents, then return them home")
	quit()

# Three roads meet at the Hall's gate. A load waits at the far flag of
# two of them and a third leaves the Hall along one of them.
func exercise() -> void:
	var sim:=Town.new()
	sim.begin(144,"village")
	var s:=sim.s
	var posts:=sim.Posts
	# No cottage ends the southern street any more: a well stands at its
	# far flag instead.
	var south:=G.at(0,3)
	var well:=-1
	for d in G.STEPS:
		if sim.can_build(south-d,"well",false,d)=="":
			well=south-d
			assert(sim.build(well,"well",false,d)=="")
			break
	s.sites[well].ready=true
	sim.reindex()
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
	assert(roads.size()==3 and lanes.size()==4)
	# Call the door carrier first so the two inbound carriers can still
	# be on the road when the bread leaves the Hall. A late call must
	# wait until the first direct delivery has cleared the doorway.
	sim.request(G.HOME,sim.of_kind("lodge"),"bread")
	for src in [well,sim.of_kind("quarry")]:
		s.sites[src].stock.grain=1
		var key:int=s.serial
		sim.request(src,G.HOME,"grain")
		var q:Dictionary=s.freight[key]
		sim.Relay.pickup(s,q)
		# Flags stand two edges apart, so the last section is two links.
		while q.cursor<q.path.size()-4:sim.Relay.pass_edge(sim,q)
		assert(q.path[q.cursor+2]==gate and s.markers.has(q.path[q.cursor]))
		sim.Relay.unload(s,key)
	sim.advance()
	var ids:=[]
	for road in roads:
		assert(road.crew.size()==1)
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
		for road in roads:assert(road.crew.size()<=1)
	assert(s.deliveries==3 and s.freight.is_empty() and concurrent==3,str([s.deliveries,concurrent]))
	assert(sim.amount(G.HOME,"grain")==2)
	for road in roads:
		assert(road.crew.size()==1 and road.crew[0] in ids)
	for id in ids:assert(s.people[id].phase=="ready" and s.people[id].hall_hand)
