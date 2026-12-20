extends SceneTree

const G = preload("grid.gd")
const Disk=preload("../storage/saves.gd")
const Town = preload("voyage.gd")

func _init() -> void:
	var start := G.at(-4,-2)
	var end := G.at(4,-2)
	var network := {}
	var paving := {}
	for x in range(-4,5):
		network[G.at(x,-1)] = true
		paving[G.at(x,-1)] = true
		if x > -4 and x < 4:
			network[G.at(x,-2)] = true
	var short := G.path(start,end,network,{},true)
	var quick := G.path(start,end,network,{},true,paving)
	assert(short.size() == 9)
	assert(quick.size() == 11)
	assert(G.duration(short,paving) == 80)
	assert(G.duration(quick,paving) == 64)
	var town := Town.new()
	town.begin(144,"village")
	var s:=town.s
	var lane:Dictionary=s.carriers.filter(func(p):return Town.Posts.road(s,p)).front()
	var stone:=town.amount(G.HOME,"stone")
	var delivery:Array=s.freight[0].path.duplicate()
	var a:int=lane.line.front()
	var b:int=lane.line.back()
	var original:int=town.journey(a,b).time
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
			assert(copy.s.paving.has_all(lane.line))
		use.sample(town,lane,false)
		for j in range(1,lane.line.size()):assert(s.fortified.has(G.edge(lane.line[j-1],lane.line[j])))
		if i<3:assert(not s.paving)
	assert(s.paving.has_all(lane.line) and town.amount(G.HOME,"stone")==stone)
	assert(town.journey(a,b).time<original and s.freight[0].path==delivery)
	assert(not town.has_method("upgrade_road"))
	print("PASS automatic section use, exact thresholds, four-window average, no charge, timing, load and replay")
	quit()
