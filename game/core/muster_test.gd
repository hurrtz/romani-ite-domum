extends SceneTree

# The watch and what the Torc Kindred alone find out, always beside the same
# island without it (research.gd).
const Forts=preload("../tests/forts.gd")
const Shift=preload("../tests/shift.gd")
const Disk=preload("../storage/saves.gd")
const Forester=preload("forester.gd")
const Town=Forts.Town
const Research=Town.Research
const Watch=Town.Garrison
const War=Town.Invasion
const Clash=War.Clash
const Skirmish=War.Skirmish
const Terrain=Town.Geology.Terrain
const Vision=Town.Vision
const G=Town.G
const KINDRED:=4

func valid(state:Dictionary) -> bool:
	return Disk.new().valid({"version":Disk.VERSION,"state":state,"center":Vector2.ZERO,"zoom":1.})

func town(made:=[]):
	var sim:=Town.new()
	sim.begin_free(960,"village",KINDRED,Town.Options.STANDARD)
	Research.bring(sim)
	for id in made:learn(sim,id)
	assert(valid(sim.s),str(made))
	return sim

# With everything it builds on.
func learn(sim,id:String) -> void:
	while Research.lacking(sim.s,id):learn(sim,Research.lacking(sim.s,id)[0])
	if not Research.has(sim.s,id):Research.learn(sim,id)

# Two forts, ours beside theirs, and what our side knows.
func front(ours:int,theirs:int,made:Array) -> Array:
	var both:=Forts.setup(ours,theirs,KINDRED)
	Research.bring(both[0])
	for id in made:learn(both[0],id)
	both[0].update_borders()
	return both

func whole(sim) -> bool:
	var record:Dictionary=Disk.new().prepare({"version":Disk.VERSION,"state":sim.s,"center":Vector2.ZERO,"zoom":1.})
	if not record:return false
	var data:Dictionary=bytes_to_var(var_to_bytes(record))
	return Disk.Battle.unpack(data.state) and Disk.new().valid(data)

func _init() -> void:
	signals()
	train()
	forge()
	surgeon()
	honours()
	coppice()
	mead()
	warpaths()
	hillforts()
	raid()
	print("PASS fires that show more, longer reach, two swords from a bar, quicker healing, ranks won in duels, woods from stumps, mead for ale, faster marches, wider hill forts and cattle from a raid")
	quit()

func signals() -> void:
	for made in [[],["signals"]]:
		var sim=front(3,1,made)[0]
		sim.s.sight.clear()
		Vision.rebuild(sim)
		var post:int=sim.s.sites.keys().filter(func(n):return sim.s.sites[n].kind=="fort")[0]
		var reach:int=Watch.holds(sim.s,post,3)
		var seen:=func(ring:int) -> bool:
			return G.within(post,ring).filter(func(n):return G.hops(n,post)==ring).all(func(n):return sim.s.sight.get(n)==Vision.HERE)
		assert(seen.call(reach+3) and seen.call(reach+6)==(made!=[]) and not seen.call(reach+7))

func train() -> void:
	var far:int=Watch.Command.REACH
	var counts:=[]
	for made in [[],["train"]]:
		var s:Dictionary=town(made).s
		s.command=Watch.Command.START.duplicate()
		s.command.attack=5
		counts.append([far,far+1,far+7,far+9].map(func(way):return Watch.Command.attackers(s,6,way)))
	assert(counts==[[5,4,0,0],[5,5,5,3]],str(counts))

func shop(sim,kind:String,stock:Dictionary) -> Dictionary:
	var cell:int=Shift.fit(sim,kind,Town.Entrances.AUTO)
	for n in sim.s.sites:
		if n==cell:continue
		sim.s.sites[n].paused=true
		for good in ["iron","coal","ale","honey","meat","bread"]:sim.s.sites[n].stock.erase(good)
	sim.s.sites[cell].stock=stock.duplicate()
	return sim.s.sites[cell]

func forge() -> void:
	for kind in ["swordsmith","armourer"]:
		var left:=[]
		for made in [[],["forge"]]:
			var sim=town(made)
			var b:=shop(sim,kind,{"iron":6,"coal":6})
			var pieces:int=4*Town.Book.RECIPES[kind].units
			assert(Shift.until(sim,func():return b.output>=pieces,9000) and valid(sim.s))
			left.append([b.stock.get("iron",0),b.stock.get("coal",0)])
		assert(left==[[2,2],[4,2]],kind+str(left))

func surgeon() -> void:
	var waits:=[]
	for made in [[],["surgeon"]]:
		var sim=town(made)
		var g:Dictionary=sim.s.guards[0]
		g.rank=4
		var from:int=sim.s.tick
		Clash.wound(sim.s,from,g,1)
		assert(Shift.until(sim,func():return not g.has("hurt"),9000) and valid(sim.s))
		waits.append(sim.s.tick-from)
	assert(absf(waits[1]*2./waits[0]-1.)<.15,str(waits))

# The rank comes at once, more strength only with the healing.
func honours() -> void:
	for made in [[],["honours"]]:
		var ours=town(made)
		var theirs=town()
		for n in 40:
			var one:Dictionary=ours.s.guards[0]
			var two:Dictionary=theirs.s.guards[0]
			for g in [one,two]:
				g.rank=0
				for key in ["hurt","mend","dead","outside"]:g.erase(key)
			ours.s.seed=n
			var fight:=Skirmish.fresh()
			var a:={"guards":[one],"crew":[0],"s":ours.s}
			var b:={"guards":[two],"crew":[0],"s":theirs.s}
			Skirmish.step(null,0,fight,a,b,1,10)
			var left:=Skirmish.result(a,b,fight.duels[0])
			Skirmish.step(null,0,fight,a,b,1,10+Skirmish.Duel.TICKS)
			assert(one.rank==(1 if made and left.x else 0) and two.rank==0)
			if left.x:assert(Clash.health(one)==left.x and one.has("hurt")==(left.x<Clash.HEALTH[one.rank]))

