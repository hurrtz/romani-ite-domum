extends SceneTree

const Sim = preload("voyage.gd")
const G = Sim.G
const Disk = preload("../storage/saves.gd")

# A workshop at the end of one road. While the road's crew is away with
# a log, the door calls its own hands, so the next log already lies at
# the flag when the crew returns. Only the road's carrier stays in a
# quiet spell; the doorway calls a helper again for the next load.
func _init() -> void:
	var disk:=Disk.new()
	var sim:=Sim.new()
	sim.begin(144,"shore")
	var s:=sim.s
	for b in s.sites.values(): b.paused=true
	var start:=G.at(-3,1)
	var door:=G.at(-3,0)
	# A road starts at a flag: lead it west from the Hall's flag.
	assert(sim.pave(G.at(0,1),start)=="")
	sim.put(door,"lodge",true)
	s.sites[door].paused=true
	s.sites[door].stock={"log":5}
	sim.reindex()
	var posts:=sim.Posts
	var road: Dictionary=s.carriers[sim.sections.owner[G.edge(start,start+1)]]
	var step: Dictionary=s.carriers[sim.sections.owner[G.edge(start,door)]]
	for i in 5: sim.request(door,G.HOME,"log")
	sim.advance()
	assert(road.crew.size()==1 and step.crew.size()==1)
	var helpers:Array=step.crew.duplicate()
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
		assert(step.crew.size()<=1 and road.crew.size()<=1 and step.quota==posts.AUTO)
		if s.deliveries==5: break
	assert(not borrowed and own and together and waiting>=1 and s.deliveries==5,str([borrowed,own,together,waiting,s.deliveries]))
	assert(sim.amount(door,"log")==0 and s.freight.is_empty())
	for i in 295: sim.advance()
	# Settlers II: only warehouses keep staff at their door. In the quiet
	# spell the doorstep helper goes back to the Hall; the road keeps its
	# carrier.
	assert(step.crew.is_empty() and road.crew.size()==1)
	for id in helpers: assert(s.people[id].phase=="idle" and s.people[id].home==G.HOME and not s.people[id].duty)
	assert(sim.PackTrains.limit(sim,road.id,0)=="")
	s.sites[door].stock.log=1
	sim.request(door,G.HOME,"log")
	for i in 300:sim.advance()
	assert(s.deliveries==6 and not s.freight and not road.mule)
	print("PASS independent doorstep and road, simultaneous logs, a road post kept through a quiet spell and carrier-only limit")
	quit()
