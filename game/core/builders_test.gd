extends SceneTree

const Sim = preload("voyage.gd")
const G = Sim.G
const Builders = Sim.Builders
const Disk = preload("../storage/saves.gd")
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
		assert(Builders.valid(town.s))
		if i%10==0:assert(town.s==next.s)
	assert(town.s==next.s)

func _init() -> void:
	var town:=Sim.new()
	var site:=G.at(-2,2)
	town.begin(144,"shore")
	assert(town.build(site,"citadel")=="")
	var b:Dictionary=town.s.sites[site]
	town.advance()
	assert(b.builders.positions.size()==5 and Builders.count(b)==1)
	var path:Array=b.builders.route
	assert(path==town.route(G.HOME,site) and path.size()==5)
	assert(town.remove_road(path[1])=="Builders are walking this road")
	var walking:=snapshot(town)
	for value in [null,"stone",3,-.6,INF,NAN,4.1]:
		var broken:=walking.duplicate(true)
		broken.state.sites[site].builders.positions[0]=value
		assert(not disk.valid(broken),str(value))
	var corrupt:=walking.duplicate(true)
	corrupt.state.sites[site].builders.route[2]=G.HOME
	assert(not disk.valid(corrupt))
	b.paused=true
	var holding:Dictionary=b.builders.duplicate(true)
	compare(town,43)
	assert(b.builders==holding and is_equal_approx(b.progress,.1))
	b.paused=false
	for i in 12:town.advance()
	var out:Array=b.builders.positions.duplicate()
	assert(out.front()>0 and out.back()<0)
	assert(town.retire(site)=="")
	assert(not town.s.sites.has(site) and town.s.returning.size()==1)
	var team:Dictionary=town.s.returning.front()
	assert(team.positions.size()==6 and team.positions.front()==4.0)
	for i in out.size():assert(team.positions[i+1]==maxf(0,out[i]))
	assert(town.remove_road(path[1])=="Builders are walking this road")
	var back:=snapshot(town)
	for key in ["kind","positions","route"]:
		corrupt=back.duplicate(true)
		corrupt.state.returning.front().erase(key)
		assert(not disk.valid(corrupt))
	for value in [null,"road",1,-.25,INF,NAN,9.0]:
		corrupt=back.duplicate(true)
		corrupt.state.returning.front().positions[2]=value
		assert(not disk.valid(corrupt))
	compare(town,24)
	assert(Builders.busy(town.s,path[1]) and not Builders.busy(town.s,path[3]))
	assert(town.remove_road(path[3])=="")
	compare(town,48)
	assert(not town.s.has("returning") and not Builders.busy(town.s,path[1]))

	var times:=[]
	for paved in [false,true]:
		town.begin(144,"shore")
		assert(town.build(site,"well")=="")
		b=town.s.sites[site]
		b.stock=Sim.Book.COST.well.duplicate()
		if paved:
			town.s.shells=100
			for road in town.s.roads:
				assert(town.upgrade_road(road)=="")
		var here:={}
		var waiting:=0
		for i in 100:
			town.advance()
			assert(Builders.valid(town.s))
			if b.ready:break
			here[Builders.count(b)]=true
			if b.progress==3 and b.has("builders"):waiting+=1
		times.append(town.s.tick)
		assert(b.ready and here.size()==3 and town.s.returning.size()==1)
		assert((waiting>0)==(not paved))
		assert(town.s.returning[0].positions.size()==3)
		b.paused=true
		compare(town,80)
		assert(not town.s.has("returning"))
	assert(times==[66,60],str(times))
	# Existing in-progress saves have no crew in transit.
	town.begin(144,"village")
	assert(town.build(site,"saw")=="")
	b=town.s.sites[site]
	b.progress=2.7
	snapshot(town)
	town.advance()
	assert(not b.has("builders") and Builders.count(b)==4)
	print("PASS staggered builders, paused approaches, cancelled crew recalled from the road, saved returns and six ticks saved on stone")
	quit()
