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
		if t.has("domain"):t.held=PackedInt32Array(t.domain.keys())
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
	var owned:={}
	var players:Array=[s]+s.foes
	for t in players:
		for key in ["campaign","siege","opponent","salvage","original_coast"]:
			if t.has(key):return []
		for field in ["foreign","domain"]:
			if not t.get(field,{}) is Dictionary:return []
		if not Records.base(t):return []
		if t.has("held") and not t.held is PackedInt32Array:return []
		for n in t.get("held",t.get("domain",{})):
			if owned.has(n) or not s.land.has(n):return []
			owned[n]=true
		for n in t.sites:
			if t.sites[n].has("cleared") or t.sites[n].has("ruined")!=(t.has("lost") and n==G.home(t)):return []
			if t.sites[n].has("taken") and (not is_same(t.sites[n].taken,true) or not t.sites[n].has("ruined") or t.sites.size()+t.roads.size()>1):return []
		# Where a Hall was taken, somebody else has built on by now.
		if t.sites[G.home(t)].has("taken"):continue
		for n in t.sites.keys()+t.roads.keys():
			if cells.has(n):return []
			cells[n]=true
	return players

const Invasion=preload("../core/invasion.gd")
const Party=Invasion.Party
const Skirmish=Invasion.Skirmish

# Check only after every town, guard and doorway passed ordinary validation.
static func valid(players:Array) -> bool:
	var world:Dictionary=players.front()
	for a in world.wildlife:
		if a.has("hunter") and not players.any(func(t):return t.sites.get(a.hunter,{}).has("hunt")):return false
	if world.has("lost") and not is_same(world.lost,true):return false
	for dead in world.defeated:
		if not dead.get("fell") is int or dead.fell<1 or dead.fell>world.tick:return false
	var alarms:=players.map(func(_t):return {})
	for t in players:
		if t.has("regroup") and (not t.has("home") or not t.regroup is int or t.regroup<0):return false
		var away:={}
		if t.has("marches") and (not t.marches is Array or not t.marches or t.has("lost")):return false
		for m in t.get("marches",[]):
			if not march(players,t,m,away):return false
			if m.stage in ["meet","enter"]:
				for i in players.size():
					if players[i].sites.has(m.cell):
						if alarms[i].has(m.cell):return false
						alarms[i][m.cell]=true
		for g in t.guards:
			if g.has("away")!=away.has(g.id):return false
	for i in players.size():
		if players[i].get("under_attack",{})!=alarms[i]:return false
	return true

static func march(players:Array,t:Dictionary,m,away:Dictionary) -> bool:
	var world:Dictionary=players.front()
	if not m is Dictionary or m.get("choice") not in ["battle","aid"] or m.get("stage") not in (["out","help","back"] if m.choice=="aid" else ["out","meet","enter","back"]):return false
	if m.has("called") and not is_same(m.called,true):return false
	if not m.get("started") is int or m.started<0 or m.started>world.tick or not m.get("elapsed") is int or m.elapsed<0:return false
	if not m.get("columns") is Dictionary or not m.get("crew") is Array or not m.crew:return false
	if not m.get("cell") is int or not world.land.has(m.cell):return false
	var used:={}
	for post in m.columns:
		var column=m.columns[post]
		if not post is int or not column is Dictionary or column.size()!=4+int(column.has("swift")) or column.get("post")!=post or not Invasion.Research.hastened(t,column):return false
		if not column.get("crew") is Array or not column.crew or not column.get("route") is Array:return false
		var route:Array=column.route
		if route.size()<2 or route.size()>Party.MAX_WALK+1 or route[0]!=post:return false
		for i in range(1,route.size()):
			if not route[i] is int or not world.land.has(route[i]) or not G.adjacent(route[i-1],route[i]):return false
		if not Party.Waytimes.valid(t,column,route):return false
		for id in column.crew:
			if not id is int or id<0 or id>=t.guards.size() or used.has(id) or away.has(id):return false
			var g:Dictionary=t.guards[id]
			if g.has("dead") or g.path or g.station not in [post,-1]:return false
			used[id]=true
			away[id]=true
	if used.size()!=m.crew.size() or not used.has_all(m.crew):return false
	if m.stage in ["out","back"]:return not m.has("fight") and m.elapsed<Party.duration(m)
	if m.stage=="help":
		return t.sites.has(m.cell) and not m.has("fight") and players.any(func(other):
			return not is_same(other,t) and other.get("marches",[]).any(func(army):return army is Dictionary and army.get("cell")==m.cell and army.get("stage") in ["meet","enter"]))
	for enemy in players:
		if not enemy.sites.has(m.cell):continue
		var a:={"guards":t.guards,"crew":m.crew}
		var b:={"guards":enemy.guards,"crew":Invasion.defence({"s":enemy},m.cell)}
		return not is_same(enemy,t) and Skirmish.valid(m.get("fight"),a,b,Skirmish.room(enemy.sites[m.cell].kind),world.tick)
	return false
