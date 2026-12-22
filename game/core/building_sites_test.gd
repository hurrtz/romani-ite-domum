extends SceneTree

# Settlers II building rules (RttR's BQCalculator) in every mode.
const Town=preload("voyage.gd")
const Story=preload("lanterns.gd")
const G=Town.G
const Size=Town.Blueprint.Size
const STEP:=Town.Lots.ALTITUDE
const Ground=preload("terrain.gd")

# A flat, open patch of Free Play ground well inside the claim.
func meadow() -> Array:
	var sim:=Town.new()
	sim.begin_free(144,"village")
	var c:=G.at(-3,-2)
	for n in G.near(c,3.):
		if not sim.s.land.has(n):continue
		sim.s.land[n]=""
		sim.s.rise[n]=0
		for i in 6:sim.s.terrain[Ground.face(n,i)]=Ground.MEADOW
		sim.veins.erase(n)
	sim.refresh_land()
	assert(sim.territory.has(c) and not sim.border.has(c))
	return [sim,c]

func sizes() -> void:
	for kind in Town.Book.NAMES:
		assert(Town.Blueprint.size_of(kind) in [Size.SMALL,Size.MEDIUM,Size.LARGE,Size.SPECIAL])
	assert(Town.Blueprint.size_of("hall")==Size.SPECIAL)
	# The Settlers II sizes (RttR BuildingConsts.h): Hut, House, Castle.
	var expected:={Size.SMALL:["picket","post","lookout","lodge","forester","quarry","pier","hunter","well","mine","copperpit"],
		Size.MEDIUM:["fort","saw","mill","oven","brew","foundry","smith","mint","tanner","butcher","store","yard","swordsmith","toolwright","smeltery"],
		Size.LARGE:["citadel","farm","ranch","stable","kiln","terrace"]}
	for size in expected:
		for name in expected[size]:assert(Town.Blueprint.size_of(name)==size,name)
	var count:={}
	for kind in Town.Blueprint.PLANS:
		var size:=Town.Blueprint.size_of(kind)
		count[size]=count.get(size,0)+1
		assert(Town.Blueprint.levels(kind)==(size>=Size.MEDIUM))
	print("PASS four foundation sizes as in Settlers II: %s"%[count])

func objects() -> void:
	var made:=meadow()
	var sim=made[0]
	var c:int=made[1]
	var s:Dictionary=sim.s
	assert(sim.capacity(c)==Size.SPECIAL and Town.Lots.terrain(s,sim.veins,c)==Town.Lots.Terrain.PLAIN)
	for d in G.FAN:
		# A building beside the point leaves room for nothing at all.
		s.sites[c+d]={"kind":"house"}
		assert(Town.Lots.capacity(s,c)==Size.NONE)
		assert(Town.Lots.issue(s,c,"house")=="Only a flag fits · Too close to a building")
		s.sites.erase(c+d)
		# Granite and fire leave a flag. A tree or a sapling leaves a hut.
		s.land[c+d]="rock"
		assert(sim.capacity(c)==Size.NONE and sim.can_build(c,"well",false).contains("granite"))
		s.land[c+d]="tree"
		assert(sim.capacity(c)==Size.SMALL and sim.can_build(c,"well",false)=="")
		assert(sim.can_build(c,"saw",false).begins_with("Trees nearby"))
		s.land[c+d]=""
		# A grain field leaves a flag, like granite.
		s.land[c+d]="field"
		assert(Town.Lots.capacity(s,c)==Size.NONE)
		s.land[c+d]=""
		s.burns={c+d:{}}
		assert(Town.Lots.capacity(s,c)==Size.NONE)
		s.erase("burns")
	for d in G.RING:
		s.sites[c+d]={"kind":"house"}
		assert(Town.Lots.capacity(s,c)==Size.MEDIUM)
		assert(Town.Lots.issue(s,c,"terrace").begins_with("Too close to a building · Medium"))
		s.sites.erase(c+d)
	assert(sim.capacity(c)==Size.SPECIAL)
	print("PASS buildings, granite, fire, trees and saplings around a point")

