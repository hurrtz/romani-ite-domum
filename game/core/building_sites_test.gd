extends SceneTree

const Town=preload("voyage.gd")
const G=Town.G
const Size=Town.Blueprint.Size
const Shift=preload("../tests/shift.gd")
const Disk=preload("../storage/saves.gd")

func sizes() -> void:
	var sim:=Town.new()
	sim.begin(144,"village")
	for kind in Town.Book.NAMES:
		assert(Town.Blueprint.size_of(kind) in [Size.SMALL,Size.MEDIUM,Size.LARGE,Size.SPECIAL])
	assert(Town.Blueprint.size_of("hall")==Size.SPECIAL)
	for name in ["fort","citadel","terrace"]:
		assert(Town.Blueprint.size_of(name)==Size.LARGE)
	# Costly, yet no wider than a workshop.
	for name in Town.Blueprint.COMPACT:
		assert(Town.Blueprint.size_of(name)==Size.MEDIUM and Town.Blueprint.PLANS[name][0]>=6)
	for cell in [G.HOME,G.HOME+1,G.at(80,0),G.at(2,-3)]:assert(sim.capacity(cell)==Size.NONE)
	var plots:=[G.at(-6,-3),G.at(-3,4),G.at(-6,-2)]
	var builds:=["house","court","terrace"]
	for i in 3:
		var cell:int=plots[i]
		assert(sim.capacity(cell)==i+1)
		for j in 3:
			var town:=Town.new()
			town.restore(sim.s.duplicate(true))
			var kind:String=builds[j]
			var why:=town.can_build(cell,kind)
			assert(why.is_empty()==(j<=i),str([i,j,why]))
			assert(town.build(cell,kind)==why)
			if j<=i:
				assert(town.capacity(cell)==Size.NONE and town.s.sites[cell].kind==kind)
			else:
				assert(why.begins_with("Steep slope") and not town.s.sites.has(cell))
				assert(town.s.roads==sim.s.roads)
	print("PASS three foundation sizes, nine real construction orders and no rejected spur")

func crowding() -> void:
	var sim:=Town.new()
	sim.begin(144,"shore")
	var s:=sim.s
	var cell:=G.at(-6,-2)
	assert(sim.capacity(cell)==Size.LARGE)
	var ring:=G.STEPS.map(func(d):return cell+d)
	for p in ring:assert(s.land[p]=="" and not s.sites.has(p) and not s.roads.has(p))
	for i in 4:s.land[ring[i]]="tree" if i%2==0 else "rock"
	s.roads[ring[4]]=true
	assert(sim.capacity(cell)==Size.LARGE)
	s.roads[ring[5]]=true
	assert(sim.capacity(cell)==Size.MEDIUM and Town.Lots.issue(s,cell,"fort").begins_with("Tight clearance"))
	s.land[ring[0]]=""
	assert(sim.capacity(cell)==Size.LARGE)
	s.plots[ring[0]]=G.HOME
	assert(sim.capacity(cell)==Size.MEDIUM)
	s.plots.clear()
	s.land[ring[1]]=""
	assert(sim.capacity(cell)==Size.LARGE)
	print("PASS ground clearance responds to trees, granite, reserved plantings and road extensions")

# No large building fits beside another.
func neighbours() -> void:
	var sim:=Town.new()
	sim.begin(144,"shore")
	var s:=sim.s
	var cell:=G.at(-6,-2)
	var ring:=G.STEPS.map(func(d):return cell+d)
	var smaller:=["","house","lodge","saw","court","light"]
	for kind in smaller+["terrace","fort","citadel","hall"]:
		var fits:=Size.LARGE if kind in smaller else Size.MEDIUM
		for other in ring:
			s.sites.clear()
			if kind:s.sites[other]={"kind":kind}
			assert(Town.Lots.capacity(s,cell)==fits,str([kind,G.offset(other)]))
			for order in ["well","court","light"]:assert(Town.Lots.issue(s,cell,order)=="")
			assert(Town.Lots.issue(s,cell,"hall").ends_with("needs Special"))
			for order in ["fort","terrace","citadel"]:
				var why:=Town.Lots.issue(s,cell,order)
				assert(why.is_empty()==(fits==Size.LARGE),str([kind,order,why]))
				if why:assert(why=="Too close to a building · Medium plot, needs Large")
	# Two plots away nothing is lost.
	s.sites.clear()
	s.sites[cell+2]={"kind":"citadel"}
	s.sites[cell-2*G.SIDE]={"kind":"hall"}
	assert(Town.Lots.capacity(s,cell)==Size.LARGE and Town.Lots.issue(s,cell,"citadel")=="")
	print("PASS no large building beside another on any of the six plots around")

