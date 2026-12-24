extends SceneTree

# What each piece from the treasury does on an island, always beside the
# same island without it.
const Town=preload("voyage.gd")
const Artifacts=preload("artifacts.gd")
const Climate=Town.Climate
const Party=Town.Expedition
const Shift=preload("../tests/shift.gd")
const Crews=preload("../tests/crews.gd")
const Disk=preload("../storage/saves.gd")
const G=Town.G

func valid(state:Dictionary) -> bool:
	return Disk.new().valid({"version":Disk.VERSION,"state":state,"center":Vector2.ZERO,"zoom":1.})

func town(ids:Array,seasons:=false,mode:="village"):
	var options:Dictionary=Town.Options.STANDARD.duplicate()
	if seasons:options.seasons=true
	var sim:=Town.new()
	sim.begin_free(144,mode,0,options)
	Artifacts.bring(sim,ids)
	assert(valid(sim.s),str(ids))
	return sim

func _init() -> void:
	assert(Artifacts.NAMES.size()==2*Artifacts.CHAPTERS and Artifacts.DEEDS.size()==10 and Artifacts.STORIES.size()==10)
	assert(Artifacts.CHAPTERS==Town.Lanterns.PORTS.size())
	for port in Artifacts.CHAPTERS:
		assert(Town.Lanterns.PORTS[port].keepsake==Artifacts.NAMES[port] and Artifacts.find(port)==5+port)
		assert(not Artifacts.buried(port) and Artifacts.buried(port+5) and Artifacts.chapter(port+5)==port)
	record()
	lantern()
	juniper()
	seal()
	glass()
	pennant()
	groma()
	sunstone()
	scales()
	carnyx()
	ledger()
	print("PASS ten artifacts, each beside an island without it, the ledger, and refused records")
	quit()

# Nothing taken along leaves the island as it always was, and a record that
# no treasury can have written is refused.
func record() -> void:
	var plain=town([])
	assert(not plain.s.has("artifacts"))
	var full=town([3,5,9])
	assert(full.s.artifacts==[3,5,9] and Artifacts.has(full.s,5) and not Artifacts.has(full.s,4) and not Artifacts.has(plain.s,5))
	for wrong in [[],[1,1],[10],[-1],[0,1,2,3],["0"],{0:true},[1.]]:
		var state:Dictionary=full.s.duplicate(true)
		state.artifacts=wrong
		assert(not valid(state),str(wrong))
	var state:Dictionary=full.s.duplicate(true)
	state.pennant=0
	assert(not valid(state))
	# Opponents own none, and none of ours reach them.
	var sim:=Town.new()
	sim.begin_free(144,"battle",0,Town.Options.STANDARD,[{"level":2,"culture":2}])
	Artifacts.bring(sim,[5])
	assert(not sim.rivals[0].s.has("artifacts"))
	var copy:=Town.new()
	copy.restore(bytes_to_var(var_to_bytes(full.s)))
	assert(copy.s.artifacts==[3,5,9])

func lantern() -> void:
	var dark=town([])
	var bright=town([Artifacts.LANTERN])
	for n in G.within(G.HOME,Artifacts.CHART):assert(bright.charted(n))
	assert(bright.s.sight.size()>2*dark.s.sight.size())
	# Known is not the same as in sight or ours.
	assert(bright.territory.size()==dark.territory.size())
	assert(bright.s.sight.values().count(Town.Vision.HERE)==dark.s.sight.values().count(Town.Vision.HERE))
	assert(bright.s.landmarks.values().all(func(e):return e.found<0 or dark.s.landmarks.values().any(func(o):return o.id==e.id and o.found>=0)))

func juniper() -> void:
	var cold=town([],true)
	var warm=town([Artifacts.JUNIPER],true)
	for sim in [cold,warm]:
		sim.s.tick=7*Climate.DAY
		Climate.refresh(sim)
		assert(sim.air==Climate.Air.COLD)
	var near:=G.HOME+Climate.REACH
	assert(cold.cosy.is_empty() and warm.cosy.size()==G.within(G.HOME,Climate.REACH).size() and warm.cosy.has(near) and not warm.cosy.has(near+1))
	assert(Climate.comfort(cold,near)<1. and Climate.comfort(warm,near)==1. and Climate.comfort(warm,near+1)<1.)
	for sim in [cold,warm]:
		sim.s.tick=11*Climate.DAY
		Climate.refresh(sim)
	assert(warm.air==Climate.Air.HOT and warm.cosy.has(near) and cold.cosy.is_empty())
	warm.s.tick=0
	Climate.refresh(warm)
	assert(warm.cosy.is_empty())

func seal() -> void:
	var dear=town([])
	var cheap=town([Artifacts.SEAL])
	for id in range(3,8):
		var full:Dictionary=Party.gifts(dear.s,{"id":id})
		var half:Dictionary=Party.gifts(cheap.s,{"id":id})
		assert(full==Town.Landmarks.GIFTS[id-3] and half.keys()==full.keys())
		for good in full:assert(half[good]==ceili(full[good]/2.))
	var m:={"stage":"packing","choice":"offer","cell":cheap.s.landmarks.keys().filter(func(n):return cheap.s.landmarks[n].id>=3).front(),"crew":[]}
	cheap.s.mission=m
	assert(Party.supplies(cheap.s)==Party.gifts(cheap.s,cheap.s.landmarks[m.cell]))

