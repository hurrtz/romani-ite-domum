extends RefCounted

const Party=preload("expedition.gd")
const Watch=Party.Watch
const Atlas=Party.Atlas
const G=Party.G
const Book=Party.Book

# A village that was attacked strikes back at a garrison within its reach.
# As in Settlers II its soldier fights whoever is inside, one after the
# other, and takes the building only once nobody is left (RttR
# figures/nofAttacker.cpp). A post that was never manned is left alone.
# One soldier at a time, a private like all of a village's defenders, and
# this pause between two marches are our own.
const LULL:=1000
# gameData/MilitaryConsts.h:76: hits a soldier takes, by rank.
const HEALTH:=[3,4,5,6,7]

static func hostile(s:Dictionary,camp:int) -> bool:
	var place:Dictionary=s.landmarks.get(camp,{})
	if not place or place.id<Atlas.CULTURE or place.found<0 or place.resolved>=0:return false
	var m:Dictionary=s.mission
	return place.attempts>0 or place.get("besieged",false) or (m.get("cell")==camp and m.choice=="battle" and m.stage!="packing" and not m.has("rally"))

static func target(s:Dictionary,post:int) -> bool:
	var b:Dictionary=s.sites.get(post,{})
	return b.has("beds") and b.ready and not b.closing and not b.has("captor") and b.has("secured")

static func distance(a:int,b:int) -> float:
	return G.distance(a,b)

static func march(town,camp:int) -> bool:
	var s:Dictionary=town.s
	var targets:=[]
	for post in s.sites:
		if target(s,post) and distance(camp,post)<=Party.REACH:
			targets.append(post)
	targets.sort_custom(func(a,b):return distance(a,camp)<distance(b,camp))
	for post in targets:
		var route:=Party.route(s,post,camp)
		if not route or route.size()>Party.MAX_WALK+1 or town.Roadworks.crosses(town.closing,route):continue
		s.raid={"post":post,"camp":camp,"route":route,"grades":Party.Waytimes.profile(s,route),"stage":"back","elapsed":0,"health":HEALTH[0]}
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
	if not hostile(s,camp) or not target(s,post) or Watch.present(s,post):return false
	var b:Dictionary=s.sites[post]
	var held:Dictionary=town.territory
	b.captor=camp
	b.seized={}
	b.erase("promotion")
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
	town.forfeit(held)
	town.clear_ruins()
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
		if r.stage=="fight":fight(town,r)
		elif r.elapsed>=Party.travel(r,true):arrive(town,r)
	elif s.tick%10==0 and s.tick>=s.get("lull",0):
		for camp in s.landmarks:
			if hostile(s,camp) and march(town,camp):break

# The strongest of those inside comes out to meet them.
static func arrive(town,r:Dictionary) -> void:
	var s:Dictionary=town.s
	if not target(s,r.post) or not hostile(s,r.camp):
		over(s)
		return
	var here:=Watch.present(s,r.post)
	if here.is_empty():
		over(s)
		capture(town,r.post,r.camp)
		return
	here.sort_custom(func(a,b):return a.rank>b.rank if a.rank!=b.rank else a.id<b.id)
	r.stage="fight"
	r.elapsed=0
	r.guard=here.front().id

static func over(s:Dictionary) -> void:
	s.erase("raid")
	s.lull=s.tick+LULL

# nodeObjs/noFighting.cpp: every other blow is even odds; a higher rank only
# stands more hits. → what the raider has left, 0 once beaten.
static func outcome(s:Dictionary,r:Dictionary) -> int:
	var ours:int=HEALTH[s.guards[r.guard].rank]
	var theirs:int=r.health
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash([s.seed,G.seed_key(r.camp),G.seed_key(r.post),r.guard,s.guards[r.guard].get("arrived",0),r.health])
	while ours and theirs:
		if rng.randi()%2:ours-=1
		else:theirs-=1
	return theirs

# The raider is the visitor: side -1, as in every other battle.
static func duel(s:Dictionary,r:Dictionary) -> Dictionary:
	return Party.Duel.plan(s.seed*7187+G.seed_key(r.post)*2131+r.guard*31+r.health,outcome(s,r)>0)

static func fight(town,r:Dictionary) -> void:
	var s:Dictionary=town.s
	if r.elapsed<Party.Duel.TICKS:return
	var left:=outcome(s,r)
	var name:String=Watch.full_name(s,s.guards[r.guard])
	if not left:
		Party.Annals.count(s,"beaten")
		town.notice("Watch",r.post,"%s held the gate against %s"%[name,Atlas.NAMES[s.landmarks[r.camp].id]])
		over(s)
		return
	# Nobody dies. Whoever is beaten walks home and the next one comes out.
	r.health=left
	town.Warehouses.shelter(town,s.guards[r.guard],r.post)
	r.erase("guard")
	town.reindex()
	arrive(town,r)

static func valid(s:Dictionary) -> bool:
	if s.has("lull") and (not s.lull is int or s.lull<=0 or s.lull>s.tick+LULL):return false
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
	if r.route.front()!=r.post or r.route.back()!=r.camp or r.get("stage") not in ["back","fight"]:return false
	if not r.get("health") is int or r.health<1 or r.health>HEALTH[0]:return false
	if r.stage=="fight":
		if not r.get("guard") is int or r.guard<0 or r.guard>=s.guards.size():return false
		var g:Dictionary=s.guards[r.guard]
		if g.station!=r.post or g.path or g.has("replacing"):return false
		return r.get("elapsed") is int and r.elapsed>=0 and r.elapsed<Party.Duel.TICKS
	if not r.has("grades") or not Party.Waytimes.valid(s,r,r.route) or not Party.passage(s,r):return false
	return r.get("elapsed") is int and r.elapsed>=0 and r.elapsed<Party.travel(r,true)
