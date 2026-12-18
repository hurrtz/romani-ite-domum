extends SceneTree

const Sim = preload("voyage.gd")
const G = Sim.G
const Disk = preload("../storage/saves.gd")

# A workshop at the end of one road. While the road's crew is away with
# a log, the door calls its own hands, so the next log already lies at
# the flag when the crew returns. In a quiet spell they go home.
func _init() -> void:
	var disk:=Disk.new()
	var sim:=Sim.new()
	sim.begin(144,"shore")
	var s:=sim.s
	for b in s.sites.values(): b.paused=true
	var start:=G.at(-3,1)
	var door:=G.at(-3,0)
	assert(sim.pave(start,G.at(0,1))=="")
	sim.put(door,"lodge",true)
	s.sites[door].paused=true
	s.sites[door].stock={"log":5}
	sim.reindex()
	var posts:=sim.Posts
	var road: Dictionary=s.carriers[sim.sections.owner[G.edge(start,start+1)]]
	var step: Dictionary=s.carriers[sim.sections.owner[G.edge(start,door)]]
	var first: int=s.serial
	for i in 5: sim.request(door,G.HOME,"log")
	sim.advance()
	# The road is free: it lends its crew to the door.
	assert(posts.host(s,sim.sections,step,s.freight[first],3)==road and road.crew.size()==3 and step.crew.is_empty())
	var borrowed:=false
	var own:=false
	var together:=false
	var waiting:=0
	for i in 900:
		sim.advance()
		if i%60==0: assert(disk.valid({"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0}))
		if step.has("staff"):
			var crew: Dictionary=posts.of(s,step.staff[0])
			for id in step.staff: assert(id in crew.crew)
			borrowed=borrowed or crew==road
			own=own or crew==step
			together=together or (crew==step and step.loaded and road.loaded)
		waiting=maxi(waiting,Sim.Relay.FlagStore.new(s).waiting.get(start,[]).size())
		assert(step.crew.size()<=3 and road.crew.size()<=3 and step.quota==posts.AUTO)
		if s.deliveries==5: break
	assert(borrowed and own and together and waiting>=1 and s.deliveries==5,str([borrowed,own,together,waiting,s.deliveries]))
	assert(sim.amount(door,"log")==0 and s.freight.is_empty())
	var helpers: Array=step.crew.duplicate()
	assert(helpers.size()==3)
	for i in posts.QUIET+120: sim.advance()
	assert(step.crew.is_empty() and road.crew.is_empty())
	for id in helpers: assert(s.people[id].phase=="idle")
	# A road that the player has set too low is not busy. The log waits
	# at its door for the road to be staffed, and no hands are called.
	assert(posts.quota(sim,road.id,2)=="")
	s.sites[door].stock={"log":1}
	var key: int=s.serial
	sim.request(door,G.HOME,"log")
	for i in 200: sim.advance()
	assert(step.crew.is_empty() and road.crew.size()==2 and not s.freight[key].aboard and sim.amount(door,"log")==1)
	assert(posts.host(s,sim.sections,step,s.freight[key],3)==road)
	print("PASS a door borrows a free road crew, calls its own hands while the crew is away, works beside it, lets them go and never works around a road set too low")
	quit()