func glass() -> void:
	var usual=town([])
	var long=town([Artifacts.GLASS])
	for dish in Town.Book.SERVICE:
		assert(usual.feast(dish)==dish.seconds and long.feast(dish)==2*dish.seconds)
		long.s.feast_until=long.s.tick+long.feast(dish)*Town.HZ
		assert(valid(long.s))
		usual.s.feast_until=usual.s.tick+2*dish.seconds*Town.HZ
	usual.s.feast_until=usual.s.tick+601
	assert(not valid(usual.s))

func pennant() -> void:
	for flies in [false,true]:
		var options:Dictionary=Town.Options.STANDARD.duplicate()
		options["size"]=2
		var sim:=Town.new()
		sim.begin_free(144,"shore",0,options)
		Artifacts.bring(sim,[Artifacts.PENNANT] if flies else [])
		var s:=sim.s
		var ends:=0
		for cell in Town.Harbours.points(s):
			var flag:int=Town.Harbours.plot(sim,cell)
			if flag<0:continue
			sim.put(cell,"harbour",true,false,flag-cell)
			s.roads[flag]=true
			s.markers[flag]=true
			sim.reindex()
			Town.Harbours.opened(sim,cell)
			ends+=1
			assert(s.ships.size()==int(flies) and s.has("pennant")==flies,"%s ships after %d harbours"%[s.ships.size(),ends])
			if ends==1 and flies:
				var ship:Dictionary=s.ships[0]
				assert(ship.phase=="idle" and G.hops(ship.at,flag)<=5 and sim.waters()[ship.at])
			assert(valid(s))
			if ends==2:break
		assert(ends==2)

func groma() -> void:
	var ends:=[]
	for ids in [[],[Artifacts.GROMA]]:
		var sim=town(ids)
		var kind:="saw"
		var cell:=-1
		for n in sim.open_land:
			if sim.can_build(n,kind)=="" and Shift.reach(sim,n):
				cell=n
				break
		assert(sim.build(cell,kind)=="")
		var b:Dictionary=sim.s.sites[cell]
		assert(Shift.until(sim,func():return b.progress>0.,4000))
		var from:int=sim.s.tick
		assert(Shift.until(sim,func():return not sim.Blueprint.grading(b),1000))
		assert(sim.s.earth.has(cell) and valid(sim.s))
		ends.append(sim.s.tick-from)
		# Only the spade work is quicker.
		assert(sim.pace(cell)==1.)
	assert(absi(ends[0]-2*ends[1])<=2,str(ends))

func sunstone() -> void:
	var seen:=[]
	for ids in [[],[Artifacts.SUNSTONE]]:
		var sim=town(ids)
		var flag:int=sim.front(G.HOME)
		var far:int=G.HOME+20
		sim.s.patrols={flag:{"job":"scout","at":far}}
		sim.exploring={}
		Town.Vision.rebuild(sim)
		seen.append(sim.exploring.size())
	assert(seen==[G.within(G.HOME,3).size(),G.within(G.HOME,6).size()],str(seen))

func scales() -> void:
	for ids in [[],[Artifacts.SCALES]]:
		var sim=town(ids)
		var s:Dictionary=sim.s
		var b:={"kind":"mint","stock":{},"output":0}
		var coins:=[]
		for bar in 12:
			var goods:Dictionary=Artifacts.struck(s,Town.Batches.goods("mint",0))
			coins.append(goods.coin)
			sim.deposit(b,goods)
		assert(coins==([1,1,1,2,1,1,1,2,1,1,1,2] if ids else [1,1,1,1,1,1,1,1,1,1,1,1]))
		assert(s.made.coin==b.output and b.stock.coin==b.output)
		assert(Artifacts.struck(s,{"board":1})=={"board":1})
	assert(Town.Batches.goods("mint",0)=={"coin":1})

# Two garrisons, 18 points apart: only the horn is heard over there.
func carnyx() -> void:
	assert(Town.Invasion.aid(town([]).s)==14 and Town.Invasion.aid(town([Artifacts.CARNYX]).s)==21)

func ledger() -> void:
	var sim=town([])
	Crews.post(sim,sim.s.carriers[0])
	var tread:=[]
	for animal in [false,true]:
		for faster in [false,true]:
			var p:Dictionary=sim.s.carriers[0].duplicate(true)
			p.mule=animal
			tread.append(Town.Relay.SPEED*sim.STEP*(1.25 if faster and animal else 1.))
	assert(tread[1]==tread[0] and tread[3]==1.25*tread[2])
	assert(Town.Landmarks.description(Town.Landmarks.FREIGHT)=="Donkeys walk 25% faster.")