# One large building uses up the large foundations around it.
func hall() -> void:
	var sim:=Town.new()
	sim.begin(144,"village")
	var s:=sim.s
	for plot in [G.at(-1,0),G.at(-1,-1),G.at(0,-1)]:
		assert(sim.capacity(plot)==Size.MEDIUM)
		for kind in ["house","court"]:assert(sim.can_build(plot,kind)=="",kind)
		for kind in ["citadel","fort","terrace"]:
			assert(sim.can_build(plot,kind).begins_with("Too close to a building"),kind)
	var gap:=G.at(-2,0)
	assert(s.sites[gap-1].kind=="lodge" and s.sites[gap+2].kind=="hall" and sim.capacity(gap)==Size.LARGE)
	assert(sim.build(gap,"citadel")=="")
	for delta in G.STEPS:
		var plot:int=gap+delta
		assert(sim.capacity(plot)<=Size.MEDIUM)
		for kind in ["citadel","fort","terrace"]:assert(sim.can_build(plot,kind)!="",str([G.offset(plot),kind]))
	# An older save can hold large neighbours. They stay as they are.
	sim.put(G.at(-1,0),"fort",true)
	var kinds:={}
	for site in s.sites:kinds[site]=s.sites[site].kind
	var saved:=Town.new()
	saved.restore(bytes_to_var(var_to_bytes(s)) as Dictionary)
	for i in 600:saved.advance()
	for site in kinds:assert(saved.s.sites.has(site) and saved.s.sites[site].kind==kinds[site])
	assert(saved.s.sites.size()==kinds.size() and saved.capacity(G.at(-1,-1))==Size.MEDIUM)
	print("PASS no large foundation beside the Hall, one citadel in the gap and old neighbours kept")

func terrace() -> void:
	var town:=Town.new()
	town.begin(144,"village")
	var cell:=G.at(-2,3)
	assert(town.capacity(cell)==Size.SMALL and town.can_build(cell,"fort"))
	assert(town.build(cell,"well")=="")
	assert(Shift.until(town,func():return town.s.sites[cell].ready))
	assert(town.retire(cell)=="")
	assert(Shift.until(town,func():return not G.occupied(town.s,cell)))
	assert(town.capacity(cell)==Size.LARGE)
	var d:=Disk.new()
	var state:=bytes_to_var(var_to_bytes(town.s)) as Dictionary
	assert(d.valid({"version":d.VERSION,"state":state,"center":Vector2.ZERO,"zoom":1.}))
	var saved:=Town.new()
	saved.restore(state)
	assert(saved.capacity(cell)==Size.LARGE and saved.build(cell,"fort")=="")
	print("PASS levelling a well leaves a larger foundation through salvage and reload")

func reservations() -> void:
	var sim:=Town.new()
	sim.begin(144,"village")
	var special:=G.at(3,3)
	var other:=G.at(3,4)
	assert(sim.capacity(special)==Size.SPECIAL and sim.capacity(other)==Size.SPECIAL)
	for kind in ["well","saw","fort"]:assert(sim.can_build(special,kind,false)=="")
	assert(sim.build(special,"terrace",false,1)=="")
	assert(not sim.connected(special))
	assert(sim.capacity(other)==Size.MEDIUM and sim.can_build(other,"fort",false).begins_with("Too close"))
	var saved:=Town.new()
	saved.restore(bytes_to_var(var_to_bytes(sim.s)))
	assert(saved.capacity(other)==Size.MEDIUM)
	assert(saved.retire(special)=="" and saved.capacity(other)>=Size.LARGE)
	# An occupied site two plots away constrains the widest buildings
	# even when there is a clear gap between the two doorways.
	sim.begin(144,"village")
	assert(sim.build(G.at(3,5),"well",false,-1)=="")
	assert(sim.capacity(special)==Size.LARGE)
	assert(sim.retire(G.at(3,5))=="" and sim.capacity(special)==Size.SPECIAL)
	assert(sim.pave(G.at(1,3),other)=="")
	assert(sim.s.roads.has(other))
	assert(not Town.Lots.broad(sim.s,special,6))
	# One road leaves four consecutive neighbours available on the other side.
	assert(sim.capacity(special)==Size.SPECIAL)
	print("PASS adjacent plans, demolition, second ring, road clearance and reload")

func flag_only() -> void:
	var sim:=Town.new()
	sim.begin_free(144,"village")
	var found:=false
	for c in sim.open_land:
		if sim.s.roads.has(c) or Town.Lots.span(sim.s,c)<=16.25:continue
		assert(not sim.capacity(c))
		assert(sim.build(c,"well",false).contains("flag"))
		assert(not sim.s.sites.has(c))
		assert(sim.add_flag(c)=="" and sim.s.markers.has(c))
		found=true
		break
	assert(found)
	assert(Town.Lots.measure(16.25,0)==Size.SMALL)
	assert(Town.Lots.measure(3.,16)==Size.NONE)

