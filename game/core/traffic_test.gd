extends SceneTree

const Town=preload("voyage.gd")
const G=Town.G

func _init() -> void:
	exercise(-1,3)
	exercise(1,1)
	exercise(2,2)
	exercise(3,3)
	print("PASS parallel streets bring a junction up to three residents, Auto lends them back, manual staffing stays")
	quit()

func exercise(quota:int, target:int) -> void:
	var sim:=Town.new()
	sim.begin(144,"village")
	var s:=sim.s
	s.freight.clear()
	for b in s.sites.values():
		b.paused=true
		b.stock={}
	s.sites[G.HOME].stock.bread=1
	var gate:=sim.front(G.HOME)
	var post:Dictionary=s.posts[gate]
	assert(sim.Posts.quota(sim,gate,quota)=="")
	for src in [sim.of_kind("house"),sim.of_kind("quarry")]:
		s.sites[src].stock.grain=1
		var key:int=s.serial
		sim.request(src,G.HOME,"grain")
		var q:Dictionary=s.freight[key]
		sim.Relay.pickup(s,q)
		while q.cursor<q.path.size()-3:sim.Relay.pass_edge(sim,q)
		assert(q.path[q.cursor+1]==gate and s.posts.has(q.path[q.cursor]))
		sim.Relay.unload(s,key)
	sim.request(G.HOME,sim.of_kind("lodge"),"bread")
	sim.advance()
	assert(post.crew.size()==target)
	var ids:Array=post.crew.duplicate()
	for id in ids:
		var p:Dictionary=s.people[id]
		assert(p.phase=="out" and p.path.front()==p.home and p.path.back()==gate)
	var concurrent:=0
	for tick in 700:
		sim.advance()
		var in_use:=0
		for p in s.carriers:
			if p.get("post")==gate and p.job>=0:in_use+=1
		concurrent=maxi(concurrent,in_use)
		assert(post.crew.size()<=target)
	assert(s.deliveries==3 and s.freight.is_empty() and concurrent==target)
	assert(sim.amount(G.HOME,"grain")==2)
	if quota<0:
		assert(post.crew.is_empty())
		for id in ids:assert(s.people[id].phase=="idle")
	else:
		assert(sim.Posts.waiting(s,post)==ids)
