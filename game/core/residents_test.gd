extends SceneTree

const Sim = preload("voyage.gd")
const Hiring = preload("hiring.gd")
const People = Hiring.Residents
const G = Sim.G

func walk(town, who: Dictionary, phase: String) -> void:
	for i in 200:
		if who.phase==phase:
			return
		town.s.tick+=1
		People.advance(town)
	assert(false,"Did not arrive "+str(who))

func _init() -> void:
	var sim:=Sim.new()
	sim.begin(144,"village")
	var s:=sim.s
	var plot:=G.at(-2,2)
	var far:=G.at(2,-2)
	var other:=G.at(2,-3)
	var near:=G.at(-1,2)
	sim.put(plot,"saw",true)
	sim.reindex()
	People.settle(s,near)
	assert(s.people.size()==34)
	assert(s.sites[near].family.size()==4 and s.sites[other].family.size()==10 and s.sites[far].family.size()==20)
	var n:=0
	var roles:=["Sawyer","Carriage hand"]
	s.equipment.hook=0
	var pool:=Hiring.new(s)
	assert(pool.call_up(sim,plot,roles,"shop").is_empty() and pool.missing=="hook")
	assert(s.people.values().filter(func(p):return p.phase=="idle").size()==30)
	for guard in s.guards:
		assert(s.people[guard.resident].phase=="watch" and s.people[guard.resident].tool=="shield")
	s.sites[G.HOME].stock.nails=10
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
	assert(lead.phase=="fetch" and lead.path.front()==lead.home and lead.path.back()==G.HOME)
	assert(lead.tool=="" and s.equipment.saw==1 and People.unclaimed(s,"saw")==0)
	assert(Hiring.new(s).call_up(sim,plot,["Sawyer"],"shop").is_empty())
	for i in 5:
		s.tick+=1
		People.advance(sim)
	var point:=G.point(lead.path,lead.position)
	People.recall(sim,lead)
	assert(lead.phase=="back" and lead.trade=="" and People.unclaimed(s,"saw")==1)
	assert(point.distance_to(G.point(lead.path,lead.position))<.001)
	walk(sim,lead,"idle")
	var same:=Hiring.new(s).call_up(sim,plot,["Sawyer"],"shop")
	assert(same==[lead.id])
	walk(sim,lead,"collect")
	assert(lead.tool=="" and lead.trade=="" and s.equipment.saw==1)
	walk(sim,lead,"out")
	assert(lead.tool=="saw" and lead.trade=="Sawyer" and s.equipment.saw==0 and lead.path.front()==G.HOME)
	# Cancelling a job on either side of the Hall flag must keep
	# the same road position and take the tool back to its issuing Hall.
	var duration: int=lead.path.size()-1
	for i in range(1,duration*8):
		var recalled:=lead.duplicate(true)
		recalled.position=i/8.0
		var feet:=G.point(lead.path,recalled.position)
		People.recall(sim,recalled)
		assert(recalled.phase=="back" and recalled.path.back()==G.HOME and recalled.return_hall==G.HOME)
		assert(feet.distance_to(G.point(recalled.path,recalled.position))<.001)
		for tile in recalled.path.slice(1,-1):assert(not s.sites.has(tile))
	walk(sim,lead,"ready")
	assert(hand.phase=="ready" and s.sites[plot].present==3)
	for p in [lead,hand]: People.recall(sim,p)
	assert(lead.trade=="Sawyer" and lead.path.back()==G.HOME and lead.return_hall==G.HOME)
	while lead.tool and s.tick<1100:
		assert(s.equipment.saw==0)
		s.tick+=1
		People.advance(sim)
	assert(lead.phase=="back" and not lead.trade and not lead.tool and s.equipment.saw==1)
	assert(lead.path.front()==G.HOME and lead.path.back()==lead.home and lead.since==s.tick+People.PICKUP)
	walk(sim,lead,"idle")
	walk(sim,hand,"idle")
	var preferred:=Hiring.new(s).call_up(sim,plot,["Sawyer"],"shop")
	var next: Dictionary=s.people[preferred[0]]
	assert(next.phase=="fetch" and next.path.back()==G.HOME and s.equipment.saw==1)
	People.recall(sim,next)
	var water:=Hiring.new(s).call_up(sim,plot,["Water carrier"],"shop")
	assert(s.people[water[0]].phase=="out" and s.people[water[0]].tool=="")
	for p in s.people.values():
		if p.trade: n+=1
	assert(n==4)
	print("PASS 34 real residents, a complete crew, scarce tools, cancelled trips, collection at the Hall, equipment return and water")
	quit()
