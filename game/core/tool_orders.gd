extends RefCounted

const Assignments=preload("assignments.gd")
const Residents=Assignments.Residents
const Trades=Residents.Trades
const Equipment=Trades.Equipment

static func next(s:Dictionary,kind:String) -> String:
	for kit in s.get("tool_orders",[]):
		if Equipment.shop(kit)==kind and not Equipment.progress(s,kit):return kit
	# Hiring spots the first missing tool in an otherwise possible crew.
	# Wait for returning loans and finish one replacement before ordering
	# another. An explicit order above is for an additional copy.
	var missing:={}
	for b in s.sites.values():
		if not b.has("lacking") or b.paused or b.closing:continue
		var required:=0
		for role in Assignments.jobs(b).slice(b.get("crew",[]).size()):
			if Trades.KIT.get(role)==b.lacking:required+=1
		missing[b.lacking]=maxi(required,missing.get(b.lacking,0))
	for trip in s.get("patrols",{}).values():
		if trip.person<0:missing["chisel" if trip.job=="survey" else "bow"]=1
	if s.mission.get("scout")==-1:missing.bow=1
	for kit in missing:
		if Equipment.shop(kit)!=kind or Equipment.progress(s,kit):continue
		var stock:=Residents.unclaimed(s,kit)
		for p in s.people.values():
			if p.tool==kit and p.has("return_hall"):stock+=1
		if stock<missing[kit]:return kit
	return ""

static func start(s:Dictionary,b:Dictionary) -> void:
	var kit:=next(s,b.kind)
	if kit:
		b.making=kit
		if s.has("tool_orders"):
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
