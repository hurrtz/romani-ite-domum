extends SceneTree

# Fields and water and what the Jade Rivers alone find out, always beside the
# same island without it (research.gd).
const Town=preload("voyage.gd")
const Research=preload("research.gd")
const Fields=preload("fields.gd")
const Forester=preload("forester.gd")
const Skirmish=preload("skirmish.gd")
const Shift=preload("../tests/shift.gd")
const Disk=preload("../storage/saves.gd")
const Terrain=Town.Geology.Terrain
const Clash=Skirmish.Clash
const G=Town.G
const Book=Town.Book
const RIVERS:=3

func valid(state:Dictionary) -> bool:
	return Disk.new().valid({"version":Disk.VERSION,"state":state,"center":Vector2.ZERO,"zoom":1.})

func town(made:=[],options:={}):
	var sim:=Town.new()
	sim.begin_free(960,"village",RIVERS,Town.Options.STANDARD.merged(options,true))
	Research.bring(sim)
	for id in made:Research.learn(sim,id)
	assert(valid(sim.s),str(made))
	return sim

func _init() -> void:
	meadow()
	manure()
	channels()
	sourdough()
	hay()
	grafting()
	granary()
	paper()
	hammers()
	crossbows()
	print("PASS grain and trees on meadow alone, paddies, second sheaves and loaves, wider farms, half the grain, groves without water, a better exchange, paper, two tools from a bar and a bolt from the wall")
	quit()

func shop(sim,kind:String,stock:Dictionary) -> Dictionary:
	var cell:int=Shift.fit(sim,kind,Town.Entrances.AUTO)
	for n in sim.s.sites:
		if n!=cell:
			sim.s.sites[n].paused=true
			for good in ["grain","water","flour","iron","board"]:sim.s.sites[n].stock.erase(good)
	sim.s.sites[cell].stock=stock.duplicate()
	return sim.s.sites[cell]

func after(sim,b:Dictionary,pieces:int,limit:=9000) -> void:
	assert(Shift.until(sim,func():return b.output>=pieces,limit),"%s made %d"%[b.kind,b.output])
	assert(valid(sim.s),b.kind)

func used(sim,kind:String,stock:Dictionary,good:String,pieces:int) -> int:
	var b:=shop(sim,kind,stock)
	after(sim,b,pieces)
	return stock[good]-b.stock.get(good,0)

# Settlers II: six triangles of meadow. Paddies add those of swamp.
func meadow() -> void:
	for land in [1,2,3]:
		var sim=town([],{"size":1,"landscape":land})
		var before:=0
		var wet:=[]
		var plant:=Forester.quality(sim)
		for n in sim.s.land:
			var kinds:=range(6).map(func(i):return Terrain.kind(sim.s,Terrain.face(n,i)))
			var all:bool=kinds.all(func(k):return k==Terrain.MEADOW)
			if Fields.sowable(sim,n):
				assert(all,str(n))
				before+=1
			assert(plant.call(n)<0 or all,str(n))
			if not all and Terrain.MEADOW in kinds and kinds.count(Terrain.WATER)<3 and kinds.all(func(k):return k in [Terrain.MEADOW,Terrain.SWAMP,Terrain.WATER]):wet.append(n)
		assert(before>50)
		Research.learn(sim,"paddies")
		var now:=wet.filter(func(n):return Fields.sowable(sim,n))
		assert(now.size()>before/12,"%d %d"%[land,now.size()])
		assert(sim.s.land.keys().filter(func(n):return Fields.sowable(sim,n)).size()==before+now.size())
		if land!=3:continue
		# A farm beside them sows there and brings the harvest home.
		var cell:=-1
		for n in sim.open_land:
			if sim.can_build(n,"farm",false)=="" and Shift.reach(sim,n) and now.filter(func(p):return G.hops(n,p)<=2).size()>1:
				cell=n
				break
		assert(cell>=0)
		assert(sim.build(cell,"farm")=="")
		sim.put(cell,"farm",true,false,sim.front(cell)-cell)
		sim.reindex()
		assert(Shift.until(sim,func():return now.any(func(n):return sim.s.land[n]=="field"),6000) and valid(sim.s))

