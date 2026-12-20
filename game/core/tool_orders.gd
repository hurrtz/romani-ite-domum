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
			var kit:="chisel" if trip.job=="survey" else "bow"
			needs[kit]=needs.get(kit,0)+1
	if s.mission.get("scout")==-1:needs.bow=needs.get("bow",0)+1
	return needs

static func next(s:Dictionary,kind:String,stock:={}) -> String:
	for kit in s.get("tool_orders",[]):
		if Equipment.shop(kit)==kind and not Equipment.progress(s,kit):return kit
	var need:=demand(s)
	var available:=supply(s)
	var chosen:=""
	var shortage:=-1
	var lowest:=0
	for kit in Equipment.LABELS:
		if Equipment.shop(kit)!=kind or stock.get(Equipment.cargo(kit),0):continue
		var copies:int=available[kit]
		var missing:=maxi(0,need.get(kit,0)-copies)
		if missing>shortage or (missing==shortage and copies<lowest):
			chosen=kit
			shortage=missing
			lowest=copies
	return chosen

static func start(s:Dictionary,b:Dictionary) -> void:
	var kit:=next(s,b.kind,b.stock)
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