func heights() -> void:
	var made:=meadow()
	var sim=made[0]
	var c:int=made[1]
	var s:Dictionary=sim.s
	for d in G.FAN:
		s.rise[c+d]=3*STEP
		assert(sim.capacity(c)==Size.SPECIAL)
		s.rise[c+d]+=1
		assert(sim.capacity(c)==Size.NONE and sim.can_build(c,"well",false).contains("steep"))
		s.rise[c+d]=0
	for d in G.RING:
		s.rise[c+d]=2*STEP
		assert(sim.capacity(c)==Size.SPECIAL)
		s.rise[c+d]+=1
		assert(sim.capacity(c)==Size.SMALL and sim.can_build(c,"saw",false).begins_with("Steep slope"))
		s.rise[c+d]=0
	# The flag may be one step above the door, no more.
	for d in G.FAN:s.rise[c+d]=STEP
	assert(sim.capacity(c)==Size.SPECIAL and Town.Entrances.choices(sim,c,0).size()>0)
	for d in G.FAN:s.rise[c+d]=STEP+1
	assert(sim.capacity(c)==Size.NONE and Town.Entrances.choices(sim,c,0).is_empty())
	for d in G.FAN:s.rise[c+d]=0
	print("PASS neighbour, second-ring and flag height steps")

# RttR BQCalculator.h:31-77 and GameWorldBase.cpp:154-166: the six
# triangles decide between a building, a mine, a flag and nothing.
func terrain() -> void:
	var made:=meadow()
	var sim=made[0]
	var c:int=made[1]
	var s:Dictionary=sim.s
	var t:=Town.Lots.Terrain
	assert(Town.Lots.terrain(s,sim.veins,G.at(60,60))==t.WATER)
	assert(Town.Lots.terrain(s,sim.veins,c)==t.PLAIN)
	# One triangle of mountain, desert, swamp or water leaves a flag.
	for code in [Ground.MOUNTAIN,Ground.DESERT,Ground.SWAMP,Ground.WATER]:
		for i in 6:
			s.terrain[Ground.face(c,i)]=code
			sim.refresh_land()
			assert(Town.Lots.terrain(s,sim.veins,c)==t.MIXED and sim.capacity(c)==Size.NONE)
			assert(sim.can_build(c,"well",false).begins_with("Only a flag fits") and sim.flag_issue(c)=="")
			s.terrain[Ground.face(c,i)]=Ground.MEADOW
	# Lava and snow leave nothing on any point touching them: no building,
	# flag, road or walker. A point inside swamp is no better.
	for code in [Ground.LAVA,Ground.SNOW]:
		s.terrain[Ground.face(c,2)]=code
		sim.refresh_land()
		assert(sim.capacity(c)==Size.NONE and not sim.open_land.has(c) and sim.flag_issue(c)!="")
		assert(not Ground.passable(s,c) and not Ground.crossing(s,c,c+G.FAN[2]))
		assert(not Town.Patrol.ground(s).has(c) and Town.Lots.restriction(s,c).contains(Ground.NAMES[code].to_lower()))
		s.terrain[Ground.face(c,2)]=Ground.MEADOW
	for i in 6:s.terrain[Ground.face(c,i)]=Ground.SWAMP
	sim.refresh_land()
	assert(sim.flag_issue(c).contains("Swamp") and not Ground.passable(s,c))
	assert(not sim.open_land.has(c))
	# Between two swamp triangles no one walks, beside one anybody may.
	assert(not Ground.crossing(s,c,c+G.FAN[1]) and Ground.crossing(s,c+G.FAN[0],c+G.FAN[1]))
	for i in 6:s.terrain[Ground.face(c,i)]=Ground.DESERT
	sim.refresh_land()
	assert(sim.flag_issue(c)=="" and sim.capacity(c)==Size.NONE and Ground.passable(s,c))
	# Six mountain triangles make a mine point: either mine, nothing else,
	# with no survey and no altitude reduction but the flag's.
	for i in 6:s.terrain[Ground.face(c,i)]=Ground.MOUNTAIN
	sim.veins=Town.Geology.formations(s)
	sim.refresh_land()
	assert(sim.veins.has(c) and sim.capacity(c)==Size.SMALL)
	assert(sim.can_build(c,"well",false).contains("Mountain"))
	assert(sim.can_build(c,"mine",false)=="" and sim.can_build(c,"copperpit",false)=="")
	s.rise[c]=40
	sim.refresh_land()
	assert(sim.capacity(c)==Size.SMALL and sim.can_build(c,"mine",false)=="")
	s.rise[c]=0
	for d in G.FAN:s.rise[c+d]=3*STEP
	assert(sim.capacity(c)==Size.SMALL)
	for d in G.FAN:s.rise[c+d]=3*STEP+1
	assert(sim.capacity(c)==Size.NONE)
	for d in G.FAN:s.rise[c+d]=0
	var beside:int=c+G.FAN[0]
	assert(sim.can_build(beside,"mine",false)!="" and sim.can_build(beside,"well",false).contains("mountain"))
	for i in 6:s.terrain[Ground.face(c,i)]=Ground.MEADOW
	sim.veins=Town.Geology.formations(s)
	sim.refresh_land()
	assert(sim.can_build(c,"mine",false).contains("mountain"))
	print("PASS six faces: meadow, mountain edge, desert, swamp, lava, snow and mine points")