func frontier() -> void:
	var settings:=Town.Options.STANDARD.duplicate()
	settings["size"]=2
	var counts:=[0,0,0,0,0]
	var town:=Town.new()
	for number in [144,960,1145,2132,2151,552153,268022,399955]:
		town.begin_free(number,"village",0,settings)
		var large:=0
		for cell in town.open_land:
			var size:=town.capacity(cell)
			counts[size]+=1
			if size>=Size.LARGE:large+=1
		assert(large>0 and large*3<town.open_land.size(),str([number,large]))
	assert(counts[0]>80 and counts[1]>counts[3] and counts[2]>counts[3])
	print("PASS eight Large Free Play claims by foundation ",counts)
	var s:=town.s
	var c:=G.at(3,-1)
	for n in G.near(c,3):
		s.land[n]=""
		s.rise[n]=0
	assert(town.capacity(c)==Size.SPECIAL)
	for d in G.RING:
		s.sites[c+d]={"kind":"house","ready":false}
		assert(town.capacity(c)==Size.MEDIUM)
		s.sites.erase(c+d)
	s.rise[c-2]=2*Town.Lots.STEP+1
	assert(town.capacity(c)==Size.SMALL)
	s.rise[c-2]=0
	s.rise[c+1]=Town.Lots.STEP
	assert(1 in Town.Entrances.choices(town,c,0))
	s.rise[c+1]+=1
	assert(1 not in Town.Entrances.choices(town,c,0))
	s.rise[c+1]=0
	s.land[c+1]="tree"
	assert(town.capacity(c)==Size.SMALL)
	s.land[c+1]="rock"
	assert(town.capacity(c)==Size.NONE)
	s.land[c+1]=""
	assert(town.capacity(c)==Size.SPECIAL)
	for d in G.STEPS:s.roads[c+d]=true
	assert(town.capacity(c)==Size.NONE)
	s.markers[c+1]=true
	assert(town.capacity(c)==Size.MEDIUM)

func slopes() -> void:
	var sim:=Town.new()
	sim.begin_free(144,"village")
	var s:=sim.s
	var c:=G.at(-3,0)
	for n in G.near(c,3):
		s.land[n]=""
		s.rise[n]=0
		sim.veins.erase(n)
	sim.refresh_land()
	var t:=Town.Lots.Terrain
	assert(Town.Lots.terrain(s,sim.veins,c)==t.PLAIN)
	assert(Town.Lots.terrain(s,sim.veins,G.at(40,40))==t.WATER)
	for i in 6:
		var n:int=c+G.FAN[i]
		var neighbour:int=c+G.FAN[i-1]
		sim.veins[n]="mine"
		sim.veins[neighbour]="mine"
		assert(sim.capacity(c)==Size.NONE and sim.can_build(c,"well",false).contains("seam"))
		sim.veins.erase(n)
		sim.veins.erase(neighbour)
		s.burns={n:{}}
		assert(sim.capacity(c)==Size.NONE)
		s.erase("burns")
		s.rise[n]=3*Town.Lots.STEP+1
		assert(sim.capacity(c)==Size.NONE)
		s.rise[n]=0
	for d in G.RING:
		s.rise[c+d]=2*Town.Lots.STEP
		assert(sim.capacity(c)>Size.SMALL)
		s.rise[c+d]+=1
		assert(sim.capacity(c)==Size.SMALL)
		s.rise[c+d]=0
	sim.veins[c]="mine"
	assert(sim.capacity(c)==Size.SMALL)
	assert(sim.can_build(c,"well",false).contains("Mountain"))
	assert(sim.can_build(c,"mine",false).contains("geologist"))
	s.assays={c:"mine"}
	assert(sim.can_build(c,"mine",false)=="" and sim.can_build(c,"copperpit",false)!="")
	print("PASS six faces, twelve outer vertices, fire, strict height limits and ore-only terrain")

func moss_isle() -> void:
	var sim:=Town.new()
	sim.begin_free(562058,"village",0,{"size":2,"resources":2,"supplies":2})
	var c:=G.at(0,-4)
	for d in [-1,1]:assert(sim.s.land[c+d]=="rock")
	# The middle outcrop was worked out in the later save.
	assert(sim.s.land[c]=="rock")
	sim.s.land[c]=""
	sim.refresh_land()
	for point in [c,G.at(-1,-3),G.at(1,-3)]:
		assert(sim.capacity(point)==Size.NONE)
		assert(sim.can_build(point,"well",false).contains("granite"))
	# Once workers clear both faces this rule disappears.
	for d in [-1,1]:sim.s.land[c+d]=""
	sim.refresh_land()
	assert(not sim.can_build(c,"well",false).contains("granite"))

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
	# Even an automatic spur from the far side must avoid its own building.
	sim.begin_free(144,"shore")
	for n in G.near(site,3.):
		sim.s.land[n]=""
		sim.s.rise[n]=0
	sim.refresh_land()
	assert(sim.build(site,"fort",true,-1)=="")
	for n in Town.Lots.wings(site,Size.LARGE,-1):
		assert(sim.footprints[n]==site and not sim.s.roads.has(n))
	var copy:=Town.new()
	copy.restore(sim.s.duplicate(true))
	assert(copy.footprints==sim.footprints and copy.connected(site))

func _init() -> void:
	slopes()
	footprints()
	moss_isle()
	frontier()
	flag_only()
	sizes()
	reservations()
	crowding()
	neighbours()
	hall()
	terrace()
	quit()
