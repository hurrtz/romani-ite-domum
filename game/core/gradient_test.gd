extends SceneTree

const Town=preload("voyage.gd")
const G=Town.G
const Relay=Town.Relay

func route_choice() -> void:
	var start:=G.HOME
	var end:=start+8
	var straight:=[]
	var bypass:=[start]
	var links:={}
	var terrain:={}
	var rise:=PackedByteArray()
	rise.resize(G.COUNT)
	for i in 9:
		var cell:=start+i
		straight.append(cell)
		rise[cell]=13 if i%2 else 0
		terrain[cell]=true
		if i>0:
			terrain[cell+G.SIDE]=true
			bypass.append(cell+G.SIDE)
	bypass.append(end)
	for way in [straight,bypass]:
		for i in range(1,way.size()):links[G.edge(way[i-1],way[i])]=true
	assert(G.path(start,end,terrain,{},true,{},links)==straight)
	var gentle:=G.path(start,end,terrain,{},true,{},links,{},[],rise)
	assert(gentle==bypass and G.duration(gentle,{},rise)<G.duration(straight,{},rise))
	var stones:={}
	G.pave(stones,straight)
	assert(G.path(start,end,terrain,{},true,stones,links,{},[],rise)==straight)

func pace(sim,first:int,last:int,forward:bool,load:bool,mule:bool) -> float:
	var line:=[first,last]
	var pickup:=int((not forward) if load else forward)
	var p:={"line":line,"wait":0,"loaded":load,"job":0,"called":0,"mule":mule,"badge":0,"staff":[] if mule else [sim.s.people.keys().front()],
		"position":.40 if forward else .60,"forward":forward}
	sim.s.freight[0]={"good":"log","from":line.front(),"aboard":true,"path":line,"cursor":pickup}
	Relay.move_hand(sim,p,sim.STEP*Relay.SPEED)
	assert(signf(p.velocity)==(1. if forward else -1.))
	return absf(p.velocity)

func run() -> void:
	var sim:=Town.new()
	sim.begin(144,"shore")
	var s:=sim.s
	# The steepest link near the Hall that takes a road (probe): one
	# Settlers II height step of 5 px or more.
	var high:=G.at(-1,5)
	var low:=G.at(-1,4)
	# A road needs a flag at its start and two sections, so the steep link
	# from high to low continues to a second flag one point further on.
	assert(sim.add_flag(high)=="")
	assert(sim.lay_road([high,low,G.at(-2,3)])=="")
	assert(s.rise[high]>=s.rise[low]+5)
	s.tick=10
	assert(Relay.stride(.32,5.)>Relay.stride(.32,6.))
	assert(is_equal_approx(Relay.stride(.32,5.),.64))
	var previous:=0.
	for paved in [false,true]:
		if paved:
			s.paving[G.edge(low,high)]=true
			sim.paths.clear()
		var outward:float=sim.journey(low,high).time
		var inward:float=sim.journey(high,low).time
		# Settlers II slows a climb and gains nothing downhill (G.climb).
		assert(is_equal_approx(inward,G.time_cost(low,high,s.paving)) and G.time_cost(low,high,s.paving)<outward)
		for move in [1.,Town.Residents.PACE,1.7]:
			var p:={"position":.1,"path":[low,high],"since":0}
			var up:=Town.Residents.distance(s,p,1.,move)
			p.path.reverse()
			var down:=Town.Residents.distance(s,p,1.,move)
			assert(up<down and is_equal_approx(up,.1+move/outward))
			assert(is_equal_approx(down,.1+move/inward))
		for animal in [false,true]:
			for loaded in [false,true]:
				var up:=pace(sim,low,high,true,loaded,animal)
				var downhill:=pace(sim,low,high,false,loaded,animal)
				assert(up<downhill and downhill<1.)
				assert(is_equal_approx(up,pace(sim,high,low,false,loaded,animal)))
		var speed:=pace(sim,low,high,true,true,false)
		assert(speed>previous)
		previous=speed
		var road:=[low,high,low]
		var distance:=0.
		for tick in ceili(outward+inward):
			assert(is_equal_approx(distance,G.walk(s,road,0.,tick)))
			distance=G.walk(s,road,distance,1.)
		assert(distance==2.)
		print("Ascent %.2f, descent %.2f steps, paving %s"%[outward,inward,paved])
	route_choice()
	print("PASS directional grades for workers, guards, empty and loaded teams, pack animals and a gentler detour")
	quit()

func _init() -> void:
	run()
