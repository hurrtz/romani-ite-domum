extends SceneTree

const Sim=preload("voyage.gd")
const Crews = preload("../tests/crews.gd")
const G=Sim.G
const Store=Sim.Relay.FlagStore
const Disk=preload("../storage/saves.gd")
const Shift=preload("../tests/shift.gd")
var disk:=Disk.new()
var checks:=0

func valid(s: Dictionary) -> bool:
	return disk.valid({"version":disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0})

func _init() -> void:
	for shared in [true,false]:
		for reverse in [true,false]:
			for mule in ([false] if shared else [true,false]):exercise(shared,reverse,mule)
	print("PASS %d doorstep samples on shared and separate flags, loaded crews, paired donkeys, both directions, splits and exact replay"%checks)
	quit()

func put_at_flag(town, key: int) -> void:
	var q:Dictionary=town.s.freight[key]
	town.Relay.pickup(town.s,q)
	town.Relay.pass_edge(town,q)
	town.Relay.unload(town.s,key)

func exercise(shared:bool,reverse:bool,mule:bool) -> void:
	var sim:=Sim.new()
	sim.begin(144,"shore")
	# Flags stand two edges apart, so the street has four edges and its
	# middle point takes the splitting flag. Roads start at a flag.
	var start:=G.at(-4,1)
	var end:=G.at(0,1)
	var left:=G.at(-4,0)
	var right:=G.at(-5,1) if shared else G.at(0,2)
	var middle:=start+2
	assert(sim.pave(end,start)=="")
	var from:=right if reverse else left
	var to:=left if reverse else right
	var s:=sim.s
	# The lodge plot west of the Hall is wooded on the new island.
	for cell in [from,to]:s.land[cell]=""
	sim.put(from,"lodge",true)
	sim.put(to,"saw",true)
	for b in s.sites.values():b.paused=true
	var amount:=2 if mule else 1
	sim.reindex()
	var path:=sim.route(from,to)
	assert(path.size()==(3 if shared else 7),str(path))
	var flag:int=path[-2]
	var line:Dictionary=s.carriers[sim.sections.owner[G.edge(path[-3],flag)]]
	if mule:
		s.fortified[G.edge(path[-3],flag)]=true
		sim.Relay.harness(sim)
		assert(Shift.until(sim,func():return line.mule))
	for i in 130:sim.advance()
	# Fill the eight ground places with grain bound for a different
	# door. Keep that street unstaffed while the log passes through.
	# A new road needs at least two edges.
	var remote:int=flag+2*G.SIDE if flag==start else flag+2*(G.SIDE+1)
	assert(sim.pave(flag,remote)=="")
	var other:int=remote+(G.SIDE+1 if flag==start else 1)
	s.land[other]=""
	sim.put(other,"saw",true,false)
	s.sites[other].paused=true
	sim.reindex()
	for lane in s.carriers:
		if not lane.crew and (lane.line.has(from) or lane==line):Crews.post(sim,lane)
	s.sites[to].stock.grain=Store.CAPACITY
	for i in Store.CAPACITY:
		sim.request(to,other,"grain")
		put_at_flag(sim,s.serial-1)
	assert(Store.new(s).waiting[flag].size()==8 and valid(s))
	s.sites[from].stock={"log":amount}
	var first:int=s.serial
	for i in amount:
		sim.request(from,to,"log")
		if mule and not shared:put_at_flag(sim,s.serial-1)
	var route:=[]
	var after:={}
	var before:={}
	var initial:int=sim.total_stock().log
	for i in 400:
		Crews.move(sim)
		assert(Store.new(s).count(flag)==8 and sim.total_stock().log==initial)
		if not s.freight.has(first):break
		var q:Dictionary=s.freight[first]
		if q.runner<0 or not is_same(s.carriers[q.runner],line):continue
		if not route:route=line.staff.duplicate()
		assert(route==line.staff and route.size()==(0 if mule else 1))
		assert(line.has("trip") and Store.target(line.trip,line.forward)==to)
		if not line.loaded:continue
		if q.cursor==q.path.size()-2:
			assert(not q.has("slot") and line.wait==0 and q.runner==line.id)
			if not after:after=s.duplicate(true)
		elif not before:
			before=s.duplicate(true)
		checks+=1
	assert(s.deliveries==amount and sim.amount(to,"log")==amount)
	assert(after and before and s.handoffs==Store.CAPACITY+(0 if shared else amount))
	assert(line.receipt.loads[0].order==first)
	for copy in [before,after]:
		assert(valid(copy))
		var next:=Sim.new()
		next.restore(bytes_to_var(var_to_bytes(copy)))
		var worker:Dictionary=next.s.carriers[line.id]
		assert(worker.staff==route and worker.mule==mule)
		var bad:Dictionary=copy.duplicate(true)
		bad.carriers[line.id].trip[1]=G.HOME
		assert(not valid(bad))
		if not shared:
			assert(next.add_flag(middle)=="")
			# After splitting the road the second half needs a new carrier.
			# Keep the unrelated road from the full flag closed to hiring.
			for lane in next.s.carriers:
				if lane.line.has(middle) and not lane.crew:Crews.post(next,lane)
			assert(valid(next.s))
		var replay:=Sim.new()
		replay.restore(next.s.duplicate(true))
		for i in 320:
			Crews.move(next)
			Crews.move(replay)
			if i%10==0:assert(valid(next.s))
			if next.s.deliveries==amount and route.all(func(id):return next.s.people[id].phase=="ready"):break
		assert(next.s==replay.s and next.s.deliveries==amount and next.total_stock().log==initial)
