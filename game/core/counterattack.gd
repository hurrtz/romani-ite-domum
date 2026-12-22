extends RefCounted

const Party=preload("expedition.gd")
const Watch=Party.Watch
const Atlas=Party.Atlas
const G=Party.G
const Book=Party.Book

# An expedition exposes a defended gate as soon as the last soldier
# leaves it. A newly finished post with no watch has never held land.
static func hostile(s:Dictionary,camp:int) -> bool:
	var place:Dictionary=s.landmarks.get(camp,{})
	if not place or place.id<Atlas.CULTURE or place.found<0 or place.resolved>=0:return false
	var m:Dictionary=s.mission
	return place.attempts>0 or place.get("besieged",false) or (m.get("cell")==camp and m.choice=="battle" and m.stage!="packing" and not m.has("rally"))

static func exposed(s:Dictionary,post:int) -> bool:
	var b:Dictionary=s.sites.get(post,{})
	return b.has("beds") and b.ready and not b.closing and not b.has("captor") and Watch.present(s,post).is_empty() and (b.has("secured") or Watch.committed(s,post))

static func distance(a:int,b:int) -> float:
	return G.distance(a,b)

static func march(town,camp:int) -> bool:
	var s:Dictionary=town.s
	var targets:=[]
	for post in s.sites:
		if exposed(s,post) and distance(camp,post)<=Party.REACH and town.connected(post):
			targets.append(post)
	targets.sort_custom(func(a,b):return distance(a,camp)<distance(b,camp))
	for post in targets:
		var route:=Party.route(s,post,camp)
		if not route or route.size()>Party.MAX_WALK+1 or town.Roadworks.crosses(town.closing,route):continue
		s.raid={"post":post,"camp":camp,"route":route,"grades":Party.Waytimes.profile(s,route),"stage":"back","elapsed":0}
		town.notice("Watch",post,"%s is marching on your %s" % [Atlas.NAMES[s.landmarks[camp].id],Book.NAMES[s.sites[post].kind]])
		return true
	return false

static func retreat(g:Dictionary,road:Array,position:=0.) -> void:
	g.erase("stand")
	g.erase("arrived")
	g.erase("replacing")
	g.station=road.back()
	g.path=road if position<road.size()-1 else []
	g.position=position if g.path else 0.
	if not g.path:g.erase("footpath")

static func capture(town,post:int,camp:int) -> bool:
	var s:Dictionary=town.s
	if not hostile(s,camp) or not exposed(s,post):return false
	var b:Dictionary=s.sites[post]
	b.captor=camp
	b.seized={}
	b.drill=0.
	# Already reserved dispatches still belong to their original callers.
	for good in b.stock:
		var count:int=town.available(post,good)
		if count>0:
			b.seized[good]=count
			b.stock[good]-=count
	for g in s.guards:
		if g.station==post and g.path:
			var road:Array=g.path.duplicate()
			road.reverse()
			retreat(g,road,road.size()-1-g.position)
	if s.get("raid",{}).get("post")==post:s.erase("raid")
	town.reindex()
	town.notice("Watch",post,"%s took your %s · Border lost" % [Atlas.NAMES[s.landmarks[camp].id],Book.NAMES[b.kind]],"defeat")
	return true

static func release(town,post:int) -> void:
	var b:Dictionary=town.s.sites[post]
	town.receive(b,b.seized)
	b.erase("seized")
	b.erase("captor")
	town.notice("Watch",post,Book.NAMES[b.kind]+" returned to your control")

# Resolve ownership before the expedition checks in. A winning column
# can occupy its own gate. A losing one must walk home over the road.
static func homecoming(town,m:Dictionary) -> void:
	var s:Dictionary=town.s
	if Party.success(m):
		if s.get("raid",{}).get("camp")==m.cell:s.erase("raid")
		for post in s.sites:
			if s.sites[post].get("captor")==m.cell:release(town,post)
	for id in m.crew:
		var g:Dictionary=s.guards[id]
		if s.sites[g.station].has("captor"):
			var hall:int=town.Warehouses.lodge(town,g.station,town.Warehouses.SOLDIER)
			var road:Array=town.route(g.station,hall)
			if not road:
				road=town.Residents.Withdrawal.route(town,g.station,hall)
				g.footpath=true
			retreat(g,road)

static func advance(town) -> void:
	var s:Dictionary=town.s
	if s.has("raid"):
		var r:Dictionary=s.raid
		r.elapsed+=1
		if r.elapsed>=Party.travel(r,true):
			s.erase("raid")
			if not capture(town,r.post,r.camp):town.notice("Watch",r.post,"The sentry turned the raider away")
	elif s.tick%10==0:
		for camp in s.landmarks:
			if hostile(s,camp) and march(town,camp):break

static func valid(s:Dictionary) -> bool:
	for post in s.sites:
		var b:Dictionary=s.sites[post]
		if b.has("secured") and (not b.has("beds") or not b.ready or not is_same(b.secured,true)):return false
		if b.has("captor")!=b.has("seized"):return false
		if not b.has("captor"):continue
		if not b.captor is int or not hostile(s,b.captor) or not b.has("beds") or not b.ready or b.closing:return false
		if distance(post,b.captor)>Party.REACH or Watch.present(s,post) or not b.seized is Dictionary:return false
		for good in b.seized:
			if good not in Book.GOODS or not b.seized[good] is int or b.seized[good]<=0:return false
	if not s.has("raid"):return true
	var r=s.raid
	if not r is Dictionary or not r.get("camp") is int or not hostile(s,r.camp):return false
	if not r.get("post") is int or not s.sites.get(r.post,{}).has("beds") or s.sites[r.post].has("captor"):return false
	if distance(r.camp,r.post)>Party.REACH or not r.get("route") is Array or r.route.size()<2 or r.route.size()>Party.MAX_WALK+1:return false
	if r.route.front()!=r.post or r.route.back()!=r.camp or r.get("stage")!="back":return false
	if not r.has("grades") or not Party.Waytimes.valid(s,r,r.route) or not Party.passage(s,r):return false
	return r.get("elapsed") is int and r.elapsed>=0 and r.elapsed<Party.travel(r,true)
