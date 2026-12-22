extends SceneTree

const Sim = preload("voyage.gd")
const G = Sim.G
const Shift = preload("../tests/shift.gd")
const Work = Sim.Assignments
const Disk = preload("../storage/saves.gd")
const Modest = preload("../tests/modest.gd")
var disk := Disk.new()

func snapshot(town) -> Dictionary:
	var record:={"version":disk.VERSION,"state":town.s.duplicate(true),"center":Vector2.ZERO,"zoom":1.0}
	assert(disk.valid(record))
	return record

func compare(town, span: int) -> void:
	var record:=snapshot(town)
	var next:=Sim.new()
	next.restore(record.state)
	for i in span:
		town.advance()
		next.advance()
		assert(Sim.Streets.valid(town.s))
		if i%10==0:assert(town.s==next.s)
	assert(town.s==next.s)

func _init() -> void:
	var town:=Sim.new()
	# Military buildings keep clear of the Hall's own claim; this is the
	# nearest legal large plot east of the Hall (can_build probe).
	var site:=G.at(5,2)
	town.begin(144,"shore")
	Modest.shrink(town,true)
	var s:=town.s
	var store:Dictionary=s.sites[G.HOME].stock.duplicate()
	assert(town.build(site,"citadel")=="")
	var b:Dictionary=s.sites[site]
	b.stock=Sim.Book.COST.citadel.duplicate()
	assert(Shift.until(town,func():return b.progress>0))
	var first:Dictionary=s.people[b.crew[0]]
	assert(first.phase=="ready" and first.tool=="spade" and Work.count(b)==1)
	b.paused=true
	var holding:float=b.progress
	# The walk home from the new plot takes about 14 seconds.
	compare(town,15*Sim.HZ)
	assert(b.progress==holding and first.phase=="idle" and not b.has("crew"))
	b.paused=false
	assert(Shift.until(town,func():return b.has("crew") and b.crew.size()==6))
	assert(b.progress==Sim.Blueprint.grade("citadel") and b.crew[0]==first.id)
	var crew: Array=b.crew.duplicate()
	var lead:Dictionary=s.people[crew[1]]
	# Settlers II: a Hall helper collects a new hammer where he lives.
	assert(lead.phase=="collect" and lead.home==G.HOME)
	assert(Shift.until(town,func():return lead.phase=="out" and lead.position>1.0))
	assert(lead.path==town.route(G.HOME,site) and lead.tool=="hammer")
	var walking:=snapshot(town)
	for value in [null,"stone",3,-.6,INF,NAN,40.1]:
		var broken:=walking.duplicate(true)
		broken.state.people[lead.id].position=value
		assert(not disk.valid(broken),str(value))
	var corrupt:=walking.duplicate(true)
	corrupt.state.people[lead.id].path[2]=G.HOME
	assert(not disk.valid(corrupt))
	var foot:float=lead.position
	var route:Array=lead.path.duplicate()
	assert(town.retire(site)=="")
	assert(b.closing and not b.has("crew"))
	assert(lead.phase=="back" and lead.path.back()==G.HOME and lead.return_hall==G.HOME)
	# The step through the door may already be left out of the walk.
	assert(is_equal_approx(lead.position+route.size()-lead.path.size(),route.size()-1-foot))
	var back:=snapshot(town)
	for key in ["kind","position","path"]:
		corrupt=back.duplicate(true)
		corrupt.state.people[lead.id].erase(key)
		assert(not disk.valid(corrupt))
	for value in [null,"road",1,-.25,INF,NAN,39.0]:
		corrupt=back.duplicate(true)
		corrupt.state.people[lead.id].position=value
		assert(not disk.valid(corrupt))
	# The last builder walks eight edges home from the new plot.
	compare(town,140)
	for id in crew:
		assert(s.people[id].duty!="build")
	assert(Shift.until(town,func():return not s.sites.has(site),5400))
	for good in Sim.Book.COST.citadel:
		# Nothing comes back from a building site, as in Settlers II.
		assert(town.amount(G.HOME,good)==store[good],good)
	var times:=[]
	# The well takes a small plot near the Hall with its own short street.
	site=G.at(-1,2)
	for paved in [false,true]:
		town.begin(144,"shore")
		Modest.shrink(town,true)
		assert(town.build(site,"well")=="")
		b=town.s.sites[site]
		b.stock=Sim.Book.COST.well.duplicate()
		if paved:
			town.s.sites[G.HOME].stock.stone=100
			for key in town.s.links:
				town.s.paving[key]=true
			town.paths.clear()
			town.revision+=1
		var here:={}
		var waiting:=0
		for i in 500:
			town.advance()
			if b.ready:break
			here[Work.count(b)]=true
			# Builders arrive in turn; work waits for the whole crew.
			if Work.count(b)>0 and not Work.ready(b):
				waiting+=1
				assert(b.progress==0.)
		times.append(town.s.tick)
		assert(b.ready and here.has(0) and here.has(3) and here.size()>2 and waiting>0,str([paved,here,waiting]))
		var folk: Array=town.s.people.values().filter(func(p):return p.duty=="build")
		assert(folk.size()==3 and folk.all(func(p):return p.phase=="back" and p.path.back()==G.HOME and p.tool))
		b.paused=true
		compare(town,125)
		# Settlers II: builders keep trade and tool in the Hall.
		assert(folk.all(func(p):return p.phase=="idle" and p.tool and p.home==G.HOME))
	assert(times[0]>times[1] and times[1]>Sim.Blueprint.seconds("well")*town.HZ,str(times))
	print("PASS grading, pauses and six-person recall, tools, salvage, replay and faster paved approaches ",times)
	quit()
