extends SceneTree

const G = preload("grid.gd")
const Disk=preload("../storage/saves.gd")
const Town = preload("voyage.gd")

func links(line:Array) -> Array:
	var keys:=[]
	for i in range(1,line.size()):keys.append(G.edge(line[i-1],line[i]))
	return keys

func _init() -> void:
	var start := G.at(-4,-2)
	var end := G.at(4,-2)
	var network := {}
	var paving := {}
	for x in range(-4,5):
		network[G.at(x,-1)] = true
		if x>-4:paving[G.edge(G.at(x-1,-1),G.at(x,-1))] = true
		if x > -4 and x < 4:
			network[G.at(x,-2)] = true
	var short := G.path(start,end,network,{},true)
	var quick := G.path(start,end,network,{},true,paving)
	assert(short.size() == 9)
	assert(quick.size() == 10)
	assert(G.duration(short,paving) == 80)
	assert(is_equal_approx(G.duration(quick,paving),20.+70./2.25))
	# Travel, routing and walking must all respect the same two improvements.
	var wide:={}
	for j in range(1,quick.size()):wide[G.edge(quick[j-1],quick[j])]=true
	assert(G.path(start,end,network,{},true,{},null,{},[],PackedByteArray(),wide)==quick)
	for delta in [1,1+G.SIDE]:
		var step:=[G.HOME,G.HOME+delta]
		var state:={"paving":{},"fortified":{}}
		var position:=G.walk(state,step,0.,1.)
		var carrier:=Town.Relay.stride(.15,G.tempo(state,step))
		for scale in [1.5,2.25]:
			state.fortified[G.edge(step[0],step[1])]=true
			if scale==2.25:state.paving={G.edge(step[0],step[1]):true}
			assert(is_equal_approx(G.walk(state,step,0.,1.),position*scale))
			assert(is_equal_approx(Town.Relay.stride(.15,G.tempo(state,step)),carrier*scale))
	var town := Town.new()
	town.begin(144,"village")
	var s:=town.s
	var lane:Dictionary=s.carriers.filter(func(p):return Town.Posts.road(s,p)).front()
	var stone:=town.amount(G.HOME,"stone")
	var delivery:Array=s.freight[0].path.duplicate()
	var a:int=lane.line.front()
	var b:int=lane.line.back()
	var original:float=town.journey(a,b).time
	var use=Town.Relay.Use
	assert(use.WINDOW==1000 and use.TARGET==800)
	# Vehicle count and cargo volume do not multiply productive time.
	for i in 90:town.Relay.pass_edge(town,{"path":lane.line,"cursor":0})
	assert(not s.fortified)
	for i in use.WINDOW:use.sample(town,lane,i<use.TARGET-1)
	assert(not s.fortified and not s.paving)
	for i in 4:
		for t in use.WINDOW-1:use.sample(town,lane,t<use.TARGET)
		assert(not s.paving)
		if i==0:assert(not s.fortified)
		if i==3:
			var checkpoint:={"version":Disk.VERSION,"state":s.duplicate(true),"center":Vector2.ZERO,"zoom":1.0}
			assert(Disk.new().valid(checkpoint))
			var bad:=checkpoint.duplicate(true)
			bad.state.carriers[lane.id].use.busy=use.WINDOW
			assert(not Disk.new().valid(bad))
			var copy:=Town.new()
			copy.restore(checkpoint.state)
			use.sample(copy,copy.s.carriers[lane.id],false)
			assert(copy.s.paving.has_all(links(lane.line)))
		use.sample(town,lane,false)
		for j in range(1,lane.line.size()):assert(s.fortified.has(G.edge(lane.line[j-1],lane.line[j])))
		if i<3:
			assert(not s.paving)
			assert(is_equal_approx(town.journey(a,b).time,original/1.5))
	assert(s.paving.has_all(links(lane.line)) and town.amount(G.HOME,"stone")==stone)
	assert(is_equal_approx(town.journey(a,b).time,original/2.25) and s.freight[0].path==delivery)
	assert(not town.has_method("upgrade_road"))
	print("PASS automatic section use, exact thresholds, four-window average, no charge, timing, load and replay")
	quit()
