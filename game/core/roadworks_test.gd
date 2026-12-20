extends SceneTree

const Sim = preload("voyage.gd")
const Crews = preload("../tests/crews.gd")
const G = Sim.G
const Posts=Sim.Posts
const Disk=preload("../storage/saves.gd")

func spacing() -> void:
	var sim:=Sim.new()
	sim.begin_free(144,"shore")
	var flag:=sim.front(G.HOME)
	var track:=[flag,flag-1,flag-2,flag-3,flag-4]
	for n in track:sim.s.land[n]=""
	sim.refresh_land()
	assert(not sim.lay_road(track.slice(1)).is_empty())
	assert(not sim.lay_road(track.slice(0,2)).is_empty() and not sim.s.links)
	assert(sim.lay_road(track)=="" and sim.s.markers.size()==2)
	assert(sim.add_flag(track[1])!="" and sim.add_flag(track[3])!="")
	assert(sim.add_flag(track[2])=="")
	assert(sim.sections.ends[track[2]].size()==2)
	for tick in 10:sim.advance()
	for i in sim.sections.ends[track[2]]:
		assert(sim.s.carriers[i].crew.size()==1)
	assert(sim.lay_road([track[2],track[3],track[3]+G.SIDE])!="")
	var edge:=G.at(-5,1)
	sim.s.land[edge]=""
	sim.refresh_land()
	sim.territory.erase(edge)
	assert(sim.lay_road([track[4],edge,edge-1])!="" and sim.add_flag(edge)!="")
	print("PASS owned start, two-link minimum, flag spacing, splits, staffing, junction and border checks")

func _init() -> void:
	spacing()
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
	for index in sim.sections.ends[fork]:Crews.post(sim,s.carriers[index])
	var edge:=G.edge(start,start+1)
	s.fortified[edge]=true
	s.sites[G.HOME].stock.harness=1
	sim.Relay.harness(sim)
	var mule: Dictionary=s.mules[0]
	assert(mule.phase=="out" and mule.path.front()==G.HOME and mule.path.back()==G.at(-2,1) and mule.tack)
	for i in 90:sim.advance()
	assert(mule.phase=="ready" and s.mules[1].phase=="idle")
	var released: Array=Crews.at(sim,fork)
	assert(released.size()==3)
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
			assert(mule.phase=="carry" and lane.staff.is_empty())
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
			if not s.people.has(id):
				assert(seen.has(id))
				continue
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
		assert(not s.people.has(id))
	var returning:=Sim.new()
	assert(disk.valid(job))
	returning.restore(bytes_to_var(var_to_bytes(s)))
	for i in 150:
		sim.advance()
		returning.advance()
	assert(s==returning.s and mule.phase=="idle" and mule.tack)
	for id in released: assert(not s.people.has(id))
	assert(sim.pave(start,end)=="" and sim.connected(door))
	assert(not sim.sections.flags.has(fork))
	for i in 200:
		sim.advance()
		if sim.amount(G.HOME,"log")==5: break
	assert(sim.amount(G.HOME,"log")==5 and sim.total_stock().log==5)
	assert(sim.add_flag(G.at(-3,2))=="")
	assert(sim.remove_road(G.at(-3,2))=="" and s.markers.has(start))
	salvage()
	print("PASS three-way demolition, cancelled reservation, last load home, three Hall carriers and a saddled mule return, retiring a busy door, reconnect and exact replay")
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
	for i in 150: sim.advance()
	var p: Dictionary=s.carriers[sim.sections.owner[G.edge(source,front)]]
	assert(not p.mule and sim.retire(source)=="")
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
	for i in 70:sim.advance()
	assert(s.mules.all(func(animal):return animal.phase=="idle"))