func coppice() -> void:
	for made in [[],["coppice"]]:
		var sim=town(made)
		var s:Dictionary=sim.s
		var hut:=Shift.fit(sim,"lodge",Town.Entrances.AUTO)
		for n in s.sites:
			if s.sites[n].kind in ["lodge","forester"] and n!=hut:s.sites[n].paused=true
		assert(Shift.until(sim,func():return sim.connected(hut),50))
		var plant:=Forester.quality(sim)
		var near:=[]
		var far:=[]
		s.stumps.clear()
		for n in sim.territory:
			if s.land.get(n)!="" or plant.call(n)<0:continue
			(near if G.hops(hut,n)<=Forester.Trails.REACH.lodge else far).append(n)
			s.stumps[n]=s.tick
		assert(near.size()>4 and far.size()>4 and valid(s))
		for i in Forester.REST-60:sim.advance()
		assert(near.all(func(n):return s.land[n]!="tree"))
		for i in 130:sim.advance()
		var grown:=near.filter(func(n):return s.land[n]=="tree")
		assert(grown.is_empty()==made.is_empty() and valid(s),str(grown.size()))
		assert(far.all(func(n):return s.land[n]!="tree"))
		if made:assert(grown.all(func(n):return s.regrowth.has(n) and not s.stumps.has(n)))
	# Without the hut the clearing stays open.
	var sim=town(["coppice"])
	for n in sim.s.sites:
		if sim.s.sites[n].kind=="lodge":sim.s.sites[n].paused=true
	for n in sim.territory:
		if sim.s.land.get(n)=="":sim.s.stumps[n]=0
	sim.s.tick=5000
	Forester.coppice(sim)
	assert(sim.s.regrowth.is_empty())

func mead() -> void:
	for made in [[],["mead"]]:
		var sim=town(made)
		var b:=shop(sim,"pantry",{"meat":3,"bread":3,"honey":3})
		var cell:int=sim.s.sites.find_key(b)
		assert(sim.missing(cell).is_empty()==(made!=[]))
		assert(Research.instead(sim.s,"barracks")==(["ale","honey"] if made else []) and Research.instead(sim.s,"quartermaster")==Research.instead(sim.s,"barracks"))
		if not made:continue
		assert(Shift.until(sim,func():return b.output>=3,3000) and b.has("instead") and b.stock.honey==2 and valid(sim.s))

# From the door to the enemy's gate.
func warpaths() -> void:
	var ticks:=[]
	for made in [[],["warpaths"]]:
		var both:=front(6,1,made)
		var sim=both[0]
		assert(War.send(sim,both[1],both[3],5)=="")
		var m:Dictionary=sim.s.marches[0]
		assert(m.columns.values().all(func(c):return c.has("swift")==(made!=[])))
		assert(Shift.until(sim,func():return m.stage!="out",2000) and whole(sim))
		ticks.append(sim.s.tick-m.started)
	assert(absf(ticks[1]/float(ticks[0])-Research.SWIFT)<.06,str(ticks))

# A watchtower on the first plot that suits, with its soldiers in it.
func fort(sim,suits:Callable) -> int:
	for n in sim.open_land:
		if sim.can_build(n,"fort",false)!="" or not Shift.reach(sim,n) or not suits.call(n):continue
		assert(sim.build(n,"fort")=="")
		sim.put(n,"fort",true,false,sim.front(n)-n)
		sim.reindex()
		assert(Shift.until(sim,func():return Watch.present(sim.s,n).size()>1,6000))
		return n
	assert(false,"No plot")
	return -1

func hillforts() -> void:
	var plain=town()
	var sim=town(["hillforts"])
	var high:=0
	for n in sim.s.land:
		var beside:bool=G.within(n,1).any(func(p):return Terrain.MOUNTAIN in Terrain.around(sim.s,p))
		var usual:int=Town.Book.GARRISONS.fort.reach
		assert(Watch.holds(plain.s,n,2,"fort")==usual and Watch.holds(sim.s,n,2,"fort")==usual+int(beside) and Watch.holds(sim.s,n,0,"fort")==0)
		high+=int(beside)
	assert(high>10)
	# What is claimed grows on the day of the discovery.
	for late in 2:
		var other=town()
		fort(other,func(n):return (Watch.holds(sim.s,n,1,"fort")>Watch.holds(plain.s,n,1,"fort"))==(late==1))
		var held:int=other.territory.size()
		learn(other,"hillforts")
		assert((other.territory.size()>held)==(late==1) and valid(other.s),"%d %d"%[held,other.territory.size()])

func raid() -> void:
	for made in [[],["raid"]]:
		var both:=front(6,1,made)
		var sim=both[0]
		for g in sim.s.guards:
			if g.station==both[2]:g.rank=4
		assert(War.send(sim,both[1],both[3],5)=="")
		assert(Shift.until(sim,func():return sim.s.sites.has(both[3]),4000))
		assert(sim.s.sites[both[3]].stock.get("cattle",0)==(2 if made else 0) and whole(sim))
	# Whatever a garrison does not need goes to the store by road.
	var sim=town()
	var post:=fort(sim,func(_n):return true)
	sim.s.sites[post].stock.cattle=2
	var before:int=sim.total_stock().get("cattle",0)
	assert(Shift.until(sim,func():return not sim.s.sites[post].stock.get("cattle",0),3000) and sim.total_stock().get("cattle",0)<=before and valid(sim.s))