func manure() -> void:
	for made in [[],["manure"]]:
		var sim=town(made)
		var b:=shop(sim,"farm",{})
		var steps:=[]
		var last:=0
		for i in 26000:
			sim.advance()
			if b.output!=last:
				steps.append(b.output-last)
				last=b.output
			if steps.size()==8:break
		assert(steps==([1,1,1,2,1,1,1,2] if made else [1,1,1,1,1,1,1,1]),str(steps))
		assert(valid(sim.s))

func channels() -> void:
	var rooms:=[]
	for made in [[],["manure","channels"]]:
		var sim=town(made)
		var cell:int=Shift.fit(sim,"farm",Town.Entrances.AUTO)
		rooms.append(Fields.room(sim,cell))
		var most:=0
		for i in 9000:
			sim.advance()
			if sim.s.sites[cell].has("farming"):most=maxi(most,G.hops(cell,sim.s.sites[cell].farming.trail.back()))
			if i%500==0:assert(valid(sim.s))
		assert(most==(3 if made else 2),str(most))
	assert(rooms[1]>rooms[0])

func sourdough() -> void:
	var flour:=[]
	for made in [[],["manure","channels","sourdough"]]:flour.append(used(town(made),"oven",{"flour":9,"water":9},"flour",8))
	assert(flour==[8,6],str(flour))

func hay() -> void:
	for kind in ["ranch","stable"]:
		var grain:=[]
		for made in [[],["manure","hay"]]:grain.append(used(town(made),kind,{"grain":6,"water":6},"grain",4))
		assert(grain==[4,2],kind+str(grain))

func grafting() -> void:
	for kind in ["orchard","olive"]:
		for made in [[],["nursery","manure","grafting"]]:
			var sim=town(made)
			var b:=shop(sim,kind,{})
			var cell:int=sim.s.sites.find_key(b)
			assert(sim.missing(cell).is_empty()==(made!=[]) and sim.wanted(cell).has("water")==made.is_empty())
			if made:after(sim,b,3)

func granary() -> void:
	for made in [[],["paddies","granary"]]:
		var sim=town(made)
		var usual:Dictionary=sim.Surplus.proceeds("hide")
		assert(sim.Surplus.brings(sim.s,"hide").values()==[2 if made else 1] and usual.values()==[1])

func paper() -> void:
	var plain=town()
	var sim=town(["paper"])
	assert(Research.bill(plain.s,"manure")=={"leather":2,"grain":1} and Research.bill(sim.s,"manure")=={"grain":4})
	assert(Research.study(sim,"manure")=="" and Research.remaining(sim.s)=={"grain":4} and valid(sim.s))

func hammers() -> void:
	var iron:=[]
	for made in [[],["hammers"]]:iron.append(used(town(made),"smith",{"iron":6,"board":6},"iron",4))
	assert(iron==[4,2],str(iron))

# One hit before the first blow, for the first of them only, and nobody dies
# of it.
func crossbows() -> void:
	for made in [[],["hammers","crossbows"]]:
		var ours=town(made)
		var theirs=town()
		var crew:=[theirs.s.guards[0].id,theirs.s.guards[1].id]
		var fight:=Skirmish.fresh()
		var a:=Skirmish.side(theirs,crew)
		var b:=Skirmish.side(ours,[ours.s.guards[0].id])
		Skirmish.step(null,0,fight,a,b,1,10)
		var hurt:Array=crew.map(func(id):return theirs.s.guards[id].get("hurt",0))
		assert(hurt==([1,0] if made else [0,0]) and fight.has("shot")==(made!=[]) and Skirmish.valid(fight,a,b,1,10),str(hurt))
		if not made:continue
		assert(fight.shot==[fight.duels[0].a,10])
		Skirmish.step(null,0,fight,a,b,1,11)
		assert(theirs.s.guards[crew[0]].hurt==1)
		Skirmish.over(fight,[a,b],12)
		assert(not fight.has("shot"))
		theirs.s.guards[crew[1]].hurt=Clash.HEALTH[0]-1
		theirs.s.guards[crew[1]].mend=99
		Skirmish.shoot(fight,a,crew[1],12)
		assert(Clash.health(theirs.s.guards[crew[1]])==1)
		var wrong:=fight.duplicate(true)
		wrong.shot=[crew[1],99]
		assert(not Skirmish.valid(wrong,a,b,1,12))
		assert(not Skirmish.valid(fight,a,Skirmish.side(theirs,[]),1,12))
