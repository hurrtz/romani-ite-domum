extends SceneTree

const Sim=preload("voyage.gd")
const G=Sim.G
const Transport=preload("../storage/transport.gd")
const Modest = preload("../tests/modest.gd")
const Store=Sim.Relay.FlagStore

# Class first, then age. A donkey behind endless freight never reaches the
# post whose caravan waits for it.
func urgency() -> void:
	var freight:={}
	for good in ["bread","boat","log","mule","sword","log","coin"]:freight[freight.size()]={"good":good,"cursor":1}
	assert(Sim.Relay.ranked({"freight":freight})==[3,6,4,2,5,0,1])
	# Out of the Hall the oldest load goes first, in the most urgent place
	# of the queue for its road. Other roads and led donkeys do not wait.
	var s:={"freight":{},"sites":{G.HOME:{"kind":"hall"}}}
	for row in [["harness",7],["water",7],["water",8],["log",7],["mule",7]]:
		s.freight[s.freight.size()]={"good":row[0],"cursor":0,"aboard":false,"runner":-1,"from":G.HOME,"path":[G.HOME,5,row[1],9]}
	assert(Sim.Relay.ranked(s)==[4,0,1,2,3],str(Sim.Relay.ranked(s)))

# A harness at the Hall's flag, and always more water for the same road.
# It still leaves, in the spell in which the road serves its oldest load.
func patience() -> void:
	var sim:=Sim.new()
	sim.begin(144,"shore")
	Modest.shrink(sim,true)
	var s:=sim.s
	var end:=G.at(-5,1)
	assert(sim.pave(G.at(0,1),end)=="")
	sim.put(G.at(-5,0),"lodge",true)
	sim.reindex()
	for b in s.sites.values():b.paused=true
	s.sites[G.HOME].stock={"harness":1,"water":400}
	var harness:int=s.serial
	for good in ["harness","water","water","water","water","water","water","water"]:
		sim.request(G.HOME,G.at(-5,0),good)
		var load:Dictionary=s.freight[s.serial-1]
		Sim.Relay.pickup(s,load)
		Sim.Relay.pass_edge(sim,load)
		Sim.Relay.unload(s,s.serial-1)
	var q:Dictionary=s.freight[harness]
	assert(q.good=="harness" and q.path[q.cursor]==G.at(0,1) and Store.new(s).count(G.at(0,1))==Store.CAPACITY)
	for i in 2400:
		while s.freight.values().filter(func(load):return load.good=="water").size()<14:
			sim.request(G.HOME,G.at(-5,0),"water")
		sim.advance()
		if not s.freight.has(harness) or q.cursor>1:break
	assert(not s.freight.has(harness) or q.cursor>1,str(q))

