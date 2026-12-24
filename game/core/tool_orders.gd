extends RefCounted

const Assignments=preload("assignments.gd")
const Residents=Assignments.Residents
const Trades=Residents.Trades
const Equipment=Trades.Equipment

# Project the number of copies available once outstanding trips and
# work finish. An uncollected waybill is still on the workshop shelf.
static func supply(s:Dictionary) -> Dictionary:
	var stocks:Dictionary=s.equipment.duplicate()
	for p in s.people.values():
		var held:=Residents.held(p)
		if held:stocks[held]-=1
		if p.tool and p.has("return_hall"):stocks[p.tool]+=1
	for b in s.sites.values():
		if b.has("making"):stocks[b.making]+=1
		if b.kind not in ["smith","toolwright"]:continue
		for good in b.stock:
			if good.begins_with("kit/"):stocks[good.trim_prefix("kit/")]+=b.stock[good]
	for q in s.freight.values():
		if q.aboard and q.good.begins_with("kit/"):stocks[q.good.trim_prefix("kit/")]+=1
	return stocks

static func demand(s:Dictionary) -> Dictionary:
	var needs:={}
	for b in s.sites.values():
		if not b.has("lacking") or b.paused or b.closing:continue
		for role in Assignments.jobs(b).slice(b.get("crew",[]).size()):
			var tool:String=Trades.KIT.get(role,"")
			if tool:needs[tool]=needs.get(tool,0)+1
	for trip in s.get("patrols",{}).values():
		if trip.person<0:
			var kit:String={"survey":"chisel","scout":"bow","pave":"spade"}[trip.job]
			needs[kit]=needs.get(kit,0)+1
	if s.mission.get("scout")==-1:needs.bow=needs.get("bow",0)+1
	return needs

# GamePlayer.cpp:85-96. Our smelter and smith use tongs where Settlers II
# has a crucible, and the coiner uses a die.
const START:={"pick":7,"saw":5,"hammer":4,"tongs":3,"axe":2,"sickle":2,"peel":2,"spade":1,"die":1,"rod":1,"cleaver":1,"bow":1}
const MOST:=10

static func priority(s:Dictionary,kit:String) -> int:
	return s.get("toolkit",{}).get(kit,START[kit])

static func change(s:Dictionary,kit:String,value:int) -> String:
	if not START.has(kit) or value<0 or value>MOST:return "Choose a step on the scale"
	var own:Dictionary=s.get("toolkit",{})
	if value==START[kit]:own.erase(kit)
	else:own[kit]=value
	if own:s.toolkit=own
	else:s.erase("toolkit")
	return ""

static func valid(s:Dictionary) -> bool:
	if not s.has("toolkit"):return true
	if not s.toolkit is Dictionary or s.toolkit.is_empty():return false
	for kit in s.toolkit:
		var value=s.toolkit[kit]
		if not START.has(kit) or not value is int or value<0 or value>MOST or value==START[kit]:return false
	return true

# Orders come first. Then the tools of Settlers II are drawn by lot, each
# with as many tickets as its priority (nofMetalworker.cpp:119-209). Tools
# for trades that Settlers II lacks are made once somebody waits for one.
static func next(s:Dictionary,kind:String,stock:={},draw:=0) -> String:
	for kit in s.get("tool_orders",[]):
		if Equipment.shop(kit)==kind and not Equipment.progress(s,kit):return kit
	var need:=demand(s)
	var available:=supply(s)
	var chosen:=""
	var shortage:=0
	for kit in need:
		if START.has(kit) or Equipment.shop(kit)!=kind or stock.get(Equipment.cargo(kit),0):continue
		if need[kit]-available[kit]>shortage:
			chosen=kit
			shortage=need[kit]-available[kit]
	if chosen:return chosen
	var kits:=START.keys().filter(func(kit):return Equipment.shop(kit)==kind and not stock.get(Equipment.cargo(kit),0))
	var lot:=[]
	for kit in kits:
		for ticket in priority(s,kit):lot.append(kit)
	# With every priority at nothing any tool will do.
	if not lot:lot=kits
	return lot[posmod(draw,lot.size())] if lot else ""

# The computer player keeps ordering what its people wait for
# (AIPlayerJH.cpp:2297-2370).
static func restock(town) -> void:
	var need:=demand(town.s)
	var available:=supply(town.s)
	for kit in need:
		if need[kit]>available[kit] and kit not in town.s.get("tool_orders",[]):Residents.toggle(town,kit)

static func start(s:Dictionary,cell:int) -> void:
	var b:Dictionary=s.sites[cell]
	var kit:=next(s,b.kind,b.stock,hash([s.seed,s.tick,cell]))
	if not kit:return
	var ordered:bool=kit in s.get("tool_orders",[]) and not Equipment.progress(s,kit)
	b.making=kit
	if ordered:
		s.tool_orders.erase(kit)
		if not s.tool_orders:s.erase("tool_orders")

static func dispatch(town,limit:int) -> void:
	for cell in town.s.sites:
		var b:Dictionary=town.s.sites[cell]
		if b.kind not in ["smith","toolwright"] or not b.ready or b.closing:continue
		for good in b.stock:
			if town.s.freight.size()>=limit:return
			if good.begins_with("kit/") and town.available(cell,good)>0:
				town.request(cell,town.depot(cell),good)
