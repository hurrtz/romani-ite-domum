extends SceneTree

const Sim = preload("voyage.gd")
const Crews = preload("../tests/crews.gd")
const G = Sim.G
const Posts=Sim.Posts
const Disk=preload("../storage/saves.gd")
const Modest = preload("../tests/modest.gd")

func spacing() -> void:
	var sim:=Sim.new()
	sim.begin_free(144,"shore")
	Modest.shrink(sim,true)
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
	rejoin()
	var sim:=Sim.new()
	sim.begin(144,"shore")
	Modest.shrink(sim,true)
	var s:=sim.s
	for b in s.sites.values(): b.paused=true
	# Flags stand two edges apart, and a road starts at a flag, so the
	# street runs from the Hall flag and the junction is flagged first.
	var start:=G.at(-4,1)
	var fork:=G.at(-2,1)
	var end:=G.at(0,1)
	var spur:=G.at(-2,3)
	var door:=G.at(-5,0)
	assert(sim.pave(end,start)=="" and sim.add_flag(fork)=="" and sim.pave(fork,spur)=="")
	# The shore start has three flags along its eastern street.
	assert(sim.sections.flags.size()==6)
	assert(not s.markers.has(G.at(-3,1)) and not s.markers.has(G.at(-1,1)) and not s.markers.has(G.at(-2,2)))
	sim.put(door,"lodge",true)
	s.sites[door].paused=true
	sim.reindex()
	var preview:=sim.Roadworks.plan(sim,{fork:true})
	assert(preview.disconnected.keys()==[door] and preview.cells.size()==4 and preview.lines.size()==3)
	assert(preview.cells.has_all([fork,G.at(-3,1),G.at(-1,1),G.at(-2,2)]))
	for index in sim.sections.ends[fork]:Crews.post(sim,s.carriers[index])
	var edge:=G.edge(start,start+1)
	s.fortified[edge]=true
	s.sites[G.HOME].stock.harness=1
	sim.Relay.harness(sim)
	var mule: Dictionary=s.mules[0]
	assert(mule.phase=="out" and mule.path.front()==G.HOME and mule.path.back()==G.at(-3,1) and mule.tack)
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
	var moving_lane:Dictionary=s.carriers[s.freight[key].runner]
	var before:=G.point(sim.Relay.FlagStore.track(moving_lane),moving_lane.position)
	assert(sim.remove_road(fork)=="")
	assert(not s.has("cuts") and not sim.closing and not s.markers.has(fork) and not s.freight)
	# Settlers II: the ware carried on the removed road is lost with it.
	assert(mule.phase=="back" and not mule.has("rescued") and sim.total_stock().log==4)
	assert(G.point(mule.path,mule.position).distance_to(before)<.001)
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
		assert(not s.markers.has(fork) and not s.fortified.has(edge))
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
	assert(not s.fortified.has(edge) and sim.total_stock().log==4)
	assert(sim.amount(G.HOME,"log")==3 and sim.amount(door,"log")==1)
	assert(mule.phase=="idle" and mule.tack)
	# Released carriers stay on as helpers in the Hall.
	for id in released:
		assert(s.people[id].phase=="idle" and s.people[id].home==G.HOME)
	var returning:=Sim.new()
	assert(disk.valid(job))
	returning.restore(bytes_to_var(var_to_bytes(s)))
	for i in 150:
		sim.advance()
		returning.advance()
	assert(s==returning.s and mule.phase=="idle" and mule.tack)
	for id in released: assert(s.people[id].home==G.HOME)
	assert(sim.pave(start,end)=="" and sim.connected(door))
	assert(not sim.sections.flags.has(fork))
	for i in 200:
		sim.advance()
		if sim.amount(G.HOME,"log")==4: break
	assert(sim.amount(G.HOME,"log")==4 and sim.total_stock().log==4)
	assert(sim.add_flag(G.at(-4,3))=="")
	assert(sim.remove_road(G.at(-4,3))=="" and s.markers.has(start))
	salvage()
	print("PASS three-way demolition, cancelled reservation, last load home, three Hall carriers and a saddled donkey return, retiring a busy door, reconnect and exact replay")
	quit()

func rejoin() -> void:
	var sim:=Sim.new()
	sim.begin_free(144,"shore")
	Modest.shrink(sim,true)
	var gate:=sim.front(G.HOME)
	var left:=gate-4
	var line:=[gate,gate-1,gate-2,gate-3,left]
	# A broken branch meets an intact street before the Hall. It bends
	# only one step off the street line, so walking back over open ground
	# is never shorter than rejoining the street at its flag.
	var step:=-G.SIDE-1
	var branch:=[left,left+step,left+2*step,left+3*step]
	for n in line+branch:sim.s.land[n]=""
	sim.refresh_land()
	assert(not sim.lay_road(line) and not sim.lay_road(branch))
	for i in 180:sim.advance()
	var id:int=sim.s.carriers[sim.sections.owner[G.edge(left,branch[1])]].crew.front()
	var p:Dictionary=sim.s.people[id]
	assert(p.phase=="ready" and sim.remove_road(branch[1])=="")
	assert(p.phase=="back" and p.path.slice(p.path.find(left))==[left,gate-3,gate-2,gate-1,gate,G.HOME])
	assert(sim.s.links.size()==4 and p.has("detour"))
	assert(sim.remove_road(gate-2)=="")
	assert(not sim.s.links and sim.Residents.Withdrawal.valid(p,sim.sections.owner))
	for i in 180:sim.advance()
	# The carrier is a helper again and lives in the Hall.
	assert(sim.s.people[id].phase=="idle" and sim.s.people[id].home==G.HOME)

func salvage() -> void:
	var sim:=Sim.new()
	sim.begin(144,"shore")
	Modest.shrink(sim,true)
	var s:=sim.s
	for b in s.sites.values(): b.paused=true
	var source:=G.at(-3,0)
	var front:=G.at(-3,1)
	assert(sim.pave(G.at(0,1),front)=="")
	sim.put(source,"well",false)
	s.sites[source].stock.grain=1
	s.sites[source].paused=true
	sim.reindex()
	s.fortified[G.edge(source,front)]=true
	for i in 150: sim.advance()
	var p: Dictionary=s.carriers[sim.sections.owner[G.edge(source,front)]]
	var grain:=sim.amount(G.HOME,"grain")
	assert(not p.mule and sim.retire(source)=="")
	# Settlers II: the flag and its road stay, the goods inside are lost.
	assert(s.markers.has(front) and s.roads.has(front+1) and s.markers.has(G.at(0,1)))
	assert(sim.amount(G.HOME,"grain")==grain and not s.freight and not sim.total_stock().grain-grain)
	for i in 180:sim.advance()
	assert(not s.sites.has(source) and not p.has("staff") and not p.has("pack"))
	for i in 70:sim.advance()
	assert(s.mules.all(func(animal):return animal.phase=="idle"))
