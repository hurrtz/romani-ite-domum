extends SceneTree

const G=preload("grid.gd")
const Rerouting=preload("rerouting.gd")
const Sim=preload("voyage.gd")
const Transport=preload("../storage/transport.gd")
const Settlement=preload("../storage/settlement.gd")
const Modest=preload("../tests/modest.gd")

class FakeSections:
	var lines:=[]
	var ends:={}
	var owner:={}
	var complete:=true
	func add(line:Array) -> void:
		var index:=lines.size()
		lines.append(line)
		for i in range(1,line.size()):owner[G.edge(line[i-1],line[i])]=index
		for stop in [line.front(),line.back()]:
			if not ends.has(stop):ends[stop]=[]
			ends[stop].append(index)

class FakeTown:
	var s:={}
	var sections

func _init() -> void:
	var a:=G.HOME
	var b:=a+2
	var d:=a+4
	var c:=a+G.SIDE+4
	var graph:=FakeSections.new()
	graph.add([a,a+1,b])                              # 0: A-B, 2 edges
	graph.add([b,b+1,d])                              # 1: B-D, 2 edges
	graph.add([a,a+G.SIDE,a+G.SIDE+1,a+G.SIDE+2,a+G.SIDE+3,c])  # 2: A-C, 5 edges
	graph.add([c,c+1,a+5,d])                                     # 3: C-D, 3 edges
	var town:=FakeTown.new()
	town.sections=graph
	var rise:=PackedByteArray()
	rise.resize(G.COUNT)
	town.s={"markers":{a:true,b:true,c:true,d:true},"paving":{},"fortified":{},"rise":rise,
		"people":{1:{"phase":"ready"},2:{"phase":"ready"},3:{"phase":"ready"},4:{"phase":"ready"}},
		"carriers":[{"crew":[1]},{"crew":[2]},{"crew":[3]},{"crew":[4]}]}
	# The short road wins while it is free.
	assert(Rerouting.route(town,a,d,{})==[a,a+1,b,b+1,d])
	# One ware already waiting for it costs two points: still shorter.
	assert(Rerouting.route(town,a,d,{a:{0:1}})==[a,a+1,b,b+1,d])
	# Three waiting wares tip the choice to the long road (4+6 > 8).
	assert(Rerouting.route(town,a,d,{a:{0:3}})[1]==a+G.SIDE)
	# A road whose carrier is still on the way costs fifty points.
	town.s.people[1].phase="out"
	assert(Rerouting.route(town,a,d,{})[1]==a+G.SIDE)
	# Without any carrier the road costs five hundred, unless a donkey works it.
	town.s.people[1].phase="ready"
	town.s.carriers[1].crew=[]
	assert(Rerouting.route(town,a,d,{})[1]==a+G.SIDE)
	town.s.carriers[1].mule=true
	assert(Rerouting.route(town,a,d,{})==[a,a+1,b,b+1,d])
	# No connection, no route.
	assert(Rerouting.route(town,a,a+7*G.SIDE,{}).is_empty())
	detour(false)
	detour(true)
	print("PASS rerouting, also in the moment a road disappears")
	quit()

# Cut a road while a ware bound for it lies at a flag with another way out.
# The game can be paused and saved right then, so the waybill must not name
# the missing road until the next tick. Once more one flag earlier, with
# the carrier already on the way to fetch it: the place promised at the next
# flag is free again.
func detour(booked:bool) -> void:
	var sim:=Sim.new()
	sim.begin(144,"shore")
	Modest.shrink(sim,true)
	var s:=sim.s
	for b in s.sites.values():b.paused=true
	var hut:=G.at(-5,0)
	var far:=G.at(-5,1)
	var middle:=G.at(-3,1)
	var hall:=G.at(0,1)
	assert(sim.pave(hall,far)=="" and sim.add_flag(middle)=="")
	# A second way round, by the first flag south of the road that allows it.
	var around:=-1
	for cell in G.near(G.at(-2,3),3.):
		if cell in s.roads or sim.flag_issue(cell)!="":continue
		if sim.pave(middle,cell)!="":continue
		if sim.pave(cell,hall)=="":
			around=cell
			break
		assert(sim.remove_road(cell,true)=="")
	assert(around>=0)
	sim.put(hut,"lodge",true)
	s.sites[hut].paused=true
	s.sites[hut].stock={"log":1}
	sim.reindex()
	sim.request(hut,G.HOME,"log")
	var ware:Dictionary=s.freight.values().front()
	for tick in 2000:
		sim.advance()
		if booked and ware.has("slot") and ware.has("berth"):break
		if not booked and ware.has("slot") and ware.runner<0 and ware.path[ware.cursor]==middle:break
	if booked:
		assert(ware.path[ware.cursor]==far and ware.runner>=0 and not s.carriers[ware.runner].loaded)
		assert(sim.remove_road(G.at(-4,1),true)=="")
		assert(ware.has("slot") and ware.runner<0 and not ware.has("berth"))
		for tick in 200:
			assert(Transport.valid(s) and Settlement.valid(s))
			sim.advance()
		return
	assert(ware.has("slot") and ware.path[ware.cursor]==middle)
	var next:int=ware.path[ware.cursor+1]
	var why:=sim.remove_road(next if next!=around else G.at(-1,1),true)
	assert(why=="",why)
	assert(not ware.has("reroute") and Transport.valid(s) and Settlement.valid(s))
	for tick in 1500:
		sim.advance()
		assert(Transport.valid(s) and Settlement.valid(s))
	assert(s.freight.is_empty())
