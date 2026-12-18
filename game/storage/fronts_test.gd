extends SceneTree

const Disk=preload("saves.gd")
const Town=preload("../core/voyage.gd")
const G=Town.G
const Crews=preload("../tests/crews.gd")
var disk:=Disk.new()

func old_town(mule: bool):
	var town:=Town.new()
	town.begin(144,"shore")
	var s:=town.s
	var north:=G.at(1,0)
	var gate:=G.at(0,1)
	var west:=G.at(-1,0)
	# Reproduce three independent door streets from version six.
	s.links.erase(G.edge(gate,north))
	s.markers[north]=true
	town.Streets.lay(s,[west,G.at(-2,0)])
	for b in s.sites.values():
		b.paused=true
		b.erase("facing")
	town.reindex()
	assert(town.sections.ends[G.HOME].size()==3)
	s.sites[G.HOME].stock.log=6
	# The flag to the north has no road: its door keeps its own hands.
	Crews.post(town,s.carriers[town.sections.owner[G.edge(west,G.at(-2,0))]])
	if mule:
		s.fortified[G.edge(north,G.HOME)]=true
		s.sites[G.HOME].stock.harness=1
		town.PackTrains.assign_to(town,s.carriers[town.sections.owner[G.edge(north,G.HOME)]],s.mules[0],north)
		town.PackTrains.fit(town)
	for i in 135:town.advance()
	return town

func trial(mode: int, mule: bool) -> void:
	var town=old_town(mule)
	var s: Dictionary=town.s
	var dest: int=town.of_kind("terrace")
	var order: int=s.serial
	var n:=2 if mule else 1
	for i in n: town.request(G.HOME,dest,"log")
	var q: Dictionary=s.freight[order]
	var link: Dictionary=s.carriers[town.sections.owner[G.edge(G.HOME,G.at(1,0))]]
	for i in 100:
		town.advance()
		if mode==0 and link.has("staff") and not link.loaded:break
		if mode==1 and link.loaded:break
		if mode==2 and q.has("slot"):break
	assert(q.has("slot") if mode==2 else (link.loaded==(mode==1) and link.has("staff")))
	var saved:={"version":6,"state":s.duplicate(true),"center":Vector2(12,-44),"zoom":1.7}
	# That version kept its crews at flags.
	Crews.old(saved.state,{G.at(-1,0):1,G.at(-2,0):1})
	var back:=saved.duplicate(true)
	assert(disk.migrate(saved) and disk.migrate(back) and saved==back)
	assert(saved.version==Disk.VERSION and disk.migrate(saved) and saved==back)
	var next:=Town.new()
	next.restore(saved.state)
	assert(next.total_stock()==town.total_stock() and next.s.equipment==s.equipment)
	assert(next.s.people.size()==s.people.size() and next.s.guards.size()==s.guards.size())
	assert(next.sections.ends[G.HOME].size()==1)
	assert(next.s.markers==s.markers and not next.s.has("posts"))
	assert(next.s.carriers[next.sections.owner[G.edge(G.at(-1,0),G.at(-2,0))]].quota==town.Posts.AUTO)
	assert(next.s.mules[0].tack==mule)
	assert(next.linked.has_all([G.at(-2,0),G.at(1,0),G.at(0,1)]))
	assert(next.s.freight.size()==n)
	if mode==2:assert(next.s.freight[order].slot==q.slot)
	for i in 900:
		next.advance()
		if i%50==0:assert(disk.valid(saved))
		if next.amount(dest,"log")==n:break
	assert(next.amount(dest,"log")==n and next.total_stock()==town.total_stock())
	assert(disk.valid(saved))
	for side in [0,-999,"",null,G.SIDE+1]:
		var broken:=saved.duplicate(true)
		broken.state.sites[G.HOME].facing=side
		assert(not disk.migrate(broken))
	var broken:=saved.duplicate(true)
	broken.state.sites[dest].erase("facing")
	assert(not disk.migrate(broken))

