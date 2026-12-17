extends SceneTree

const Sim=preload("voyage.gd")
const G=Sim.G
const Transport=preload("../storage/transport.gd")
const Store=Sim.Relay.FlagStore

func _init() -> void:
	var sim:=Sim.new()
	sim.begin(144,"shore")
	var s:=sim.s
	for b in s.sites.values(): b.paused=true
	var start:=G.at(-3,0)
	var first:=G.at(-3,1)
	var end:=G.at(0,1)
	assert(sim.pave(first,end)=="")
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
	assert(loader.job>=0 and not loader.loaded and loader.position==0.0 and loader.staff.size()==3)
	for tick in Sim.Relay.ASSEMBLE_TICKS-1:
		opening.advance()
		assert(not loader.loaded and opening.amount(start,"log")==29 and loader.position==0.0)
	for tick in 20:
		opening.advance()
		if loader.loaded: break
	assert(loader.loaded and loader.wait==3 and opening.amount(start,"log")==28)
	# A newly dispatched animal and the last crew on foot finish on the
	# same tick. The very first save after this handoff must be loadable.
	for tick in 40:
		opening.advance()
		if loader.job<0 and loader.wait==1:break
	assert(loader.job<0 and loader.wait==1 and not loader.mule)
	var animal:Dictionary=opening.s.mules.front()
	opening.s.fortified[G.edge(first,start)]=true
	Sim.PackTrains.assign_to(opening,loader,animal,first)
	animal.position=animal.path.size()-1.01
	opening.advance()
	assert(animal.phase=="ready" and loader.mule and loader.hitched==opening.s.tick)
	assert(preload("../storage/settlement.gd").valid(opening.s))
	# Exercise insertion on the pickup approach, with a laden team on
	# both sides of the proposed stop, and on a paired mule run.
	var cases:={}
	var checks:={}
	var first_id: int=s.serial
	var stops:={}
	var waiting:=false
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
			assert(key in [p.job,p.extra] and p.staff.size()==(1 if p.mule else 3))
			if key==first_id: stops[p.badge]=true
			if p.line.size()<4 or p.job!=key: continue
			var stage: String=""
			if not p.loaded and p.velocity and 1.0<p.position and p.position<2.0:
				stage="approach"
			elif p.loaded and not p.mule:
				if p.wait==3: stage="lift"
				elif p.position>1.0 and p.position<2.0: stage="mid"
			elif p.loaded and p.extra>=0 and p.position<1.0:
				stage="paired"
			if stage and not cases.has(stage):
				cases[stage]=s.duplicate(true)
				checks[stage]=key
		if s.deliveries==29: break
	assert(stops.size()==2 and waiting and cases.size()==4,str(cases.keys()))
	assert(s.fortified.size()==5 and s.paving.size()==4)
	assert(s.deliveries==29 and s.handoffs==29)
	assert(sim.amount(G.HOME,"log")==32 and s.freight.is_empty())
	var replay:=Sim.new()
	replay.restore(cases.paired.duplicate(true))
	while replay.s.tick<s.tick: replay.advance()
	assert(replay.s==s)
	for stage in cases:
		for split in [first+1,first+2]:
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
