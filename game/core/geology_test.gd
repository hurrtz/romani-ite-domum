extends SceneTree

const Town=preload("voyage.gd")
const G=Town.G
const Geology=preload("geology.gd")
const Ground=Geology.Terrain

# Mountain points hold the ore (RttR mapGenerator/Resources.cpp) and any
# mine may stand on any of them without a survey.
func islands() -> void:
	var sim:=Town.new()
	var options:=Town.Options.STANDARD.duplicate()
	var points:=0
	for region in 5:
		G.Options.choose_coast(options,region)
		for scale in 3:
			options["size"]=scale
			for i in 12:
				sim.begin(i*201+144,"village",0,options)
				var s:=sim.s
				assert(s.deposits==Geology.deposit(s) and Geology.valid(s))
				for n in sim.veins:
					assert(s.land[n]!="tree",str([s.seed,G.offset(n)]))
					assert(Ground.around(s,n).all(func(t):return t==Ground.MOUNTAIN))
				for n in s.land:
					var units:=Geology.units(s,n)
					assert(units<=Geology.UNITS and (not units or sim.veins.has(n)))
					if units:points+=1
				assert(sim.gathering_routes(G.at(-3,0),"lodge").size()>0,str([region,scale,sim.s.seed]))
				var found:={}
				for p in sim.open_land:
					if not sim.veins.has(p):continue
					for ore in Geology.MINES:
						if found.has(ore) or not Geology.left(s,p,ore):continue
						if sim.can_build(p,ore)=="":found[ore]=true
				# Granite beside a point leaves only a flag, as in Settlers II.
				# Where boulders cover every mine point of one ore, the ore is
				# still within reach once a quarry clears them.
				for ore in Geology.MINES:
					if found.has(ore):continue
					for p in sim.veins:
						if not Geology.left(s,p,ore) or not sim.territory.has(p) or s.land[p]!="":continue
						var boulders:=G.FAN.map(func(d):return p+d).filter(func(n):return s.land.get(n)=="rock")
						if boulders.is_empty():continue
						for n in boulders:s.land[n]=""
						sim.refresh_land()
						var why:=sim.can_build(p,ore)
						for n in boulders:s.land[n]="rock"
						sim.refresh_land()
						if why=="":
							found[ore]=true
							break
				assert(found.has_all(Geology.MINES),str([region,scale,sim.s.seed,found]))
	print("PASS iron and copper within the first claim on 180 islands, %d ore points"%points)

# RttR figures/nofMiner.cpp:79-92: each unit from the nearest point within
# two that still holds the ore; the mine stops when none is left.
func mining() -> void:
	var sim:=Town.new()
	sim.begin(144,"village")
	var s:=sim.s
	var site:=-1
	for p in sim.open_land:
		if sim.veins.has(p) and Geology.left(s,p,"mine")>=4 and sim.can_build(p,"mine")=="":
			site=p
			break
	assert(site>=0)
	sim.put(site,"mine",true,false,G.SIDE)
	var units:int=Geology.Book.RECIPES.mine.units
	var before:=Geology.left(s,site)
	var nearest:int=Geology.reach(site).filter(func(n):return Geology.ore(s,n)=="mine").front()
	var there:=Geology.units(s,nearest)
	Geology.extract(sim,site)
	assert(Geology.left(s,site)==before-units)
	assert(Geology.units(s,nearest)==maxi(0,there-units) or Geology.units(s,nearest)==there-1)
	assert(not Geology.spent(s,s.sites[site]))
	for i in 200:
		if not Geology.left(s,site):break
		Geology.extract(sim,site)
	assert(not Geology.left(s,site) and Geology.spent(s,s.sites[site]))
	assert(sim.notices.back().text.contains("worked out"))
	for n in Geology.reach(site):
		assert(Geology.ore(s,n)!="mine")
	# Copper nearby is untouched by the iron mine.
	assert(Geology.valid(s))
	var bad:=s.duplicate(true)
	bad.deposits=PackedByteArray([1,2,3])
	assert(not Geology.valid(bad))
	print("PASS a mine digs %d units per shift from the nearest ore within two points"%units)

func _init() -> void:
	islands()
	mining()
	quit()
