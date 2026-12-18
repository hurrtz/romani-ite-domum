extends SceneTree

const Sim = preload("voyage.gd")
const Crews = preload("../tests/crews.gd")
const G = Sim.G
const Posts=Sim.Posts
const Disk=preload("../storage/saves.gd")

func _init() -> void:
	var sim:=Sim.new()
	sim.begin(144,"shore")
	var s:=sim.s
	for b in s.sites.values(): b.paused=true
	var start:=G.at(-3,1)
	var fork:=G.at(-1,1)
	var end:=G.at(0,1)
	var spur:=G.at(-1,3)
	var door:=G.at(-3,0)
	assert(sim.pave(start,end)=="" and sim.pave(fork,spur)=="")
	assert(sim.sections.flags.size()==5)
	assert(not s.markers.has(G.at(-2,1)) and not s.markers.has(G.at(-1,2)))
	sim.put(door,"lodge",true)
	s.sites[door].paused=true
	sim.reindex()
	var preview:=sim.Roadworks.plan(sim,{fork:true})
	assert(preview.disconnected.keys()==[door] and preview.cells.size()==3 and preview.lines.size()==3)
	assert(preview.cells.has_all([fork,G.at(-2,1),G.at(-1,2)]))
	# Three on the road with the door, for its log. Two on the others at
	# the fork and one beyond.
	assert(Crews.around(sim,end,1)=="" and Crews.around(sim,fork,2)=="" and Crews.around(sim,start,3)=="")
	var edge:=G.edge(start,start+1)
	s.fortified[edge]=true
	s.sites[G.HOME].stock.harness=1
	sim.Relay.harness(sim)
	var mule: Dictionary=s.mules[0]
	assert(mule.phase=="out" and mule.path.front()==G.HOME and mule.path.back()==G.at(-2,1) and mule.tack)
	for i in 145: sim.advance()
	assert(mule.phase=="ready" and s.mules[1].phase=="idle")
	var released: Array=Crews.at(sim,fork)
	assert(released.size()==7)
	s.sites[door].stock={"log":1}
	var key: int=s.serial
	sim.request(door,G.HOME,"log")
	var moving:=false
	for i in 165:
		sim.advance()
		if not s.freight.has(key): break
		var q: Dictionary=s.freight[key]
		if q.runner<0: continue
		var lane: Dictionary=s.carriers[q.runner]
		if lane.loaded and lane.has("pack") and lane.velocity:
			assert(mule.phase=="carry" and lane.staff.size()==1)
			moving=true
			break
	assert(moving)
	s.sites[door].stock.log+=1
	sim.request(door,G.HOME,"log")
	assert(sim.remove_road(fork)=="")
	assert(s.has("cuts") and s.freight.has(key) and not s.freight.has(key+1))
	assert(sim.amount(door,"log")==1)
	var replay:=Sim.new()
	var disk:=Disk.new()
	var job:={"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0}
	assert(disk.valid(job))
	replay.restore(bytes_to_var(var_to_bytes(s)))
	var seen:={}
	var mounted:=false
	var mid_return:=false
	for i in 260:
		sim.advance()
		replay.advance()
		assert(s==replay.s)
		assert(disk.valid(job),str(["broken route",s.tick]))
		if not sim.closing: break
		assert(s.markers.has(fork) and s.fortified.has(edge))
		for id in released:
			var resident:Dictionary=s.people[id]
			if resident.phase=="back":
				seen[id]=true
				assert(resident.path.back()==resident.home)
		if mule.phase=="back":
			mounted=true
			assert(mule.path.back()==G.HOME and mule.tack)
			if not mid_return:
				mid_return=true
				var broken:Dictionary=job.duplicate(true)
				var path:Array=broken.state.mules[mule.id].path
				# Adjacent dry ground but never a street.
				path.insert(1,spur-G.SIDE)
				assert(not disk.valid(broken))
				replay=Sim.new()
				replay.restore(bytes_to_var(var_to_bytes(s)))
	assert(seen.size()==released.size() and mounted and mid_return)
	assert(s==replay.s)
	assert(not sim.closing and not sim.connected(door) and not s.markers.has(fork))
	assert(s.markers.has_all([start,end,spur]) and not s.roads.has(start+1) and not s.roads.has(spur-G.SIDE))
	assert(not s.fortified.has(edge) and sim.total_stock().log==5)
	assert(sim.amount(G.HOME,"log")==4 and sim.amount(door,"log")==1)
	assert(mule.phase=="idle" and mule.tack)
	for id in released:
		assert(s.people[id].phase=="idle")
	var returning:=Sim.new()
	assert(disk.valid(job))
	returning.restore(bytes_to_var(var_to_bytes(s)))
	for i in 150:
		sim.advance()
		returning.advance()
	assert(s==returning.s and mule.phase=="idle" and mule.tack)
	for id in released: assert(s.people[id].phase=="idle")
	assert(sim.pave(start,end)=="" and sim.connected(door))
	assert(not sim.sections.flags.has(fork))
	assert(Crews.around(sim,end,3)=="")
	for i in 200:
		sim.advance()
		if sim.amount(G.HOME,"log")==5: break
	assert(sim.amount(G.HOME,"log")==5 and sim.total_stock().log==5)
	assert(sim.add_flag(G.at(-3,2))=="")
	assert(sim.remove_road(G.at(-3,2))=="" and s.markers.has(start))
	salvage()
	print("PASS three-way demolition, cancelled reservation, last load home, seven residents and a saddled mule return, retiring a busy door, reconnect and exact replay")
	quit()

func salvage() -> void:
	var sim:=Sim.new()
	sim.begin(144,"shore")
	var s:=sim.s
	for b in s.sites.values(): b.paused=true
	var source:=G.at(-3,0)
	var front:=G.at(-3,1)
	assert(sim.pave(front,G.at(0,1))=="")
	sim.put(source,"well",false)
	s.sites[source].stock.grain=1
	s.sites[source].paused=true
	sim.reindex()
	s.fortified[G.edge(source,front)]=true
	assert(Crews.around(sim,front,1)=="")
	for i in 150: sim.advance()
	var p: Dictionary=s.carriers[sim.sections.owner[G.edge(source,front)]]
	assert(p.mule and sim.retire(source)=="")
	var animal: Dictionary=s.mules[p.pack]
	# A worksite can lose its final parcel on the same tick its
	# section crew is still putting it down at the door flag.
	var served:=false
	for i in 180:
		sim.advance()
		if p.has("staff") and p.job<0:
			served=true
			assert(s.sites.has(source))
		if not s.sites.has(source): break
	assert(served and not s.sites.has(source) and not p.has("staff") and not p.has("pack"))
	assert(animal.phase in ["back","idle"])
	for i in 70: sim.advance()
	assert(animal.phase=="idle")
