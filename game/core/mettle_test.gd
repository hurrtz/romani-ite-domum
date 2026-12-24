extends SceneTree

# The ground before a gate: what counts as forest, coast, mountains or
# wetland, whom it suits, and how it adds to the weather.
const Town=preload("voyage.gd")
const Mettle=preload("mettle.gd")
const Footing=Mettle.Footing
const Climate=Mettle.Climate
const Clash=preload("clash.gd")
const Skirmish=preload("skirmish.gd")
const Terrain=Footing.Terrain
const G=Town.G
const Ground=Footing.Ground

func bare() -> Dictionary:
	var s:={"land":{},"regrowth":{},"seed":1,"culture":0,"tick":0,"options":{},"terrain":PackedByteArray()}
	s.terrain.resize(2*G.SIDE*G.SIDE)
	s.terrain.fill(Terrain.MEADOW)
	for n in G.within(G.HOME,8):s.land[n]=""
	return s

func paint(s:Dictionary,cells:Array,code:int) -> void:
	for n in cells:s.terrain[2*n]=code

func places() -> void:
	var near:Array=G.within(G.HOME,Footing.REACH)
	assert(near.size()==61)
	var s:=bare()
	assert(Footing.at(s,G.HOME)==Ground.OPEN)
	# One tree fewer than a forest is open ground.
	for n in near.slice(0,11):s.land[n]="tree"
	assert(Footing.at(s,G.HOME)==Ground.OPEN)
	s.land[near[11]]="tree"
	assert(Footing.at(s,G.HOME)==Ground.FOREST)
	# A sapling is no cover yet, and a felled tree none any more.
	s.regrowth[near[11]]=0
	assert(Footing.at(s,G.HOME)==Ground.OPEN)
	s.regrowth.clear()
	s.land[near[3]]=""
	assert(Footing.at(s,G.HOME)==Ground.OPEN)
	for row in [[Terrain.WATER,10,Ground.COAST],[Terrain.MOUNTAIN,10,Ground.MOUNTAIN],[Terrain.SNOW,10,Ground.MOUNTAIN],[Terrain.LAVA,10,Ground.MOUNTAIN],[Terrain.SWAMP,6,Ground.WETLAND]]:
		s=bare()
		paint(s,near.slice(0,row[1]-1),row[0])
		assert(Footing.at(s,G.HOME)==Ground.OPEN)
		paint(s,near.slice(0,row[1]),row[0])
		assert(Footing.at(s,G.HOME)==row[2])
	# Where several meet, the one furthest beyond its number names the place.
	paint(s,near.slice(20,40),Terrain.WATER)
	assert(Footing.at(s,G.HOME)==Ground.COAST)
	paint(s,near.slice(0,16),Terrain.SWAMP)
	assert(Footing.at(s,G.HOME)==Ground.WETLAND)
	# Five points away nothing counts, and the rim of the map breaks nothing.
	s=bare()
	paint(s,G.within(G.HOME,8).filter(func(n):return G.hops(n,G.HOME)>Footing.REACH),Terrain.WATER)
	assert(Footing.at(s,G.HOME)==Ground.OPEN)
	Footing.at(s,0)

func peoples() -> void:
	# Romans, Saffron League, Fjord Clans, Jade Rivers, Torc Kindred on open
	# ground, in forest, on the coast, in the mountains and in wetland.
	var table:=[[1,-1,0,0,0],[1,-1,0,0,0],[0,0,1,-1,0],[-1,0,1,0,1],[-1,1,0,0,0]]
	for c in 5:assert(range(5).map(func(g):return Footing.suits(c,g))==table[c])
	assert(Mettle.portrait(0)=="Soldiers strong on open ground, weak in forest and in winter.")
	assert(Mettle.portrait(3)=="Soldiers strong in wetland and on the coast, weak on open ground and in winter.")
	assert(Mettle.portrait(2)=="Soldiers strong on the coast and in winter, weak in the mountains and in a heatwave.")

func odds() -> void:
	var s:=bare()
	var here:=G.HOME
	# Open ground: five blows to three would be 625, and nobody gets more than 600.
	assert(Mettle.odds(s,here,0,4,false)==600 and Mettle.odds(s,here,4,0,false)==400)
	assert(Mettle.odds(s,here,0,1,false)==500 and Mettle.odds(s,here,0,2,false)==556 and Mettle.odds(s,here,2,3,true)==571)
	assert(Mettle.odds(s,Mettle.NOWHERE,0,4,false)==500)
	assert(Mettle.reasons(s,here,[0,0],[4],false)==["Open ground: yours +25%, theirs −25%"])
	assert(Mettle.reasons(s,here,[0,2],[2],false)==["Open ground: yours +13%, theirs as usual"])
	assert(Mettle.reasons(s,here,[2],[2],false)==[] and Mettle.reasons(s,Mettle.NOWHERE,[0],[4],false)==[])
	assert(Mettle.post(s,here,0)=="Open ground: your soldiers +25%" and Mettle.post(s,here,2)=="" and Mettle.weak(s,here,3))
	# Winter and forest: Romans suffer twice, Celts gain once, and the cap holds.
	s.options.seasons=true
	s.tick=7*Climate.DAY
	for n in G.within(here,2):s.land[n]="tree"
	assert(Mettle.reasons(s,here,[0],[4],false)==["Cold: yours −25%, theirs as usual","Forest: yours −25%, theirs +25%"])
	assert(Mettle.strength(Climate.Air.COLD,Ground.FOREST,0,false)==2 and Mettle.odds(s,here,0,4,false)==400)
	# The two cancel out for Vikings in the mountains.
	assert(Mettle.strength(Climate.Air.COLD,Ground.MOUNTAIN,2,false)==4)
	# Whatever comes together, equal ranks keep about one duel in four.
	for hits in Clash.HEALTH:
		var least:=Clash.chance(hits,hits,1000-Mettle.MOST)
		assert(least>.22 and least<.33,str([hits,least]))

# A fight uses the ground of the building it is for, and what the window
# promised is what happens.
func fights() -> void:
	var sim:=Town.new()
	sim.begin_free(144,"battle",0,Town.Options.STANDARD,[{"level":0,"culture":4}])
	var foe=sim.rivals[0]
	var gate:int=foe.s.home
	var seen:={}
	for wood in [false,true]:
		for n in G.within(gate,Footing.REACH):
			if sim.s.land.get(n,"") in ["","tree"]:sim.s.land[n]="tree" if wood else ""
		var place:=Footing.at(foe.s,gate)
		seen[place]=true
		var one:={"guards":[{"id":0,"rank":0,"wins":0}],"crew":[0],"s":sim.s}
		var two:={"guards":[{"id":0,"rank":0,"wins":0}],"crew":[0],"s":foe.s}
		var fight:=Skirmish.fresh()
		Skirmish.step(sim,foe.front(gate),fight,one,two,1,sim.s.tick,gate)
		assert(fight.duels[0].get("odds",Clash.EVEN)==Mettle.odds(sim.s,gate,0,4,false))
		assert(Skirmish.valid(fight,one,two,1,sim.s.tick))
		fight=Skirmish.fresh()
		Skirmish.step(sim,foe.front(gate),fight,one,two,1,sim.s.tick)
		assert(not fight.duels[0].has("odds"))
	assert(seen.has(Ground.FOREST) and seen.size()==2,str(seen))

func _init() -> void:
	places()
	peoples()
	odds()
	fights()
	print("PASS forest, coast, mountains and wetland around a gate, whom they suit, the sum with the weather and its limit")
	quit()