# The shore gains points with a dry triangle. They take flags and roads,
# never a building.
func shore() -> void:
	var shores:=0
	for number in [144,960,1145,2151]:
		var sim:=Town.new()
		sim.begin_free(number,"village")
		var s:=sim.s
		for cell in s.land:
			var wet:=Town.Lots.wet_faces(s,cell)
			assert(wet<6)
			if wet==0:continue
			assert(not Town.Lots.dry(s,cell) and Town.Lots.capacity(s,cell)==Size.NONE)
			if not sim.open_land.has(cell) or sim.flag_issue(cell):continue
			assert(sim.can_build(cell,"well",false)!="")
			var copy:=Town.new()
			copy.restore(s.duplicate(true))
			assert(copy.add_flag(cell)=="" and copy.s.markers.has(cell))
			shores+=1
	assert(shores>0)
	print("PASS %d flags on shore points with water triangles"%shores)

func borders() -> void:
	var sim:=Town.new()
	sim.begin_free(144,"village")
	assert(sim.border.size()>20)
	for cell in sim.border:
		assert(sim.territory.has(cell) and not sim.open_land.has(cell))
		assert(sim.add_flag(cell)=="Place the flag inside your border")
		assert(sim.capacity(cell)==Size.NONE and sim.can_build(cell,"well")!="")
		var inside:=false
		for d in G.FAN:
			if sim.s.land.has(cell+d) and not sim.territory.has(cell+d):inside=true
		assert(inside)
	print("PASS %d border points take no flag, road or building"%sim.border.size())

func garrisons() -> void:
	var sim:=Town.new()
	sim.begin_free(144,"village")
	var near:=0
	var far:=0
	for cell in sim.open_land:
		if sim.capacity(cell)<Size.SMALL:continue
		var why:=sim.can_build(cell,"picket")
		if G.hops(cell,G.HOME)<=Town.SPACING:
			assert(why=="Too close to another military building",str([G.offset(cell),why]))
			near+=1
		elif why=="":
			far+=1
	assert(near>0 and far>0)
	print("PASS military buildings five edges apart: %d near, %d far"%[near,far])

