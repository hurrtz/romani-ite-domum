extends RefCounted

const Records=preload("records.gd")
const Frontier=preload("../core/frontier.gd")
const G=Frontier.G

# Only the player record owns the ground on disk. Live and restored
# settlements refer to those same containers. Claims are derived.
static func pack(envelope:Dictionary) -> Dictionary:
	var record:=envelope.duplicate()
	record.state=envelope.state.duplicate()
	record.state.foes=[]
	for army in envelope.state.foes:
		var local:Dictionary=army.duplicate()
		for key in Frontier.SHARED:local.erase(key)
		record.state.foes.append(local)
	for t in [record.state]+record.state.foes:
		t.erase("foreign")
		t.erase("domain")
	return record

static func unpack(s:Dictionary) -> bool:
	if not s.has_all(Frontier.SHARED) or not s.get("foes") is Array or s.foes.size()>4:return false
	for army in s.foes:
		if not army is Dictionary:return false
		for field in Frontier.SHARED:
			if army.has(field):return false
		Frontier.bind(army,s)
	return true

static func towns(s:Dictionary) -> Array:
	if not Frontier.valid(s.get("orders_of_battle")) or not s.has_all(Frontier.SHARED):return []
	if not s.get("foes") is Array or not s.get("defeated") is Array or not s.camps is Array:return []
	if not s.get("options") is Dictionary or not s.get("land") is Dictionary:return []
	var count:int=s.orders_of_battle.size()
	if s.options.get("opponents")!=count or s.camps.size()!=count or s.foes.size()+s.defeated.size()!=count:return []
	for n in s.camps:
		if not n is int or not s.land.has(n) or n==G.HOME or s.camps.count(n)>1:return []
	var used:={}
	for side in s.foes+s.defeated:
		if not side is Dictionary or not side.get("seat") is int or side.seat not in range(1,count+1) or used.has(side.seat):return []
		used[side.seat]=true
		var order:Dictionary=s.orders_of_battle[side.seat-1]
		if side.get("home")!=s.camps[side.seat-1] or side.get("level")!=order.level:return []
		if not side.get("culture") is int or side.culture not in range(Frontier.Peoples.NAMES.size()):return []
		if order.culture!=-1 and side.culture!=order.culture:return []
	for army in s.foes:
		if army.get("mode")!="army" or army.has("foes") or army.get("options")!=s.options:return []
		if army.get("tick")!=s.get("tick") or army.get("seed")!=s.get("seed"):return []
		for field in Frontier.SHARED:
			if army.get(field)!=s[field]:return []
	var cells:={}
	var players:Array=[s]+s.foes
	for t in players:
		for key in ["campaign","siege","opponent","salvage","original_coast"]:
			if t.has(key):return []
		for field in ["foreign","domain"]:
			if not t.get(field,{}) is Dictionary:return []
		if not Records.base(t):return []
		for n in t.sites.keys()+t.roads.keys():
			if cells.has(n):return []
			cells[n]=true
			if t.sites.has(n) and (t.sites[n].has("ruined") or t.sites[n].has("cleared")):return []
	return players
