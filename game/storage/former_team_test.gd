extends SceneTree

const Sim=preload("../core/voyage.gd")
const G=Sim.G
const Disk=preload("saves.gd")
const Crews=preload("../tests/crews.gd")

func _init() -> void:
	var sim:=Sim.new()
	sim.begin(144,"shore")
	var s:=sim.s
	var source:=G.at(-3,0)
	var first:=G.at(-3,1)
	assert(sim.pave(first,G.at(0,1))=="")
	sim.put(source,"lodge",true)
	for b in s.sites.values():b.paused=true
	s.sites[source].stock.log=2
	sim.reindex()
	var step:Dictionary=s.carriers[sim.sections.owner[G.edge(source,first)]]
	var lane:Dictionary=s.carriers[sim.sections.owner[G.edge(first,first+1)]]
	# A version ten door borrowed all three of the adjacent road's
	# people to bring a log from the shed. They have lifted the log.
	Crews.post(sim,step,3)
	for i in 120:Crews.move(sim)
	sim.request(source,G.HOME,"log")
	sim.request(source,G.HOME,"log")
	for i in 40:
		Crews.move(sim)
		if step.loaded:break
	assert(step.loaded and step.staff==[step.crew[0]])
	lane.quota=3
	lane.crew=step.crew
	step.crew=[]
	step.staff=lane.crew.duplicate()
	for i in 3:
		var resident:Dictionary=s.people[lane.crew[i]]
		resident.phase="carry"
		resident.since=s.people[lane.crew[0]].since
		resident.last_lane=step.badge
		resident.rank=i
	step.wait=3
	var record:={"version":10,"state":s,"center":Vector2.ZERO,"zoom":1.0}
	var disk:=Disk.new()
	var invalid:=record.duplicate(true)
	invalid.state.carriers[step.id].staff.pop_back()
	assert(not disk.migrate(invalid))
	assert(disk.migrate(record) and disk.valid(record))
	assert(lane.quota==sim.Posts.AUTO and lane.former_team and step.former_team)
	var next:=Sim.new()
	next.restore(s)
	var old:Array=step.staff.duplicate()
	for i in 620:
		next.advance()
		if i<8 and step.loaded:assert(step.staff==old)
		if step.job>=1:assert(step.staff.size()==1)
		if i%10==0:assert(disk.valid(record),str([i,lane,step]))
	assert(s.deliveries==2 and sim.amount(source,"log")==0)
	for id in old:assert(s.people[id].phase=="idle")
	for road in s.carriers:assert(road.crew.size()==1 and s.people[road.crew[0]].hall_hand and not road.has("former_team"))
	print("PASS version ten borrowed lift finishes once, then the next log takes one carrier")
	quit()