# Large plans keep the three points behind the flag. The Hall keeps a fourth.
func footprints() -> void:
	var sim:=Town.new()
	var site:=G.at(-3,-1)
	for face in G.STEPS:
		sim.begin_free(144,"shore")
		var s:=sim.s
		for n in G.near(site,3.):
			if s.land.has(n):s.land[n]=""
			s.rise[n]=0
		s.sites[G.HOME].facing=face
		s.markers={G.HOME+face:true}
		s.roads=s.markers.duplicate()
		sim.reindex()
		var flag:=sim.front(G.HOME)
		assert(sim.footprints.size()==4 and not sim.footprints.has(flag))
		for n in sim.footprints:
			assert(not sim.open_land.has(n) and not sim.capacity(n))
			assert(not sim.plan_road(flag,n) and not sim.Streets.extend(sim,[flag],n))
			assert(sim.add_flag(n)!="" and sim.can_build(n,"well",false)!="")
		for kind in Town.Book.NAMES:
			var size:=Town.Blueprint.size_of(kind)
			var wings:=Town.Lots.wings(site,size,face,kind=="hall")
			assert(wings.size()==[0,0,0,3,4][size] and not wings.has(site+face))
	sim.begin_free(144,"shore")
	for n in G.near(site,3.):
		sim.s.land[n]=""
		sim.s.rise[n]=0
	sim.refresh_land()
	var why:=sim.build(site,"farm",true)
	assert(why=="",why)
	var face:int=sim.s.sites[site].facing
	for n in Town.Lots.wings(site,Size.LARGE,face):
		assert(sim.footprints[n]==site and not sim.s.roads.has(n))
	for d in G.FAN:assert(sim.capacity(site+d)==Size.NONE)
	var copy:=Town.new()
	copy.restore(sim.s.duplicate(true))
	assert(copy.footprints==sim.footprints and copy.connected(site))
	print("PASS wings for every facing and a real terrace with its neighbours closed")

func granite() -> void:
	var sim:=Town.new()
	sim.begin_free(562058,"village",0,{"size":2,"resources":2,"supplies":2})
	var c:=G.at(0,-5)
	for d in [-1,1]:assert(sim.s.land[c+d]=="rock")
	assert(sim.s.land[c]=="rock")
	sim.s.land[c]=""
	sim.refresh_land()
	for point in [c,G.at(0,-4),G.at(1,-4)]:
		assert(sim.capacity(point)==Size.NONE)
		assert(sim.can_build(point,"well",false).contains("granite"))
	for d in [-1,1]:sim.s.land[c+d]=""
	sim.refresh_land()
	assert(not sim.can_build(c,"well",false).contains("granite"))
	print("PASS worked-out granite frees its neighbours")

# Every prepared district obeys the same rules as the player.
func prepared() -> void:
	var towns:=[]
	for mode in ["village","shore"]:
		var t:=Town.new()
		t.begin(144,mode)
		towns.append(t)
	for port in Story.PORTS.size():
		var t:=Town.new()
		Story.start(t,port,0)
		towns.append(t)
	for t in towns:
		var s:Dictionary=t.s
		assert(t.Streets.valid(s))
		for a in s.sites:
			var b:Dictionary=s.sites[a]
			assert(s.markers.has(a+b.facing) and t.connected(a),str([b.kind,G.offset(a)]))
			for d in G.FAN:assert(not s.sites.has(a+d),str([b.kind,G.offset(a)]))
			for n in Town.Lots.wings(a,Town.Blueprint.size_of(b.kind),b.facing,b.kind=="hall"):
				assert(not s.roads.has(n) and not s.sites.has(n),str([b.kind,G.offset(n)]))
		for f in s.markers:
			for d in G.FAN:assert(not s.markers.has(f+d),str(G.offset(f)))
	print("PASS %d prepared districts with spaced flags and buildings"%towns.size())

func frontier() -> void:
	var settings:=Town.Options.STANDARD.duplicate()
	settings["size"]=2
	var counts:=[0,0,0,0,0]
	var town:=Town.new()
	for number in [144,960,1145,2132,2151,552153,268022,399955]:
		town.begin_free(number,"village",0,settings)
		var built:=0
		for cell in town.open_land:
			var size:=town.capacity(cell)
			counts[size]+=1
			if size>=Size.MEDIUM:built+=1
		assert(built>0,str(number))
	# Huts are the commonest plot, as on a wooded Settlers II map.
	assert(counts[1]>counts[2] and counts[1]>counts[4] and counts[4]>0,str(counts))
	print("PASS eight Free Play claims by foundation ",counts)

func _init() -> void:
	sizes()
	objects()
	heights()
	terrain()
	shore()
	borders()
	garrisons()
	footprints()
	granite()
	prepared()
	frontier()
	quit()