func former_expedition() -> void:
	var sim:=Town.new()
	sim.begin(144,"village")
	var target:int=sim.s.landmarks.keys()[1]
	var post:int=sim.Landmarks.suggest(sim,target).cell
	assert(sim.build(post,"fort")=="")
	sim.s.sites[post].ready=true
	for i in 200:sim.advance()
	assert(sim.Expedition.begin(sim,target,post,"battle",2)=="")
	var m:Dictionary=sim.s.mission
	var bad:Array=m.route.duplicate()
	for step in G.STEPS:
		if post+step!=sim.front(post) and sim.s.land.has(post+step):
			bad.insert(1,post)
			bad.insert(1,post+step)
			break
	assert(not sim.Expedition.passage(sim.s,{"post":post,"route":bad}))
	for stage in ["out","back","meet","packing"]:
		var party:=m.duplicate(true)
		party.route=bad
		party.stage=stage
		party.elapsed=(bad.size()-1)*6 if stage in ["out","back"] else 0
		sim.s.mission=party
		assert(Disk.Fronts.party(sim.s))
		assert(party.route==m.route)
		assert(party.elapsed==((m.route.size()-1)*6 if stage in ["out","back"] else 0))

# Version six allowed manual foundations with no space for an entrance.
# Preserve the site without silently putting a relay on the player's road.
func enclosed(on_lane:bool) -> void:
	var sim:=Town.new()
	sim.begin(144,"shore")
	var s:=sim.s
	var site:=G.at(-2,0)
	var gate:=site+1
	sim.put(site,"well",false,false)
	for d in G.STEPS:
		if d!=1 or not on_lane:sim.put(site+d,"well",false,false)
	if on_lane:
		sim.Streets.lay(s,[G.at(-1,-1),gate,G.at(-1,1)])
		sim.Streets.lay(s,[G.at(-1,1),G.at(0,1)])
	for b in s.sites.values():b.erase("facing")
	sim.reindex()
	var saved:={"version":6,"state":s,"center":Vector2.ZERO,"zoom":1.0}
	var flags:Dictionary=s.markers.duplicate()
	assert(disk.migrate(saved))
	sim.restore(saved.state)
	assert(sim.s.markers==flags and sim.s.sites.has(site) and not sim.connected(site))
	assert(sim.s.sites[site].get("boxed",false))
	assert(disk.valid(saved))
	if on_lane:
		assert(sim.status(site).contains("flag"))
		assert(sim.front(site)==gate)
		assert(sim.add_flag(gate)=="")
	else:
		assert(sim.status(site).contains("Clear a plot"))
		assert(sim.plan_road(site,G.HOME).is_empty())
		assert(sim.retire(gate)=="")
		for i in 12:sim.advance()
		assert(sim.front(site)==gate)
		assert(sim.pave(site,G.HOME)=="")
	assert(sim.connected(site) and not sim.s.sites[site].has("boxed"))
	assert(disk.valid(saved))
	var invalid:=saved.duplicate(true)
	invalid.state.sites[site].boxed=true
	assert(not disk.valid(invalid))

func detour() -> void:
	var sim:=Town.new()
	sim.begin(144,"village")
	var state:=sim.s
	var home:int=sim.of_kind("lodge")
	var b:Dictionary=state.sites[home]
	for i in 310:
		sim.advance()
		if b.has("harvest"):break
	var before:Array=b.harvest.trail.duplicate()
	# The old hand walked past an occupied plot before reaching the tree.
	b.harvest.trail=[home,home+1]+before
	b.harvest.erase("turns")
	var ends:=sim.Woodland.times(b.harvest)
	b.progress=lerpf(ends[3],ends[4],.625)
	var record:={"version":Disk.VERSION,"state":state,"center":Vector2.ZERO,"zoom":1.0}
	assert(not disk.valid(record))
	Disk.Fronts.field(state,home,b,"harvest",sim.Woodland)
	assert(disk.valid(record) and b.harvest.trail==before)
	ends=sim.Woodland.times(b.harvest)
	assert(is_equal_approx(b.progress,lerpf(ends[3],ends[4],.625)))

func _init() -> void:
	detour()
	enclosed(true)
	enclosed(false)
	former_expedition()
	for mule in [false,true]:
		for mode in 3:trial(mode,mule)
	print("PASS enclosed sites, three former Hall gates, before and after pickup, waiting goods, paired mule loads, connected streets and corrupt orientations")
	quit()
