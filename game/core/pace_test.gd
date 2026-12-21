extends SceneTree

const Town=preload("voyage.gd")
const G=Town.G
const Relay=Town.Relay
const Residents=Town.Residents
const Disk=preload("../storage/saves.gd")

# Ground covered between two positions on a road, in plots.
func ground(line:Array,a:float,b:float) -> float:
	var total:=0.
	var low:=minf(a,b)
	var high:=maxf(a,b)
	for i in line.size()-1:
		total+=maxf(0.,minf(high,i+1.)-maxf(low,float(i)))*G.span(line[i],line[i+1])
	return total

# Carry one sack along the whole road. Return the ground covered on each tick.
func carry(sim,line:Array,forward:bool) -> Array:
	var s:Dictionary=sim.s
	var last:=line.size()-1
	var lane:={"id":0,"line":line,"wait":0,"loaded":true,"job":0,"extra":-1,"called":0,"mule":false,
		"badge":0,"position":0. if forward else float(last),"velocity":0.,"forward":forward,"staff":[0],"runs":0}
	var path:=line.duplicate()
	if not forward:path.reverse()
	s.freight[0]={"good":"flour","path":path,"cursor":0,"from":G.HOME,"to":G.HOME,"aboard":true,"runner":0}
	var steps:=[]
	while lane.job==0:
		var before:float=lane.position
		Relay.move_hand(sim,lane,sim.STEP*Relay.SPEED)
		assert(is_equal_approx(lane.velocity,lane.position-before))
		steps.append(ground(line,before,lane.position))
		assert(steps.size()<400)
	assert(lane.position==(float(last) if forward else 0.) and not s.freight.has(0))
	return steps

func even(steps:Array) -> float:
	# Only the last step may be shorter: it ends exactly at the stop.
	for i in steps.size()-1:
		assert(is_equal_approx(steps[i],steps[0]))
	assert(steps.back()<=steps[0]+.00001 and steps.back()>0.)
	return steps[0]

func run() -> void:
	var sim:=Town.new()
	sim.begin(144,"shore")
	var s:Dictionary=sim.s
	# Six plots with a bend onto a plot diagonal and uneven ground.
	var line:=[G.at(-3,2),G.at(-2,2),G.at(-1,2),G.at(0,3),G.at(1,3),G.at(2,3),G.at(3,4)]
	for cell in line:assert(s.land.has(cell))
	var length:=ground(line,0.,line.size()-1.)
	assert(is_equal_approx(length,6.))
	var earth:=0.
	for stones in [[],[line[2],line[3]],line]:
		s.paving={}
		for i in range(1,line.size()):
			if line[i-1] in stones and line[i] in stones:s.paving[G.edge(line[i-1],line[i])]=true
		var paces:=[]
		for forward in [true,false]:
			var steps:=carry(sim,line,forward)
			var pace:=even(steps)
			var route:=line.duplicate()
			if not forward:route.reverse()
			var time:=G.duration(route,s.paving,s.rise)
			# The whole trip still takes the time of its plots, slopes and stones,
			# up to the limit on a single stride.
			assert(is_equal_approx(pace,Relay.stride(Relay.SPEED*sim.STEP,time/length)))
			if pace<.26:assert(is_equal_approx(pace,Relay.SPEED*sim.STEP*10.*length/time))
			assert(steps.size()==ceili(length/pace-.00001))
			paces.append(pace)
		if stones.is_empty():earth=paces[0]
		else:assert(paces[0]>earth)
		print("%d paved plots: %.4f and %.4f plots of ground a tick, the same on every plot"%[stones.size(),paces[0],paces[1]])
	# Two stones in the middle of an earth road: the old rule ran 25% and
	# 67% faster for those plots alone.
	s.paving={G.edge(line[2],line[3]):true}
	var person:={"id":0,"home":G.HOME,"phase":"idle","path":[],"position":0.,"since":0}
	Residents.leave(s,person,"post",line)
	var walk:=[]
	var from:=0.
	while from<line.size()-1:
		var to:=Residents.distance(s,person,1.)
		walk.append(ground(line,from,to))
		from=to
		person.position=to
	var stroll:=even(walk)
	assert(is_equal_approx(stroll,Residents.PACE*length/G.duration(line,s.paving,s.rise)))
	assert(walk.size()==ceili(G.duration(line,s.paving,s.rise)/Residents.PACE-.00001))
	# A guard or a scout without a noted pace reads it from the route.
	var guard:=[]
	from=0.
	while from<line.size()-1:
		var to:=G.walk(s,line,from,1.)
		guard.append(ground(line,from,to))
		from=to
	assert(is_equal_approx(even(guard),length/G.duration(line,s.paving,s.rise)))
	# A partial step between ticks lies on the same straight course.
	assert(is_equal_approx(ground(line,0.,G.walk(s,line,0.,.5,-1,person.pace)),stroll*.5/Residents.PACE))
	# The pace travels with a saved walk. A walk from an older file has none.
	var town:=Town.new()
	town.begin(144,"village")
	var walker:={}
	for tick in 400:
		town.advance()
		for p in town.s.people.values():
			if p.phase in ["out","back"] and p.has("pace") and p.position>0.:walker=p
		if walker:break
	assert(walker)
	var record:={"version":Disk.VERSION,"state":town.s,"center":Vector2.ZERO,"zoom":1.}
	assert(Disk.new().valid(record))
	var noted:float=walker.pace
	for bad in [0.,-2.,INF,7]:
		walker.pace=bad
		assert(not Disk.new().valid(record))
	walker.erase("pace")
	assert(Disk.new().valid(record))
	walker.pace=noted
	print("PASS one pace from stop to stop for carriers, residents and guards on earth, stone and slopes")
	quit()

func _init() -> void:
	run()
