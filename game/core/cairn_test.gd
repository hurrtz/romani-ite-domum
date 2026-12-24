extends SceneTree

# The buried find of each campaign island: where it lies, that nothing is
# built on it, and the carrier who brings it home.
const Town=preload("voyage.gd")
const Story=Town.Lanterns
const Cairn=Story.Cairn
const Party=Town.Expedition
const Artifacts=Town.Artifacts
const Disk=preload("../storage/saves.gd")
const G=Town.G

func valid(state:Dictionary) -> bool:
	return Disk.new().valid({"version":Disk.VERSION,"state":state,"center":Vector2.ZERO,"zoom":1.})

func _init() -> void:
	for port in Story.PORTS.size():
		bury(port)
	fetch()
	print("PASS five cairns off the gates' way, hints that hold, digging, reloading, and refused records")
	quit()

func bury(port:int) -> void:
	var town:=Town.new()
	Story.start(town,port,0)
	var s:=town.s
	var cell:=Cairn.at(s)
	var c:Dictionary=Story.PORTS[port]
	assert(s.land[cell]==Cairn.LAND and s.land.values().count(Cairn.LAND)==1 and valid(s))
	for d in G.FAN:assert(s.land.get(cell+d) in ["","rock"],"%s beside the cairn of %d"%[s.land.get(cell+d),port])
	# As far out as the gate, or as far as the island goes, on another side.
	var gate:int=s.campaign.gate
	assert(G.hops(cell,G.HOME)>=.75*G.hops(gate,G.HOME) and G.hops(cell,gate)>=20,str([port,G.hops(cell,G.HOME),G.hops(gate,G.HOME)]))
	assert(not town.charted(cell) and not Cairn.found(s) and not Cairn.covers(s,cell))
	# The letter names the right side of the island.
	var way:String=Town.Landmarks.direction(cell).to_lower()
	assert(" "+way in c.hint.replace(","," ").replace("."," ") and "cairn" in c.hint,"%s lies in the %s"%[c.title,way])
	assert(Party.route(s,G.HOME,cell).size()>2)
	assert(Town.Landmarks.place(s,cell).id==Cairn.ID and Town.Landmarks.place(s,cell+1).is_empty())
	# It takes nothing, not even once the ground is ours.
	for n in G.within(cell,2):town.territory[n]=true
	town.border={}
	town.refresh_land()
	assert(town.can_build(cell,"picket")=="An old cairn stands here" and town.flag_issue(cell) and not town.open_land.has(cell))
	assert(not town.Patrol.ground(s).has(cell) and not town.Wildlife.clear(s,cell))
	# Already in the treasury: nothing is buried and nothing is lost.
	var again:=Town.new()
	Story.start(again,port,0,true)
	assert(not again.s.campaign.has("cairn") and again.s.land.values().count(Cairn.LAND)==0 and valid(again.s))
	for bad in 7:
		var wrong:Dictionary=s.duplicate(true)
		match bad:
			0:wrong.campaign.cairn.cell+=1
			1:wrong.land[cell]=""
			2:wrong.land[cell+3]=Cairn.LAND
			3:wrong.campaign.cairn.resolved=0
			4:wrong.campaign.cairn.id=2
			5:wrong.campaign.cairn.found=99
			6:wrong.campaign.erase("cairn")
		assert(not valid(wrong),"Case %d"%bad)

func fetch() -> void:
	var town:=Town.new()
	Story.start(town,0,0)
	var s:=town.s
	var cell:=Cairn.at(s)
	assert(Party.begin(town,cell,G.HOME,"search")!="")
	s.sight[cell]=s.tick
	town.notices.clear()
	town.advance()
	assert(Cairn.found(s) and Cairn.covers(s,cell) and town.notices.any(func(n):return n.event=="discovery" and "cairn" in n.text))
	# Seen is not enough. The ground has to be ours.
	assert(Party.begin(town,cell,G.HOME,"search")=="Bring the cairn inside your border first" and not s.mission)
	town.territory[cell]=true
	for choice in ["offer","battle","games","caravan"]:assert(Party.begin(town,cell,G.HOME,choice)!="")
	assert(Party.begin(town,cell,G.HOME,"search")=="" and s.mission.porter and valid(s))
	assert(Party.cancel(town)=="" and Party.begin(town,cell,G.HOME,"search")=="")
	var stock:Dictionary=town.total_stock()
	var stages:={}
	var twin:=Town.new()
	twin.restore(bytes_to_var(var_to_bytes(s)))
	for i in 4000:
		town.advance()
		twin.advance()
		if not s.mission:break
		if not stages.has(s.mission.stage):
			stages[s.mission.stage]=true
			assert(valid(s),s.mission.stage)
			assert(town.s.mission==twin.s.mission)
			twin=Town.new()
			twin.restore(bytes_to_var(var_to_bytes(s)))
		assert(not Cairn.taken(s) and s.land[cell]==Cairn.LAND)
	assert(stages.has_all(["out","meet","back"]) and not s.mission and Cairn.taken(s) and s.campaign.cairn.resolved==s.tick)
	assert(s.land[cell]=="" and valid(s) and not Cairn.covers(s,cell) and "groma" in s.report.label)
	assert(not s.has("artifacts") and s.landmarks.values().all(func(e):return e.resolved<0) and stock.keys().size()>0)
	assert(Party.begin(town,cell,G.HOME,"search")!="")
	twin=Town.new()
	twin.restore(bytes_to_var(var_to_bytes(s)))
	assert(Cairn.taken(twin.s) and valid(twin.s))
