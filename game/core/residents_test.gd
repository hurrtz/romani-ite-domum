extends SceneTree

const Sim = preload("voyage.gd")
const Hiring = preload("hiring.gd")
const Modest = preload("../tests/modest.gd")
const People = Hiring.Residents
const G = Sim.G

func walk(town, who: Dictionary, phase: String) -> void:
	for i in 300:
		if who.phase==phase:
			return
		town.s.tick+=1
		People.advance(town)
	assert(false,"Did not arrive "+str(who))

# Settlers II people (RttR nobHQ, nobBaseWarehouse, nofBuildingWorker):
# helpers live in the Hall, a job goes to a worker of that trade or to a
# helper who uses up a new tool, and a worker keeps trade and tool.
func _init() -> void:
	var sim:=Sim.new()
	sim.begin(144,"village")
	Modest.shrink(sim)
	var s:=sim.s
	var plot:=G.at(-2,2)
	sim.put(plot,"saw",true)
	sim.reindex()
	assert(s.people.size()==People.START_HELPERS)
	assert(s.people.values().all(func(p):return p.home==G.HOME))
	for guard in s.guards:
		assert(s.people[guard.resident].phase=="watch" and s.people[guard.resident].tool=="shield")
	var free:int=People.helpers(s,G.HOME)
	assert(free==People.START_HELPERS-s.guards.size())
	# The Hall raises a helper every 25 to 28 ticks.
	var before:int=s.people.size()
	for i in People.HELPER_TICKS[1]+1:
		s.tick+=1
		People.advance(sim)
	assert(s.people.size()==before+1 and People.helpers(s,G.HOME)==free+1)
	var roles:=["Sawyer","Carriage hand"]
	s.equipment.hook=0
	var pool:=Hiring.new(s)
	assert(pool.call_up(sim,plot,roles,"shop").is_empty() and pool.missing=="hook")
	People.toggle(sim,"not-a-tool")
	assert(not s.has("tool_orders"))
	People.toggle(sim,"hook")
	assert(s.tool_orders==["hook"] and not People.unclaimed(s,"hook"))
	assert(pool.call_up(sim,plot,roles,"shop").is_empty() and pool.missing=="hook")
	People.toggle(sim,"hook")
	s.equipment.hook=1
	s.sites[plot].present=0
	s.equipment.saw=1
	pool=Hiring.new(s)
	var team := pool.call_up(sim,plot,roles,"shop")
	assert(team.size()==2 and team[0]!=team[1])
	var lead: Dictionary=s.people[team[0]]
	var hand: Dictionary=s.people[team[1]]
	# A helper takes the saw from the stock of the Hall he lives in.
	assert(lead.phase=="collect" and lead.home==G.HOME and lead.tool=="")
	assert(s.equipment.saw==1 and People.unclaimed(s,"saw")==0)
	assert(Hiring.new(s).call_up(sim,plot,["Sawyer"],"shop").is_empty())
	People.recall(sim,lead)
	assert(lead.phase in ["idle","back"] and lead.trade=="" and People.unclaimed(s,"saw")==1)
	walk(sim,lead,"idle")
	var same:=Hiring.new(s).call_up(sim,plot,["Sawyer"],"shop")
	lead=s.people[same[0]]
	assert(lead.phase=="collect")
	walk(sim,lead,"out")
	# The tool is used up: it leaves the Hall's stock for good.
	assert(lead.tool=="saw" and lead.trade=="Sawyer" and s.equipment.saw==0 and lead.path.front()==G.HOME)
	# Cancelling the walk keeps the road position and sends him back.
	var duration:int=lead.path.size()-1
	for i in range(1,duration*8):
		var recalled:=lead.duplicate(true)
		recalled.position=i/8.0
		var feet:=G.point(lead.path,recalled.position)
		People.recall(sim,recalled)
		# Within the first edge he turns at the Hall he lives in.
		if recalled.phase=="idle":
			assert(recalled.position<1. and recalled.home==G.HOME and recalled.trade=="Sawyer")
			continue
		assert(recalled.phase=="back" and recalled.path.back()==G.HOME and recalled.return_hall==G.HOME)
		assert(feet.distance_to(G.point(recalled.path,recalled.position))<.001)
		for tile in recalled.path.slice(1,-1):assert(not s.sites.has(tile))
	walk(sim,lead,"ready")
	walk(sim,hand,"ready")
	assert(s.sites[plot].present==3)
	# When the sawmill is given up, the sawyer moves into the Hall with
	# his trade and saw; no tool returns to the stock.
	for p in [lead,hand]: People.recall(sim,p)
	assert(lead.trade=="Sawyer" and lead.path.back()==G.HOME and lead.return_hall==G.HOME)
	walk(sim,lead,"idle")
	walk(sim,hand,"idle")
	assert(lead.trade=="Sawyer" and lead.tool=="saw" and lead.home==G.HOME and s.equipment.saw==0)
	assert(hand.home==G.HOME and hand.phase=="idle" and hand.trade in ["","Carriage hand"])
	# The next sawmill takes the trained sawyer without a new tool.
	var preferred:=Hiring.new(s).call_up(sim,plot,["Sawyer"],"shop")
	assert(preferred==[lead.id] and lead.phase=="out" and s.equipment.saw==0)
	People.recall(sim,lead)
	var water:=Hiring.new(s).call_up(sim,plot,["Water carrier"],"shop")
	assert(s.people[water[0]].phase=="out" and s.people[water[0]].tool=="" and s.people[water[0]].trade=="")
	print("PASS Hall helpers, growth, a complete crew, scarce tools used up, cancelled trips, workers who keep their trade and water")
	quit()
