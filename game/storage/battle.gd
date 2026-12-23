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

const Invasion=preload("../core/invasion.gd")
const Party=Invasion.Party

# Check only after every town, guard and doorway passed ordinary validation.
static func valid(players:Array) -> bool:
	var world:Dictionary=players.front()
	var incoming:={}
	var by_home:={}
	if world.has("lost") and (not is_same(world.lost,true) or not world.foes):return false
	for dead in world.defeated:
		if not dead.get("fell") is int or dead.fell<1 or dead.fell>world.tick:return false
	for t in players:
		by_home[G.home(t)]=t
		if t.has("regroup") and (not t.has("home") or not t.regroup is int or t.regroup<0):return false
	for t in players:
		if not t.has("march"):continue
		var m=t.march
		if not m is Dictionary or m.get("choice")!="battle" or m.get("stage") not in ["out","meet","back"]:return false
		if not m.get("started") is int or m.started<0 or m.started>world.tick or not m.get("elapsed") is int or m.elapsed<0:return false
		if not m.get("columns") is Dictionary or not m.get("crew") is Array or not m.crew:return false
		if not m.get("cell") is int or not world.land.has(m.cell) or not m.get("target") is int or m.target==G.home(t):return false
		if m.target!=G.HOME and m.target not in world.camps:return false
		if not m.get("rounds") is Array or m.rounds.size()>5 or m.rounds.any(func(r):return not r is bool):return false
		var gate:=-1
		var enemy:Dictionary=by_home.get(m.target,{})
		if m.stage!="back":
			if not enemy or not enemy.sites.has(m.cell) or incoming.has(m.target):return false
			var b:Dictionary=enemy.sites[m.cell]
			if m.cell!=m.target and (not b.has("beds") or not b.ready or b.closing):return false
			gate=m.cell+b.facing
			incoming[m.target]=m.cell
		var used:={}
		for post in m.columns:
			var column=m.columns[post]
			if not post is int or not t.sites.get(post,{}).has("beds") or not column is Dictionary or column.get("post")!=post:return false
			if not column.get("crew") is Array or not column.crew or not column.get("route") is Array:return false
			var route:Array=column.route
			if route.size()<2 or route.size()>Party.MAX_WALK+1 or route[0]!=post or route[1]!=post+t.sites[post].facing:return false
			if gate>=0 and route.back()!=gate:return false
			if not column.has("grades") or not Party.Waytimes.valid(t,column,route):return false
			for i in range(1,route.size()):
				if not world.land.has(route[i]) or not G.adjacent(route[i-1],route[i]):return false
			if not soldiers(t,column.crew,post,used):return false
		if used.size()!=m.crew.size() or not used.has_all(m.crew):return false
		if m.stage=="meet":
			if not m.get("defenders") is Array or not soldiers(enemy,m.defenders,m.cell,{}):return false
			if m.elapsed>=Party.Duel.TICKS or not m.get("attack") is int or not m.get("defence") is int:return false
			if m.attack!=Party.strength(t,m.crew) or m.defence!=Party.strength(enemy,m.defenders):return false
		elif m.elapsed>=Party.duration(m):return false
	for t in players:
		if t.get("under_attack")!=incoming.get(G.home(t)):return false
	return true

static func soldiers(s:Dictionary,ids:Array,post:int,used:Dictionary) -> bool:
	for id in ids:
		if not id is int or id<0 or id>=s.guards.size() or used.has(id):return false
		var guard:Dictionary=s.guards[id]
		if guard.station!=post or guard.path or guard.has("replacing"):return false
		used[id]=true
	return true