func _init() -> void:
	urgency()
	patience()
	var sim:=Sim.new()
	sim.begin(144,"shore")
	Modest.shrink(sim,true)
	var s:=sim.s
	for b in s.sites.values(): b.paused=true
	# Five edges from the hall flag, so two flags with a free point on
	# each side can split the road.
	var start:=G.at(-5,0)
	var first:=G.at(-5,1)
	var end:=G.at(0,1)
	assert(sim.pave(end,first)=="")
	sim.put(start,"lodge",true)
	s.sites[start].paused=true
	s.sites[start].stock={"log":29}
	sim.reindex()
	var initial: int=s.carriers.size()
	assert(initial==sim.sections.lines.size() and sim.add_flag(first)!="")
	var opening:=Sim.new()
	opening.restore(s.duplicate(true))
	opening.request(start,G.HOME,"log")
	var loader: Dictionary=opening.s.carriers.filter(func(c):return c.line.back()==start).front()
	for tick in 160:
		opening.advance()
		if loader.job>=0: break
	# Settlers II: the call itself is the first step, at the full pace.
	assert(loader.job>=0 and not loader.loaded and loader.staff.size()==1 and opening.amount(start,"log")==29)
	assert(is_equal_approx(absf(loader.position-.5),.3) and is_equal_approx(absf(loader.velocity),.3),str([loader.position,loader.velocity]))
	for tick in 20:
		opening.advance()
		if loader.loaded: break
	assert(loader.loaded and loader.wait==2 and opening.amount(start,"log")==28)
	# Doorsteps do not receive animals, even if a former upgrade
	# survives in a saved town.
	opening.s.fortified[G.edge(first,start)]=true
	opening.Relay.harness(opening)
	assert(not loader.has("pack") and preload("../storage/settlement.gd").valid(opening.s))
	# Exercise insertion on the pickup approach, with a laden team on
	# both sides of the proposed stop, and on a paired mule run.
	var cases:={}
	var checks:={}
	var first_id: int=s.serial
	var stops:={}
	var waiting:=false
	var road:Dictionary=s.carriers[sim.sections.owner[G.edge(first,first+1)]]
	for i in sim.Relay.Use.TARGET-100:sim.Relay.Use.sample(sim,road,true)
	for tick in 3400:
		sim.advance()
		assert(sim.total_stock().log==32)
		assert(s.carriers.size()==initial and Store.new(s).valid(s))
		if tick%10==0: assert(Transport.valid(s))
		for key in s.freight:
			var q: Dictionary=s.freight[key]
			if q.aboard and q.runner<0: waiting=waiting or sim.sections.flags.has(q.path[q.cursor])
			if q.runner<0: continue
			var p: Dictionary=s.carriers[q.runner]
			assert(key in [p.job,p.extra] and p.staff.size()==(0 if p.mule else 1))
			if key==first_id: stops[p.badge]=true
			if p.line.size()<4 or p.job!=key: continue
			var stage: String=""
			if not p.loaded and p.velocity and p.position!=floorf(p.position):
				stage="approach"
			elif p.loaded and not p.mule:
				if p.wait==1: stage="lift"
				elif p.position>1.0 and p.position<2.0: stage="mid"
			elif p.loaded and p.extra>=0 and p.position<1.0:
				stage="paired"
			if stage and not cases.has(stage):
				cases[stage]=s.duplicate(true)
				checks[stage]=key
		if s.deliveries==29: break
	assert(stops.size()==2 and waiting and cases.size()==4,str(cases.keys()))
	# Every link of the five-edge road gets its pack animal.
	assert(s.fortified.size()==5 and s.paving.is_empty())
	assert(s.deliveries==29 and s.handoffs==29)
	assert(sim.amount(G.HOME,"log")==32 and s.freight.is_empty())
	var replay:=Sim.new()
	replay.restore(cases.paired.duplicate(true))
	while replay.s.tick<s.tick: replay.advance()
	assert(replay.s==s)
	for stage in cases:
		for split in [first+2,first+3]:
			exercise(cases[stage],checks[stage],split,stage)
	print("PASS two teams per order, walking back to a real pickup and through the final door, 29 logs, eight live splits, paired panniers and exact replay")
	quit()

func exercise(original: Dictionary, key: int, cell: int, stage: String) -> void:
	var sim:=Sim.new()
	sim.restore(original.duplicate(true))
	var s:=sim.s
	var q: Dictionary=s.freight[key]
	var old: Dictionary=original.carriers[q.runner]
	var pos:=G.point(Store.track(old),old.position)
	assert(sim.add_flag(cell)=="")
	assert(s.carriers.size()==original.carriers.size()+1 and Transport.valid(s))
	if stage=="approach":
		assert(q.runner==-1 and Store.grounded(s,q))
		for id in old.staff:
			var member: Dictionary=s.people[id]
			assert(member.phase=="post" and member.path.back()==old.post)
			assert(G.point(member.path,member.position).is_equal_approx(pos))
	else:
		var team: Dictionary=s.carriers[q.runner]
		assert(team.badge==old.badge and team.runs==old.runs)
		assert(team.loaded and team.staff==old.staff and team.wait==old.wait)
		assert(G.point(Store.track(team),team.position).is_equal_approx(pos))
		if stage=="paired":
			assert(team.mule and team.pack==old.pack and team.extra==old.extra)
			assert(s.freight[team.extra].runner==team.id)
	var copy:=Sim.new()
	copy.restore(s.duplicate(true))
	for i in 470:
		sim.advance()
		copy.advance()
		assert(Store.new(s).valid(s) and sim.total_stock().log==32)
		if i%20==0: assert(Transport.valid(s))
		if not s.freight.has(key) and (old.extra<0 or not s.freight.has(old.extra)): break
	assert(not s.freight.has(key) and s==copy.s)
	if old.extra>=0: assert(not s.freight.has(old.extra))
